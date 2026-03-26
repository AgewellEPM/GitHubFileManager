import SwiftUI

// Project Card for displaying project information
struct ProjectCard: View {
    let project: ProjectItem
    @ObservedObject var projectManager: ProjectManager
    let onTap: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            NNGCard {
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                    // Header with status and priority
                    HStack {
                        StatusBadge(status: project.status)

                        Spacer()

                        PriorityBadge(priority: project.priority)
                    }

                    // Repository information
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                        Text(project.repository.name)
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        if let description = project.repository.description, !description.isEmpty {
                            Text(description)
                                .font(NNGDesignSystem.typography.bodySmall)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                .lineLimit(2)
                        }
                    }

                    // Assignment and date information
                    HStack {
                        if let assignedTo = project.checkedOutBy {
                            HStack(spacing: NNGDesignSystem.spacing.xs) {
                                Image(systemName: "person.fill")
                                    .font(.caption)
                                Text(assignedTo)
                                    .font(NNGDesignSystem.typography.bodySmall)
                            }
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        }

                        Spacer()

                        Text(relativeTime(project.lastUpdate))
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }

                    // Quick actions
                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        if project.canCheckOut {
                            QuickActionButton(
                                title: "Check Out",
                                icon: "arrow.down.circle",
                                color: .blue
                            ) {
                                projectManager.checkOutProject(project)
                            }
                        }

                        if project.canCheckIn {
                            QuickActionButton(
                                title: "Check In",
                                icon: "arrow.up.circle",
                                color: .green
                            ) {
                                projectManager.checkInProject(project)
                            }
                        }

                        // Kanban board button
                        QuickActionButton(
                            title: "Kanban",
                            icon: "square.grid.3x3",
                            color: .purple
                        ) {
                            NotificationCenter.default.post(
                                name: Notification.Name("NavigateToSprintKanban"),
                                object: nil
                            )
                        }

                        Spacer()

                        Button {
                            // Open in browser
                            if let url = URL(string: project.repository.htmlURL) {
                                NSWorkspace.shared.open(url)
                            }
                        } label: {
                            Image(systemName: "arrow.up.right.square")
                                .font(.title3)
                                .foregroundColor(NNGDesignSystem.colors.primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    private func relativeTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// Status Badge
struct StatusBadge: View {
    let status: ProjectItem.ProjectStatus

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.xs) {
            Image(systemName: status.icon)
                .font(.caption)

            Text(status.rawValue)
                .font(.system(size: 10, weight: .medium))
        }
        .foregroundColor(statusColor(status.color))
        .padding(.horizontal, NNGDesignSystem.spacing.sm)
        .padding(.vertical, NNGDesignSystem.spacing.xs)
        .background(
            Capsule()
                .fill(statusColor(status.color).opacity(0.15))
                .overlay(
                    Capsule()
                        .stroke(statusColor(status.color).opacity(0.3), lineWidth: 1)
                )
        )
    }

    private func statusColor(_ colorString: String) -> Color {
        switch colorString {
        case "green": return .green
        case "blue": return .blue
        case "orange": return .orange
        case "purple": return .purple
        case "red": return .red
        default: return .gray
        }
    }
}

// Priority Badge
struct PriorityBadge: View {
    let priority: ProjectItem.Priority

    var body: some View {
        Text(priority.rawValue)
            .font(.system(size: 9, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, NNGDesignSystem.spacing.sm)
            .padding(.vertical, 2)
            .background(
                Capsule()
                    .fill(priorityColor(priority.color))
            )
    }

    private func priorityColor(_ colorString: String) -> Color {
        switch colorString {
        case "green": return .green
        case "yellow": return .yellow
        case "orange": return .orange
        case "red": return .red
        default: return .gray
        }
    }
}

// Quick Action Button
struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: NNGDesignSystem.spacing.xs) {
                Image(systemName: icon)
                    .font(.caption)
                Text(title)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundColor(color)
            .padding(.horizontal, NNGDesignSystem.spacing.sm)
            .padding(.vertical, NNGDesignSystem.spacing.xs)
            .background(
                Capsule()
                    .fill(color.opacity(0.15))
                    .overlay(
                        Capsule()
                            .stroke(color.opacity(0.3), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// Project Detail Sheet
struct ProjectDetailSheet: View {
    let project: ProjectItem
    @ObservedObject var projectManager: ProjectManager
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var gitHubService: GitHubServiceManager

    @State private var notes = ""
    @State private var selectedTab: DetailTab = .files
    @State private var showingUpload = false
    @State private var selectedFile: GitHubFile?

    enum DetailTab: String, CaseIterable {
        case files = "Files"
        case overview = "Overview"
        case commits = "Commits"
        case settings = "Settings"

        var icon: String {
            switch self {
            case .overview: return "info.circle"
            case .files: return "folder"
            case .commits: return "clock.arrow.circlepath"
            case .settings: return "gearshape"
            }
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Tab selector
                HStack(spacing: NNGDesignSystem.spacing.xl) {
                    ForEach(DetailTab.allCases, id: \.self) { tab in
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedTab = tab
                            }
                        } label: {
                            HStack(spacing: NNGDesignSystem.spacing.sm) {
                                Image(systemName: tab.icon)
                                Text(tab.rawValue)
                            }
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(selectedTab == tab ? NNGDesignSystem.colors.primary : NNGDesignSystem.colors.textSecondary)
                            .padding(.horizontal, NNGDesignSystem.spacing.lg)
                            .padding(.vertical, NNGDesignSystem.spacing.sm)
                            .background(
                                RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                    .fill(selectedTab == tab ? NNGDesignSystem.colors.primary.opacity(0.1) : Color.clear)
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()
                }
                .padding(.horizontal, NNGDesignSystem.spacing.xl)
                .padding(.bottom, NNGDesignSystem.spacing.lg)

                // Content based on selected tab
                switch selectedTab {
                case .files:
                    EnhancedFileBrowserView(
                        repository: project.repository,
                        showingUpload: $showingUpload,
                        selectedFile: $selectedFile
                    )

                case .overview:
                    ProjectOverviewView(project: project, projectManager: projectManager, notes: $notes, dismiss: dismiss)

                case .commits:
                    CommitsView(repository: project.repository)

                case .settings:
                    ProjectSettingsView(project: project, projectManager: projectManager)
                }
            }
            .navigationTitle("Project Details")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            notes = ""
        }
    }
}

// Project Overview View
struct ProjectOverviewView: View {
    let project: ProjectItem
    @ObservedObject var projectManager: ProjectManager
    @Binding var notes: String
    let dismiss: DismissAction

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xl) {
                // Repository Header
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                    Text(project.repository.name)
                        .font(NNGDesignSystem.typography.h1)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text(project.repository.fullName)
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)

                    if let description = project.repository.description, !description.isEmpty {
                        Text(description)
                            .font(NNGDesignSystem.typography.bodyLarge)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)
                    }
                }

                // Current Status
                NNGCard {
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                        Text("Current Status")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        HStack {
                            StatusBadge(status: project.status)
                            Spacer()
                            PriorityBadge(priority: project.priority)
                        }

                        if let checkedOutBy = project.checkedOutBy {
                            HStack {
                                Image(systemName: "person.fill")
                                Text("Checked out by: \(checkedOutBy)")
                                    .font(NNGDesignSystem.typography.bodyDefault)
                            }
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        }
                    }
                }

                // Actions
                NNGCard {
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                        Text("Actions")
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        VStack(spacing: NNGDesignSystem.spacing.sm) {
                            if project.canCheckOut {
                                Button {
                                    projectManager.checkOutProject(project)
                                    dismiss()
                                } label: {
                                    HStack {
                                        Image(systemName: "arrow.down.circle")
                                        Text("Check Out Project")
                                    }
                                }
                                .buttonStyle(NNGPrimaryButton())
                            }

                            if project.canCheckIn {
                                Button {
                                    projectManager.checkInProject(project, notes: notes)
                                    dismiss()
                                } label: {
                                    HStack {
                                        Image(systemName: "arrow.up.circle")
                                        Text("Check In Project")
                                    }
                                }
                                .buttonStyle(NNGPrimaryButton())
                            }

                            Button {
                                if let url = URL(string: project.repository.htmlURL) {
                                    NSWorkspace.shared.open(url)
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "arrow.up.right.square")
                                    Text("Open in GitHub")
                                }
                            }
                            .buttonStyle(NNGSecondaryButton())
                        }
                    }
                }
            }
            .padding(NNGDesignSystem.spacing.xl)
        }
    }
}

// Activity Log View
struct ActivityLogView: View {
    let project: ProjectItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xl) {
                Text("Project Activity")
                    .font(NNGDesignSystem.typography.h1)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                NNGCard {
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                        ActivityRow(
                            icon: "clock",
                            title: "Last Updated",
                            description: relativeTime(project.lastUpdate),
                            color: .blue
                        )

                        if let checkedOutDate = project.checkedOutDate {
                            ActivityRow(
                                icon: "arrow.down.circle",
                                title: "Checked Out",
                                description: relativeTime(checkedOutDate),
                                color: .orange
                            )
                        }

                        ActivityRow(
                            icon: project.status.icon,
                            title: "Current Status",
                            description: project.status.rawValue,
                            color: statusColor(project.status.color)
                        )

                        if let assignedTo = project.checkedOutBy {
                            ActivityRow(
                                icon: "person.fill",
                                title: "Assigned To",
                                description: assignedTo,
                                color: .green
                            )
                        }

                        if !project.notes.isEmpty {
                            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                                HStack {
                                    Image(systemName: "note.text")
                                        .foregroundColor(.purple)
                                    Text("Notes")
                                        .font(NNGDesignSystem.typography.bodyDefault)
                                        .foregroundColor(NNGDesignSystem.colors.textPrimary)
                                }

                                Text(project.notes)
                                    .font(NNGDesignSystem.typography.bodySmall)
                                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                                    .padding(NNGDesignSystem.spacing.sm)
                                    .background(
                                        RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                                            .fill(NNGDesignSystem.colors.textSecondary.opacity(0.1))
                                    )
                            }
                        }
                    }
                }
            }
            .padding(NNGDesignSystem.spacing.xl)
        }
    }

    private func relativeTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private func statusColor(_ colorString: String) -> Color {
        switch colorString {
        case "green": return .green
        case "blue": return .blue
        case "orange": return .orange
        case "purple": return .purple
        case "red": return .red
        default: return .gray
        }
    }
}

// Activity Row
struct ActivityRow: View {
    let icon: String
    let title: String
    let description: String
    let color: Color

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.lg) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Text(description)
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
            }

            Spacer()
        }
    }
}