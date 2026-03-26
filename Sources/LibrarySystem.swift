import Foundation
import SwiftUI

// MARK: - Library System Models

enum CheckoutStatus: String, Codable {
    case available = "Available"
    case checkedOut = "Checked Out"
    case lockedForEditing = "Locked"
    case pendingSync = "Pending Sync"
}

struct ProjectCheckout: Codable, Identifiable {
    var id = UUID()
    let repositoryName: String
    let repositoryFullName: String
    let checkoutDate: Date
    let localPath: URL
    var lastSyncDate: Date
    var status: CheckoutStatus
    let userName: String
    var hasLocalChanges: Bool = false
    var filesModified: Int = 0
    var filesAdded: Int = 0
    var filesDeleted: Int = 0
}

class LibrarySystem: ObservableObject {
    static let shared = LibrarySystem()

    @Published var checkedOutProjects: [ProjectCheckout] = []
    @Published var isMonitoringChanges = true
    @Published var isDownloading = false
    @Published var downloadProgress: Double = 0.0
    @Published var downloadingFile: String = ""
    @Published var currentRepositoryFullName: String? = nil

    private let libraryDirectory: URL
    private let checkoutsFile: URL
    private var fileMonitor: DispatchSourceFileSystemObject?
    private let safetyConfig = SafetyConfiguration.shared

    init() {
        // Create library directory in user's Documents
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        libraryDirectory = documentsPath.appendingPathComponent("GitHubLibrary")
        checkoutsFile = libraryDirectory.appendingPathComponent(".checkouts.json")

        // Create directory if it doesn't exist
        try? FileManager.default.createDirectory(at: libraryDirectory, withIntermediateDirectories: true)

        // Load existing checkouts
        loadCheckouts()

        // Start monitoring for changes
        startMonitoring()
    }

    // MARK: - Check Out Project

    func checkOutProject(_ repository: Repository, completion: @escaping (Result<ProjectCheckout, Error>) -> Void) {
        // If already checked out, check if directory has actual files — re-download if empty
        if let existing = checkedOutProjects.first(where: { $0.repositoryFullName == repository.fullName }) {
            let contents = (try? FileManager.default.contentsOfDirectory(atPath: existing.localPath.path)) ?? []
            let hasRealFiles = contents.contains(where: { $0 != ".DS_Store" && $0 != "README.md" })
            if hasRealFiles {
                completion(.failure(LibraryError.alreadyCheckedOut(existing.localPath)))
                return
            }
            // Directory is empty/placeholder — remove stale record and re-download
            if let index = checkedOutProjects.firstIndex(where: { $0.id == existing.id }) {
                checkedOutProjects.remove(at: index)
                saveCheckouts()
            }
        }

        // Create local directory for the project
        let projectPath = libraryDirectory.appendingPathComponent(repository.name)

        do {
            // Create project directory
            try FileManager.default.createDirectory(at: projectPath, withIntermediateDirectories: true)

            // Download repository contents
            downloadRepository(repository, to: projectPath) { [weak self] result in
                switch result {
                case .success:
                    // Create checkout record
                    let checkout = ProjectCheckout(
                        repositoryName: repository.name,
                        repositoryFullName: repository.fullName,
                        checkoutDate: Date(),
                        localPath: projectPath,
                        lastSyncDate: Date(),
                        status: .checkedOut,
                        userName: NSUserName()
                    )

                    DispatchQueue.main.async {
                        self?.checkedOutProjects.append(checkout)
                        self?.saveCheckouts()
                        completion(.success(checkout))
                    }

                case .failure(let error):
                    // Clean up directory on failure
                    try? FileManager.default.removeItem(at: projectPath)
                    completion(.failure(error))
                }
            }
        } catch {
            completion(.failure(error))
        }
    }

    // MARK: - Check In Project

    func checkInProject(_ checkout: ProjectCheckout, message: String, completion: @escaping (Result<Void, Error>) -> Void) {
        guard checkout.status == .checkedOut || checkout.status == .pendingSync else {
            completion(.failure(LibraryError.invalidCheckoutStatus))
            return
        }

        // Update status
        if let index = checkedOutProjects.firstIndex(where: { $0.id == checkout.id }) {
            checkedOutProjects[index].status = .pendingSync
        }

        // Sync changes to GitHub
        syncProjectToGitHub(checkout, message: message) { [weak self] result in
            switch result {
            case .success:
                DispatchQueue.main.async {
                    if let index = self?.checkedOutProjects.firstIndex(where: { $0.id == checkout.id }) {
                        self?.checkedOutProjects[index].status = .available
                        self?.checkedOutProjects[index].hasLocalChanges = false
                        self?.checkedOutProjects[index].lastSyncDate = Date()
                        self?.saveCheckouts()
                    }
                    completion(.success(()))
                }

            case .failure(let error):
                DispatchQueue.main.async {
                    if let index = self?.checkedOutProjects.firstIndex(where: { $0.id == checkout.id }) {
                        self?.checkedOutProjects[index].status = .checkedOut
                    }
                    completion(.failure(error))
                }
            }
        }
    }

    // MARK: - Sync Project

    func syncProject(_ checkout: ProjectCheckout, completion: @escaping (Result<Void, Error>) -> Void) {
        // Pull latest changes from GitHub
        pullChangesFromGitHub(checkout) { [weak self] pullResult in
            switch pullResult {
            case .success:
                // If there are local changes, push them
                if checkout.hasLocalChanges {
                    self?.pushChangesToGitHub(checkout) { pushResult in
                        completion(pushResult)
                    }
                } else {
                    completion(.success(()))
                }

            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    // MARK: - Open in Finder

    func openInFinder(_ checkout: ProjectCheckout) {
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: checkout.localPath.path)
    }

    // MARK: - Open in Xcode

    func openInXcode(_ checkout: ProjectCheckout) {
        // Look for .xcodeproj or .xcworkspace
        let fileManager = FileManager.default
        do {
            let contents = try fileManager.contentsOfDirectory(at: checkout.localPath, includingPropertiesForKeys: nil)

            // Prefer workspace over project
            if let workspace = contents.first(where: { $0.pathExtension == "xcworkspace" }) {
                NSWorkspace.shared.open(workspace)
            } else if let project = contents.first(where: { $0.pathExtension == "xcodeproj" }) {
                NSWorkspace.shared.open(project)
            } else {
                // Open folder in Xcode
                NSWorkspace.shared.open([checkout.localPath], withApplicationAt: URL(fileURLWithPath: "/Applications/Xcode.app"), configuration: NSWorkspace.OpenConfiguration())
            }
        } catch {
            // DEBUG: print("Error opening in Xcode: \(error)")
        }
    }

    // MARK: - Delete Local Copy (SAFE VERSION)

    func deleteLocalCopy(_ checkout: ProjectCheckout, completion: @escaping (Result<Void, Error>) -> Void) {
        Task { @MainActor in
            // Safety Check 1: Is this a protected path?
            if safetyConfig.isProtectedPath(checkout.localPath) {
                let error = NSError(domain: "LibrarySystem", code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "⛔️ Cannot delete: This is a protected system path"])
                completion(.failure(error))
                return
            }

            // Safety Check 2: Does it have uncommitted changes?
            if safetyConfig.neverDeleteUncommittedChanges && safetyConfig.hasUncommittedChanges(checkout.localPath) {
                let error = NSError(domain: "LibrarySystem", code: 2,
                    userInfo: [NSLocalizedDescriptionKey: "⚠️ Cannot delete: Repository has uncommitted changes. Commit or stash them first."])
                completion(.failure(error))
                return
            }

            // Safety Check 3: Count files
            let fileCount = safetyConfig.countFilesInDirectory(checkout.localPath)

            // Safety Check 4: Get user confirmation
            let confirmed = await safetyConfig.confirmDelete(path: checkout.localPath, fileCount: fileCount)
            guard confirmed else {
                let error = NSError(domain: "LibrarySystem", code: 3,
                    userInfo: [NSLocalizedDescriptionKey: "User cancelled deletion"])
                completion(.failure(error))
                return
            }

            // Safety Check 5: Create backup before deleting
            if safetyConfig.autoBackupBeforeDestructiveOps {
                let backupResult = safetyConfig.createBackup(of: checkout.localPath)
                if case .failure(let error) = backupResult {
                    // DEBUG: print("⚠️ Backup failed but proceeding: \(error)")
                }
            }

            // Now safely delete
            do {
                try FileManager.default.removeItem(at: checkout.localPath)
                self.checkedOutProjects.removeAll { $0.id == checkout.id }
                self.saveCheckouts()
                // DEBUG: print("✅ Safely deleted: \(checkout.localPath.lastPathComponent)")
                completion(.success(()))
            } catch {
                // DEBUG: print("❌ Delete failed: \(error)")
                completion(.failure(error))
            }
        }
    }

    // MARK: - Monitor Changes

    private func startMonitoring() {
        let descriptor = open(libraryDirectory.path, O_EVTONLY)
        guard descriptor != -1 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor,
            eventMask: [.write, .delete, .rename],
            queue: .main
        )

        source.setEventHandler { [weak self] in
            self?.detectChanges()
        }

        source.setCancelHandler {
            close(descriptor)
        }

        source.resume()
        fileMonitor = source
    }

    private func detectChanges() {
        for i in 0..<checkedOutProjects.count {
            var checkout = checkedOutProjects[i]
            let changes = detectLocalChanges(for: checkout)

            checkout.hasLocalChanges = changes.hasChanges
            checkout.filesModified = changes.modified
            checkout.filesAdded = changes.added
            checkout.filesDeleted = changes.deleted

            if checkout.hasLocalChanges && checkout.status == .available {
                checkout.status = .checkedOut
            }

            checkedOutProjects[i] = checkout
        }
        saveCheckouts()
    }

    private func detectLocalChanges(for checkout: ProjectCheckout) -> (hasChanges: Bool, modified: Int, added: Int, deleted: Int) {
        // Simple change detection - in production would use git status
        return (false, 0, 0, 0)
    }

    // MARK: - GitHub Operations

    private func downloadRepository(_ repository: Repository, to localPath: URL, completion: @escaping (Result<Void, Error>) -> Void) {
        // Use the authenticated GitHub service (if available) to download repository contents.
        if let service = GitHubServiceManager.shared {
            DispatchQueue.main.async {
                self.isDownloading = true
                self.downloadProgress = 0.0
                self.downloadingFile = ""
                self.currentRepositoryFullName = repository.fullName
            }
            service.downloadRepositoryToLocal(
                repository: repository,
                destination: localPath,
                progress: { progress, path in
                    DispatchQueue.main.async {
                        self.downloadProgress = progress
                        self.downloadingFile = path
                    }
                },
                completion: { result in
                    DispatchQueue.main.async {
                        self.isDownloading = false
                        self.currentRepositoryFullName = nil
                    }
                    completion(result)
                }
            )
            return
        }

        // Fallback: create a placeholder README if no authenticated service is available
        let readmePath = localPath.appendingPathComponent("README.md")
        let content = "# \(repository.name)\n\n\(repository.description ?? "")\n\nChecked out from GitHub on \(Date())"
        do {
            try content.write(to: readmePath, atomically: true, encoding: .utf8)
            completion(.success(()))
        } catch {
            completion(.failure(error))
        }
    }

    private func syncProjectToGitHub(_ checkout: ProjectCheckout, message: String, completion: @escaping (Result<Void, Error>) -> Void) {
        // Sync changes to GitHub
        // This would use GitHub API to commit and push changes
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            completion(.success(()))
        }
    }

    private func pullChangesFromGitHub(_ checkout: ProjectCheckout, completion: @escaping (Result<Void, Error>) -> Void) {
        // Pull latest changes from GitHub
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            completion(.success(()))
        }
    }

    private func pushChangesToGitHub(_ checkout: ProjectCheckout, completion: @escaping (Result<Void, Error>) -> Void) {
        // Push local changes to GitHub
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            completion(.success(()))
        }
    }

    // MARK: - Persistence

    private func saveCheckouts() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        do {
            let data = try encoder.encode(checkedOutProjects)
            try data.write(to: checkoutsFile)
        } catch {
            // DEBUG: print("Failed to save checkouts: \(error)")
        }
    }

    private func loadCheckouts() {
        guard FileManager.default.fileExists(atPath: checkoutsFile.path) else { return }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        do {
            let data = try Data(contentsOf: checkoutsFile)
            checkedOutProjects = try decoder.decode([ProjectCheckout].self, from: data)
        } catch {
            // DEBUG: print("Failed to load checkouts: \(error)")
        }
    }
}

// MARK: - Library Errors

enum LibraryError: LocalizedError {
    case alreadyCheckedOut(URL)
    case invalidCheckoutStatus
    case syncFailed(String)
    case downloadFailed(String)

    var errorDescription: String? {
        switch self {
        case .alreadyCheckedOut(let path):
            return "Project already checked out at: \(path.lastPathComponent)"
        case .invalidCheckoutStatus:
            return "Invalid checkout status for this operation"
        case .syncFailed(let message):
            return "Sync failed: \(message)"
        case .downloadFailed(let message):
            return "Download failed: \(message)"
        }
    }
}
