import Foundation
import AppKit

/// COMPREHENSIVE SAFETY SYSTEM FOR GITHUBFILEMANAGER
/// Prevents accidental deletion and provides bulletproof protection
class SafetyConfiguration: ObservableObject {
    static let shared = SafetyConfiguration()

    // MARK: - Safety Settings

    @Published var requireConfirmationForDelete = true
    @Published var requireDoubleConfirmForBranchDelete = true
    @Published var autoBackupBeforeDestructiveOps = true
    @Published var protectHomeDirectory = true
    @Published var neverDeleteUncommittedChanges = true
    @Published var showWarningForLargeDeletes = true
    @Published var maxFilesDeleteWithoutWarning = 10

    // MARK: - Protected Paths

    private let criticalPaths: [String] = [
        "/Users/lukekist",
        "/Users/lukekist/Documents",
        "/Users/lukekist/Downloads",
        "/Users/lukekist/Desktop"
    ]

    // MARK: - Backup System

    private let backupDirectory: URL

    init() {
        // Create backup directory in a safe location
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        self.backupDirectory = appSupport.appendingPathComponent("GitHubFileManager/Backups")

        try? FileManager.default.createDirectory(at: backupDirectory, withIntermediateDirectories: true)

        // DEBUG: print("🛡️ Safety Configuration Initialized")
        // DEBUG: print("📁 Backup Directory: \(backupDirectory.path)")
    }

    // MARK: - Safety Checks

    /// Check if a path is in a protected/critical location
    func isProtectedPath(_ path: URL) -> Bool {
        let pathString = path.path

        // Check if it's a critical system path
        for criticalPath in criticalPaths {
            if pathString == criticalPath || pathString.hasPrefix(criticalPath + "/") {
                // Allow operations within projects, but not on the home directory itself
                if pathString == criticalPath {
                    return true
                }
            }
        }

        return false
    }

    /// Check if path contains uncommitted changes
    func hasUncommittedChanges(_ path: URL) -> Bool {
        guard path.path.contains(".git") || FileManager.default.fileExists(atPath: path.appendingPathComponent(".git").path) else {
            return false
        }

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["-C", path.path, "status", "--porcelain"]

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
            // DEBUG: print("⚠️ Could not check git status: \(error)")
            return true // Assume there are changes if we can't check
        }
    }

    /// Count files that would be deleted
    func countFilesInDirectory(_ url: URL) -> Int {
        guard let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil) else {
            return 0
        }

        var count = 0
        for _ in enumerator {
            count += 1
            if count > 1000 { break } // Stop counting at 1000 for performance
        }

        return count
    }

    // MARK: - Confirmation Dialogs

    /// Show confirmation dialog for delete operation
    @MainActor
    func confirmDelete(path: URL, fileCount: Int) async -> Bool {
        guard requireConfirmationForDelete else { return true }

        let alert = NSAlert()
        alert.messageText = "Confirm Deletion"
        alert.informativeText = """
        Are you sure you want to delete:
        \(path.lastPathComponent)

        This will delete approximately \(fileCount) file(s).

        ⚠️ This action cannot be undone.
        """
        alert.alertStyle = .critical
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Delete")

        let response = alert.runModal()
        return response == .alertSecondButtonReturn
    }

    /// Show double confirmation for dangerous operations
    @MainActor
    func confirmDangerousOperation(operation: String, details: String) async -> Bool {
        // First confirmation
        let alert1 = NSAlert()
        alert1.messageText = "⚠️ Dangerous Operation"
        alert1.informativeText = """
        You are about to: \(operation)

        \(details)

        This could result in data loss.
        """
        alert1.alertStyle = .critical
        alert1.addButton(withTitle: "Cancel")
        alert1.addButton(withTitle: "Continue")

        guard alert1.runModal() == .alertSecondButtonReturn else {
            return false
        }

        // Second confirmation - requires typing
        let alert2 = NSAlert()
        alert2.messageText = "Type 'DELETE' to confirm"
        alert2.informativeText = "This is your final chance to cancel."
        alert2.alertStyle = .critical

        let input = NSTextField(frame: NSRect(x: 0, y: 0, width: 200, height: 24))
        input.placeholderString = "Type DELETE here"
        alert2.accessoryView = input

        alert2.addButton(withTitle: "Cancel")
        alert2.addButton(withTitle: "Confirm")

        guard alert2.runModal() == .alertSecondButtonReturn else {
            return false
        }

        return input.stringValue.uppercased() == "DELETE"
    }

    // MARK: - Backup Operations

    /// Create backup before destructive operation
    func createBackup(of path: URL) -> Result<URL, Error> {
        guard autoBackupBeforeDestructiveOps else {
            return .failure(NSError(domain: "SafetyConfiguration", code: 1, userInfo: [NSLocalizedDescriptionKey: "Backups disabled"]))
        }

        let timestamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let backupName = "\(path.lastPathComponent)_\(timestamp)"
        let backupPath = backupDirectory.appendingPathComponent(backupName)

        do {
            try FileManager.default.copyItem(at: path, to: backupPath)
            // DEBUG: print("✅ Backup created: \(backupPath.path)")

            // Log the backup
            logBackup(originalPath: path, backupPath: backupPath)

            return .success(backupPath)
        } catch {
            // DEBUG: print("❌ Backup failed: \(error)")
            return .failure(error)
        }
    }

    /// Log backup operations
    private func logBackup(originalPath: URL, backupPath: URL) {
        let logFile = backupDirectory.appendingPathComponent("backup_log.txt")
        let timestamp = Date()
        let logEntry = """
        [\(timestamp)] Backup Created
        Original: \(originalPath.path)
        Backup: \(backupPath.path)

        """

        if let data = logEntry.data(using: .utf8) {
            if FileManager.default.fileExists(atPath: logFile.path) {
                if let handle = try? FileHandle(forWritingTo: logFile) {
                    handle.seekToEndOfFile()
                    handle.write(data)
                    try? handle.close()
                }
            } else {
                try? data.write(to: logFile)
            }
        }
    }

    // MARK: - Git Operations Safety

    /// Safe branch deletion with checks
    @MainActor
    func safeBranchDelete(repoPath: URL, branchName: String) async -> Result<Void, Error> {
        // Check if branch has unmerged commits
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["-C", repoPath.path, "branch", "--no-merged", "main"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
            task.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""

            if output.contains(branchName) {
                // Branch has unmerged commits - extra confirmation
                let confirmed = await confirmDangerousOperation(
                    operation: "Delete branch '\(branchName)'",
                    details: "This branch has unmerged commits. Deleting it will lose those commits permanently."
                )

                guard confirmed else {
                    return .failure(NSError(domain: "SafetyConfiguration", code: 2, userInfo: [NSLocalizedDescriptionKey: "User cancelled"]))
                }
            }

            // Create backup of repo before deleting branch
            if autoBackupBeforeDestructiveOps {
                _ = createBackup(of: repoPath)
            }

            // Delete the branch
            let deleteTask = Process()
            deleteTask.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            deleteTask.arguments = ["-C", repoPath.path, "branch", "-D", branchName]

            try deleteTask.run()
            deleteTask.waitUntilExit()

            if deleteTask.terminationStatus == 0 {
                // DEBUG: print("✅ Branch '\(branchName)' deleted safely")
                return .success(())
            } else {
                return .failure(NSError(domain: "SafetyConfiguration", code: 3, userInfo: [NSLocalizedDescriptionKey: "Git command failed"]))
            }

        } catch {
            return .failure(error)
        }
    }

    // MARK: - Settings View

    func displaySettingsInfo() -> String {
        """
        🛡️ SAFETY CONFIGURATION

        ✅ Delete Confirmation: \(requireConfirmationForDelete ? "ON" : "OFF")
        ✅ Double Confirm Branches: \(requireDoubleConfirmForBranchDelete ? "ON" : "OFF")
        ✅ Auto Backup: \(autoBackupBeforeDestructiveOps ? "ON" : "OFF")
        ✅ Protect Home Directory: \(protectHomeDirectory ? "ON" : "OFF")
        ✅ Never Delete Uncommitted: \(neverDeleteUncommittedChanges ? "ON" : "OFF")

        📁 Backup Location: \(backupDirectory.path)
        ⚠️ Large Delete Warning: >\(maxFilesDeleteWithoutWarning) files
        """
    }
}