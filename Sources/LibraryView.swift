import SwiftUI

struct LibraryView: View {
    @StateObject private var librarySystem = LibrarySystem.shared
    @StateObject private var database = LibraryDatabase.shared
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @State private var selectedCheckout: ActiveCheckout?
    @State private var showingCheckInDialog = false
    @State private var showingDashboard = false
    @State private var checkInMessage = ""
    @State private var searchText = ""
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var showingTransferAnimation = false
    @State private var transferFileName = ""
    @State private var isCheckingOut = true
    @State private var showingCommitHistory = false
    @State private var selectedTab = 0  // 0 = Available, 1 = Checked Out

    var filteredCheckouts: [ActiveCheckout] {
        if searchText.isEmpty {
            return database.activeCheckouts
        }
        return database.activeCheckouts.filter {
            $0.repositoryName.localizedCaseInsensitiveContains(searchText) ||
            $0.checkedOutBy.localizedCaseInsensitiveContains(searchText)
        }
    }

    var availableRepositories: [Repository] {
        let checkedOutNames = Set(database.activeCheckouts.map { $0.repositoryFullName })
        let allRepos = gitHubService.repositories

        if searchText.isEmpty {
            return allRepos.filter { !checkedOutNames.contains($0.fullName) }
        } else {
            return allRepos.filter { repo in
                !checkedOutNames.contains(repo.fullName) &&
                (repo.name.localizedCaseInsensitiveContains(searchText) ||
                 repo.fullName.localizedCaseInsensitiveContains(searchText))
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "building.columns.fill")
                    .font(.title2)
                    .foregroundColor(.blue)

                Text("Project Library")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                // Dashboard button
                Button {
                    showingDashboard = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chart.bar.fill")
                        Text("Dashboard")
                    }
                    .font(.system(size: 14))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.blue)
                    )
                }
                .buttonStyle(.plain)

                // Status indicator
                HStack(spacing: 8) {
                    Circle()
                        .fill(database.activeCheckouts.isEmpty ? Color.gray : Color.green)
                        .frame(width: 8, height: 8)
                    Text("\(database.activeCheckouts.count) Active")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color.black.opacity(0.3))

            // Tab selector
            HStack(spacing: 0) {
                Button {
                    selectedTab = 0
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.down")
                        Text("Available (\(availableRepositories.count))")
                    }
                    .font(.system(size: 14, weight: selectedTab == 0 ? .semibold : .regular))
                    .foregroundColor(selectedTab == 0 ? .white : .gray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(selectedTab == 0 ? Color.blue.opacity(0.3) : Color.clear)
                }
                .buttonStyle(.plain)

                Button {
                    selectedTab = 1
                } label: {
                    HStack {
                        Image(systemName: "checkmark.square")
                        Text("Checked Out (\(database.activeCheckouts.count))")
                    }
                    .font(.system(size: 14, weight: selectedTab == 1 ? .semibold : .regular))
                    .foregroundColor(selectedTab == 1 ? .white : .gray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(selectedTab == 1 ? Color.blue.opacity(0.3) : Color.clear)
                }
                .buttonStyle(.plain)
            }
            .background(Color.black.opacity(0.2))

            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search projects...", text: $searchText)
                    .textFieldStyle(PlainTextFieldStyle())
            }
            .padding(8)
            .background(Color.gray.opacity(0.2))
            .cornerRadius(8)
            .padding(.horizontal)
            .padding(.vertical, 8)

            // Project list
            ScrollView {
                LazyVStack(spacing: 12) {
                    if selectedTab == 0 {
                        // Available projects
                        if availableRepositories.isEmpty {
                            VStack(spacing: 20) {
                                Image(systemName: "tray")
                                    .font(.system(size: 60))
                                    .foregroundColor(.gray)

                                Text("No Available Projects")
                                    .font(.title2)
                                    .fontWeight(.bold)

                                Text("All projects are currently checked out")
                                    .font(.body)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 100)
                        } else {
                            ForEach(availableRepositories) { repository in
                                AvailableProjectCard(
                                    repository: repository,
                                    onCheckOut: { checkOutRepository(repository) }
                                )
                            }
                        }
                    } else {
                        // Checked out projects
                        if filteredCheckouts.isEmpty {
                            EmptyLibraryView()
                                .padding(.top, 100)
                        } else {
                            ForEach(filteredCheckouts) { checkout in
                                ActiveCheckoutCardView(
                                    checkout: checkout,
                                    onCheckIn: { performCheckInForActiveCheckout(checkout) },
                                    onOpenInFinder: { openInFinder(checkout) },
                                    onOpenInXcode: { openInXcode(checkout) },
                                onLockToggle: { toggleLock(checkout) },
                                onViewHistory: {
                                    selectedCheckout = checkout
                                    showingCommitHistory = true
                                }
                            )
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .background(Color.black)
        .sheet(isPresented: $showingCheckInDialog) {
            CheckInDialog(
                checkout: selectedCheckout,
                message: $checkInMessage,
                onCheckIn: performCheckIn,
                onCancel: { showingCheckInDialog = false }
            )
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
        .overlay(
            ZStack {
                if showingTransferAnimation {
                    MultiFileTransferAnimation(
                        isCheckingOut: isCheckingOut,
                        fileCount: isCheckingOut ? 10 : 5,
                        isAnimating: $showingTransferAnimation
                    )
                }
            }
        )
        .sheet(isPresented: $showingDashboard) {
            LibraryDashboardView()
                .frame(minWidth: 900, minHeight: 700)
        }
        .sheet(isPresented: $showingCommitHistory) {
            if let checkout = selectedCheckout {
                GitCommitHistoryView(
                    repositoryPath: checkout.localPath,
                    repositoryName: checkout.repositoryName
                )
            }
        }
    }

    private func performCheckInForActiveCheckout(_ checkout: ActiveCheckout) {
        selectedCheckout = checkout
        checkInMessage = ""
        showingCheckInDialog = true
    }

    private func openInFinder(_ checkout: ActiveCheckout) {
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: checkout.localPath.path)
    }

    private func openInXcode(_ checkout: ActiveCheckout) {
        let fileManager = FileManager.default
        do {
            let contents = try fileManager.contentsOfDirectory(at: checkout.localPath, includingPropertiesForKeys: nil)
            if let workspace = contents.first(where: { $0.pathExtension == "xcworkspace" }) {
                NSWorkspace.shared.open(workspace)
            } else if let project = contents.first(where: { $0.pathExtension == "xcodeproj" }) {
                NSWorkspace.shared.open(project)
            } else {
                NSWorkspace.shared.open([checkout.localPath], withApplicationAt: URL(fileURLWithPath: "/Applications/Xcode.app"), configuration: NSWorkspace.OpenConfiguration())
            }
        } catch {
            // DEBUG: print("Error opening in Xcode: \(error)")
        }
    }

    private func toggleLock(_ checkout: ActiveCheckout) {
        let userName = NSUserName()
        if checkout.isLocked {
            // Unlock - would need to add unlock method to database
            // DEBUG: print("Unlocking project")
        } else {
            let result = database.lockForEditing(checkout: checkout, user: userName)
            if case .failure(let error) = result {
                errorMessage = error.localizedDescription
                showingError = true
            }
        }
    }

    private func checkIn(_ checkout: ProjectCheckout) {
        // Legacy support - convert to ActiveCheckout
        if let activeCheckout = database.activeCheckouts.first(where: { $0.repositoryFullName == checkout.repositoryFullName }) {
            selectedCheckout = activeCheckout
        }
        checkInMessage = ""
        showingCheckInDialog = true
    }

    private func performCheckIn() {
        guard let checkout = selectedCheckout else { return }
        showingCheckInDialog = false

        // Show transfer animation
        transferFileName = checkout.repositoryName
        isCheckingOut = false
        showingTransferAnimation = true

        // Delay actual check-in to show animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            appState.setLoading("Checking in \(checkout.repositoryName)...", canCancel: false)

            // Use the database check-in system
            let userName = NSUserName()
            let result = database.checkIn(checkout: checkout, user: userName, notes: checkInMessage)

            DispatchQueue.main.async {
                appState.clearLoading()

                switch result {
                case .success:
                    appState.setSuccess("Successfully checked in \(checkout.repositoryName)")
                case .failure(let error):
                    errorMessage = error.localizedDescription
                    showingError = true
                }
            }
        }
    }

    private func sync(_ checkout: ProjectCheckout) {
        appState.setLoading("Syncing \(checkout.repositoryName)...", canCancel: false)

        librarySystem.syncProject(checkout) { result in
            DispatchQueue.main.async {
                appState.clearLoading()

                switch result {
                case .success:
                    // Success feedback
                    break
                case .failure(let error):
                    errorMessage = error.localizedDescription
                    showingError = true
                }
            }
        }
    }

    private func deleteLocalCopy(_ checkout: ProjectCheckout) {
        appState.setLoading("Deleting local copy...", canCancel: false)

        librarySystem.deleteLocalCopy(checkout) { result in
            DispatchQueue.main.async {
                appState.clearLoading()

                switch result {
                case .success:
                    // Success feedback
                    break
                case .failure(let error):
                    errorMessage = error.localizedDescription
                    showingError = true
                }
            }
        }
    }

    private func checkOutRepository(_ repository: Repository) {
        // Show transfer animation
        transferFileName = repository.name
        isCheckingOut = true
        showingTransferAnimation = true

        // Perform checkout after animation starts
        let workItem = DispatchWorkItem {
            appState.setLoading("Checking out \(repository.name)...", canCancel: false)

            let userName = NSUserName()
            let userEmail: String? = nil // GitHubServiceManager doesn't have currentUser yet

            let result = database.checkOut(
                repository: repository,
                user: userName,
                userEmail: userEmail,
                duration: 7 * 24 * 60 * 60 // 7 days default
            )

            appState.clearLoading()

            switch result {
            case .success(let checkout):
                appState.setSuccess("Successfully checked out \(repository.name)")

                // TODO: Clone repository to local path
                // gitHubService.cloneRepository(repository, to: checkout.localPath) { cloneResult in
                //     switch cloneResult {
                //     case .success:
                //         print("Repository cloned successfully")
                //     case .failure(let error):
                //         print("Failed to clone repository: \(error)")
                //     }
                // }

                // Use secure git operations to prevent command injection
                let cloneWorkItem = DispatchWorkItem {
                    let secureGit = SecureGitOperations()
                    let auditLogger = SecurityAuditLogger()

                    do {
                        // Log the checkout attempt
                        auditLogger.logSecurityEvent("Repository checkout initiated for: \(repository.name) by user: \(userName)")

                        // Securely clone the repository with validation
                        try secureGit.cloneRepository(from: repository.htmlURL, to: checkout.localPath)

                        // DEBUG: print("Repository cloned successfully to \(checkout.localPath)")
                        auditLogger.logSecurityEvent("Repository checkout successful for: \(repository.name)")
                    } catch SecurityError.invalidGitHubURL {
                        // DEBUG: print("Security: Invalid GitHub URL detected")
                        auditLogger.logSecurityViolation("Invalid GitHub URL: \(repository.htmlURL)")
                    } catch SecurityError.commandInjection {
                        // DEBUG: print("Security: Command injection attempt blocked")
                        auditLogger.logSecurityViolation("Command injection attempt in URL: \(repository.htmlURL)")
                    } catch SecurityError.pathTraversal {
                        // DEBUG: print("Security: Path traversal attempt blocked")
                        auditLogger.logSecurityViolation("Path traversal attempt for path: \(checkout.localPath)")
                    } catch {
                        // DEBUG: print("Error cloning repository: \(error)")
                        auditLogger.logSecurityEvent("Repository checkout failed: \(error.localizedDescription)", severity: "ERROR")
                    }
                }
                DispatchQueue.global(qos: .userInitiated).async(execute: cloneWorkItem)
            case .failure(let error):
                errorMessage = error.localizedDescription
                showingError = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: workItem)
    }
}

struct CheckoutCard: View {
    let checkout: ProjectCheckout
    let onCheckIn: () -> Void
    let onSync: () -> Void
    let onOpenInFinder: () -> Void
    let onOpenInXcode: () -> Void
    let onDelete: () -> Void

    @State private var isHovered = false

    var statusColor: Color {
        switch checkout.status {
        case .available:
            return .green
        case .checkedOut:
            return .blue
        case .lockedForEditing:
            return .orange
        case .pendingSync:
            return .yellow
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(checkout.repositoryName)
                        .font(.headline)
                        .foregroundColor(.white)

                    Text(checkout.repositoryFullName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Status badge
                Label(checkout.status.rawValue, systemImage: statusIcon)
                    .font(.caption)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(statusColor.opacity(0.2))
                    .foregroundColor(statusColor)
                    .cornerRadius(12)
            }

            // Info row
            HStack(spacing: 20) {
                Label(checkout.userName, systemImage: "person.fill")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Label(formatDate(checkout.checkoutDate), systemImage: "calendar")
                    .font(.caption)
                    .foregroundColor(.secondary)

                if checkout.hasLocalChanges {
                    HStack(spacing: 4) {
                        if checkout.filesModified > 0 {
                            Label("\(checkout.filesModified)", systemImage: "pencil.circle.fill")
                                .foregroundColor(.orange)
                        }
                        if checkout.filesAdded > 0 {
                            Label("\(checkout.filesAdded)", systemImage: "plus.circle.fill")
                                .foregroundColor(.green)
                        }
                        if checkout.filesDeleted > 0 {
                            Label("\(checkout.filesDeleted)", systemImage: "minus.circle.fill")
                                .foregroundColor(.red)
                        }
                    }
                    .font(.caption)
                }

                Spacer()
            }

            // Action buttons
            HStack(spacing: 8) {
                if checkout.status == .checkedOut || checkout.status == .pendingSync {
                    Button(action: onCheckIn) {
                        Label("Check In", systemImage: "arrow.up.square")
                            .font(.caption)
                    }
                    .buttonStyle(LibraryButtonStyle(color: .green))
                }

                if checkout.hasLocalChanges {
                    Button(action: onSync) {
                        Label("Sync", systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption)
                    }
                    .buttonStyle(LibraryButtonStyle(color: .blue))
                }

                Button(action: onOpenInFinder) {
                    Label("Finder", systemImage: "folder")
                        .font(.caption)
                }
                .buttonStyle(LibraryButtonStyle(color: .gray))

                Button(action: onOpenInXcode) {
                    Label("Xcode", systemImage: "hammer")
                        .font(.caption)
                }
                .buttonStyle(LibraryButtonStyle(color: .indigo))

                Spacer()

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                }
                .buttonStyle(LibraryButtonStyle(color: .red))
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(isHovered ? 0.3 : 0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(statusColor.opacity(0.3), lineWidth: 1)
                )
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }

    private var statusIcon: String {
        switch checkout.status {
        case .available:
            return "checkmark.circle.fill"
        case .checkedOut:
            return "lock.open.fill"
        case .lockedForEditing:
            return "lock.fill"
        case .pendingSync:
            return "arrow.triangle.2.circlepath"
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

struct CheckInDialog: View {
    let checkout: ActiveCheckout?
    @Binding var message: String
    let onCheckIn: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Text("Check In Project")
                .font(.title2)
                .fontWeight(.bold)

            if let checkout = checkout {
                VStack(alignment: .leading, spacing: 8) {
                    Text(checkout.repositoryName)
                        .font(.headline)
                    Text(checkout.repositoryFullName)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    HStack {
                        Label("Checked out: \(formatDate(checkout.checkoutDate))", systemImage: "calendar")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Commit Message")
                    .font(.headline)
                TextEditor(text: $message)
                    .font(.system(.body, design: .monospaced))
                    .frame(minHeight: 100)
                    .padding(8)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
            }

            HStack(spacing: 12) {
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.escape)

                Button("Check In", action: onCheckIn)
                    .keyboardShortcut(.return)
                    .disabled(message.isEmpty)
            }
        }
        .frame(width: 400)
        .padding()
        .background(Color.black)
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

struct ActiveCheckoutCardView: View {
    let checkout: ActiveCheckout
    let onCheckIn: () -> Void
    let onOpenInFinder: () -> Void
    let onOpenInXcode: () -> Void
    let onLockToggle: () -> Void
    let onViewHistory: () -> Void

    @State private var isHovered = false

    private var isOverdue: Bool {
        if let returnDate = checkout.expectedReturnDate {
            return Date() > returnDate
        }
        return false
    }

    private var daysRemaining: Int {
        if let returnDate = checkout.expectedReturnDate {
            let days = Calendar.current.dateComponents([.day], from: Date(), to: returnDate).day ?? 0
            return max(0, days)
        }
        return 0
    }

    private var statusColor: Color {
        if isOverdue {
            return .red
        } else if checkout.isLocked {
            return .orange
        } else if daysRemaining < 2 {
            return .yellow
        } else {
            return .green
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(checkout.repositoryName)
                        .font(.headline)
                        .foregroundColor(.white)

                    Text(checkout.repositoryFullName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Status indicators
                VStack(alignment: .trailing, spacing: 4) {
                    if checkout.isLocked {
                        Label("Locked", systemImage: "lock.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }

                    if isOverdue {
                        Label("OVERDUE", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.red)
                            .cornerRadius(4)
                    } else {
                        Label("\(daysRemaining) days left", systemImage: "calendar")
                            .font(.caption)
                            .foregroundColor(statusColor)
                    }
                }
            }

            // Info row
            HStack(spacing: 20) {
                Label(checkout.checkedOutBy == NSUserName() ? "You" : checkout.checkedOutBy, systemImage: "person.fill")
                    .font(.caption)
                    .foregroundColor(.blue)

                Label(formatDate(checkout.checkoutDate), systemImage: "calendar")
                    .font(.caption)
                    .foregroundColor(.secondary)

                if checkout.filesModified > 0 || checkout.filesAdded > 0 || checkout.filesDeleted > 0 {
                    HStack(spacing: 4) {
                        if checkout.filesModified > 0 {
                            Label("\(checkout.filesModified)", systemImage: "pencil.circle.fill")
                                .foregroundColor(.orange)
                        }
                        if checkout.filesAdded > 0 {
                            Label("\(checkout.filesAdded)", systemImage: "plus.circle.fill")
                                .foregroundColor(.green)
                        }
                        if checkout.filesDeleted > 0 {
                            Label("\(checkout.filesDeleted)", systemImage: "minus.circle.fill")
                                .foregroundColor(.red)
                        }
                    }
                    .font(.caption)
                }

                Spacer()
            }

            // Action buttons
            HStack(spacing: 8) {
                if checkout.checkedOutBy == NSUserName() {
                    Button(action: onCheckIn) {
                        Label("Check In", systemImage: "arrow.up.square")
                            .font(.caption)
                    }
                    .buttonStyle(LibraryButtonStyle(color: .green))

                    Button(action: onLockToggle) {
                        Label(checkout.isLocked ? "Unlock" : "Lock", systemImage: checkout.isLocked ? "lock.open" : "lock")
                            .font(.caption)
                    }
                    .buttonStyle(LibraryButtonStyle(color: .orange))
                }

                Button(action: onOpenInFinder) {
                    Label("Finder", systemImage: "folder")
                        .font(.caption)
                }
                .buttonStyle(LibraryButtonStyle(color: .gray))

                Button(action: onOpenInXcode) {
                    Label("Xcode", systemImage: "hammer")
                        .font(.caption)
                }
                .buttonStyle(LibraryButtonStyle(color: .indigo))

                Button(action: onViewHistory) {
                    Label("History", systemImage: "clock.arrow.circlepath")
                        .font(.caption)
                }
                .buttonStyle(LibraryButtonStyle(color: .blue))

                Spacer()

                // Device info
                Text(checkout.deviceName)
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(isHovered ? 0.3 : 0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(statusColor.opacity(0.3), lineWidth: 1)
                )
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

struct EmptyLibraryView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "building.columns")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No Projects Checked Out")
                .font(.title2)
                .fontWeight(.bold)

            Text("Check out a repository from the main list to start working locally")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: 400)
    }
}

struct LibraryButtonStyle: ButtonStyle {
    let color: Color
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(color.opacity(configuration.isPressed ? 0.3 : (isHovered ? 0.2 : 0.1)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(color.opacity(0.5), lineWidth: 1)
                    )
            )
            .foregroundColor(color)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

struct AvailableProjectCard: View {
    let repository: Repository
    let onCheckOut: () -> Void
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 16) {
            // Repository icon
            Image(systemName: repository.isPrivate ? "lock.fill" : "folder.fill")
                .font(.title2)
                .foregroundColor(repository.isPrivate ? .orange : .blue)
                .frame(width: 40)

            // Repository info
            VStack(alignment: .leading, spacing: 4) {
                Text(repository.name)
                    .font(.headline)
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(repository.fullName)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                HStack(spacing: 12) {
                    if let language = repository.language {
                        Label(language, systemImage: "chevron.left.chevron.right")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }

                    Label("\(repository.stargazersCount)", systemImage: "star.fill")
                        .font(.caption)
                        .foregroundColor(.yellow)

                    if !repository.updatedAt.isEmpty {
                        Label(repository.updatedAt, systemImage: "clock")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
            }

            Spacer()

            // Check Out button
            Button(action: onCheckOut) {
                HStack(spacing: 6) {
                    Image(systemName: "square.and.arrow.down")
                    Text("Check Out")
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.green)
                )
            }
            .buttonStyle(.plain)
            .disabled(false) // Could add logic to disable based on user permissions
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(isHovered ? 0.3 : 0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                )
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}