import SwiftUI

// Project Dashboard following NN/g design principles
struct ProjectDashboardView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var gitHubService: GitHubServiceManager
    @StateObject private var projectManager = ProjectManager()

    @State private var selectedTab: DashboardTab = .overview
    @State private var showingAddProject = false
    @State private var selectedProject: ProjectItem?
    @State private var showingProjectDetail = false

    enum DashboardTab: String, CaseIterable {
        case overview = "Overview"
        case myProjects = "My Projects"
        case available = "Available"
        case allProjects = "All Projects"
        case appLibrary = "App Library"

        var icon: String {
            switch self {
            case .overview: return "chart.bar.fill"
            case .myProjects: return "person.fill"
            case .available: return "checkmark.circle"
            case .allProjects: return "list.bullet"
            case .appLibrary: return "books.vertical.fill"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Tab navigation
            TabNavigationView(selectedTab: $selectedTab)

            // Main content
            ScrollView {
                VStack(spacing: NNGDesignSystem.spacing.xl) {
                    switch selectedTab {
                    case .overview:
                        OverviewSection(projectManager: projectManager)
                    case .myProjects:
                        MyProjectsSection(projectManager: projectManager, selectedProject: $selectedProject)
                    case .available:
                        AvailableProjectsSection(projectManager: projectManager, selectedProject: $selectedProject)
                    case .allProjects:
                        AllProjectsSection(projectManager: projectManager, selectedProject: $selectedProject)
                    case .appLibrary:
                        AppLibraryDashboard()
                    }
                }
                .padding(NNGDesignSystem.spacing.xl)
            }
        }
        .onAppear {
            // DEBUG: print("📱 ProjectDashboardView appeared")
            // DEBUG: print("🔑 Is authenticated: \(gitHubService.isAuthenticated)")
            // DEBUG: print("👤 User: \(gitHubService.user?.login ?? "none")")

            // Force refresh repositories if authenticated but empty
            if gitHubService.isAuthenticated && gitHubService.repositories.isEmpty {
                // DEBUG: print("🔄 Forcing repository refresh...")
                gitHubService.fetchRepositories { success in
                    DispatchQueue.main.async {
                        // DEBUG: print("📦 Refresh result: \(success)")
                        loadRepositoriesAsProjects()
                    }
                }
            } else {
                loadRepositoriesAsProjects()
            }
        }
        .sheet(item: $selectedProject) { project in
            ProjectDetailSheet(project: project, projectManager: projectManager)
        }
    }

    private func loadRepositoriesAsProjects() {
        // DEBUG: print("🔄 Loading repositories as projects...")
        // DEBUG: print("📦 GitHubService has \(gitHubService.repositories.count) repositories")

        // Convert existing repositories to projects if needed
        for repository in gitHubService.repositories {
            if !projectManager.projects.contains(where: { $0.repository.id == repository.id }) {
                // DEBUG: print("➕ Adding repository: \(repository.name)")
                projectManager.addRepository(repository: repository)
            }
        }

        // DEBUG: print("📊 ProjectManager now has \(projectManager.projects.count) projects")
    }
}

// Tab Navigation
struct TabNavigationView: View {
    @Binding var selectedTab: ProjectDashboardView.DashboardTab
    @EnvironmentObject var gitHubService: GitHubServiceManager

    var body: some View {
        NNGCard {
            HStack(spacing: NNGDesignSystem.spacing.lg) {
                ForEach(ProjectDashboardView.DashboardTab.allCases, id: \.self) { tab in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedTab = tab
                        }
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: tab.icon)
                                .font(.title3)
                            Text(tab.rawValue)
                                .font(NNGDesignSystem.typography.bodyDefault)
                        }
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

                // Refresh button
                Button {
                    // DEBUG: print("🔄 Manual refresh triggered")
                    gitHubService.fetchRepositories { success in
                        // DEBUG: print("📦 Manual refresh result: \(success)")
                    }
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.xs) {
                        Image(systemName: "arrow.clockwise")
                        Text("Refresh")
                    }
                }
                .buttonStyle(NNGSecondaryButton())
            }
        }
        .padding(.horizontal, NNGDesignSystem.spacing.xl)
        .padding(.top, NNGDesignSystem.spacing.lg)
    }
}

// Overview Section
struct OverviewSection: View {
    @ObservedObject var projectManager: ProjectManager

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xl) {
            Text("Project Overview")
                .font(NNGDesignSystem.typography.h1)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            // Status Summary Cards
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: NNGDesignSystem.spacing.lg) {
                StatusSummaryCard(
                    title: "Available",
                    count: projectManager.availableProjects.count,
                    color: .green,
                    icon: "checkmark.circle"
                )

                StatusSummaryCard(
                    title: "In Progress",
                    count: projectManager.projects(with: .inProgress).count,
                    color: .orange,
                    icon: "gearshape"
                )

                StatusSummaryCard(
                    title: "My Projects",
                    count: projectManager.myProjects.count,
                    color: .blue,
                    icon: "person.fill"
                )
            }

            // Recent Activity
            RecentActivitySection(projectManager: projectManager)
        }
    }
}

// Status Summary Card
struct StatusSummaryCard: View {
    let title: String
    let count: Int
    let color: Color
    let icon: String

    var body: some View {
        NNGCard {
            VStack(spacing: NNGDesignSystem.spacing.sm) {
                HStack {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundColor(color)

                    Spacer()

                    Text("\(count)")
                        .font(NNGDesignSystem.typography.h1)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)
                }

                HStack {
                    Text(title)
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)

                    Spacer()
                }
            }
        }
    }
}

// Recent Activity Section
struct RecentActivitySection: View {
    @ObservedObject var projectManager: ProjectManager

    var recentProjects: [ProjectItem] {
        projectManager.projects
            .sorted { $0.lastUpdate > $1.lastUpdate }
            .prefix(5)
            .map { $0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
            Text("Recent Activity")
                .font(NNGDesignSystem.typography.h2)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            NNGCard {
                VStack(spacing: NNGDesignSystem.spacing.sm) {
                    ForEach(recentProjects) { project in
                        RecentActivityRow(project: project)

                        if project.id != recentProjects.last?.id {
                            Divider()
                                .background(NNGDesignSystem.colors.textSecondary.opacity(0.2))
                        }
                    }
                }
            }
        }
    }
}

// Recent Activity Row
struct RecentActivityRow: View {
    let project: ProjectItem

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.lg) {
            Image(systemName: project.status.icon)
                .foregroundColor(statusColor(project.status.color))
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(project.repository.name)
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Text(project.status.rawValue)
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
            }

            Spacer()

            Text(relativeTime(project.lastUpdate))
                .font(NNGDesignSystem.typography.bodySmall)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
        }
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

    private func relativeTime(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// My Projects Section
struct MyProjectsSection: View {
    @ObservedObject var projectManager: ProjectManager
    @Binding var selectedProject: ProjectItem?

    var body: some View {
        ProjectListSection(
            title: "My Projects",
            projects: projectManager.myProjects,
            selectedProject: $selectedProject,
            projectManager: projectManager
        )
    }
}

// Available Projects Section
struct AvailableProjectsSection: View {
    @ObservedObject var projectManager: ProjectManager
    @Binding var selectedProject: ProjectItem?

    var body: some View {
        ProjectListSection(
            title: "Available Projects",
            projects: projectManager.availableProjects,
            selectedProject: $selectedProject,
            projectManager: projectManager
        )
    }
}

// All Projects Section
struct AllProjectsSection: View {
    @ObservedObject var projectManager: ProjectManager
    @Binding var selectedProject: ProjectItem?

    var body: some View {
        ProjectListSection(
            title: "All Projects",
            projects: projectManager.projects,
            selectedProject: $selectedProject,
            projectManager: projectManager
        )
    }
}

// Reusable Project List Section
struct ProjectListSection: View {
    let title: String
    let projects: [ProjectItem]
    @Binding var selectedProject: ProjectItem?
    @ObservedObject var projectManager: ProjectManager

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
            Text(title)
                .font(NNGDesignSystem.typography.h1)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            if projects.isEmpty {
                EmptyProjectsView(message: "No projects found")
            } else {
                LazyVStack(spacing: NNGDesignSystem.spacing.sm) {
                    ForEach(projects) { project in
                        ProjectCard(
                            project: project,
                            projectManager: projectManager,
                            onTap: { selectedProject = project }
                        )
                    }
                }
            }
        }
    }
}

// Empty Projects View
struct EmptyProjectsView: View {
    let message: String

    var body: some View {
        NNGCard {
            VStack(spacing: NNGDesignSystem.spacing.lg) {
                Image(systemName: "folder.badge.questionmark")
                    .font(.system(size: 48))
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)

                Text(message)
                    .font(NNGDesignSystem.typography.bodyLarge)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(NNGDesignSystem.spacing.xxxl)
        }
    }
}