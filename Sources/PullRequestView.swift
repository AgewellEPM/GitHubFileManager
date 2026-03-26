import SwiftUI

// MARK: - Pull Request Management View
// Comprehensive UI for managing GitHub pull requests

struct PullRequestView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var prManager = PullRequestManager.shared
    @State private var selectedTab: PRTab = .overview

    var body: some View {
        VStack(spacing: 0) {
            // Tab Selection
            Picker("View", selection: $selectedTab) {
                ForEach(PRTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            // Content
            Group {
                switch selectedTab {
                case .overview:
                    prOverviewView
                case .pullRequests:
                    prListView
                case .analytics:
                    prAnalyticsView
                case .activity:
                    prActivityView
                }
            }
        }
        .navigationTitle("Pull Requests")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                prToolbarActions
            }
        }
        .task {
            if let repository = appState.selectedRepository {
                await prManager.fetchPullRequests(for: repository)
            }
        }
    }

    // MARK: - Overview View
    private var prOverviewView: some View {
        ScrollView {
            LazyVStack(spacing: NNGDesignSystem.spacing.lg) {
                // Analytics Cards
                HStack(spacing: 20) {
                    PRStatBadge(
                        count: prManager.analytics.openPRs,
                        label: "Open",
                        color: .green
                    )
                    PRStatBadge(
                        count: prManager.analytics.mergedPRs,
                        label: "Merged",
                        color: .purple
                    )
                    PRStatBadge(
                        count: prManager.analytics.closedPRs,
                        label: "Closed",
                        color: .red
                    )
                }
                .padding(.horizontal)

                // Quick Actions
                prQuickActions

                // Recent Pull Requests
                PRRecentListView()
                    .environmentObject(prManager)
            }
            .padding(.vertical)
        }
    }

    // MARK: - Pull Requests List View
    private var prListView: some View {
        VStack {
            if prManager.pullRequests.isEmpty {
                PREmptyStateView(message: "No pull requests found")
            } else {
                List(prManager.pullRequests) { pr in
                    PRListRow(pullRequest: pr)
                        .environmentObject(prManager)
                }
            }
        }
    }

    // MARK: - Analytics View
    private var prAnalyticsView: some View {
        ScrollView {
            LazyVStack(spacing: NNGDesignSystem.spacing.lg) {
                Text("PR Analytics")
                    .font(NNGDesignSystem.typography.h2)
                    .padding()

                // Analytics Cards
                VStack(spacing: 16) {
                    PRAnalyticsCard(
                        title: "Total PRs",
                        value: "\(prManager.analytics.totalPRs)",
                        color: .blue
                    )
                    PRAnalyticsCard(
                        title: "Merge Rate",
                        value: String(format: "%.1f%%", prManager.analytics.mergeRate),
                        color: .green
                    )
                    PRAnalyticsCard(
                        title: "Avg Time to Merge",
                        value: String(format: "%.1f days", prManager.analytics.averageTimeToMerge),
                        color: .orange
                    )
                }
                .padding(.horizontal)
            }
        }
    }

    // MARK: - Activity View
    private var prActivityView: some View {
        VStack(spacing: 0) {
            Text("Recent Activity")
                .font(NNGDesignSystem.typography.h2)
                .padding()

            PREmptyStateView(message: "No recent activity")
        }
    }

    // MARK: - Quick Actions
    private var prQuickActions: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
            Text("Quick Actions")
                .font(NNGDesignSystem.typography.h3)
                .padding(.horizontal)

            HStack(spacing: NNGDesignSystem.spacing.lg) {
                Button {
                    // Create new PR action
                } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("New PR")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(NNGPrimaryButton())

                Button {
                    // Refresh action
                    Task {
                        if let repository = appState.selectedRepository {
                            await prManager.fetchPullRequests(for: repository)
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("Refresh")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(NNGSecondaryButton())
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Toolbar Actions
    private var prToolbarActions: some View {
        HStack {
            Button {
                // Filter action
            } label: {
                Image(systemName: "line.3.horizontal.decrease.circle")
            }

            Button {
                // Settings action
            } label: {
                Image(systemName: "gear")
            }
        }
    }
}

// MARK: - Supporting Views

struct PRStatBadge: View {
    let count: Int
    let label: String
    let color: Color

    var body: some View {
        VStack {
            Text("\(count)")
                .font(.title.bold())
                .foregroundColor(color)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(color.opacity(0.1))
        )
    }
}

struct PRAnalyticsCard: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.title.bold())
                    .foregroundColor(color)
            }
            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white)
                .shadow(radius: 2)
        )
    }
}

struct PRListRow: View {
    let pullRequest: PullRequest
    @EnvironmentObject var prManager: PullRequestManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("#\(pullRequest.number)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(pullRequest.state.displayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(pullRequest.stateColor.opacity(0.2))
                    .foregroundColor(pullRequest.stateColor)
                    .cornerRadius(4)

                Spacer()

                Text(pullRequest.formattedCreatedDate)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Text(pullRequest.title)
                .font(.headline)
                .lineLimit(2)

            Text("by \(pullRequest.user.login)")
                .font(.caption)
                .foregroundColor(.secondary)

            if !pullRequest.body.isEmpty {
                Text(pullRequest.body)
                    .font(.body)
                    .lineLimit(3)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct PRRecentListView: View {
    @EnvironmentObject var prManager: PullRequestManager

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.md) {
            Text("Recent Pull Requests")
                .font(NNGDesignSystem.typography.h3)
                .padding(.horizontal)

            if prManager.pullRequests.isEmpty {
                PREmptyStateView(message: "No pull requests yet")
            } else {
                ForEach(Array(prManager.pullRequests.prefix(3))) { pr in
                    PRListRow(pullRequest: pr)
                        .environmentObject(prManager)
                        .padding(.horizontal)
                }
            }
        }
    }
}

struct PREmptyStateView: View {
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "arrow.triangle.merge")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text(message)
                .font(.headline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }
}

// MARK: - Create Pull Request Sheet

struct CreatePRSheet: View {
    let repository: Repository
    @Environment(\.dismiss) private var dismiss
    @StateObject private var prManager = PullRequestManager.shared

    @State private var title = ""
    @State private var prDescription = ""
    @State private var headBranch = ""
    @State private var baseBranch = "main"
    @State private var isDraft = false
    @State private var isCreating = false

    var body: some View {
        NavigationView {
            Form {
                Section("Pull Request Details") {
                    TextField("Title", text: $title)
                    TextField("Description", text: $prDescription)
                        .lineLimit(5)
                }

                Section("Branches") {
                    TextField("From branch", text: $headBranch)
                    TextField("To branch", text: $baseBranch)
                }

                Section("Options") {
                    Toggle("Create as draft", isOn: $isDraft)
                }
            }
            .navigationTitle("New Pull Request")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createPullRequest()
                    }
                    .disabled(title.isEmpty || headBranch.isEmpty || isCreating)
                }
            }
        }
    }

    private func createPullRequest() {
        isCreating = true

        let request = CreatePRRequest(
            title: title,
            body: prDescription,
            head: headBranch,
            base: baseBranch
        )

        Task {
            let success = await prManager.createPullRequest(request, for: repository)
            await MainActor.run {
                isCreating = false
                if success {
                    dismiss()
                }
            }
        }
    }
}

// MARK: - Enums

enum PRTab: String, CaseIterable {
    case overview = "Overview"
    case pullRequests = "Pull Requests"
    case analytics = "Analytics"
    case activity = "Activity"
}
