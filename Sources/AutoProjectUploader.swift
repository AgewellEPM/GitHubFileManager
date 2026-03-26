import Foundation
import AppKit
import UserNotifications

/// Automatically detects new projects and uploads them to GitHub
class AutoProjectUploader: ObservableObject {
    static let shared = AutoProjectUploader()

    @Published var isMonitoring = false
    @Published var detectedProjects: [DetectedProject] = []
    @Published var autoUploadEnabled: Bool {
        didSet { UserDefaults.standard.set(autoUploadEnabled, forKey: "autoUploadEnabled") }
    }
    @Published var autoCommitEnabled: Bool {
        didSet { UserDefaults.standard.set(autoCommitEnabled, forKey: "autoCommitEnabled") }
    }

    // Upload progress tracking
    @Published var activeUploads: [UploadProgress] = []
    @Published var recentCompletions: [UploadCompletion] = []

    private var fileMonitors: [DispatchSourceFileSystemObject] = []
    private let monitoredDirectories: [URL]

    // Serial queue to prevent concurrent scanning causing crashes
    private let scanQueue = DispatchQueue(label: "com.githubfilemanager.scanner", qos: .background)

    struct DetectedProject: Identifiable {
        let id = UUID()
        let name: String
        let path: URL
        let isGitRepo: Bool
        let hasRemote: Bool
        var uploaded: Bool = false
        let detectedAt: Date
    }

    init() {
        // Restore persisted settings
        self.autoUploadEnabled = UserDefaults.standard.bool(forKey: "autoUploadEnabled")
        self.autoCommitEnabled = UserDefaults.standard.bool(forKey: "autoCommitEnabled")

        // Monitor common project directories
        let home = FileManager.default.homeDirectoryForCurrentUser
        self.monitoredDirectories = [
            home.appendingPathComponent("Documents"),
            home.appendingPathComponent("Developer"),
            home.appendingPathComponent("Projects"),
            home.appendingPathComponent("Desktop")
        ]

        // Auto-start monitoring if either feature was previously enabled
        if autoUploadEnabled || autoCommitEnabled {
            startMonitoring()
        }

        // DEBUG: print("🔍 AutoProjectUploader initialized")
        // DEBUG: print("📁 Monitoring: \(monitoredDirectories.map { $0.lastPathComponent }.joined(separator: ", "))")
    }

    deinit {
        stopMonitoring()
    }

    // MARK: - Monitoring

    func startMonitoring() {
        guard !isMonitoring else { return }

        stopMonitoring() // Clear any existing monitors

        // Run monitoring in background queue to prevent UI blocking
        DispatchQueue.global(qos: .background).async { [weak self] in
            guard let self = self else { return }

            for directory in self.monitoredDirectories {
                guard FileManager.default.fileExists(atPath: directory.path) else { continue }

                let descriptor = open(directory.path, O_EVTONLY)
                guard descriptor != -1 else { continue }

                let source = DispatchSource.makeFileSystemObjectSource(
                    fileDescriptor: descriptor,
                    eventMask: [.write, .rename, .attrib],
                    queue: DispatchQueue.global(qos: .background) // Use background queue
                )

                source.setEventHandler { [weak self] in
                    guard let self = self else { return }
                    // Use serial queue to prevent concurrent scans
                    self.scanQueue.async {
                        self.scanForNewProjects(in: directory)
                    }
                }

                source.setCancelHandler {
                    close(descriptor)
                }

                source.resume()

                DispatchQueue.main.async {
                    self.fileMonitors.append(source)
                }
            }

            DispatchQueue.main.async {
                self.isMonitoring = true
                // DEBUG: print("✅ Started monitoring for new projects (background)")
            }

            // Initial scan in background with delay to not block launch
            // Use serial queue to prevent concurrent scans
            self.scanQueue.asyncAfter(deadline: .now() + 5) { [weak self] in
                self?.scanAllDirectories()
            }
        }
    }

    func stopMonitoring() {
        fileMonitors.forEach { $0.cancel() }
        fileMonitors.removeAll()
        isMonitoring = false
        // DEBUG: print("⏸️ Stopped monitoring")
    }

    // MARK: - Scanning

    private func scanAllDirectories() {
        for directory in monitoredDirectories {
            scanForNewProjects(in: directory)
        }
    }

    private func scanForNewProjects(in directory: URL) {
        guard let enumerator = FileManager.default.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return }

        for case let url as URL in enumerator {
            // Check if it's a git repository
            let gitPath = url.appendingPathComponent(".git")
            if FileManager.default.fileExists(atPath: gitPath.path) {
                checkAndProcessProject(at: url)
            }

            // Limit recursion depth for performance
            if url.pathComponents.count - directory.pathComponents.count > 3 {
                enumerator.skipDescendants()
            }
        }
    }

    private func checkAndProcessProject(at path: URL) {
        let projectName = path.lastPathComponent

        // Check if it has a remote (do expensive I/O in background)
        let hasRemote = checkHasRemote(at: path)

        let project = DetectedProject(
            name: projectName,
            path: path,
            isGitRepo: true,
            hasRemote: hasRemote,
            uploaded: hasRemote,
            detectedAt: Date()
        )

        // Update @Published properties on main thread to prevent crashes
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }

            // Skip if already detected
            guard !self.detectedProjects.contains(where: { $0.path == path }) else { return }

            self.detectedProjects.append(project)
            // DEBUG: print("🆕 Detected project: \(projectName) at \(path.path)")

            // Auto-upload if enabled and no remote
            if self.autoUploadEnabled && !hasRemote {
                Task {
                    await self.autoUploadProject(project)
                }
            }
        }
    }

    // MARK: - Git Operations

    private func checkHasRemote(at path: URL) -> Bool {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["-C", path.path, "remote", "-v"]

        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = Pipe()

        do {
            try task.run()
            task.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""

            return !output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } catch {
            return false
        }
    }

    @MainActor
    private func autoUploadProject(_ project: DetectedProject) async {
        // DEBUG: print("📤 Auto-uploading project: \(project.name)")

        // Create GitHub repo
        guard let service = GitHubServiceManager.shared,
              let _ = service.accessToken else {
            // DEBUG: print("❌ Not authenticated with GitHub")
            return
        }

        // Start upload tracking
        let uploadId = startUpload(projectName: project.name)

        // Show notification
        showNotification(
            title: "Creating GitHub Repository",
            message: "Auto-uploading: \(project.name)"
        )

        // Phase 1: Commit changes (25%)
        updateUpload(id: uploadId, phase: .committing, progress: 0.25)
        if autoCommitEnabled {
            await commitAllChanges(at: project.path)
        }

        // Phase 2: Create repo on GitHub (50%)
        updateUpload(id: uploadId, phase: .creatingRepo, progress: 0.50)
        let success = await createGitHubRepo(name: project.name, service: service)

        if success {
            // Phase 3: Push to remote (75%)
            updateUpload(id: uploadId, phase: .pushing, progress: 0.75)
            await addRemoteAndPush(project: project, service: service, uploadId: uploadId)
        } else {
            // Failed
            completeUpload(id: uploadId, success: false)
        }
    }

    private func createGitHubRepo(name: String, service: GitHubServiceManager) async -> Bool {
        // Try using gh CLI first (more reliable)
        if await createRepoWithGHCLI(name: name) {
            return true
        }

        // Fallback to API
        // DEBUG: print("📡 Falling back to GitHub API...")
        guard let token = service.accessToken,
              let _ = service.user?.login else {
            return false
        }

        let url = URL(string: "https://api.github.com/user/repos")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "name": name,
            "private": false,
            "auto_init": false
        ]

        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                return httpResponse.statusCode == 201
            }
        } catch {
            // DEBUG: print("❌ Failed to create repo: \(error)")
        }

        return false
    }

    private func createRepoWithGHCLI(name: String) async -> Bool {
        // DEBUG: print("🔧 Creating repo with gh CLI...")

        let security = SecurityUtilities.shared

        do {
            // SECURITY: Sanitize repo name
            let sanitizedName = try security.sanitizeProjectName(name)

            // Check if gh CLI is installed
            let checkResult = try security.safeExecute(
                command: "gh",
                args: ["--version"],
                timeout: 5
            )

            if checkResult.status != 0 {
                // DEBUG: print("⚠️ gh CLI not installed, using API")
                return false
            }

            // Create repo using gh CLI with sanitized inputs
            let result = try security.safeExecute(
                command: "gh",
                args: [
                    "repo", "create", sanitizedName,
                    "--public",
                    "--source=.",
                    "--remote=origin"
                ],
                timeout: 30
            )

            if result.status == 0 {
                // DEBUG: print("✅ Repo created with gh CLI")
                return true
            } else {
                // DEBUG: print("⚠️ gh CLI failed: \(result.output)")
                return false
            }
        } catch {
            // DEBUG: print("⚠️ Failed to create repo: \(error)")
            return false
        }
    }

    private func addRemoteAndPush(project: DetectedProject, service: GitHubServiceManager, uploadId: UUID) async {
        guard let username = service.user?.login else {
            completeUpload(id: uploadId, success: false)
            return
        }

        let remoteURL = "https://github.com/\(username)/\(project.name).git"

        // Add remote
        let addRemote = Process()
        addRemote.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        addRemote.arguments = ["-C", project.path.path, "remote", "add", "origin", remoteURL]
        try? addRemote.run()
        addRemote.waitUntilExit()

        // Push
        let push = Process()
        push.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        push.arguments = ["-C", project.path.path, "push", "-u", "origin", "main"]

        do {
            try push.run()
            push.waitUntilExit()

            if push.terminationStatus == 0 {
                // Phase 4: Finalize (100%)
                updateUpload(id: uploadId, phase: .finalizing, progress: 1.0)

                await MainActor.run {
                    if let index = detectedProjects.firstIndex(where: { $0.id == project.id }) {
                        detectedProjects[index].uploaded = true
                    }
                }

                // Complete successfully
                completeUpload(id: uploadId, success: true, repoURL: remoteURL)

                showNotification(
                    title: "✅ Project Uploaded",
                    message: "\(project.name) is now on GitHub!"
                )
                // DEBUG: print("✅ Successfully uploaded: \(project.name)")
            } else {
                completeUpload(id: uploadId, success: false)
            }
        } catch {
            // DEBUG: print("❌ Push failed: \(error)")
            completeUpload(id: uploadId, success: false)
        }
    }

    private func commitAllChanges(at path: URL) async {
        // Add all files
        let add = Process()
        add.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        add.arguments = ["-C", path.path, "add", "."]
        try? add.run()
        add.waitUntilExit()

        // Check if there's anything to commit
        let status = Process()
        status.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        status.arguments = ["-C", path.path, "status", "--porcelain"]

        let pipe = Pipe()
        status.standardOutput = pipe
        try? status.run()
        status.waitUntilExit()

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: data, encoding: .utf8) ?? ""

        guard !output.isEmpty else { return }

        // Commit
        let commit = Process()
        commit.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        commit.arguments = [
            "-C", path.path,
            "commit",
            "-m", "Initial commit - Auto-uploaded by GitHubFileManager"
        ]
        try? commit.run()
        commit.waitUntilExit()
    }

    // MARK: - Notifications

    private func showNotification(title: String, message: String) {
        let center = UNUserNotificationCenter.current()

        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }

            let content = UNMutableNotificationContent()
            content.title = title
            content.body = message
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
            let request = UNNotificationRequest(
                identifier: UUID().uuidString,
                content: content,
                trigger: trigger
            )

            center.add(request)
        }
    }

    // MARK: - Manual Upload

    func uploadProject(_ project: DetectedProject) {
        Task {
            await autoUploadProject(project)
        }
    }

    // MARK: - Settings

    func displayStatus() -> String {
        """
        🔍 AUTO PROJECT UPLOADER

        Status: \(isMonitoring ? "✅ Active" : "⏸️ Paused")
        Auto-Upload: \(autoUploadEnabled ? "✅ ON" : "❌ OFF")
        Auto-Commit: \(autoCommitEnabled ? "✅ ON" : "❌ OFF")

        Detected Projects: \(detectedProjects.count)
        Uploaded: \(detectedProjects.filter { $0.uploaded }.count)
        Pending: \(detectedProjects.filter { !$0.uploaded }.count)

        Monitoring:
        \(monitoredDirectories.map { "  📁 " + $0.path }.joined(separator: "\n"))
        """
    }

    // MARK: - Upload Progress Tracking

    func startUpload(projectName: String) -> UUID {
        let upload = UploadProgress(
            projectName: projectName,
            phase: .committing,
            progress: 0.0
        )

        DispatchQueue.main.async {
            self.activeUploads.append(upload)
        }

        return upload.id
    }

    func updateUpload(id: UUID, phase: UploadProgress.UploadPhase, progress: Double) {
        DispatchQueue.main.async {
            if let index = self.activeUploads.firstIndex(where: { $0.id == id }) {
                self.activeUploads[index].phase = phase
                self.activeUploads[index].progress = progress
            }
        }
    }

    func completeUpload(id: UUID, success: Bool, repoURL: String? = nil) {
        DispatchQueue.main.async {
            if let index = self.activeUploads.firstIndex(where: { $0.id == id }) {
                let upload = self.activeUploads[index]

                // Add to completions
                let completion = UploadCompletion(
                    projectName: upload.projectName,
                    success: success,
                    timestamp: Date(),
                    repoURL: repoURL
                )
                self.recentCompletions.insert(completion, at: 0)

                // Remove from active
                self.activeUploads.remove(at: index)

                // Keep only last 5 completions
                if self.recentCompletions.count > 5 {
                    self.recentCompletions = Array(self.recentCompletions.prefix(5))
                }

                // Auto-remove completion after 10 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    self.recentCompletions.removeAll { $0.id == completion.id }
                }
            }
        }
    }
}

// MARK: - Upload Progress Models
struct UploadProgress: Identifiable {
    let id = UUID()
    let projectName: String
    var phase: UploadPhase
    var progress: Double

    enum UploadPhase {
        case committing
        case creatingRepo
        case pushing
        case finalizing

        var description: String {
            switch self {
            case .committing: return "Committing changes..."
            case .creatingRepo: return "Creating GitHub repository..."
            case .pushing: return "Pushing to GitHub..."
            case .finalizing: return "Finalizing..."
            }
        }
    }
}

struct UploadCompletion: Identifiable {
    let id = UUID()
    let projectName: String
    let success: Bool
    let timestamp: Date
    let repoURL: String?
}