import SwiftUI
import AppKit

// Detailed repository view following NN/g principles
struct NNGRepositoryDetailView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        if let repository = appState.selectedRepository {
            VStack(spacing: 0) {
                // Back button header
                HStack {
                    Button {
                        appState.navigateBack()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "chevron.left")
                            Text("Back to Repositories")
                        }
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.primary)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, NNGDesignSystem.spacing.xl)
                    .padding(.vertical, NNGDesignSystem.spacing.lg)

                    Spacer()
                }
                .background(NNGDesignSystem.colors.backgroundSecondary)

                ScrollView {
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xl) {
                        // Header section
                        RepositoryHeaderView(repository: repository)

                    // README section - automatically displayed (NN/g: Visibility of system status)
                    ReadmeView(repository: repository)

                    // AI Insights section with alive animations
                    AIInsightsView(repository: repository)

                    // Statistics section
                    RepositoryStatsView(repository: repository)

                    // Actions section
                    RepositoryActionsView(repository: repository)

                    // Information section
                    RepositoryInfoView(repository: repository)
                    }
                    .padding(NNGDesignSystem.spacing.xl)
                }
            }
            .background(NNGDesignSystem.colors.backgroundPrimary)
        } else {
            VStack(spacing: NNGDesignSystem.spacing.xl) {
                Image(systemName: "folder.badge.questionmark")
                    .font(.system(size: 48))
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)

                Text("No repository selected")
                    .font(NNGDesignSystem.typography.h2)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Button("Go back to repositories") {
                    appState.navigateTo(.repositoryList, title: "Repositories")
                }
                .buttonStyle(NNGPrimaryButton())
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(NNGDesignSystem.colors.backgroundPrimary)
        }
    }
}

struct RepositoryHeaderView: View {
    let repository: Repository

    var body: some View {
        NNGCard {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                // Name and visibility
                HStack {
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
                        Text(repository.name)
                            .font(NNGDesignSystem.typography.h1)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)

                        Text(repository.fullName)
                            .font(NNGDesignSystem.typography.bodyLarge)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }

                    Spacer()

                    // Visibility badge
                    Text(repository.visibilityText)
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(repository.isPrivate ? NNGDesignSystem.colors.warning : NNGDesignSystem.colors.success)
                        .padding(.horizontal, NNGDesignSystem.spacing.lg)
                        .padding(.vertical, NNGDesignSystem.spacing.sm)
                        .background(
                            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                .fill((repository.isPrivate ? NNGDesignSystem.colors.warning : NNGDesignSystem.colors.success).opacity(0.1))
                                .overlay(
                                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                                        .stroke((repository.isPrivate ? NNGDesignSystem.colors.warning : NNGDesignSystem.colors.success).opacity(0.3), lineWidth: 1)
                                )
                        )
                }

                // Description
                if let description = repository.description, !description.isEmpty {
                    Text(description)
                        .font(NNGDesignSystem.typography.bodyLarge)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)
                        .lineLimit(nil)
                }

                // Metadata
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                    HStack(spacing: NNGDesignSystem.spacing.xl) {
                        if !repository.languageDisplay.isEmpty && repository.languageDisplay != "Unknown" {
                            HStack(spacing: NNGDesignSystem.spacing.sm) {
                                Circle()
                                    .fill(languageColor(repository.language))
                                    .frame(width: 12, height: 12)
                                Text(repository.languageDisplay)
                                    .font(NNGDesignSystem.typography.bodyDefault)
                                    .foregroundColor(NNGDesignSystem.colors.textPrimary)
                            }
                        }

                        Text("Created \(repository.formattedCreatedDate)")
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)

                        Text("Updated \(repository.formattedUpdatedDate)")
                            .font(NNGDesignSystem.typography.bodyDefault)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)

                        Spacer()
                    }
                }
            }
        }
    }

    private func languageColor(_ language: String?) -> Color {
        switch language?.lowercased() {
        case "swift": return .orange
        case "python": return .blue
        case "javascript": return .yellow
        case "typescript": return .blue
        case "java": return .red
        case "go": return .cyan
        case "rust": return .orange
        case "c++", "c": return .blue
        default: return NNGDesignSystem.colors.textSecondary
        }
    }
}

struct RepositoryStatsView: View {
    let repository: Repository

    var body: some View {
        NNGCard {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                Text("Statistics")
                    .font(NNGDesignSystem.typography.h3)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: NNGDesignSystem.spacing.lg) {
                    StatItem(icon: "star.fill", value: "\(repository.stargazersCount)", label: "Stars", color: .yellow)
                    StatItem(icon: "tuningfork", value: "\(repository.forksCount)", label: "Forks", color: NNGDesignSystem.colors.primary)
                    StatItem(icon: "externaldrive.fill", value: repository.formattedSize, label: "Size", color: NNGDesignSystem.colors.backgroundSecondary)
                }
            }
        }
    }
}

struct StatItem: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    @State private var isAnimating = false

    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.sm) {
            ZStack {
                // Pulsing background
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 50, height: 50)
                    .scaleEffect(isAnimating ? 1.2 : 1.0)
                    .opacity(isAnimating ? 0 : 0.5)
                    .animation(
                        Animation.easeInOut(duration: 2.0)
                            .repeatForever(autoreverses: false),
                        value: isAnimating
                    )

                // Icon
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                    .glow(color: color, radius: 8)
            }

            Text(value)
                .font(NNGDesignSystem.typography.h3)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)
                .modifier(ContentTransitionModifier())

            Text(label)
                .font(NNGDesignSystem.typography.bodySmall)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, NNGDesignSystem.spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                .fill(color.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                        .stroke(color.opacity(0.2), lineWidth: 1)
                )
        )
        .onAppear {
            isAnimating = true
        }
    }
}

struct RepositoryActionsView: View {
    let repository: Repository
    @EnvironmentObject var appState: AppState

    var body: some View {
        NNGCard {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                Text("Actions")
                    .font(NNGDesignSystem.typography.h3)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                HStack(spacing: NNGDesignSystem.spacing.lg) {
                    Button {
                        openFiles()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "folder")
                            Text("Files")
                        }
                    }
                    .buttonStyle(NNGPrimaryButton())
                    .accessibilityLabel("Browse repository files")
                    .accessibilityHint("Browse and view files in the repository")

                    Button {
                        openPullRequests()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "arrow.triangle.merge")
                            Text("Pull Requests")
                        }
                    }
                    .buttonStyle(NNGPrimaryButton())
                    .accessibilityLabel("Manage pull requests")
                    .accessibilityHint("View and manage repository pull requests")

                    Button {
                        performAIAnalysis()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "brain")
                            Text("AI Analysis")
                        }
                    }
                    .buttonStyle(NNGPrimaryButton())
                    .accessibilityLabel("Run AI analysis on repository")
                    .accessibilityHint("Performs comprehensive AI analysis of the codebase")

                    Button {
                        startProject()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "play.fill")
                            Text("Start Project")
                        }
                    }
                    .buttonStyle(NNGPrimaryButton())
                    .accessibilityLabel("Start or run the project")
                    .accessibilityHint("Fires up the project for development")

                    Button {
                        syncLocalFiles()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text("Sync")
                        }
                    }
                    .buttonStyle(NNGPrimaryButton())
                    .accessibilityLabel("Sync local files")
                    .accessibilityHint("Synchronizes local files with repository")

                    Button {
                        openInBrowser()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "safari")
                            Text("Open in GitHub")
                        }
                    }
                    .buttonStyle(NNGSecondaryButton())
                    .accessibilityLabel("Open repository in GitHub")
                    .accessibilityHint("Opens the repository page in your default web browser")

                    Button {
                        downloadClone()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "arrow.down.circle")
                            Text("Download Clone")
                        }
                    }
                    .buttonStyle(NNGSecondaryButton())
                    .accessibilityLabel("Download or clone repository")
                    .accessibilityHint("Download repository or copy clone command")

                    Button {
                        openKanban()
                    } label: {
                        HStack(spacing: NNGDesignSystem.spacing.sm) {
                            Image(systemName: "square.grid.3x3")
                            Text("Kanban")
                        }
                    }
                    .buttonStyle(NNGPrimaryButton())
                    .accessibilityLabel("Open Kanban board")
                    .accessibilityHint("Opens the Sprint Kanban board for project management")

                    Spacer()
                }

                // AI Build & Push Panel
                AIBuildPanel(repository: repository)
            }
        }
    }

    private func openInBrowser() {
        if let url = URL(string: repository.htmlURL) {
            NSWorkspace.shared.open(url)
        }
    }

    private func copyCloneCommand() {
        let cloneURL = repository.htmlURL.replacingOccurrences(of: "github.com", with: "github.com")
        let command = "git clone \(cloneURL).git"
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(command, forType: .string)
    }

    private func performAIAnalysis() {
        // DEBUG: print("🧠 Starting AI analysis for \(repository.name)")
        // TODO: Implement comprehensive AI analysis
        // This will analyze code quality, architecture, dependencies, security, etc.

        // For now, show a notification
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString("AI Analysis started for \(repository.name)", forType: .string)

        // Open AI Assistant panel with analysis mode
        // TODO: Integrate with AI service to perform actual analysis
    }

    private func startProject() {
        // DEBUG: print("🚀 Starting project \(repository.name)")
        // TODO: Implement project startup logic
        // This should detect project type and run appropriate commands
        // e.g., npm start, swift run, python main.py, etc.

        // For now, copy the most likely start command
        let startCommand = "# Project startup for \(repository.name)\n# Detected language: \(repository.language ?? "Unknown")"
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(startCommand, forType: .string)
    }

    private func syncLocalFiles() {
        // DEBUG: print("🔄 Syncing local files for \(repository.name)")
        // TODO: Implement local file synchronization
        // This should handle git pull, push, conflict resolution

        let syncCommands = """
        # Sync commands for \(repository.name)
        git fetch origin
        git pull origin \(repository.defaultBranch)
        git add .
        git commit -m "Sync local changes"
        git push origin \(repository.defaultBranch)
        """

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(syncCommands, forType: .string)
    }

    private func openFiles() {
        // DEBUG: print("📁 Opening files for \(repository.name)")
        // Navigate to file browser view
        appState.navigateTo(.fileBrowser, title: "Files")
    }

    private func openPullRequests() {
        // DEBUG: print("🔀 Opening pull requests for \(repository.name)")
        // Navigate to pull requests view
        appState.navigateTo(.pullRequests, title: "Pull Requests")
    }

    private func openKanban() {
        // DEBUG: print("📋 Opening Kanban board for \(repository.name)")
        // Navigate to Sprint Kanban board
        NotificationCenter.default.post(
            name: Notification.Name("NavigateToSprintKanban"),
            object: nil,
            userInfo: ["repository": repository]
        )
    }

    private func downloadClone() {
        // DEBUG: print("⬇️ Download/Clone \(repository.name)")
        // This combines both download and clone functionality

        let cloneURL = repository.htmlURL.replacingOccurrences(of: "github.com", with: "github.com")
        let downloadInfo = """
        📦 Download/Clone \(repository.name)

        Git Clone Command:
        git clone \(cloneURL).git

        Download ZIP:
        \(cloneURL)/archive/refs/heads/\(repository.defaultBranch).zip
        """

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(downloadInfo, forType: .string)
    }
}

struct RepositoryInfoView: View {
    let repository: Repository

    var body: some View {
        NNGCard {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                Text("Information")
                    .font(NNGDesignSystem.typography.h3)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                VStack(spacing: NNGDesignSystem.spacing.sm) {
                    InfoRow(label: "Repository ID", value: "\(repository.id)")
                    InfoRow(label: "Default Branch", value: repository.defaultBranch)
                    InfoRow(label: "Language", value: repository.languageDisplay)
                    InfoRow(label: "Visibility", value: repository.visibilityText)
                    InfoRow(label: "Last Updated", value: repository.formattedUpdatedDate)
                    InfoRow(label: "Repository Size", value: repository.formattedSize)
                }
            }
        }
    }
}

struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(NNGDesignSystem.typography.bodyDefault)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                .frame(width: 120, alignment: .leading)

            Text(value)
                .font(NNGDesignSystem.typography.bodyDefault)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            Spacer()
        }
        .padding(.vertical, NNGDesignSystem.spacing.xs)
    }
}

// AI Insights with alive pulsing animations
struct AIInsightsView: View {
    let repository: Repository
    @State private var insights: [InsightItem] = []
    @State private var isAnalyzing = false

    struct InsightItem: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let description: String
        let color: Color
        let priority: InsightPriority

        enum InsightPriority {
            case high, medium, low
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
            // Header with pulsing AI icon
            HStack(spacing: NNGDesignSystem.spacing.md) {
                ZStack {
                    // Animated background pulse
                    PulsingView(color: .purple, size: 40)

                    Image(systemName: "brain")
                        .font(.title2)
                        .foregroundColor(.purple)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("AI Insights")
                        .font(NNGDesignSystem.typography.h3)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text("Intelligent analysis of your repository")
                        .font(NNGDesignSystem.typography.bodySmall)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }

                Spacer()

                if isAnalyzing {
                    HStack(spacing: NNGDesignSystem.spacing.xs) {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Analyzing...")
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }
                }
            }
            .padding(NNGDesignSystem.spacing.lg)
            .background(GlassmorphicBackground(color: .purple))
            .cornerRadius(NNGDesignSystem.radius.lg)

            // Insights grid
            if insights.isEmpty && !isAnalyzing {
                Button {
                    generateInsights()
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        Image(systemName: "sparkles")
                        Text("Generate Insights")
                    }
                }
                .buttonStyle(NNGPrimaryButton())
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: NNGDesignSystem.spacing.lg) {
                    ForEach(insights) { insight in
                        InsightCard(insight: insight)
                    }
                }
            }
        }
    }

    private func generateInsights() {
        isAnalyzing = true

        // Simulate AI analysis
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            insights = [
                InsightItem(
                    icon: "chart.line.uptrend.xyaxis",
                    title: "Active Development",
                    description: "Repository shows consistent activity with \(repository.stargazersCount) stars",
                    color: .green,
                    priority: .high
                ),
                InsightItem(
                    icon: "person.3.fill",
                    title: "Community Engagement",
                    description: "\(repository.forksCount) forks indicate strong community interest",
                    color: .blue,
                    priority: .medium
                ),
                InsightItem(
                    icon: "clock.fill",
                    title: "Recently Updated",
                    description: "Last activity: \(repository.formattedUpdatedDate)",
                    color: .orange,
                    priority: .medium
                ),
                InsightItem(
                    icon: "doc.text.fill",
                    title: "Documentation",
                    description: "README available for quick understanding",
                    color: .purple,
                    priority: .low
                )
            ]
            isAnalyzing = false
        }
    }
}

struct InsightCard: View {
    let insight: AIInsightsView.InsightItem
    @State private var isHovered = false
    @State private var showPulse = false

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
            // Icon with pulsing effect
            HStack {
                ZStack {
                    // Pulsing background
                    if showPulse {
                        Circle()
                            .fill(insight.color.opacity(0.3))
                            .frame(width: 32, height: 32)
                            .scaleEffect(isHovered ? 1.3 : 1.0)
                            .opacity(isHovered ? 0 : 0.5)
                            .animation(
                                Animation.easeInOut(duration: 1.5)
                                    .repeatForever(autoreverses: false),
                                value: isHovered
                            )
                    }

                    Image(systemName: insight.icon)
                        .font(.title3)
                        .foregroundColor(insight.color)
                        .glow(color: insight.color, radius: 5)
                }

                Spacer()

                // Priority indicator
                Circle()
                    .fill(priorityColor())
                    .frame(width: 8, height: 8)
                    .glow(color: priorityColor(), radius: 3)
            }

            // Content
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xs) {
                Text(insight.title)
                    .font(NNGDesignSystem.typography.h4)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Text(insight.description)
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    .lineLimit(2)
            }
        }
        .padding(NNGDesignSystem.spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.md)
                        .stroke(insight.color.opacity(0.3), lineWidth: 1)
                        .glow(color: insight.color, radius: isHovered ? 8 : 0)
                )
        )
        .springScale(isActive: isHovered)
        .onHover { hovering in
            withAnimation(.spring(response: 0.3)) {
                isHovered = hovering
            }
        }
        .onAppear {
            // Stagger the pulse animation
            DispatchQueue.main.asyncAfter(deadline: .now() + Double.random(in: 0...0.5)) {
                showPulse = true
                isHovered = true
            }
        }
    }

    private func priorityColor() -> Color {
        switch insight.priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }
}

// ViewModifier for content transition compatibility
struct ContentTransitionModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 13.0, *) {
            content.contentTransition(.numericText())
        } else {
            content
        }
    }
}
