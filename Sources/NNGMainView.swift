import SwiftUI
import AppKit
import ServiceManagement

// Main view following NN/g progressive disclosure and clear navigation principles
struct NNGMainView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @StateObject private var themeCustomizer = ThemeCustomizer()
    @State private var showingAIPanel = false
    @State private var showingCustomization = false
    @State private var selectedRepository: Repository?
    @State private var showingProjectSelector = false
    @State private var discoveredProjects: [DiscoveredProject] = []
    @State private var isScanning = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(spacing: 0) {
            // Header with breadcrumb navigation (Visibility of system status)
            HeaderView(
                showingAIPanel: $showingAIPanel,
                showingCustomization: $showingCustomization,  // Keep for now, not used
                onFileSync: performFileSync
            )

            // Status bar for feedback (Visibility of system status)
            // Don't show on welcome screen to prevent interference
            if appState.currentView != .welcome {
                if (appState.isLoading && !appState.loadingMessage.isEmpty) ||
                   appState.errorMessage != nil ||
                   appState.successMessage != nil {
                    StatusBarView()
                }
            }

            // Main content area
            ZStack {
                NNGDesignSystem.colors.backgroundPrimary.ignoresSafeArea()

                switch appState.currentView {
                case .welcome:
                    WelcomeView()
                case .connecting:
                    ConnectingView()
                case .projectDashboard:
                    ProjectDashboardView()
                case .repositoryList:
                    RepositoryListMainView()
                case .repositoryDetail:
                    RepositoryDetailView()
                case .fileBrowser:
                    if let repository = appState.selectedRepository {
                        FileBrowserView(repository: repository)
                    } else {
                        Text("No repository selected")
                    }
                case .library:
                    LibraryView()
                case .settings:
                    SettingsView()
                case .enterpriseSecurity:
                    EnterpriseSecurityView()
                case .securityDashboard:
                    SecurityDashboardView()
                case .forensicInvestigation:
                    Text("Feature removed")
                case .blockchainAudit:
                    Text("Feature removed")
                case .pullRequests:
                    if appState.selectedRepository != nil {
                        PullRequestView()
                    } else {
                        Text("No repository selected")
                    }
                case .sprintKanban:
                    SprintKanbanView()
                }
            }
            }

            // Movable AI Assistant (NN/g: User control and freedom)
            MovableAIAssistant(
                isShowing: $showingAIPanel,
                repository: selectedRepository
            )

            // Floating upload progress widget
            FloatingUploadWidget()
        }
        .frame(minWidth: 800, minHeight: 600)
        .background(themeCustomizer.backgroundColor)
        .preferredColorScheme(.dark)
        // Theme customization sheet - TEMPORARILY DISABLED
        // .sheet(isPresented: $showingCustomization) {
        //     UICustomizationPanel()
        // }
        .sheet(isPresented: $showingProjectSelector) {
            ProjectSelectorSheet(
                isPresented: $showingProjectSelector,
                projects: $discoveredProjects
            )
            .environmentObject(gitHubService)
        }
        .onAppear {
            // Activate app to ensure text fields work
            NSApp.activate(ignoringOtherApps: true)

            // Ensure no stuck loading state on launch
            appState.ensureNotLoading()

            // Load saved GitHub token from UserDefaults
            if let token = UserDefaults.standard.string(forKey: "github_token"), !token.isEmpty {
                // DEBUG: print("✅ Found saved GitHub token on startup")
                gitHubService.accessToken = token
                gitHubService.isAuthenticated = true

                // Fetch user profile and repositories
                gitHubService.fetchUserProfile { success in
                    if success {
                        gitHubService.fetchRepositories { _ in }
                    }
                }
            }

            // If authenticated, navigate directly to repository list
            // Note: GitHubServiceManager now auto-loads repos on credential restoration
            if gitHubService.isAuthenticated {
                // DEBUG: print("✅ User authenticated on startup, navigating to repositories")
                appState.navigateTo(.repositoryList, title: "Repositories")
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("AIAssistantOpen"))) { n in
            if let message = n.userInfo?["message"] as? String {
                appState.aiPrompt = message
            }
            showingAIPanel = true
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("NavigateToSprintKanban"))) { _ in
            appState.navigateTo(.sprintKanban, title: "Sprint Kanban")
        }
    }

    // MARK: - File Sync Methods

    // File sync functionality - Comprehensive system scan
    private func performFileSync() {
        // DEBUG: print("🔄 Comprehensive file sync triggered")
        isScanning = true
        discoveredProjects = []

        Task {
            await scanEntireSystem()

            await MainActor.run {
                isScanning = false
                if !discoveredProjects.isEmpty {
                    showingProjectSelector = true
                } else {
                    appState.setSuccess("No new projects found")
                }
            }
        }
    }

    private func scanEntireSystem() async {
        let fileManager = FileManager.default
        let home = fileManager.homeDirectoryForCurrentUser

        // Comprehensive scan locations
        let searchPaths = [
            home.appendingPathComponent("Documents"),
            home.appendingPathComponent("Developer"),
            home.appendingPathComponent("Projects"),
            home.appendingPathComponent("Desktop"),
            home.appendingPathComponent("Downloads"),
            home.appendingPathComponent("Code"),
            home.appendingPathComponent("Workspace"),
            home.appendingPathComponent("Development")
        ]

        var foundProjects: [DiscoveredProject] = []

        for path in searchPaths {
            guard fileManager.fileExists(atPath: path.path) else { continue }

            await MainActor.run {
                appState.setLoading("Scanning \(path.lastPathComponent)...")
            }

            if let projects = await scanDirectoryForProjects(path) {
                foundProjects.append(contentsOf: projects)
            }
        }

        await MainActor.run {
            self.discoveredProjects = foundProjects
            appState.clearMessages()
        }
    }

    private func scanDirectoryForProjects(_ directory: URL) async -> [DiscoveredProject]? {
        guard let enumerator = FileManager.default.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey, .creationDateKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return nil }

        var projects: [DiscoveredProject] = []

        for case let url as URL in enumerator {
            // Check if it's a git repository
            let gitPath = url.appendingPathComponent(".git")
            if FileManager.default.fileExists(atPath: gitPath.path) {
                // Check if it has a remote
                let hasRemote = checkHasRemote(at: url)

                // Only include projects without remotes (not yet on GitHub)
                if !hasRemote {
                    let project = DiscoveredProject(
                        name: url.lastPathComponent,
                        path: url,
                        isGitRepo: true,
                        hasRemote: false,
                        createdDate: getCreationDate(url)
                    )
                    projects.append(project)
                }

                // Don't descend into git repos
                enumerator.skipDescendants()
            }

            // Limit depth to avoid scanning too deep
            if url.pathComponents.count - directory.pathComponents.count > 4 {
                enumerator.skipDescendants()
            }
        }

        return projects
    }

    private func getCreationDate(_ url: URL) -> Date {
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            return attributes[.creationDate] as? Date ?? Date()
        } catch {
            return Date()
        }
    }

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
}

// Header with clear navigation and user context
struct HeaderView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @Binding var showingAIPanel: Bool
    @Binding var showingCustomization: Bool
    let onFileSync: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Top bar with app title and user info
            HStack {
                // App title and navigation
                HStack(spacing: NNGDesignSystem.spacing.lg) {
                    Button {
                        // Navigate to repository list when clicking main title
                        if gitHubService.isAuthenticated {
                            appState.navigateTo(.repositoryList, title: "Repositories")
                        } else {
                            appState.resetNavigation()
                        }
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "folder.badge.gearshape")
                                .font(.title2)
                                .foregroundColor(NNGDesignSystem.colors.primary)

                            Text("GitHub File Manager")
                                .font(NNGDesignSystem.typography.h2)
                                .foregroundColor(NNGDesignSystem.colors.textPrimary)
                        }
                    }
                    .buttonStyle(.plain)

                    // Breadcrumb navigation
                    if appState.navigationPath.count > 1 {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            ForEach(Array(appState.navigationPath.enumerated()), id: \.offset) { index, item in
                                if index > 0 {
                                    Image(systemName: "chevron.right")
                                        .font(NNGDesignSystem.typography.caption)
                                        .foregroundColor(NNGDesignSystem.colors.textSecondary)

                                    Button(item.title) {
                                        // Navigate back to this level
                                        while appState.navigationPath.count > index + 1 {
                                            appState.navigationPath.removeLast()
                                        }
                                        appState.currentView = item.view
                                    }
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(index == appState.navigationPath.count - 1 ? NNGDesignSystem.colors.textPrimary : NNGDesignSystem.colors.primary)
                                }
                            }
                        }
                    }
                }

                Spacer()

                // AI Assistant and Customize buttons in center
                HStack(spacing: NNGDesignSystem.spacing.lg) {
                    // AI Assistant Button
                    Button {
                        withAnimation(.spring()) {
                            showingAIPanel.toggle()
                        }
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "brain")
                                .font(.title3)
                            Text("AI Assistant")
                                .font(NNGDesignSystem.typography.bodyDefault)
                        }
                        .foregroundColor(NNGDesignSystem.colors.primary)
                    }
                    .buttonStyle(NNGSecondaryButton())
                    .keyboardShortcut("a", modifiers: .command)
                    .help("Open AI Assistant for project analysis (⌘A)")

                    // File Sync Button
                    Button {
                        onFileSync()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "arrow.clockwise.icloud")
                                .font(.title3)
                            Text("File Sync")
                                .font(NNGDesignSystem.typography.bodyDefault)
                        }
                        .foregroundColor(NNGDesignSystem.colors.primary)
                    }
                    .buttonStyle(NNGSecondaryButton())
                    .keyboardShortcut("s", modifiers: [.command, .shift])
                    .help("Scan and sync new projects to GitHub (⌘⇧S)")

                    // Customization Button - TEMPORARILY DISABLED
                    // Button {
                    //     showingCustomization = true
                    // } label: {
                    //     HStack(spacing: NNGDesignSystem.spacing.sm) {
                    //         Image(systemName: "paintbrush")
                    //             .font(.title3)
                    //         Text("Customize")
                    //             .font(NNGDesignSystem.typography.bodyDefault)
                    //     }
                    //     .foregroundColor(NNGDesignSystem.colors.primary)
                    // }
                    // .buttonStyle(NNGSecondaryButton())
                    // .keyboardShortcut(",", modifiers: .command)
                    // .help("Customize UI appearance (⌘,)")
                }

                Spacer()

                // User info and controls (when authenticated)
                if gitHubService.isAuthenticated, let user = gitHubService.user {
                    HStack(spacing: NNGDesignSystem.spacing.lg) {
                        // User avatar and name
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            AsyncImage(url: URL(string: user.avatarURL ?? "")) { image in
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Circle()
                                    .fill(NNGDesignSystem.colors.backgroundSecondary.opacity(0.3))
                                    .overlay(
                                        Image(systemName: "person.fill")
                                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                    )
                            }
                            .frame(width: 32, height: 32)
                            .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(user.name ?? user.login)
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                                Text("@\(user.login)")
                                    .font(NNGDesignSystem.typography.bodySmall)
                                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                            }
                        }

                        // AI Chat button
                        Button {
                            showingAIPanel.toggle()
                        } label: {
                            Image(systemName: "brain")
                                .font(.title3)
                                .foregroundColor(NNGDesignSystem.colors.primary)
                        }
                        .buttonStyle(.plain)
                        .help("Open AI Assistant")

                        // Library button
                        Button {
                            appState.navigateTo(.library, title: "Library")
                        } label: {
                            Image(systemName: "building.columns")
                                .font(.title3)
                                .foregroundColor(NNGDesignSystem.colors.primary)
                        }
                        .buttonStyle(.plain)
                        .help("View checked-out projects")

                        // Enterprise Security button
                        Button {
                            appState.navigateTo(.enterpriseSecurity, title: "Enterprise Security")
                        } label: {
                            Image(systemName: "shield.checkerboard")
                                .font(.title3)
                                .foregroundColor(NNGDesignSystem.colors.primary)
                        }
                        .buttonStyle(.plain)
                        .help("Access enterprise security tools")

                        // Settings and logout
                        Menu {
                            Button {
                                appState.navigateTo(.settings, title: "Settings")
                            } label: {
                                Label("Settings", systemImage: "gear")
                            }

                            Divider()

                            Button {
                                // NN/g: Error prevention - confirm destructive action
                                let alert = NSAlert()
                                alert.messageText = "Sign Out of GitHub?"
                                alert.informativeText = "You will need to authenticate again to access your repositories."
                                alert.addButton(withTitle: "Sign Out")
                                alert.addButton(withTitle: "Cancel")
                                alert.alertStyle = .informational

                                if alert.runModal() == .alertFirstButtonReturn {
                                    gitHubService.logout()
                                    appState.resetNavigation()
                                    appState.setSuccess("Signed out successfully")
                                }
                            } label: {
                                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.title3)
                                .foregroundColor(NNGDesignSystem.colors.primary)
                        }
                        .menuStyle(.borderlessButton)
                    }
                }
            }
            .padding(.horizontal, NNGDesignSystem.spacing.xl)
            .padding(.vertical, NNGDesignSystem.spacing.lg)
            .background(.ultraThinMaterial)

            // Divider
            Divider()
                .background(NNGDesignSystem.colors.border)
        }
    }
}

// MARK: - Discovered Project Model
struct DiscoveredProject: Identifiable {
    let id = UUID()
    let name: String
    let path: URL
    let isGitRepo: Bool
    let hasRemote: Bool
    let createdDate: Date
    var isSelected: Bool = true // Default to selected
}

// MARK: - Project Selector Modal
struct ProjectSelectorSheet: View {
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @Binding var isPresented: Bool
    @Binding var projects: [DiscoveredProject]
    @State private var isUploading = false
    @State private var uploadProgress: Double = 0
    @State private var currentlyUploading: String = ""

    var selectedProjects: [DiscoveredProject] {
        projects.filter { $0.isSelected }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
                    Text("Discovered Projects")
                        .font(NNGDesignSystem.typography.h2)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text("\(projects.count) projects found • \(selectedProjects.count) selected")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }

                Spacer()

                if !isUploading {
                    Button("Cancel") {
                        isPresented = false
                    }
                    .buttonStyle(NNGSecondaryButton())
                }
            }
            .padding(NNGDesignSystem.spacing.xl)
            .background(NNGDesignSystem.colors.backgroundSecondary)

            Divider()

            // Project list
            if isUploading {
                // Upload progress
                VStack(spacing: NNGDesignSystem.spacing.lg) {
                    Spacer()

                    ProgressView(value: uploadProgress, total: Double(selectedProjects.count))
                        .progressViewStyle(.linear)
                        .frame(width: 300)

                    Text("Uploading \(currentlyUploading)...")
                        .font(NNGDesignSystem.typography.h3)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text("\(Int(uploadProgress)) of \(selectedProjects.count) uploaded")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)

                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: NNGDesignSystem.spacing.md) {
                        ForEach(projects.indices, id: \.self) { index in
                            ProjectRow(
                                project: $projects[index],
                                onToggle: { projects[index].isSelected.toggle() }
                            )
                        }
                    }
                    .padding(NNGDesignSystem.spacing.xl)
                }
            }

            Divider()

            // Footer with actions
            if !isUploading {
                HStack {
                    Button("Select All") {
                        for index in projects.indices {
                            projects[index].isSelected = true
                        }
                    }
                    .buttonStyle(NNGSecondaryButton())

                    Button("Select None") {
                        for index in projects.indices {
                            projects[index].isSelected = false
                        }
                    }
                    .buttonStyle(NNGSecondaryButton())

                    Spacer()

                    Button("Upload to GitHub (\(selectedProjects.count))") {
                        uploadSelectedProjects()
                    }
                    .buttonStyle(NNGPrimaryButton())
                    .disabled(selectedProjects.isEmpty)
                }
                .padding(NNGDesignSystem.spacing.xl)
                .background(NNGDesignSystem.colors.backgroundSecondary)
            }
        }
        .frame(width: 800, height: 600)
        .background(NNGDesignSystem.colors.backgroundPrimary)
    }

    private func uploadSelectedProjects() {
        isUploading = true
        uploadProgress = 0

        Task {
            for (index, project) in selectedProjects.enumerated() {
                await MainActor.run {
                    currentlyUploading = project.name
                }

                await uploadProject(project)

                await MainActor.run {
                    uploadProgress = Double(index + 1)
                }
            }

            await MainActor.run {
                isPresented = false
            }
        }
    }

    private func uploadProject(_ project: DiscoveredProject) async {
        guard let service = GitHubServiceManager.shared,
              let _ = service.accessToken else {
            return
        }

        let security = SecurityUtilities.shared

        do {
            // SECURITY: Validate and sanitize project name to prevent command injection
            let sanitizedName = try security.sanitizeProjectName(project.name)

            // SECURITY: Validate path is safe
            try security.validatePath(project.path)

            // SECURITY: Check for sensitive files before upload
            let sensitiveFiles = try security.scanForSensitiveFiles(in: project.path)
            if !sensitiveFiles.isEmpty {
                // DEBUG: print("⚠️ Sensitive files detected in \(project.name):")
                for file in sensitiveFiles {
                    // DEBUG: print("   - \(file)")
                }
                // DEBUG: print("❌ Upload blocked for security. Remove sensitive files and try again.")
                return
            }

            // Use gh CLI to create and push with sanitized inputs
            let result = try security.safeExecute(
                command: "gh",
                args: [
                    "repo", "create", sanitizedName,
                    "--public",
                    "--source=\(project.path.path)",
                    "--remote=origin",
                    "--push"
                ],
                workingDir: project.path,
                timeout: 60
            )

            if result.status == 0 {
                // DEBUG: print("✅ Uploaded: \(sanitizedName)")
            } else {
                // DEBUG: print("⚠️ Failed to upload \(sanitizedName): \(result.output)")
            }
        } catch let error as InputSecurityError {
            // DEBUG: print("❌ Security error: \(error.localizedDescription)")
        } catch {
            // DEBUG: print("❌ Error uploading \(project.name): \(error)")
        }
    }
}

struct ProjectRow: View {
    @Binding var project: DiscoveredProject
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.lg) {
            // Checkbox
            Button {
                onToggle()
            } label: {
                Image(systemName: project.isSelected ? "checkmark.square.fill" : "square")
                    .font(.title2)
                    .foregroundColor(project.isSelected ? NNGDesignSystem.colors.primary : NNGDesignSystem.colors.textSecondary)
            }
            .buttonStyle(.plain)

            // Project icon
            Image(systemName: "folder.fill")
                .font(.title2)
                .foregroundColor(NNGDesignSystem.colors.primary)

            // Project info
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
                Text(project.name)
                    .font(NNGDesignSystem.typography.h4)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Text(project.path.path)
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Text("Created: \(project.createdDate, style: .date)")
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
            }

            Spacer()

            // Git badge
            HStack(spacing: NNGDesignSystem.spacing.xs) {
                Image(systemName: "arrow.triangle.branch")
                Text("Git")
            }
            .font(NNGDesignSystem.typography.bodySmall)
            .foregroundColor(NNGDesignSystem.colors.success)
            .padding(.horizontal, NNGDesignSystem.spacing.md)
            .padding(.vertical, NNGDesignSystem.spacing.xs)
            .background(NNGDesignSystem.colors.success.opacity(0.1))
            .cornerRadius(NNGDesignSystem.radius.sm)
        }
        .padding(NNGDesignSystem.spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                .fill(NNGDesignSystem.colors.backgroundSecondary)
        )
        .overlay(
            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                .stroke(project.isSelected ? NNGDesignSystem.colors.primary : Color.clear, lineWidth: 2)
        )
    }
}

// Status bar for system feedback
struct StatusBarView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                // NN/g: Enhanced status indicators with recovery actions
                if appState.isLoading {
                    HStack(spacing: NNGDesignSystem.spacing.lg) {
                        StatusIndicator(status: .loading, message: appState.loadingMessage.isEmpty ? "Loading..." : appState.loadingMessage)

                        // NN/g: User control - allow cancellation of long operations
                        if appState.canCancel, let cancelAction = appState.cancelAction {
                            Button("Cancel") {
                                cancelAction()
                            }
                            .buttonStyle(NNGSecondaryButton())
                            .help("Cancel current operation")
                        }
                    }
                } else if let errorMessage = appState.errorMessage {
                    HStack(spacing: NNGDesignSystem.spacing.lg) {
                        StatusIndicator(status: .error, message: errorMessage)

                        // NN/g: Error recovery - provide retry action when available
                        if let retryAction = appState.retryAction {
                            Button("Try Again") {
                                retryAction()
                            }
                            .buttonStyle(NNGPrimaryButton())
                            .help("Retry the failed operation")
                        }
                    }
                } else if let successMessage = appState.successMessage {
                    if successMessage.contains("repositories") {
                        Button {
                            appState.navigateTo(.repositoryList, title: "Repositories")
                        } label: {
                            StatusIndicator(status: .success, message: successMessage)
                        }
                        .buttonStyle(.plain)
                        .help("Click to view all repositories")
                    } else if successMessage.contains("Created repository") || appState.lastCreatedRepository != nil {
                        HStack(spacing: NNGDesignSystem.spacing.lg) {
                            StatusIndicator(status: .success, message: successMessage)
                            if let repo = appState.lastCreatedRepository, let url = URL(string: repo.htmlURL) {
                                Button {
                                    NSWorkspace.shared.open(url)
                                } label: {
                                    HStack(spacing: NNGDesignSystem.spacing.xs) {
                                        Image(systemName: "safari")
                                        Text("View on GitHub")
                                    }
                                }
                                .buttonStyle(NNGStatusBarButton())
                                .help("Open \(repo.fullName) on GitHub")
                            }
                        }
                    } else if successMessage.contains("Successfully checked out") || appState.lastCheckout != nil {
                        HStack(spacing: NNGDesignSystem.spacing.lg) {
                            StatusIndicator(status: .success, message: successMessage)
                            if let checkout = appState.lastCheckout {
                                Button {
                                    NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: checkout.localPath.path)
                                } label: {
                                    HStack(spacing: NNGDesignSystem.spacing.xs) {
                                        Image(systemName: "folder")
                                        Text("Open in Finder")
                                    }
                                }
                                .buttonStyle(NNGStatusBarButton())
                                .help("Open local checkout folder")
                            }
                        }
                    } else {
                        StatusIndicator(status: .success, message: successMessage)
                    }
                }

                Spacer()

                // NN/g: User control - always provide clear way to dismiss messages
                if !appState.isLoading && (appState.errorMessage != nil || appState.successMessage != nil) {
                    Button {
                        appState.clearMessages()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.xs) {
                            Image(systemName: "xmark")
                                .font(NNGDesignSystem.typography.caption)
                            Text("Dismiss")
                                .font(NNGDesignSystem.typography.caption)
                        }
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }
                    .buttonStyle(.plain)
                    .help("Dismiss this message")
                    .keyboardShortcut(.escape)
                }
            }
            .padding(.horizontal, NNGDesignSystem.spacing.xl)
            .padding(.vertical, NNGDesignSystem.spacing.sm)
            .background(.ultraThinMaterial)

            Divider()
                .background(NNGDesignSystem.colors.border)
        }
        .onAppear {
            // Auto-dismiss success messages after 3 seconds
            if appState.successMessage != nil {
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    if appState.successMessage != nil {
                        appState.clearMessages()
                    }
                }
            }
        }
    }
}

// Welcome screen following NN/g introduction patterns
struct WelcomeView: View {
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.xl) {
            Spacer()
                .frame(height: 40)

            // Hero section
            VStack(spacing: NNGDesignSystem.spacing.xl) {
                Image(systemName: "folder.badge.gearshape")
                    .font(.system(size: 80))
                    .foregroundColor(NNGDesignSystem.colors.primary)

                VStack(spacing: NNGDesignSystem.spacing.sm) {
                    Text("Welcome to GitHub Project Manager")
                        .font(NNGDesignSystem.typography.h1)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)
                        .multilineTextAlignment(.center)

                    Text("Connect your GitHub account to manage project check-ins, check-outs, and track development progress.")
                        .font(NNGDesignSystem.typography.bodyLarge)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 500)
                }
            }

            // Call to action
            VStack(spacing: NNGDesignSystem.spacing.lg) {
                Button {
                    // DEBUG: print("Connect to GitHub button pressed")
                    // If already authenticated, just navigate to repos
                    if gitHubService.isAuthenticated {
                        appState.navigateTo(.repositoryList, title: "Repositories")
                        if gitHubService.repositories.isEmpty {
                            gitHubService.fetchRepositories { _ in }
                        }
                    } else {
                        // Go directly to settings to enter personal access token
                        appState.navigateTo(.settings, title: "Settings")
                    }
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        Image(systemName: gitHubService.isAuthenticated ? "folder" : "gear")
                        Text(gitHubService.isAuthenticated ? "View Repositories" : "Setup GitHub Access")
                    }
                }
                .buttonStyle(NNGPrimaryButton())

                Text("Enter your GitHub Personal Access Token in settings for secure access.")
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
            }

            Spacer()
                .frame(height: 20)

            // Features preview with glass effect
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                Text("What you can do:")
                    .font(NNGDesignSystem.typography.h3)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: NNGDesignSystem.spacing.lg) {
                    FeatureItem(icon: "arrow.down.circle", title: "Check Out Projects", description: "Reserve projects to work on")
                    FeatureItem(icon: "arrow.up.circle", title: "Check In Progress", description: "Submit completed work")
                    FeatureItem(icon: "chart.bar", title: "Track Status", description: "Monitor project progress")
                    FeatureItem(icon: "person.2", title: "Team Management", description: "See who's working on what")
                }
            }
            .padding(NNGDesignSystem.spacing.xl)
            .background(
                // Enhanced glass morphism effect for black background
                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                            .stroke(
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        Color.white.opacity(0.6),
                                        Color.white.opacity(0.3),
                                        Color.blue.opacity(0.2)
                                    ]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
                    .shadow(color: .black.opacity(0.1), radius: 20, x: 0, y: 10)
            )
            .frame(maxWidth: 600)
        }
        .padding(NNGDesignSystem.spacing.xxxl)
    }
}

struct FeatureItem: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.sm) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(NNGDesignSystem.colors.primary)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Text(description)
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
            }
        }
    }
}

// Connecting state view
struct ConnectingView: View {

    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.xl) {
            Spacer()

            StatusIndicator(status: .loading, message: "Connecting to GitHub...")

            Text("Please complete authentication in your browser")
                .font(NNGDesignSystem.typography.bodyLarge)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                .multilineTextAlignment(.center)

            Spacer()
        }
        .padding(NNGDesignSystem.spacing.xxxl)
    }
}

// Project dashboard main view
struct RepositoryListMainView: View {
    var body: some View {
        NNGRepositoryListView()
    }
}

struct RepositoryDetailView: View {
    var body: some View {
        NNGRepositoryDetailView()
    }
}

struct SettingsView: View {
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @EnvironmentObject var appState: AppState
    @State private var personalAccessToken = ""
    @State private var aiApiKey = ""
    @State private var showingTokenHelp = false
    @State private var hasLoadedSettings = false
    // Launch at Login
    @State private var launchAtLoginEnabled = false
    @State private var launchAtLoginStatus = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xl) {

                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Settings")
                            .font(NNGDesignSystem.typography.h1)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        Text("Configure your GitHub access and AI settings")
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }
                    Spacer()
                }

                // GitHub Configuration Section
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                    HStack {
                        Image(systemName: "folder.badge.gearshape")
                            .font(.title2)
                            .foregroundColor(NNGDesignSystem.colors.primary)

                        Text("GitHub Configuration")
                            .font(NNGDesignSystem.typography.h2)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        Spacer()

                        Button("Help") {
                            showingTokenHelp = true
                        }
                        .foregroundColor(NNGDesignSystem.colors.primary)
                    }

                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
                        Text("Personal Access Token")
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        NSTextFieldWrapper(text: $personalAccessToken, placeholder: "ghp_xxxxxxxxxxxxxxxxxxxx") {
                            saveGitHubToken()
                        }

                        Text("Enter your GitHub Personal Access Token for full repository access")
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)

                        VStack(spacing: NNGDesignSystem.spacing.sm) {
                            Button("Save GitHub Token") {
                                saveGitHubToken()
                            }
                            .buttonStyle(NNGPrimaryButton())
                            .disabled(personalAccessToken.isEmpty)

                            VStack(spacing: NNGDesignSystem.spacing.sm) {
                                // Primary action - Complete automatic setup
                                Button("🚀 Complete Setup Automatically") {
                                    completeAutomaticSetup()
                                }
                                .buttonStyle(NNGPrimaryButton())
                                .help("Opens GitHub, creates token with all permissions, detects it automatically, and fetches your repositories")

                                // Secondary actions
                                HStack(spacing: NNGDesignSystem.spacing.sm) {
                                    Button("🪄 Manual Setup") {
                                        openGitHubTokenWizard()
                                    }
                                    .buttonStyle(NNGSecondaryButton())

                                    Button("📋 Auto-Paste") {
                                        checkClipboardForGitHubToken()
                                    }
                                    .buttonStyle(NNGSecondaryButton())

                                    Button("🗑️ Clear") {
                                        clearGitHubToken()
                                    }
                                    .buttonStyle(NNGSecondaryButton())
                                }
                            }

                            if gitHubService.isAuthenticated {
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(NNGDesignSystem.colors.success)
                                    Text("Connected")
                                        .foregroundColor(NNGDesignSystem.colors.success)
                                }
                            }
                        }
                    }
                }
                .padding(NNGDesignSystem.spacing.lg)
                .background(NNGDesignSystem.colors.backgroundSecondary)
                .cornerRadius(NNGDesignSystem.radius.lg)

                // Startup Section
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                    HStack {
                        Image(systemName: "power")
                            .font(.title2)
                            .foregroundColor(NNGDesignSystem.colors.primary)

                        Text("Startup")
                            .font(NNGDesignSystem.typography.h2)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        Spacer()

                        Button("Open Login Items") {
                            openLoginItemsPreferences()
                        }
                        .foregroundColor(NNGDesignSystem.colors.primary)
                    }

                    Toggle(isOn: $launchAtLoginEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Launch at login")
                                .font(NNGDesignSystem.typography.bodyDefault)
                                .foregroundColor(NNGDesignSystem.colors.textPrimary)
                            Text(launchAtLoginStatus)
                                .font(NNGDesignSystem.typography.bodySmall)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        }
                    }
                    .onChange(of: launchAtLoginEnabled) { newValue in
                        setLaunchAtLogin(newValue)
                    }
                    .toggleStyle(.switch)
                }
                .padding(NNGDesignSystem.spacing.lg)
                .background(NNGDesignSystem.colors.backgroundSecondary)
                .cornerRadius(NNGDesignSystem.radius.lg)

                // AI Configuration Section
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                    HStack {
                        Image(systemName: "brain")
                            .font(.title2)
                            .foregroundColor(NNGDesignSystem.colors.primary)

                        Text("AI Configuration")
                            .font(NNGDesignSystem.typography.h2)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)
                    }

                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
                        Text("OpenAI API Key")
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        NSTextFieldWrapper(text: $aiApiKey, placeholder: "sk-xxxxxxxxxxxxxxxxxxxx") {
                            saveAIApiKey()
                        }

                        Text("Enter your OpenAI API key for AI code analysis features")
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)

                        VStack(spacing: NNGDesignSystem.spacing.sm) {
                            Button("Save AI API Key") {
                                // DEBUG: print("💾 Save button clicked, key length: \(aiApiKey.count)")
                                saveAIApiKey()
                            }
                            .buttonStyle(NNGPrimaryButton())
                            .disabled(aiApiKey.isEmpty)
                            .opacity(aiApiKey.isEmpty ? 0.5 : 1.0)

                            HStack(spacing: NNGDesignSystem.spacing.sm) {
                                Button("🪄 Setup Wizard") {
                                    openOpenAIKeyWizard()
                                }
                                .buttonStyle(NNGSecondaryButton())

                                Button("📋 Auto-Paste") {
                                    checkClipboardForOpenAIKey()
                                }
                                .buttonStyle(NNGSecondaryButton())
                            }
                        }
                    }
                }
                .padding(NNGDesignSystem.spacing.lg)
                .background(NNGDesignSystem.colors.backgroundSecondary)
                .cornerRadius(NNGDesignSystem.radius.lg)

                // Auto-Commit Configuration Section
                AutoCommitSettingsSection()

                // Enterprise Configuration Section
                EnterpriseSettingsSection()

                // Team Integrations Section
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                    HStack {
                        Image(systemName: "link.circle.fill")
                            .font(.title2)
                            .foregroundColor(.blue)
                        Text("Team Integrations")
                            .font(NNGDesignSystem.typography.h2)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)
                    }

                    Text("Connect Teams, Slack, and Asana to your development workflow")
                        .font(NNGDesignSystem.typography.bodySmall)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)

                    IntegrationsView()
                        .frame(maxHeight: 800)
                }
                .padding(NNGDesignSystem.spacing.xxxl)
                .background(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                        .fill(.ultraThinMaterial)
                )

                // Continue to app button (only show if GitHub is configured)
                if gitHubService.isAuthenticated {
                    VStack(spacing: NNGDesignSystem.spacing.md) {
                        Text("Setup Complete!")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.success)

                        Text("Your GitHub access is configured. You can now browse repositories or continue setting up AI features.")
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                            .multilineTextAlignment(.center)

                        Button("Continue to Repositories") {
                            appState.navigateTo(.repositoryList, title: "Repositories")
                        }
                        .buttonStyle(NNGPrimaryButton())
                        .keyboardShortcut(.return)
                    }
                    .padding(NNGDesignSystem.spacing.lg)
                    .background(NNGDesignSystem.colors.backgroundSecondary)
                    .cornerRadius(NNGDesignSystem.radius.lg)
                }

                Spacer()
            }
            .padding(NNGDesignSystem.spacing.xl)
        }
        .background(NNGDesignSystem.colors.backgroundPrimary)
        .onAppear {
            if !hasLoadedSettings {
                loadSavedSettings()
                hasLoadedSettings = true
            }
            refreshLaunchAtLoginStatus()
        }
        .sheet(isPresented: $showingTokenHelp) {
            GitHubTokenHelpView()
        }
    }

    private func saveGitHubToken() {
        guard !personalAccessToken.isEmpty else {
            appState.setError("Please enter a GitHub token")
            return
        }

        // DEBUG: print("💾 Saving token: \(personalAccessToken.count) characters")

        // Persist securely to Keychain
        do {
            let keychain = KeychainTokenStorage()
            try keychain.saveToken(personalAccessToken)
            // DEBUG: print("✅ Token saved to Keychain")
        } catch {
            // DEBUG: print("⚠️ Failed to save token to Keychain: \(error)")
        }

        // Also save to UserDefaults for CLI helpers that read it
        UserDefaults.standard.set(personalAccessToken, forKey: "github_token")

        // Update in-memory auth state
        gitHubService.accessToken = personalAccessToken
        gitHubService.isAuthenticated = true

        appState.setSuccess("GitHub token saved! Testing connection...")

        // Validate token by fetching profile
        gitHubService.fetchUserProfile { success in
            DispatchQueue.main.async {
                if success {
                    appState.setSuccess("GitHub token validated! You can now continue to repositories.")
                } else {
                    appState.setError("Token saved but validation failed. Check your token and try again.")
                }
            }
        }
    }

    private func saveAIApiKey() {
        // DEBUG: print("🔑 Attempting to save AI API key...")
        // DEBUG: print("   Key value: \(aiApiKey.isEmpty ? "EMPTY" : "[\(aiApiKey.count) chars]")")

        guard !aiApiKey.isEmpty else {
            // DEBUG: print("❌ Key is empty")
            appState.setError("Please enter an API key")
            return
        }

        // Validate API key format
        let trimmedKey = aiApiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        // DEBUG: print("   Trimmed key: [\(trimmedKey.count) chars], starts with sk-: \(trimmedKey.hasPrefix("sk-"))")

        guard trimmedKey.hasPrefix("sk-") && trimmedKey.count > 40 else {
            // DEBUG: print("❌ Key validation failed")
            appState.setError("Invalid OpenAI API key format. Keys should start with 'sk-' and be longer than 40 characters.")
            return
        }

        // Save AI API key safely
        UserDefaults.standard.set(trimmedKey, forKey: "ai_api_key")
        UserDefaults.standard.synchronize() // Force save

        // Verify it was saved
        if let savedKey = UserDefaults.standard.string(forKey: "ai_api_key") {
            // DEBUG: print("✅ AI API key saved and verified: [\(savedKey.count) chars]")
            appState.setSuccess("✅ AI API key saved successfully!")
        } else {
            // DEBUG: print("⚠️ AI API key may not have saved correctly")
            appState.setError("Failed to verify saved key. Please try again.")
        }
    }

    private func completeAutomaticSetup() {
        appState.setLoading("🚀 Starting complete automatic setup...", canCancel: false)

        // Open GitHub with enhanced parameters for full automation
        let tokenURL = "https://github.com/settings/tokens/new?description=GitHub%20File%20Manager%20-%20Auto%20Generated&scopes=repo,user:email,read:user,read:org,admin:repo_hook,write:repo_hook,admin:org,write:discussion"

        if let url = URL(string: tokenURL) {
            NSWorkspace.shared.open(url)

            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                self.appState.clearMessages()
                self.appState.setSuccess("✨ GitHub opened! Form pre-filled with all permissions. Set expiration to 'No expiration', click 'Generate token', copy it. I'll auto-detect and complete the setup!")

                // Start comprehensive auto-setup process
                self.startComprehensiveAutoSetup()
            }
        }
    }

    private func startComprehensiveAutoSetup() {
        var attempts = 0
        let maxAttempts = 60 // 2 minutes of checking
        var timer: Timer?

        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
            attempts += 1

            // Show progress updates
            if attempts % 5 == 0 {
                let timeLeft = (maxAttempts - attempts) * 2
                self.appState.setLoading("🔍 Watching for GitHub token... (\(timeLeft)s remaining)", canCancel: false)
            }

            self.checkClipboardForGitHubToken(autoMode: true) { success in
                if success {
                    timer?.invalidate()
                    DispatchQueue.main.async {
                        self.appState.setLoading("🎉 Token detected! Saving and testing connection...", canCancel: false)
                        self.saveGitHubToken()

                        // After saving, automatically fetch repositories
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                            self.completeRepositorySetup()
                        }
                    }
                } else if attempts >= maxAttempts {
                    timer?.invalidate()
                    DispatchQueue.main.async {
                        self.appState.setError("⏰ Auto-setup timed out. Use Manual Setup or Auto-Paste if you created the token.")
                    }
                }
            }
        }
    }

    private func completeRepositorySetup() {
        appState.setLoading("📚 Fetching your repositories...", canCancel: false)

        gitHubService.fetchRepositories { success in
            DispatchQueue.main.async {
                if success {
                    self.appState.clearMessages()
                    self.appState.setSuccess("🎉 Setup complete! Found \(self.gitHubService.repositories.count) repositories. Ready to use GitHub File Manager!")

                    // Auto-navigate to repositories after 2 seconds
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        self.appState.navigateTo(.repositoryList, title: "Repositories")
                    }
                } else {
                    self.appState.setError("Failed to fetch repositories. Please check your token and internet connection.")
                }
            }
        }
    }

    private func openGitHubTokenWizard() {
        // Open GitHub token creation page directly with all necessary scopes
        let tokenURL = "https://github.com/settings/tokens/new?description=GitHub%20File%20Manager%20-%20Auto%20Generated&scopes=repo,user:email,read:user,read:org,admin:repo_hook,write:repo_hook"

        if let url = URL(string: tokenURL) {
            NSWorkspace.shared.open(url)

            // Show helpful message
            appState.setLoading("🪄 Opening GitHub token creation page with all required permissions...", canCancel: false)

            // Start auto-checking clipboard for token
            startAutoTokenCheck()

            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                appState.clearMessages()
                appState.setSuccess("✨ GitHub opened! Form is pre-filled with all permissions. Set expiration to 'No expiration', click 'Generate token', copy it. I'll auto-detect and fill it for you!")
            }
        }
    }

    private func startAutoTokenCheck() {
        // Check clipboard every 2 seconds for a GitHub token
        let timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { timer in
            self.checkClipboardForGitHubToken(autoMode: true) { success in
                if success {
                    timer.invalidate()
                    DispatchQueue.main.async {
                        self.appState.setSuccess("🎉 GitHub token detected and configured automatically! Testing connection...")
                        self.saveGitHubToken()
                    }
                }
            }
        }

        // Stop auto-checking after 2 minutes
        DispatchQueue.main.asyncAfter(deadline: .now() + 120) {
            timer.invalidate()
        }
    }

    private func openOpenAIKeyWizard() {
        // Open OpenAI API keys page directly
        let openAIURL = "https://platform.openai.com/api-keys"

        if let url = URL(string: openAIURL) {
            NSWorkspace.shared.open(url)

            // Show helpful message with more guidance
            appState.setLoading("🪄 Opening OpenAI API keys page...", canCancel: false)

            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                appState.clearMessages()
                appState.setSuccess("✨ OpenAI opened! Click '+ Create new secret key', name it 'GitHub File Manager', copy the key, then use Auto-Paste here!")
            }
        }
    }

    private func checkClipboardForGitHubToken(autoMode: Bool = false, completion: ((Bool) -> Void)? = nil) {
        let pasteboard = NSPasteboard.general
        guard let clipboardString = pasteboard.string(forType: .string) else {
            if !autoMode {
                appState.setError("No text found in clipboard")
            }
            completion?(false)
            return
        }

        // Check if it looks like a GitHub token (starts with ghp_)
        let trimmedString = clipboardString.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmedString.hasPrefix("ghp_") && trimmedString.count == 40 {
            personalAccessToken = trimmedString
            if !autoMode {
                appState.setSuccess("GitHub token found and pasted from clipboard!")
            }
            completion?(true)
        } else if trimmedString.hasPrefix("github_pat_") {
            personalAccessToken = trimmedString
            if !autoMode {
                appState.setSuccess("GitHub fine-grained token found and pasted from clipboard!")
            }
            completion?(true)
        } else {
            if !autoMode {
                appState.setError("No valid GitHub token found in clipboard. Tokens should start with 'ghp_' or 'github_pat_'")
            }
            completion?(false)
        }
    }

    private func checkClipboardForOpenAIKey() {
        let pasteboard = NSPasteboard.general
        guard let clipboardString = pasteboard.string(forType: .string) else {
            appState.setError("No text found in clipboard")
            return
        }

        // Check if it looks like an OpenAI API key (starts with sk-)
        let trimmedString = clipboardString.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmedString.hasPrefix("sk-") && trimmedString.count > 40 {
            aiApiKey = trimmedString
            appState.setSuccess("OpenAI API key found and pasted from clipboard!")
        } else {
            appState.setError("No valid OpenAI API key found in clipboard. Keys should start with 'sk-'")
        }
    }

    private func clearGitHubToken() {
        personalAccessToken = ""
        UserDefaults.standard.removeObject(forKey: "github_token")
        gitHubService.logout()
        appState.setSuccess("GitHub token cleared successfully.")
    }

    private func loadSavedSettings() {
        // DEBUG: print("🔄 Loading saved settings...")

        // Load saved GitHub token from UserDefaults
        if let token = UserDefaults.standard.string(forKey: "github_token"), !token.isEmpty {
            // DEBUG: print("✅ Found saved GitHub token (length: \(token.count))")
            // Use full token for service but DON'T change the UI
            gitHubService.accessToken = token
            gitHubService.isAuthenticated = true
            // DEBUG: print("✅ Token loaded for service but NOT changing text field")
        } else {
            // DEBUG: print("ℹ️ No saved GitHub token found")
        }

        // Load saved AI API key
        if let savedKey = UserDefaults.standard.string(forKey: "ai_api_key"), !savedKey.isEmpty {
            if savedKey.count > 20 {
                aiApiKey = String(savedKey.prefix(20)) + "..." // Show partial key
            } else {
                aiApiKey = savedKey // Show full key if short
            }
        }
    }

    // MARK: - Launch at Login helpers
    private func refreshLaunchAtLoginStatus() {
        if #available(macOS 13.0, *) {
            switch SMAppService.mainApp.status {
            case .enabled:
                launchAtLoginEnabled = true
                launchAtLoginStatus = "Enabled"
            case .requiresApproval:
                launchAtLoginEnabled = false
                launchAtLoginStatus = "Requires approval in System Settings"
            default:
                launchAtLoginEnabled = false
                launchAtLoginStatus = "Disabled"
            }
        } else {
            let launchAgentsPath = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/LaunchAgents")
            let plistPath = launchAgentsPath.appendingPathComponent("com.agewellepm.githubfilemanager.plist")
            let exists = FileManager.default.fileExists(atPath: plistPath.path)
            launchAtLoginEnabled = exists
            launchAtLoginStatus = exists ? "Enabled (LaunchAgents)" : "Disabled"
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                appState.setError("Failed to update login item: \(error.localizedDescription)")
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                refreshLaunchAtLoginStatus()
            }
        } else {
            let homeDir = FileManager.default.homeDirectoryForCurrentUser
            let launchAgentsPath = homeDir.appendingPathComponent("Library/LaunchAgents")
            let plistPath = launchAgentsPath.appendingPathComponent("com.agewellepm.githubfilemanager.plist")

            if enabled {
                try? FileManager.default.createDirectory(at: launchAgentsPath, withIntermediateDirectories: true)
                let appPath = Bundle.main.bundlePath
                let plistContent = """
                <?xml version=\"1.0\" encoding=\"UTF-8\"?>
                <!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">
                <plist version=\"1.0\">
                <dict>
                    <key>Label</key>
                    <string>com.agewellepm.githubfilemanager</string>
                    <key>ProgramArguments</key>
                    <array>
                        <string>\(appPath)/Contents/MacOS/GitHubFileManager</string>
                    </array>
                    <key>RunAtLoad</key>
                    <true/>
                    <key>KeepAlive</key>
                    <false/>
                </dict>
                </plist>
                """
                do {
                    try plistContent.write(to: plistPath, atomically: true, encoding: .utf8)
                    appState.setSuccess("Enabled launch at login")
                } catch {
                    appState.setError("Failed to enable launch at login: \(error.localizedDescription)")
                }
            } else {
                do {
                    if FileManager.default.fileExists(atPath: plistPath.path) {
                        try FileManager.default.removeItem(at: plistPath)
                    }
                    appState.setSuccess("Disabled launch at login")
                } catch {
                    appState.setError("Failed to disable launch at login: \(error.localizedDescription)")
                }
            }
            refreshLaunchAtLoginStatus()
        }
    }

    private func openLoginItemsPreferences() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
            NSWorkspace.shared.open(url)
            return
        }
        if let url = URL(string: "x-apple.systempreferences:com.apple.preferences.users") {
            NSWorkspace.shared.open(url)
        }
    }
}

// MARK: - Enterprise Settings Section

struct EnterpriseSettingsSection: View {
    @StateObject private var licenseManager = EnterpriseLicenseManager.shared
    @EnvironmentObject var appState: AppState
    @State private var enterpriseLicenseKey = ""
    @State private var showingFeatureDetails = false

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
            HStack {
                Image(systemName: "building.2")
                    .font(.title2)
                    .foregroundColor(licenseManager.isEnterpriseEnabled ? .gold : NNGDesignSystem.colors.primary)
                Text("Enterprise Configuration")
                    .font(NNGDesignSystem.typography.h2)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Spacer()

                if licenseManager.isEnterpriseEnabled {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundColor(.gold)
                        Text("Licensed")
                            .font(.caption)
                            .foregroundColor(.gold)
                    }
                }
            }

            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
                // License Key Input
                Text("Enterprise License Key")
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                TextField("ENT-GITHUB-FM-2024-XXXXXXXXXX", text: $enterpriseLicenseKey)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .autocorrectionDisabled()
                    .onSubmit {
                        activateEnterpriseLicense()
                    }

                Text("Enter your Enterprise license key to unlock advanced security features")
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)

                // License Status
                if licenseManager.licenseStatus != .inactive {
                    HStack {
                        Circle()
                            .fill(licenseManager.licenseStatus.color)
                            .frame(width: 8, height: 8)

                        Text("Status: \(licenseManager.licenseStatus.displayText)")
                            .font(.caption)
                            .foregroundColor(licenseManager.licenseStatus.color)

                        if let info = licenseManager.licenseInfo {
                            Text("• \(info.tier.displayName)")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            if info.daysUntilExpiry > 0 {
                                Text("• \(info.daysUntilExpiry) days left")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }

                // Action Buttons
                VStack(spacing: NNGDesignSystem.spacing.sm) {
                    if licenseManager.isEnterpriseEnabled {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Button("🛡️ Access Enterprise Security") {
                                appState.navigateTo(.enterpriseSecurity, title: "Enterprise Security")
                            }
                            .buttonStyle(NNGPrimaryButton())

                            Button("ⓘ License Details") {
                                showingFeatureDetails = true
                            }
                            .buttonStyle(NNGSecondaryButton())

                            Button("🗑️ Deactivate") {
                                deactivateEnterpriseLicense()
                            }
                            .buttonStyle(NNGSecondaryButton())
                        }
                    } else {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Button("🔓 Activate License") {
                                activateEnterpriseLicense()
                            }
                            .buttonStyle(NNGPrimaryButton())
                            .disabled(enterpriseLicenseKey.isEmpty)

                            Button("🎁 Try Demo License") {
                                enterpriseLicenseKey = "DEMO-ENTERPRISE-30-DAYS"
                                activateEnterpriseLicense()
                            }
                            .buttonStyle(NNGSecondaryButton())

                            Button("ⓘ Feature Overview") {
                                showingFeatureDetails = true
                            }
                            .buttonStyle(NNGSecondaryButton())
                        }
                    }
                }

                // Enterprise Features Preview
                if !licenseManager.isEnterpriseEnabled {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("🎯 Enterprise Features Include:")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 8) {
                            ForEach([
                                ("🛡️", "Advanced Security"),
                                ("🔐", "Quantum Cryptography"),
                                ("🔍", "Threat Detection"),
                                ("🧬", "Digital Forensics"),
                                ("⛓️", "Blockchain Audit"),
                                ("📊", "Compliance Reports")
                            ], id: \.0) { icon, title in
                                HStack(spacing: 6) {
                                    Text(icon)
                                        .font(.caption)
                                    Text(title)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    .padding(.top, 8)
                }
            }
        }
        .padding(NNGDesignSystem.spacing.lg)
        .background(licenseManager.isEnterpriseEnabled ?
                   Color.gold.opacity(0.1) : NNGDesignSystem.colors.backgroundSecondary)
        .cornerRadius(NNGDesignSystem.radius.lg)
        .overlay(
            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.lg)
                .stroke(licenseManager.isEnterpriseEnabled ? Color.gold.opacity(0.3) : Color.clear, lineWidth: 1)
        )
        .onAppear {
            enterpriseLicenseKey = licenseManager.licenseKey
        }
        .sheet(isPresented: $showingFeatureDetails) {
            EnterpriseFeatureDetailsView()
        }
    }

    private func activateEnterpriseLicense() {
        Task {
            let success = await licenseManager.activateLicense(enterpriseLicenseKey)
            await MainActor.run {
                if success {
                    appState.setSuccess("🎉 Enterprise license activated! You now have access to advanced security features.")
                } else {
                    appState.setError("❌ Invalid license key. Please check your key and try again.")
                }
            }
        }
    }

    private func deactivateEnterpriseLicense() {
        licenseManager.deactivateLicense()
        enterpriseLicenseKey = ""
        appState.setSuccess("Enterprise license deactivated.")
    }
}

// MARK: - Enterprise Feature Details View

struct EnterpriseFeatureDetailsView: View {
    @StateObject private var licenseManager = EnterpriseLicenseManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("🏢 Enterprise Features")
                            .font(.title)
                            .fontWeight(.bold)

                        if let info = licenseManager.licenseInfo {
                            Text("Licensed to: \(info.organization)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            Text("License Type: \(info.tier.displayName)")
                                .font(.subheadline)
                                .foregroundColor(info.tier.color)
                        } else {
                            Text("Available Enterprise Features")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }

                    // Feature List
                    LazyVStack(spacing: 16) {
                        ForEach(EnterpriseFeature.allCases, id: \.self) { feature in
                            EnterpriseFeatureCard(
                                feature: feature,
                                isAvailable: licenseManager.hasFeatureAccess(feature)
                            )
                        }
                    }

                    if !licenseManager.isEnterpriseEnabled {
                        VStack(spacing: 16) {
                            Text("💡 Upgrade to Enterprise")
                                .font(.headline)
                                .foregroundColor(.primary)

                            Text("Contact your administrator or visit our website to purchase an Enterprise license and unlock these powerful features.")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(12)
                    }
                }
                .padding()
            }
            .navigationTitle("Enterprise Features")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Enterprise Feature Card

struct EnterpriseFeatureCard: View {
    let feature: EnterpriseFeature
    let isAvailable: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: feature.icon)
                .font(.title2)
                .foregroundColor(isAvailable ? .green : .gray)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(feature.rawValue)
                    .font(.headline)
                    .foregroundColor(.primary)

                Text(feature.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.leading)
            }

            Spacer()

            if isAvailable {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            } else {
                Image(systemName: "lock.circle")
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .background(isAvailable ? Color.green.opacity(0.1) : Color.gray.opacity(0.1))
        .cornerRadius(12)
    }
}

struct GitHubTokenHelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                Text("How to Create a GitHub Personal Access Token")
                    .font(NNGDesignSystem.typography.h2)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
                    Text("1. Go to GitHub Settings")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text("Visit: github.com → Settings → Developer settings → Personal access tokens → Tokens (classic)")
                        .font(NNGDesignSystem.typography.bodySmall)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        .padding(.leading)

                    Text("2. Generate New Token")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text("Click 'Generate new token (classic)' and give it a descriptive name")
                        .font(NNGDesignSystem.typography.bodySmall)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        .padding(.leading)

                    Text("3. Select Scopes")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Required permissions:")
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        Text("• repo (Full control of private repositories)")
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        Text("• user:email (Access user email addresses)")
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        Text("• read:user (Read user profile data)")
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }
                    .padding(.leading)

                    Text("4. Copy Your Token")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text("Copy the generated token and paste it in the settings above. Keep it secure!")
                        .font(NNGDesignSystem.typography.bodySmall)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        .padding(.leading)
                }

                Spacer()
            }
            .padding(NNGDesignSystem.spacing.xl)
            .navigationTitle("GitHub Token Help")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .frame(minWidth: 500, minHeight: 400)
    }
}

// Auto-Commit Settings Section
struct AutoCommitSettingsSection: View {
    @StateObject private var buildMonitor = BuildCommitMonitor.shared
    @StateObject private var autoUploader = AutoProjectUploader.shared
    @State private var showInstallWrappers = false

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
            HStack {
                ZStack {
                    PulsingView(color: .green, size: 32)
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.title2)
                        .foregroundColor(.green)
                }

                Text("Auto-Commit Configuration")
                    .font(NNGDesignSystem.typography.h2)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)
            }

            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
                // Feature description
                HStack(spacing: NNGDesignSystem.spacing.sm) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .glow(color: .green, radius: 5)

                    Text("Automatically commit after successful builds")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)
                }

                // Status indicators
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                    StatusRow(
                        icon: "hammer.circle.fill",
                        label: "Build Monitoring",
                        isActive: buildMonitor.isMonitoring,
                        color: .blue
                    )

                    ToggleStatusRow(
                        icon: "arrow.up.circle.fill",
                        label: "Auto Upload",
                        isOn: $autoUploader.autoUploadEnabled,
                        color: .green
                    )

                    ToggleStatusRow(
                        icon: "doc.badge.plus",
                        label: "Auto Commit",
                        isOn: $autoUploader.autoCommitEnabled,
                        color: .purple
                    )
                }
                .padding(NNGDesignSystem.spacing.md)
                .background(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                        .fill(.ultraThinMaterial)
                )

                // How it works
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
                    Text("How it works:")
                        .font(NNGDesignSystem.typography.h4)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    VStack(alignment: .leading, spacing: 4) {
                        BulletPoint(text: "Detects successful xcodebuild & swift build completions")
                        BulletPoint(text: "Automatically stages all changes (git add .)")
                        BulletPoint(text: "Creates descriptive commit with timestamp")
                        BulletPoint(text: "Pushes to GitHub if remote is configured")
                    }
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }

                // Install wrappers button
                Button {
                    installBuildWrappers()
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        Image(systemName: "arrow.down.circle.fill")
                        Text("Install Build Wrappers")
                    }
                }
                .buttonStyle(NNGPrimaryButton())
                .help("Install wrapper scripts for xcodebuild and swift build")

                // Recent builds
                if !buildMonitor.recentBuilds.isEmpty {
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                        Text("Recent Auto-Commits:")
                            .font(NNGDesignSystem.typography.h4)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        ForEach(buildMonitor.recentBuilds.prefix(3)) { build in
                            HStack(spacing: NNGDesignSystem.spacing.xs) {
                                Image(systemName: build.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(build.success ? .green : .red)
                                    .font(.caption)

                                Text(build.buildType.displayName)
                                    .font(NNGDesignSystem.typography.bodySmall)

                                if let hash = build.commitHash {
                                    Text("(\(hash))")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                }

                                Spacer()

                                Text(build.timestamp, style: .relative)
                                    .font(NNGDesignSystem.typography.bodySmall)
                                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
        }
        .padding(NNGDesignSystem.spacing.lg)
        .background(
            GlassmorphicBackground(color: .green)
                .cornerRadius(NNGDesignSystem.radius.lg)
        )
        .alert("Build Wrappers Installed", isPresented: $showInstallWrappers) {
            Button("OK") { }
        } message: {
            Text("""
            ✅ Build wrappers installed to ~/bin

            Use these commands:
            • xcodebuild-autocommit
            • swift-build-autocommit
            • swift-test-autocommit

            Or add aliases to your ~/.zshrc:
            alias xcodebuild='~/bin/xcodebuild-autocommit'
            """)
        }
    }

    private func installBuildWrappers() {
        do {
            try BuildHooks.shared.installWrappers()
            autoUploader.autoUploadEnabled = true
            autoUploader.autoCommitEnabled = true
            if !autoUploader.isMonitoring {
                autoUploader.startMonitoring()
            }
            showInstallWrappers = true
        } catch {
            // DEBUG: print("❌ Failed to install wrappers: \(error)")
        }
    }
}

struct StatusRow: View {
    let icon: String
    let label: String
    let isActive: Bool
    let color: Color

    var body: some View {
        HStack {
            ZStack {
                if isActive {
                    Circle()
                        .fill(color.opacity(0.2))
                        .frame(width: 20, height: 20)
                        .glow(color: color, radius: 5)
                }

                Image(systemName: icon)
                    .foregroundColor(isActive ? color : .gray)
                    .font(.caption)
            }

            Text(label)
                .font(NNGDesignSystem.typography.bodyDefault)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            Spacer()

            Text(isActive ? "Active" : "Inactive")
                .font(NNGDesignSystem.typography.bodySmall)
                .foregroundColor(isActive ? color : .gray)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill((isActive ? color : Color.gray).opacity(0.2))
                )
        }
    }
}

struct ToggleStatusRow: View {
    let icon: String
    let label: String
    @Binding var isOn: Bool
    let color: Color

    var body: some View {
        HStack {
            ZStack {
                if isOn {
                    Circle()
                        .fill(color.opacity(0.2))
                        .frame(width: 20, height: 20)
                        .glow(color: color, radius: 5)
                }

                Image(systemName: icon)
                    .foregroundColor(isOn ? color : .gray)
                    .font(.caption)
            }

            Text(label)
                .font(NNGDesignSystem.typography.bodyDefault)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            Spacer()

            Toggle("", isOn: $isOn)
                .toggleStyle(.switch)
                .labelsHidden()
                .tint(color)
        }
    }
}

struct BulletPoint: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•")
            Text(text)
        }
    }
}

// NSTextField wrapper that properly handles focus and input
struct NSTextFieldWrapper: NSViewRepresentable {
    @Binding var text: String
    let placeholder: String
    let onSubmit: () -> Void

    func makeNSView(context: Context) -> NSTextField {
        let textField = NSTextField()
        textField.placeholderString = placeholder
        textField.delegate = context.coordinator
        textField.isBordered = true
        textField.bezelStyle = .roundedBezel
        textField.font = NSFont.systemFont(ofSize: 13)

        // Ensure the text field is editable and accepts input
        textField.isEditable = true
        textField.isSelectable = true
        textField.refusesFirstResponder = false
        textField.allowsEditingTextAttributes = false
        textField.drawsBackground = true
        textField.backgroundColor = NSColor.textBackgroundColor

        // Ensure keyboard focus works
        textField.nextKeyView = nil

        return textField
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        nsView.stringValue = text

        // Try to make first responder on update
        if nsView.window?.firstResponder != nsView {
            DispatchQueue.main.async {
                NSApp.activate(ignoringOtherApps: true)
                nsView.window?.makeFirstResponder(nsView)
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, NSTextFieldDelegate {
        let parent: NSTextFieldWrapper

        init(_ parent: NSTextFieldWrapper) {
            self.parent = parent
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let textField = obj.object as? NSTextField else { return }
            parent.text = textField.stringValue
            // DEBUG: print("🔤 Text field changed: \(textField.stringValue.isEmpty ? "EMPTY" : "[\(textField.stringValue.count) chars]")")
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.insertNewline(_:)) {
                parent.onSubmit()
                return true
            }
            return false
        }
    }
}
