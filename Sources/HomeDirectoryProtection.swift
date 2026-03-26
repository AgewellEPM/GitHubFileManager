import Foundation
import AppKit

/// Protects against accidental operations on the home directory git repo
class HomeDirectoryProtection: ObservableObject {
    static let shared = HomeDirectoryProtection()

    @Published var homeIsGitRepo = false
    @Published var warningDismissed = false

    private let homeDirectory = FileManager.default.homeDirectoryForCurrentUser

    init() {
        checkHomeDirectory()
    }

    /// Check if home directory is a git repository
    func checkHomeDirectory() {
        let gitPath = homeDirectory.appendingPathComponent(".git")
        homeIsGitRepo = FileManager.default.fileExists(atPath: gitPath.path)

        if homeIsGitRepo {
            // DEBUG: print("⚠️ WARNING: Home directory is a git repository!")
            // DEBUG: print("📁 Location: \(homeDirectory.path)")
        }
    }

    /// Show warning about home directory being a git repo
    @MainActor
    func showHomeDirectoryWarning() {
        guard homeIsGitRepo && !warningDismissed else { return }

        // Automatically fix it with a simple confirmation
        let alert = NSAlert()
        alert.messageText = "⚠️ Detected: Home Directory is a Git Repository"
        alert.informativeText = """
        GitHubFileManager detected that your home directory is set up as a git repository.

        This can cause major issues:
        • Git tracks EVERYTHING in your home folder
        • Extremely slow performance
        • Risk of data loss when cleaning branches
        • Accidental commits of sensitive data

        Click "Auto-Fix" to safely resolve this (recommended)
        or "Keep It" if you know what you're doing.

        Auto-Fix will:
        ✅ Backup your .git folder
        ✅ Remove git tracking from home directory
        ✅ Keep all your project repos intact
        """
        alert.alertStyle = .warning

        alert.addButton(withTitle: "Auto-Fix (Recommended)")
        alert.addButton(withTitle: "Keep It")

        let response = alert.runModal()

        if response == .alertFirstButtonReturn {
            // Auto-fix
            Task {
                await autoFixHomeDirectoryGit()
            }
        } else {
            // Keep it
            warningDismissed = true
            // DEBUG: print("⚠️ User chose to keep home directory as git repo")
        }
    }

    /// Automatically fix the home directory git repo (simplified, no typing required)
    @MainActor
    private func autoFixHomeDirectoryGit() async {

        // Backup .git folder first
        let gitFolder = homeDirectory.appendingPathComponent(".git")
        let backupFolder = homeDirectory.appendingPathComponent(".git_backup_\(Date().timeIntervalSince1970)")

        do {
            // Create backup
            try FileManager.default.copyItem(at: gitFolder, to: backupFolder)
            // DEBUG: print("✅ Git folder backed up to: \(backupFolder.path)")

            // Remove .git folder
            try FileManager.default.removeItem(at: gitFolder)
            // DEBUG: print("✅ Removed git tracking from home directory")

            // Show success
            let successAlert = NSAlert()
            successAlert.messageText = "✅ Success"
            successAlert.informativeText = """
            Git tracking removed from home directory.

            Backup location:
            \(backupFolder.path)

            Your individual project repositories are untouched.
            """
            successAlert.alertStyle = .informational
            successAlert.addButton(withTitle: "OK")
            successAlert.runModal()

            homeIsGitRepo = false

        } catch {
            // Show error
            let errorAlert = NSAlert()
            errorAlert.messageText = "❌ Error"
            errorAlert.informativeText = "Failed to remove git tracking: \(error.localizedDescription)"
            errorAlert.alertStyle = .critical
            errorAlert.addButton(withTitle: "OK")
            errorAlert.runModal()
        }
    }

    /// Check if a path is within home directory git repo
    func isPathInHomeGitRepo(_ path: URL) -> Bool {
        guard homeIsGitRepo else { return false }

        let pathString = path.path
        let homeString = homeDirectory.path

        return pathString.hasPrefix(homeString)
    }

    /// Warn before git operations in home directory
    @MainActor
    func warnBeforeGitOperation(operation: String, path: URL) async -> Bool {
        guard isPathInHomeGitRepo(path) else { return true }

        let alert = NSAlert()
        alert.messageText = "⚠️ Git Operation in Home Directory"
        alert.informativeText = """
        You're about to perform: \(operation)

        Location: \(path.path)

        This is within your home directory git repository.
        Are you sure you want to continue?
        """
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Continue Anyway")

        return alert.runModal() == .alertSecondButtonReturn
    }
}