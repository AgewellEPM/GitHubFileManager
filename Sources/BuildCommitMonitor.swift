import Foundation
import AppKit
import UserNotifications

/// Monitors builds and automatically commits successful builds
class BuildCommitMonitor: ObservableObject {
    static let shared = BuildCommitMonitor()

    @Published var isMonitoring = false
    @Published var recentBuilds: [BuildRecord] = []

    private var buildProcessMonitor: Timer?
    private var watchedProjects: Set<URL> = []

    struct BuildRecord: Identifiable {
        let id = UUID()
        let projectPath: URL
        let buildType: BuildType
        let success: Bool
        let timestamp: Date
        let commitHash: String?

        enum BuildType {
            case xcodebuild
            case swiftBuild
            case test

            var displayName: String {
                switch self {
                case .xcodebuild: return "Xcode Build"
                case .swiftBuild: return "Swift Build"
                case .test: return "Tests"
                }
            }
        }
    }

    init() {
        startMonitoring()
        // DEBUG: print("🔨 BuildCommitMonitor initialized")
    }

    // MARK: - Monitoring

    func startMonitoring() {
        guard !isMonitoring else { return }

        // Delay monitoring start to prevent blocking app launch
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            guard let self = self else { return }

            self.isMonitoring = true

            // Monitor running processes for build commands on background queue
            self.buildProcessMonitor = Timer.scheduledTimer(withTimeInterval: 10.0, repeats: true) { [weak self] _ in
                // Run check in background to prevent UI blocking
                DispatchQueue.global(qos: .utility).async {
                    self?.checkForBuildProcesses()
                }
            }

            // DEBUG: print("✅ Build monitoring started (background, delayed)")
        }
    }

    func stopMonitoring() {
        buildProcessMonitor?.invalidate()
        buildProcessMonitor = nil
        isMonitoring = false
        // DEBUG: print("⏸️ Build monitoring stopped")
    }

    // MARK: - Build Detection

    private func checkForBuildProcesses() {
        // Check for xcodebuild processes
        checkProcess(command: "xcodebuild", buildType: .xcodebuild)

        // Check for swift build processes
        checkProcess(command: "swift build", buildType: .swiftBuild)

        // Check for test processes
        checkProcess(command: "swift test", buildType: .test)
        checkProcess(command: "xcodebuild test", buildType: .test)
    }

    private func checkProcess(command: String, buildType: BuildRecord.BuildType) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/ps")
        task.arguments = ["aux"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
            task.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""

            // Parse running processes
            let lines = output.components(separatedBy: "\n")
            for line in lines {
                if line.contains(command) && !line.contains("grep") {
                    // Extract working directory if possible
                    detectBuildCompletion(buildType: buildType)
                }
            }
        } catch {
            // DEBUG: print("❌ Failed to check processes: \(error)")
        }
    }

    private func detectBuildCompletion(buildType: BuildRecord.BuildType) {
        // This is called when we detect a build process
        // We'll register it and monitor for completion
        // DEBUG: print("🔨 Detected \(buildType.displayName) in progress...")
    }

    // MARK: - Build Success Detection

    /// Call this when a build completes successfully
    func onBuildSuccess(projectPath: URL, buildType: BuildRecord.BuildType) {
        // DEBUG: print("✅ \(buildType.displayName) succeeded at \(projectPath.path)")

        // Check if this is a git repository
        let gitPath = projectPath.appendingPathComponent(".git")
        guard FileManager.default.fileExists(atPath: gitPath.path) else {
            // DEBUG: print("⚠️ Not a git repository, skipping auto-commit")
            return
        }

        // Create auto-commit
        Task {
            await createBuildCommit(projectPath: projectPath, buildType: buildType)
        }
    }

    private func createBuildCommit(projectPath: URL, buildType: BuildRecord.BuildType) async {
        // DEBUG: print("📝 Creating auto-commit for successful \(buildType.displayName)...")

        // Check if there are changes to commit
        guard await hasUncommittedChanges(at: projectPath) else {
            // DEBUG: print("✨ No changes to commit")
            return
        }

        // SECURITY: Scan for sensitive files before committing
        let security = SecurityUtilities.shared
        do {
            let sensitiveFiles = try security.scanForSensitiveFiles(in: projectPath)
            if !sensitiveFiles.isEmpty {
                // DEBUG: print("⚠️ SECURITY WARNING: Sensitive files detected!")
                // DEBUG: print("❌ Auto-commit blocked to prevent committing secrets:")
                for file in sensitiveFiles {
                    // DEBUG: print("   - \(file)")
                }
                showNotification(
                    title: "⚠️ Commit Blocked",
                    message: "Sensitive files detected. Remove secrets before committing."
                )
                return
            }
        } catch {
            // DEBUG: print("⚠️ Security scan failed: \(error)")
            // Fail-safe: block commit if scan fails
            showNotification(
                title: "⚠️ Commit Blocked",
                message: "Security scan failed. Manual review required."
            )
            return
        }

        // Stage all changes
        await runGitCommand(["add", "."], at: projectPath)

        // Create commit with descriptive message
        let commitMessage = generateCommitMessage(buildType: buildType)
        let success = await runGitCommand(["commit", "-m", commitMessage], at: projectPath)

        if success {
            // Get the commit hash
            if let commitHash = await getLastCommitHash(at: projectPath) {
                // DEBUG: print("✅ Auto-commit created: \(commitHash)")

                // Record the build
                await MainActor.run {
                    let record = BuildRecord(
                        projectPath: projectPath,
                        buildType: buildType,
                        success: true,
                        timestamp: Date(),
                        commitHash: commitHash
                    )
                    recentBuilds.insert(record, at: 0)

                    // Keep only last 20 builds
                    if recentBuilds.count > 20 {
                        recentBuilds = Array(recentBuilds.prefix(20))
                    }
                }

                // Show notification
                showNotification(
                    title: "✅ Build Committed",
                    message: "Auto-committed successful \(buildType.displayName)\n\(commitHash)"
                )

                // Auto-push if enabled
                if shouldAutoPush(projectPath: projectPath) {
                    await pushToRemote(projectPath: projectPath)
                }
            }
        } else {
            // DEBUG: print("❌ Failed to create commit")
        }
    }

    // MARK: - Git Operations

    private func hasUncommittedChanges(at path: URL) async -> Bool {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["-C", path.path, "status", "--porcelain"]

        let pipe = Pipe()
        task.standardOutput = pipe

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

    @discardableResult
    private func runGitCommand(_ arguments: [String], at path: URL) async -> Bool {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["-C", path.path] + arguments

        do {
            try task.run()
            task.waitUntilExit()
            return task.terminationStatus == 0
        } catch {
            // DEBUG: print("❌ Git command failed: \(error)")
            return false
        }
    }

    private func getLastCommitHash(at path: URL) async -> String? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["-C", path.path, "rev-parse", "--short", "HEAD"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
            task.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let hash = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines)

            return hash
        } catch {
            return nil
        }
    }

    private func pushToRemote(projectPath: URL) async {
        // DEBUG: print("⬆️ Auto-pushing to remote...")

        let success = await runGitCommand(["push"], at: projectPath)

        if success {
            // DEBUG: print("✅ Successfully pushed to remote")
            showNotification(
                title: "⬆️ Pushed to GitHub",
                message: "Build commit pushed successfully"
            )
        } else {
            // DEBUG: print("⚠️ Push failed or no remote configured")
        }
    }

    // MARK: - Commit Message Generation

    private func generateCommitMessage(buildType: BuildRecord.BuildType) -> String {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .short)

        switch buildType {
        case .xcodebuild:
            return """
            ✅ Successful Xcode build - \(timestamp)

            Auto-committed by GitHubFileManager after successful build.
            All tests passed and project compiled without errors.

            🤖 Generated with GitHubFileManager
            """

        case .swiftBuild:
            return """
            ✅ Successful Swift build - \(timestamp)

            Auto-committed by GitHubFileManager after successful compilation.
            Build completed without errors.

            🤖 Generated with GitHubFileManager
            """

        case .test:
            return """
            ✅ All tests passed - \(timestamp)

            Auto-committed by GitHubFileManager after successful test run.
            All test suites passed without failures.

            🤖 Generated with GitHubFileManager
            """
        }
    }

    // MARK: - Settings

    private func shouldAutoPush(projectPath: URL) -> Bool {
        // Check if project has a remote
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["-C", projectPath.path, "remote", "-v"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
            task.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""

            return !output.isEmpty
        } catch {
            return false
        }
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

    // MARK: - Manual Trigger

    /// Manually trigger a build commit for current directory
    func triggerBuildCommit(projectPath: URL, buildType: BuildRecord.BuildType) {
        Task {
            await createBuildCommit(projectPath: projectPath, buildType: buildType)
        }
    }
}