import SwiftUI

/// Enterprise Integrations Settings — Teams, Slack, Asana
struct IntegrationsView: View {
    @StateObject private var integrations = TeamIntegrationsManager.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Team Integrations")
                            .font(.title)
                            .fontWeight(.bold)
                        Text("Connect your development workflow to Teams, Slack, and Asana")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding(.bottom, 8)

                // Microsoft Teams
                integrationCard(
                    title: "Microsoft Teams",
                    icon: "bubble.left.and.bubble.right.fill",
                    color: .purple,
                    enabled: $integrations.teamsEnabled,
                    description: "Send sprint updates, checkout notifications, and build status to a Teams channel."
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Incoming Webhook URL")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("https://outlook.office.com/webhook/...", text: $integrations.teamsWebhookURL)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 12, design: .monospaced))

                        if !integrations.teamsWebhookURL.isEmpty {
                            Button("Test Connection") {
                                integrations.testTeamsConnection()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.purple)
                        }
                    }
                }

                // Slack
                integrationCard(
                    title: "Slack",
                    icon: "number",
                    color: .green,
                    enabled: $integrations.slackEnabled,
                    description: "Post real-time updates to a Slack channel — goal moves, checkouts, builds."
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Slack Webhook URL")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("https://hooks.slack.com/services/...", text: $integrations.slackWebhookURL)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 12, design: .monospaced))

                        if !integrations.slackWebhookURL.isEmpty {
                            Button("Test Connection") {
                                integrations.testSlackConnection()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.green)
                        }
                    }
                }

                // Asana
                integrationCard(
                    title: "Asana",
                    icon: "checklist",
                    color: .orange,
                    enabled: $integrations.asanaEnabled,
                    description: "Two-way sync between your Kanban board and Asana. Import tasks, push status updates."
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Personal Access Token")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        SecureField("Asana PAT", text: $integrations.asanaAccessToken)
                            .textFieldStyle(.roundedBorder)

                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Project ID")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                TextField("Project GID", text: $integrations.asanaProjectId)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(size: 12, design: .monospaced))
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Workspace ID")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                TextField("Workspace GID", text: $integrations.asanaWorkspaceId)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(size: 12, design: .monospaced))
                            }
                        }

                        if !integrations.asanaAccessToken.isEmpty && !integrations.asanaProjectId.isEmpty {
                            HStack {
                                Button("Import Tasks from Asana") {
                                    if let sprint = SprintBurndownManager.shared.currentSprint {
                                        integrations.importAsanaTasks(into: sprint.id)
                                    }
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.orange)
                            }
                        }
                    }
                }

                // Notification Preferences
                VStack(alignment: .leading, spacing: 16) {
                    Text("Notification Triggers")
                        .font(.headline)

                    Toggle("Sprint goal moves between columns", isOn: $integrations.notifyOnGoalMove)
                    Toggle("Project checked out / checked in", isOn: $integrations.notifyOnCheckout)
                    Toggle("Build success or failure", isOn: $integrations.notifyOnBuild)
                    Toggle("Daily sprint summary (9am)", isOn: $integrations.dailySummaryEnabled)
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(NSColor.controlBackgroundColor))
                )

                // AI Task Assignment
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Image(systemName: "brain")
                            .font(.title2)
                            .foregroundColor(.purple)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("AI Task Assignment")
                                .font(.headline)
                            Text("Assign sprint goals to AI agents for automated completion")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    Text("When a goal is assigned to \"AI\" or \"Claude\", it will be queued for automated processing. AI can handle code generation, testing, documentation, and refactoring tasks tied to your GitHub repositories.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    HStack(spacing: 12) {
                        Label("Code Generation", systemImage: "chevron.left.forwardslash.chevron.right")
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.purple.opacity(0.15)))
                            .foregroundColor(.purple)

                        Label("Testing", systemImage: "checkmark.diamond")
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.green.opacity(0.15)))
                            .foregroundColor(.green)

                        Label("Documentation", systemImage: "doc.text")
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.blue.opacity(0.15)))
                            .foregroundColor(.blue)

                        Label("Refactoring", systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.orange.opacity(0.15)))
                            .foregroundColor(.orange)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(NSColor.controlBackgroundColor))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.purple.opacity(0.3), lineWidth: 1)
                )

                // Recent Activity
                if !integrations.recentNotifications.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recent Activity")
                            .font(.headline)

                        ForEach(integrations.recentNotifications.prefix(10)) { log in
                            HStack(spacing: 10) {
                                Image(systemName: log.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(log.success ? .green : .red)
                                    .font(.caption)

                                Text(serviceIcon(log.service))
                                    .font(.caption)

                                Text(log.message)
                                    .font(.caption)
                                    .foregroundColor(.secondary)

                                Spacer()

                                Text(log.timestamp, style: .relative)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(NSColor.controlBackgroundColor))
                    )
                }
            }
            .padding(24)
        }
    }

    // MARK: - Integration Card

    private func integrationCard<Content: View>(
        title: String,
        icon: String,
        color: Color,
        enabled: Binding<Bool>,
        description: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                    .frame(width: 36, height: 36)
                    .background(color.opacity(0.15))
                    .cornerRadius(8)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Toggle("", isOn: enabled)
                    .toggleStyle(.switch)
                    .tint(color)
            }

            if enabled.wrappedValue {
                content()
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(enabled.wrappedValue ? color.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }

    private func serviceIcon(_ service: String) -> String {
        switch service {
        case "teams": return "💬"
        case "slack": return "#️⃣"
        case "asana": return "✅"
        default: return "📌"
        }
    }
}
