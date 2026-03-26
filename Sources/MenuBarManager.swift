import SwiftUI
import AppKit

/// Menu bar manager for quick access to checked-out files and GitHub operations
class MenuBarManager: NSObject {
    private var statusItem: NSStatusItem?
    private var menu: NSMenu?
    private var gitHubService: GitHubServiceManager? {
        return GitHubServiceManager.shared
    }
    private var autoSyncTimer: Timer?
    private var isAutoSyncEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: "AutoSyncEnabled") }
        set { UserDefaults.standard.set(newValue, forKey: "AutoSyncEnabled") }
    }
    private var autoSyncInterval: TimeInterval {
        get { UserDefaults.standard.double(forKey: "AutoSyncInterval") == 0 ? 300 : UserDefaults.standard.double(forKey: "AutoSyncInterval") } // Default 5 minutes
        set { UserDefaults.standard.set(newValue, forKey: "AutoSyncInterval") }
    }

    static let shared = MenuBarManager()

    private override init() {
        super.init()
        setupAutoSync()
    }

    func setupMenuBar() {
        // Create status item in menu bar
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            // Create SF Symbol icon - standard template mode for proper macOS appearance
            let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
            if let icon = NSImage(systemSymbolName: "folder.badge.gearshape", accessibilityDescription: "GitHub File Manager") {
                button.image = icon.withSymbolConfiguration(config)
                button.image?.isTemplate = true // Template mode adapts to light/dark menu bar
            }
            button.toolTip = "GitHub File Manager - Quick Access"
        }

        // Create menu
        menu = NSMenu()
        menu?.delegate = self
        statusItem?.menu = menu

        updateMenu()
    }

    func updateMenu() {
        guard let menu = menu else { return }
        menu.removeAllItems()

        // Header
        let headerItem = NSMenuItem()
        headerItem.title = "GitHub File Manager"
        headerItem.isEnabled = false
        menu.addItem(headerItem)

        menu.addItem(NSMenuItem.separator())

        // GitHub connection status
        if gitHubService?.isAuthenticated == true {
            let userItem = NSMenuItem()
            if let user = gitHubService?.user {
                userItem.title = "Connected: \(user.login)"
            } else {
                userItem.title = "Connected"
            }
            userItem.image = NSImage(systemSymbolName: "checkmark.circle.fill", accessibilityDescription: nil)
            userItem.isEnabled = false
            menu.addItem(userItem)
        } else {
            let connectItem = NSMenuItem(title: "Connect to GitHub", action: #selector(connectToGitHub), keyEquivalent: "")
            connectItem.target = self
            connectItem.image = NSImage(systemSymbolName: "link.circle", accessibilityDescription: nil)
            menu.addItem(connectItem)
        }

        menu.addItem(NSMenuItem.separator())

        // Sprint Kanban
        let sprintItem = NSMenuItem(title: "📊 Sprint Kanban Board", action: #selector(openSprintKanban), keyEquivalent: "k")
        sprintItem.target = self
        menu.addItem(sprintItem)

        menu.addItem(NSMenuItem.separator())

        // Latest repositories section
        let reposTitle = NSMenuItem()
        reposTitle.title = "Latest Repositories"
        reposTitle.isEnabled = false
        menu.addItem(reposTitle)

        // Get repositories from GitHub
        let repositories = gitHubService?.repositories ?? []

        if repositories.isEmpty {
            let noReposItem = NSMenuItem()
            noReposItem.title = "   No repositories found"
            noReposItem.isEnabled = false
            menu.addItem(noReposItem)
        } else {
            for repo in repositories.prefix(10) { // Show max 10 items
                let repoItem = NSMenuItem()
                repoItem.title = "   \(repo.name)"
                repoItem.submenu = createRepositorySubmenu(for: repo)
                menu.addItem(repoItem)
            }

            if repositories.count > 10 {
                let moreItem = NSMenuItem()
                moreItem.title = "   ... and \(repositories.count - 10) more"
                moreItem.isEnabled = false
                menu.addItem(moreItem)
            }
        }

        // Checked-out files section (if any)
        let checkedOutFiles = LibrarySystem.shared.checkedOutProjects
        if !checkedOutFiles.isEmpty {
            menu.addItem(NSMenuItem.separator())

            let checkedOutTitle = NSMenuItem()
            checkedOutTitle.title = "Checked Out Locally"
            checkedOutTitle.isEnabled = false
            menu.addItem(checkedOutTitle)

            for checkout in checkedOutFiles.prefix(5) {
                let fileItem = NSMenuItem()
                fileItem.title = "   📂 \(checkout.repositoryName)"
                fileItem.submenu = createFileSubmenu(for: checkout)
                menu.addItem(fileItem)
            }
        }

        menu.addItem(NSMenuItem.separator())

        // Quick actions
        let downloadItem = NSMenuItem(title: "📥 Download from GitHub", action: #selector(showDownloadDialog), keyEquivalent: "d")
        downloadItem.target = self
        menu.addItem(downloadItem)

        let uploadWizardItem = NSMenuItem(title: "📤 Upload Wizard", action: #selector(showUploadWizard), keyEquivalent: "u")
        uploadWizardItem.target = self
        uploadWizardItem.isEnabled = gitHubService?.isAuthenticated == true
        menu.addItem(uploadWizardItem)

        let quickUploadItem = NSMenuItem(title: "🤖 AI Quick Upload", action: #selector(showAIUploadDialog), keyEquivalent: "")
        quickUploadItem.target = self
        quickUploadItem.isEnabled = gitHubService?.isAuthenticated == true
        menu.addItem(quickUploadItem)

        let commitItem = NSMenuItem(title: "💾 Commit & Push Changes", action: #selector(showCommitDialog), keyEquivalent: "")
        commitItem.target = self
        commitItem.isEnabled = !checkedOutFiles.isEmpty
        menu.addItem(commitItem)

        let updateBuildItem = NSMenuItem(title: "🚀 Update Latest Build", action: #selector(uploadLatestBuild), keyEquivalent: "")
        updateBuildItem.target = self
        updateBuildItem.isEnabled = gitHubService?.isAuthenticated == true
        menu.addItem(updateBuildItem)

        menu.addItem(NSMenuItem.separator())

        // Auto Sync toggle
        let autoSyncItem = NSMenuItem(title: isAutoSyncEnabled ? "✅ Auto Sync (ON)" : "⏸️ Auto Sync (OFF)", action: #selector(toggleAutoSync), keyEquivalent: "")
        autoSyncItem.target = self
        autoSyncItem.isEnabled = gitHubService?.isAuthenticated == true
        menu.addItem(autoSyncItem)

        if isAutoSyncEnabled {
            let intervalText = formatAutoSyncInterval()
            let intervalItem = NSMenuItem()
            intervalItem.title = "   ↻ Every \(intervalText)"
            intervalItem.isEnabled = false
            menu.addItem(intervalItem)
        }

        menu.addItem(NSMenuItem.separator())

        // View All Projects
        let allProjectsItem = NSMenuItem(title: "📂 View All Projects", action: #selector(showAllProjects), keyEquivalent: "p")
        allProjectsItem.target = self
        menu.addItem(allProjectsItem)

        menu.addItem(NSMenuItem.separator())

        // Settings and main app
        let openMainAppItem = NSMenuItem(title: "Open Main App", action: #selector(openMainApp), keyEquivalent: "o")
        openMainAppItem.target = self
        menu.addItem(openMainAppItem)

        let settingsItem = NSMenuItem(title: "Settings", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(NSMenuItem.separator())

        // Auto-Update via Sparkle (temporarily disabled)
        // let updateMenuItem = SparkleUpdaterManager.shared.createUpdateMenuItem()
        // menu.addItem(updateMenuItem)

        menu.addItem(NSMenuItem.separator())

        // Quit
        let quitItem = NSMenuItem(title: "Quit", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    private func createRepositorySubmenu(for repository: Repository) -> NSMenu {
        let submenu = NSMenu()

        // Download/Check out
        let checkoutItem = NSMenuItem(title: "📥 Check Out Locally", action: #selector(checkOutRepository(_:)), keyEquivalent: "")
        checkoutItem.target = self
        checkoutItem.representedObject = repository
        submenu.addItem(checkoutItem)

        // View on GitHub
        let githubItem = NSMenuItem(title: "View on GitHub", action: #selector(viewRepositoryOnGitHub(_:)), keyEquivalent: "")
        githubItem.target = self
        githubItem.representedObject = repository
        submenu.addItem(githubItem)

        submenu.addItem(NSMenuItem.separator())

        // Info
        let infoItem = NSMenuItem()
        if let language = repository.language {
            infoItem.title = "Language: \(language)"
        } else {
            infoItem.title = "Updated recently"
        }
        infoItem.isEnabled = false
        submenu.addItem(infoItem)

        return submenu
    }

    private func createFileSubmenu(for checkout: ProjectCheckout) -> NSMenu {
        let submenu = NSMenu()

        // View in Finder
        let viewItem = NSMenuItem(title: "View in Finder", action: #selector(viewInFinder(_:)), keyEquivalent: "")
        viewItem.target = self
        viewItem.representedObject = checkout
        submenu.addItem(viewItem)

        // Open in default editor
        let openItem = NSMenuItem(title: "Open", action: #selector(openFile(_:)), keyEquivalent: "")
        openItem.target = self
        openItem.representedObject = checkout
        submenu.addItem(openItem)

        submenu.addItem(NSMenuItem.separator())

        // Check in
        let checkInItem = NSMenuItem(title: "Check In Changes", action: #selector(checkInFileAction(_:)), keyEquivalent: "")
        checkInItem.target = self
        checkInItem.representedObject = checkout
        submenu.addItem(checkInItem)

        // View on GitHub
        let githubItem = NSMenuItem(title: "View on GitHub", action: #selector(viewOnGitHub(_:)), keyEquivalent: "")
        githubItem.target = self
        githubItem.representedObject = checkout
        submenu.addItem(githubItem)

        submenu.addItem(NSMenuItem.separator())

        // Info
        let infoItem = NSMenuItem()
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .short
        dateFormatter.timeStyle = .short
        infoItem.title = "Checked out: \(dateFormatter.string(from: checkout.checkoutDate))"
        infoItem.isEnabled = false
        submenu.addItem(infoItem)

        return submenu
    }

    // MARK: - Actions

    @objc private func connectToGitHub() {
        openMainApp()
        // Navigate to settings
        NotificationCenter.default.post(name: Notification.Name("NavigateToSettings"), object: nil)
    }

    @objc private func showDownloadDialog() {
        guard let service = gitHubService, service.isAuthenticated else {
            showAlert(title: "Not Connected", message: "Please connect to GitHub first from Settings.")
            return
        }

        // Show repository selection dialog
        let alert = NSAlert()
        alert.messageText = "Download Repository"
        alert.informativeText = "Select a repository to download:"
        alert.alertStyle = .informational

        // Create popup button with repositories
        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 300, height: 25))

        if service.repositories.isEmpty {
            popup.addItem(withTitle: "No repositories found")
        } else {
            for repo in service.repositories {
                popup.addItem(withTitle: repo.fullName)
            }
        }

        alert.accessoryView = popup
        alert.addButton(withTitle: "Download")
        alert.addButton(withTitle: "Cancel")

        let response = alert.runModal()
        if response == .alertFirstButtonReturn,
           popup.indexOfSelectedItem >= 0,
           popup.indexOfSelectedItem < service.repositories.count {
            downloadRepository(service.repositories[popup.indexOfSelectedItem])
        }
    }

    @objc private func showCheckInDialog() {
        let checkedOutFiles = LibrarySystem.shared.checkedOutProjects

        if checkedOutFiles.isEmpty {
            showAlert(title: "No Files", message: "You don't have any files checked out.")
            return
        }

        let alert = NSAlert()
        alert.messageText = "Check In Changes"
        alert.informativeText = "Select a file to check in:"
        alert.alertStyle = .informational

        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 300, height: 25))
        for checkout in checkedOutFiles {
            popup.addItem(withTitle: checkout.repositoryName)
        }

        alert.accessoryView = popup
        alert.addButton(withTitle: "Check In")
        alert.addButton(withTitle: "Cancel")

        let response = alert.runModal()
        if response == .alertFirstButtonReturn,
           popup.indexOfSelectedItem >= 0,
           popup.indexOfSelectedItem < checkedOutFiles.count {
            checkInFile(checkedOutFiles[popup.indexOfSelectedItem])
        }
    }

    @objc private func checkOutRepository(_ sender: NSMenuItem) {
        guard let repository = sender.representedObject as? Repository else { return }
        downloadRepository(repository)
    }

    @objc private func viewRepositoryOnGitHub(_ sender: NSMenuItem) {
        guard let repository = sender.representedObject as? Repository else { return }
        if let url = URL(string: repository.htmlURL) {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func viewInFinder(_ sender: NSMenuItem) {
        guard let checkout = sender.representedObject as? ProjectCheckout else { return }
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: checkout.localPath.path)
    }

    @objc private func openFile(_ sender: NSMenuItem) {
        guard let checkout = sender.representedObject as? ProjectCheckout else { return }
        NSWorkspace.shared.open(checkout.localPath)
    }

    @objc private func checkInFileAction(_ sender: NSMenuItem) {
        guard let checkout = sender.representedObject as? ProjectCheckout else { return }
        checkInFile(checkout)
    }

    private func checkInFile(_ checkout: ProjectCheckout) {
        // Ensure app is activated for text input to work
        NSApp.activate(ignoringOtherApps: true)

        // Ask for commit message
        let alert = NSAlert()
        alert.messageText = "Check In Changes"
        alert.informativeText = "Enter a commit message for your changes:"
        alert.alertStyle = .informational

        let inputField = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
        inputField.placeholderString = "Updated files"
        inputField.stringValue = "Updated files" // Default value
        alert.accessoryView = inputField

        alert.addButton(withTitle: "Check In")
        alert.addButton(withTitle: "Cancel")

        // Make the text field first responder after a brief delay
        DispatchQueue.main.async {
            inputField.becomeFirstResponder()
            alert.window.makeFirstResponder(inputField)
        }

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            let message = inputField.stringValue.isEmpty ? "Updated files" : inputField.stringValue

            // Perform check-in
            LibrarySystem.shared.checkInProject(checkout, message: message) { result in
                DispatchQueue.main.async {
                    switch result {
                    case .success:
                        self.showAlert(title: "Success", message: "Changes checked in successfully!")
                        self.updateMenu()
                    case .failure(let error):
                        self.showAlert(title: "Error", message: "Failed to check in changes: \(error.localizedDescription)")
                    }
                }
            }
        }
    }

    @objc private func viewOnGitHub(_ sender: NSMenuItem) {
        guard let checkout = sender.representedObject as? ProjectCheckout else { return }
        // Create GitHub URL from repository full name
        let githubURL = "https://github.com/\(checkout.repositoryFullName)"
        if let url = URL(string: githubURL) {
            NSWorkspace.shared.open(url)
        }
    }

    private func downloadRepository(_ repository: Repository) {
        // Check out the repository
        LibrarySystem.shared.checkOutProject(repository) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let checkout):
                    self.showAlert(title: "Success", message: "Repository downloaded to:\n\(checkout.localPath.path)")
                    self.updateMenu()
                case .failure(let error):
                    self.showAlert(title: "Error", message: "Failed to download repository: \(error.localizedDescription)")
                }
            }
        }
    }

    @objc private func openMainApp() {
        // Activate the app
        NSApp.activate(ignoringOtherApps: true)

        // Show all windows or create a new one if none exist
        if NSApp.windows.isEmpty || NSApp.windows.allSatisfy({ !$0.isVisible }) {
            // Create and show main window
            NotificationCenter.default.post(name: Notification.Name("ShowMainWindow"), object: nil)
        } else {
            // Bring existing windows to front
            for window in NSApp.windows {
                window.makeKeyAndOrderFront(nil)
            }
        }
    }

    @objc private func openSettings() {
        openMainApp()
        NotificationCenter.default.post(name: Notification.Name("NavigateToSettings"), object: nil)
    }

    @objc private func showUploadWizard() {
        guard let service = gitHubService, service.isAuthenticated else {
            showAlert(title: "Not Connected", message: "Please connect to GitHub first from Settings.")
            return
        }

        // Step 1: Select files to upload
        let openPanel = NSOpenPanel()
        openPanel.title = "Select Files to Upload"
        openPanel.message = "Choose one or more files to upload to GitHub"
        openPanel.canChooseFiles = true
        openPanel.canChooseDirectories = true
        openPanel.allowsMultipleSelection = true

        guard openPanel.runModal() == .OK else { return }
        let selectedFiles = openPanel.urls

        if selectedFiles.isEmpty {
            return
        }

        // Step 2: Select repository
        let repoAlert = NSAlert()
        repoAlert.messageText = "Upload to Repository"
        repoAlert.informativeText = "Select which repository to upload \(selectedFiles.count) file(s) to:"
        repoAlert.alertStyle = .informational

        let repoPopup = NSPopUpButton(frame: NSRect(x: 0, y: 60, width: 350, height: 25))
        if service.repositories.isEmpty {
            repoPopup.addItem(withTitle: "No repositories found")
        } else {
            for repo in service.repositories {
                repoPopup.addItem(withTitle: repo.fullName)
            }
        }

        // Step 3: Add commit message field
        let messageLabel = NSTextField(labelWithString: "Commit message:")
        messageLabel.frame = NSRect(x: 0, y: 35, width: 350, height: 20)

        let messageField = NSTextField(frame: NSRect(x: 0, y: 5, width: 350, height: 24))
        messageField.placeholderString = "Add files via Upload Wizard"
        messageField.stringValue = "Upload \(selectedFiles.count) file(s)"

        let stackView = NSView(frame: NSRect(x: 0, y: 0, width: 350, height: 90))
        stackView.addSubview(repoPopup)
        stackView.addSubview(messageLabel)
        stackView.addSubview(messageField)

        repoAlert.accessoryView = stackView
        repoAlert.addButton(withTitle: "Upload")
        repoAlert.addButton(withTitle: "Cancel")

        // Ensure app is activated and text field is ready
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.async {
            messageField.becomeFirstResponder()
            repoAlert.window.makeFirstResponder(messageField)
        }

        let response = repoAlert.runModal()

        guard response == .alertFirstButtonReturn,
              repoPopup.indexOfSelectedItem >= 0,
              repoPopup.indexOfSelectedItem < service.repositories.count else {
            return
        }

        let selectedRepo = service.repositories[repoPopup.indexOfSelectedItem]
        let commitMessage = messageField.stringValue.isEmpty ? "Upload files" : messageField.stringValue

        // Upload files
        uploadFiles(selectedFiles, to: selectedRepo, message: commitMessage)
    }

    private func uploadFiles(_ files: [URL], to repository: Repository, message: String) {
        var successCount = 0
        var failCount = 0
        let totalFiles = files.count

        for (index, fileURL) in files.enumerated() {
            guard let fileData = try? Data(contentsOf: fileURL) else {
                failCount += 1
                continue
            }

            let fileName = fileURL.lastPathComponent

            guard let service = gitHubService, let token = service.accessToken else {
                failCount += 1
                continue
            }

            GitHubService().uploadFileToRepository(
                accessToken: token,
                repository: repository,
                filePath: fileName,
                content: fileData,
                message: "\(message) - \(fileName)"
            ) { success in
                if success {
                    successCount += 1
                } else {
                    failCount += 1
                }

                // Show result after last file
                if index == totalFiles - 1 {
                    DispatchQueue.main.async {
                        if failCount == 0 {
                            self.showAlert(title: "Upload Complete", message: "✅ Successfully uploaded \(successCount) file(s) to \(repository.name)")
                        } else {
                            self.showAlert(title: "Upload Partial", message: "⚠️ Uploaded \(successCount) file(s), \(failCount) failed")
                        }
                        self.updateMenu()
                    }
                }
            }
        }
    }

    @objc private func showCommitDialog() {
        let checkedOutFiles = LibrarySystem.shared.checkedOutProjects

        if checkedOutFiles.isEmpty {
            showAlert(title: "No Files", message: "You don't have any files checked out locally.")
            return
        }

        // Show commit dialog
        let alert = NSAlert()
        alert.messageText = "Commit & Push Changes"
        alert.informativeText = "Select project and enter commit message:"
        alert.alertStyle = .informational

        let projectPopup = NSPopUpButton(frame: NSRect(x: 0, y: 35, width: 350, height: 25))
        for checkout in checkedOutFiles {
            let status = checkout.hasLocalChanges ? " ⚠️ (Modified)" : " ✓"
            projectPopup.addItem(withTitle: "\(checkout.repositoryName)\(status)")
        }

        let messageLabel = NSTextField(labelWithString: "Commit message:")
        messageLabel.frame = NSRect(x: 0, y: 10, width: 350, height: 20)

        let messageField = NSTextField(frame: NSRect(x: 0, y: -20, width: 350, height: 24))
        messageField.placeholderString = "Update files"
        messageField.stringValue = "Update files"

        let stackView = NSView(frame: NSRect(x: 0, y: 0, width: 350, height: 65))
        stackView.addSubview(projectPopup)
        stackView.addSubview(messageLabel)
        stackView.addSubview(messageField)

        alert.accessoryView = stackView
        alert.addButton(withTitle: "Commit & Push")
        alert.addButton(withTitle: "Cancel")

        // Ensure app is activated and text field is ready
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.async {
            messageField.becomeFirstResponder()
            alert.window.makeFirstResponder(messageField)
        }

        let response = alert.runModal()

        guard response == .alertFirstButtonReturn,
              projectPopup.indexOfSelectedItem >= 0,
              projectPopup.indexOfSelectedItem < checkedOutFiles.count else {
            return
        }

        let selectedCheckout = checkedOutFiles[projectPopup.indexOfSelectedItem]
        let commitMessage = messageField.stringValue.isEmpty ? "Update files" : messageField.stringValue

        // Perform commit and push
        LibrarySystem.shared.checkInProject(selectedCheckout, message: commitMessage) { result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    self.showAlert(title: "Success", message: "✅ Changes committed and pushed to GitHub!")
                    self.updateMenu()
                case .failure(let error):
                    self.showAlert(title: "Error", message: "❌ Failed to commit: \(error.localizedDescription)")
                }
            }
        }
    }

    @objc private func showAIUploadDialog() {
        // Show file picker
        let openPanel = NSOpenPanel()
        openPanel.title = "Select File to Upload"
        openPanel.message = "AI will automatically match your file to the best repository"
        openPanel.canChooseFiles = true
        openPanel.canChooseDirectories = false
        openPanel.allowsMultipleSelection = false

        if openPanel.runModal() == .OK, let fileURL = openPanel.url {
            // Use AI to match and upload
            AIUploadMatcher.shared.uploadFileWithAI(fileURL) { success, message in
                DispatchQueue.main.async {
                    self.showAlert(title: success ? "Upload Complete" : "Upload Failed", message: message)
                    if success {
                        self.updateMenu()
                    }
                }
            }
        }
    }

    @objc private func uploadLatestBuild() {
        guard let service = gitHubService, service.isAuthenticated else {
            showAlert(title: "Not Connected", message: "Please connect to GitHub first from Settings.")
            return
        }

        // Find latest build (searches .build directories for executables)
        let buildPaths = [
            ".build/release",
            ".build/debug",
            ".build/arm64-apple-macos/release",
            ".build/arm64-apple-macos/debug",
            "build/Release",
            "build/Debug"
        ]

        var latestBuild: URL?
        var latestDate: Date?
        var projectPath: URL?

        let fileManager = FileManager.default
        let homeDir = fileManager.homeDirectoryForCurrentUser

        // Search common Swift project locations
        let searchPaths = [
            homeDir.appendingPathComponent("GitHubFileManager"),
            homeDir.appendingPathComponent("NativeBrowser"),
            homeDir.appendingPathComponent("DesignFlow"),
            homeDir.appendingPathComponent("Documents")
        ]

        for basePath in searchPaths {
            for buildPath in buildPaths {
                let fullPath = basePath.appendingPathComponent(buildPath)

                guard let contents = try? fileManager.contentsOfDirectory(at: fullPath, includingPropertiesForKeys: [.isExecutableKey, .contentModificationDateKey], options: [.skipsHiddenFiles]) else {
                    continue
                }

                for file in contents {
                    // Check if it's an executable
                    guard let resourceValues = try? file.resourceValues(forKeys: [.isExecutableKey, .contentModificationDateKey]),
                          let isExecutable = resourceValues.isExecutable,
                          isExecutable,
                          let modDate = resourceValues.contentModificationDate else {
                        continue
                    }

                    // Track the most recent executable
                    if latestDate == nil || modDate > latestDate! {
                        latestDate = modDate
                        latestBuild = file
                        projectPath = basePath
                    }
                }
            }
        }

        guard let buildFile = latestBuild, let projectDir = projectPath else {
            showAlert(title: "No Build Found", message: "Could not find any recent builds in common build directories.")
            return
        }

        // Detect project name from directory or executable name
        let projectName = buildFile.deletingPathExtension().lastPathComponent

        // Check if a repo already exists for this project
        let existingRepo = service.repositories.first { repo in
            repo.name.lowercased() == projectName.lowercased()
        }

        if let repo = existingRepo {
            // Auto-upload to existing repo
            autoUploadBuild(buildFile, projectDir: projectDir, to: repo, service: service)
        } else {
            // Create new repo automatically
            createRepoAndUpload(projectName: projectName, buildFile: buildFile, projectDir: projectDir, service: service)
        }
    }

    private func autoUploadBuild(_ buildFile: URL, projectDir: URL, to repository: Repository, service: GitHubServiceManager) {
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short

        let buildDate = (try? buildFile.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date()
        let dateString = dateFormatter.string(from: buildDate)

        // Show progress notification
        let progressAlert = NSAlert()
        progressAlert.messageText = "Uploading Build..."
        progressAlert.informativeText = "Auto-uploading \(buildFile.lastPathComponent) to \(repository.name)"
        progressAlert.alertStyle = .informational

        // Upload with auto-generated commit message
        let commitMessage = "Auto-update: \(buildFile.lastPathComponent) - Built \(dateString)"

        // Get all project files to upload
        var filesToUpload: [URL] = [buildFile]

        // Also include Package.swift, README, source files if they exist
        let projectFiles = ["Package.swift", "README.md", "LICENSE"]
        for fileName in projectFiles {
            let fileURL = projectDir.appendingPathComponent(fileName)
            if FileManager.default.fileExists(atPath: fileURL.path) {
                filesToUpload.append(fileURL)
            }
        }

        // Upload everything
        uploadFiles(filesToUpload, to: repository, message: commitMessage)

        showAlert(title: "Upload Started", message: "Auto-uploading \(filesToUpload.count) file(s) to \(repository.name)")
    }

    private func createRepoAndUpload(projectName: String, buildFile: URL, projectDir: URL, service: GitHubServiceManager) {
        guard let token = service.accessToken, let _ = service.user else {
            showAlert(title: "Error", message: "Missing authentication information")
            return
        }

        // Show creating repo notification
        showAlert(title: "Creating Repository", message: "Auto-creating new repo '\(projectName)' and uploading build...")

        // Create repository via GitHub API
        let repoData: [String: Any] = [
            "name": projectName,
            "description": "Auto-created repository for \(projectName) build",
            "private": false,
            "auto_init": true
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: repoData) else {
            showAlert(title: "Error", message: "Failed to prepare repository data")
            return
        }

        var request = URLRequest(url: URL(string: "https://api.github.com/user/repos")!)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData

        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }

            if let error = error {
                DispatchQueue.main.async {
                    self.showAlert(title: "Failed to Create Repo", message: error.localizedDescription)
                }
                return
            }

            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let fullName = json["full_name"] as? String else {
                DispatchQueue.main.async {
                    self.showAlert(title: "Failed to Create Repo", message: "Invalid response from GitHub")
                }
                return
            }

            // Create Repository object from response
            let newRepo = Repository(
                id: json["id"] as? Int ?? 0,
                name: json["name"] as? String ?? projectName,
                fullName: fullName,
                description: json["description"] as? String,
                isPrivate: json["private"] as? Bool ?? false,
                htmlURL: json["html_url"] as? String ?? "",
                language: json["language"] as? String,
                stargazersCount: json["stargazers_count"] as? Int ?? 0,
                forksCount: json["forks_count"] as? Int ?? 0,
                size: json["size"] as? Int ?? 0,
                createdAt: json["created_at"] as? String ?? "",
                updatedAt: json["updated_at"] as? String ?? "",
                defaultBranch: json["default_branch"] as? String ?? "main"
            )

            // Refresh repositories list
            service.fetchRepositories { _ in }

            // Now upload the build to the new repo
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { // Wait 2 seconds for repo to initialize
                self.autoUploadBuild(buildFile, projectDir: projectDir, to: newRepo, service: service)
            }
        }

        task.resume()
    }

    // MARK: - Auto Sync

    private func setupAutoSync() {
        if isAutoSyncEnabled {
            startAutoSync()
        }
    }

    @objc private func toggleAutoSync() {
        isAutoSyncEnabled.toggle()

        if isAutoSyncEnabled {
            // Show interval selector
            let alert = NSAlert()
            alert.messageText = "Auto Sync Enabled"
            alert.informativeText = "How often should builds be synced automatically?"
            alert.alertStyle = .informational

            let intervalPopup = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 200, height: 25))
            intervalPopup.addItem(withTitle: "Every 5 minutes")
            intervalPopup.addItem(withTitle: "Every 10 minutes")
            intervalPopup.addItem(withTitle: "Every 15 minutes")
            intervalPopup.addItem(withTitle: "Every 30 minutes")
            intervalPopup.addItem(withTitle: "Every hour")

            alert.accessoryView = intervalPopup
            alert.addButton(withTitle: "Start")
            alert.addButton(withTitle: "Cancel")

            let response = alert.runModal()

            if response == .alertFirstButtonReturn {
                let intervals: [TimeInterval] = [300, 600, 900, 1800, 3600] // seconds
                autoSyncInterval = intervals[intervalPopup.indexOfSelectedItem]
                startAutoSync()
                updateMenu()
            } else {
                isAutoSyncEnabled = false
            }
        } else {
            stopAutoSync()
            updateMenu()
        }
    }

    private func startAutoSync() {
        stopAutoSync() // Clear any existing timer

        autoSyncTimer = Timer.scheduledTimer(withTimeInterval: autoSyncInterval, repeats: true) { [weak self] _ in
            self?.performAutoSync()
        }

        // DEBUG: print("🔄 Auto Sync started: Every \(formatAutoSyncInterval())")
    }

    private func stopAutoSync() {
        autoSyncTimer?.invalidate()
        autoSyncTimer = nil
        // DEBUG: print("⏸️ Auto Sync stopped")
    }

    private func performAutoSync() {
        // DEBUG: print("🔄 Running auto sync...")

        guard let service = gitHubService, service.isAuthenticated else {
            // DEBUG: print("⚠️ Auto sync skipped: Not authenticated")
            return
        }

        // Run the same logic as manual update
        uploadLatestBuild()
    }

    private func formatAutoSyncInterval() -> String {
        let minutes = Int(autoSyncInterval / 60)
        if minutes < 60 {
            return "\(minutes) min"
        } else {
            let hours = minutes / 60
            return "\(hours) hour\(hours > 1 ? "s" : "")"
        }
    }

    // MARK: - All Projects View

    @objc private func showAllProjects() {
        // Scan for all projects with builds
        let fileManager = FileManager.default
        let homeDir = fileManager.homeDirectoryForCurrentUser

        let searchPaths = [
            homeDir.appendingPathComponent("GitHubFileManager"),
            homeDir.appendingPathComponent("NativeBrowser"),
            homeDir.appendingPathComponent("DesignFlow"),
            homeDir.appendingPathComponent("Documents/Ghost App"),
            homeDir.appendingPathComponent("ClaudeControlCenter"),
            homeDir.appendingPathComponent("tubecut"),
            homeDir.appendingPathComponent("Perslis"),
            homeDir.appendingPathComponent("NintendoEmulator")
        ]

        var projectsInfo: [(name: String, path: URL, lastBuild: Date?, buildPath: URL?)] = []

        for projectPath in searchPaths {
            guard fileManager.fileExists(atPath: projectPath.path) else { continue }

            let projectName = projectPath.lastPathComponent
            var latestBuild: Date?
            var latestBuildPath: URL?

            // Check for builds
            let buildPaths = [
                ".build/release",
                ".build/debug",
                ".build/arm64-apple-macos/release",
                ".build/arm64-apple-macos/debug",
                "build/Release",
                "build/Debug"
            ]

            for buildPath in buildPaths {
                let fullBuildPath = projectPath.appendingPathComponent(buildPath)
                guard let contents = try? fileManager.contentsOfDirectory(at: fullBuildPath, includingPropertiesForKeys: [.isExecutableKey, .contentModificationDateKey], options: [.skipsHiddenFiles]) else {
                    continue
                }

                for file in contents {
                    guard let resourceValues = try? file.resourceValues(forKeys: [.isExecutableKey, .contentModificationDateKey]),
                          let isExecutable = resourceValues.isExecutable,
                          isExecutable,
                          let modDate = resourceValues.contentModificationDate else {
                        continue
                    }

                    if latestBuild == nil || modDate > latestBuild! {
                        latestBuild = modDate
                        latestBuildPath = file
                    }
                }
            }

            projectsInfo.append((name: projectName, path: projectPath, lastBuild: latestBuild, buildPath: latestBuildPath))
        }

        // Sort by last build date (most recent first)
        projectsInfo.sort { ($0.lastBuild ?? Date.distantPast) > ($1.lastBuild ?? Date.distantPast) }

        // Create and show projects window
        showProjectsWindow(projects: projectsInfo)
    }

    private func showProjectsWindow(projects: [(name: String, path: URL, lastBuild: Date?, buildPath: URL?)]) {
        let alert = NSAlert()
        alert.messageText = "All Local Projects"
        alert.informativeText = "Found \(projects.count) project(s) on your computer"
        alert.alertStyle = .informational

        // Create scrollable text view with project info
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 500, height: 300))
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .bezelBorder

        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: 480, height: 300))
        textView.isEditable = false
        textView.isSelectable = true
        textView.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)

        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .short

        var projectText = ""
        for (index, project) in projects.enumerated() {
            let buildStatus = project.lastBuild != nil ? "✅ Built" : "⚠️ No build"
            let buildDate = project.lastBuild != nil ? dateFormatter.string(from: project.lastBuild!) : "Never"
            let buildName = project.buildPath?.lastPathComponent ?? "N/A"

            projectText += "[\(index + 1)] \(project.name)\n"
            projectText += "    Status: \(buildStatus)\n"
            projectText += "    Last Build: \(buildDate)\n"
            if project.buildPath != nil {
                projectText += "    Executable: \(buildName)\n"
            }
            projectText += "    Path: \(project.path.path)\n"
            projectText += "\n"
        }

        textView.string = projectText
        scrollView.documentView = textView

        alert.accessoryView = scrollView
        alert.addButton(withTitle: "Open in Finder")
        alert.addButton(withTitle: "Close")

        let response = alert.runModal()

        if response == .alertFirstButtonReturn {
            // Open Documents folder in Finder
            NSWorkspace.shared.open(FileManager.default.homeDirectoryForCurrentUser)
        }
    }

    @objc private func openSprintKanban() {
        NotificationCenter.default.post(name: Notification.Name("ShowMainWindow"), object: nil)
        NotificationCenter.default.post(
            name: Notification.Name("NavigateToSprintKanban"),
            object: nil
        )
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    private func showAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

// MARK: - NSMenuDelegate

extension MenuBarManager: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        updateMenu()
    }
}

