import Foundation

/// Manages integrations with Microsoft Teams, Slack, and Asana
/// All notifications are focused on software development workflows
class TeamIntegrationsManager: ObservableObject {
    static let shared = TeamIntegrationsManager()

    // MARK: - Configuration
    @Published var teamsWebhookURL: String {
        didSet { UserDefaults.standard.set(teamsWebhookURL, forKey: "teamsWebhookURL") }
    }
    @Published var slackWebhookURL: String {
        didSet { UserDefaults.standard.set(slackWebhookURL, forKey: "slackWebhookURL") }
    }
    @Published var asanaAccessToken: String {
        didSet { UserDefaults.standard.set(asanaAccessToken, forKey: "asanaAccessToken") }
    }
    @Published var asanaProjectId: String {
        didSet { UserDefaults.standard.set(asanaProjectId, forKey: "asanaProjectId") }
    }
    @Published var asanaWorkspaceId: String {
        didSet { UserDefaults.standard.set(asanaWorkspaceId, forKey: "asanaWorkspaceId") }
    }

    // Feature toggles
    @Published var teamsEnabled: Bool {
        didSet { UserDefaults.standard.set(teamsEnabled, forKey: "teamsEnabled") }
    }
    @Published var slackEnabled: Bool {
        didSet { UserDefaults.standard.set(slackEnabled, forKey: "slackEnabled") }
    }
    @Published var asanaEnabled: Bool {
        didSet { UserDefaults.standard.set(asanaEnabled, forKey: "asanaEnabled") }
    }

    // Notification preferences
    @Published var notifyOnGoalMove: Bool {
        didSet { UserDefaults.standard.set(notifyOnGoalMove, forKey: "notifyOnGoalMove") }
    }
    @Published var notifyOnCheckout: Bool {
        didSet { UserDefaults.standard.set(notifyOnCheckout, forKey: "notifyOnCheckout") }
    }
    @Published var notifyOnBuild: Bool {
        didSet { UserDefaults.standard.set(notifyOnBuild, forKey: "notifyOnBuild") }
    }
    @Published var dailySummaryEnabled: Bool {
        didSet { UserDefaults.standard.set(dailySummaryEnabled, forKey: "dailySummaryEnabled") }
    }

    // Activity log
    @Published var recentNotifications: [NotificationLog] = []

    struct NotificationLog: Identifiable {
        let id = UUID()
        let timestamp: Date
        let service: String // "teams", "slack", "asana"
        let message: String
        let success: Bool
    }

    init() {
        self.teamsWebhookURL = UserDefaults.standard.string(forKey: "teamsWebhookURL") ?? ""
        self.slackWebhookURL = UserDefaults.standard.string(forKey: "slackWebhookURL") ?? ""
        self.asanaAccessToken = UserDefaults.standard.string(forKey: "asanaAccessToken") ?? ""
        self.asanaProjectId = UserDefaults.standard.string(forKey: "asanaProjectId") ?? ""
        self.asanaWorkspaceId = UserDefaults.standard.string(forKey: "asanaWorkspaceId") ?? ""
        self.teamsEnabled = UserDefaults.standard.bool(forKey: "teamsEnabled")
        self.slackEnabled = UserDefaults.standard.bool(forKey: "slackEnabled")
        self.asanaEnabled = UserDefaults.standard.bool(forKey: "asanaEnabled")
        self.notifyOnGoalMove = UserDefaults.standard.object(forKey: "notifyOnGoalMove") as? Bool ?? true
        self.notifyOnCheckout = UserDefaults.standard.object(forKey: "notifyOnCheckout") as? Bool ?? true
        self.notifyOnBuild = UserDefaults.standard.object(forKey: "notifyOnBuild") as? Bool ?? true
        self.dailySummaryEnabled = UserDefaults.standard.object(forKey: "dailySummaryEnabled") as? Bool ?? false
    }

    // MARK: - Sprint Goal Moved

    func notifyGoalMoved(goalTitle: String, from: String, to: String, assignee: String, sprintName: String, repoName: String?) {
        guard notifyOnGoalMove else { return }

        let repoInfo = repoName.map { " in **\($0)**" } ?? ""

        if teamsEnabled && !teamsWebhookURL.isEmpty {
            let card: [String: Any] = [
                "@type": "MessageCard",
                "@context": "http://schema.org/extensions",
                "themeColor": "7C3AED",
                "summary": "Sprint Update: \(goalTitle)",
                "sections": [[
                    "activityTitle": "Sprint Goal Updated",
                    "activitySubtitle": sprintName,
                    "activityImage": "https://github.githubassets.com/images/modules/logos_page/GitHub-Mark.png",
                    "facts": [
                        ["name": "Goal", "value": goalTitle],
                        ["name": "Moved", "value": "\(from) → \(to)"],
                        ["name": "Assignee", "value": assignee],
                        ["name": "Repository", "value": repoName ?? "—"]
                    ],
                    "markdown": true
                ]]
            ]
            sendTeamsMessage(card)
        }

        if slackEnabled && !slackWebhookURL.isEmpty {
            let emoji = statusEmoji(to)
            let payload: [String: Any] = [
                "blocks": [
                    [
                        "type": "section",
                        "text": [
                            "type": "mrkdwn",
                            "text": "\(emoji) *\(goalTitle)* moved to *\(to)*\n>Assignee: \(assignee)\(repoInfo)\n>Sprint: \(sprintName)"
                        ]
                    ]
                ]
            ]
            sendSlackMessage(payload)
        }

        if asanaEnabled && !asanaAccessToken.isEmpty {
            syncGoalToAsana(title: goalTitle, status: to, assignee: assignee, notes: "Moved from \(from) to \(to)\(repoInfo)")
        }
    }

    // MARK: - Project Checkout/Checkin

    func notifyProjectCheckout(repoName: String, user: String, action: String) {
        guard notifyOnCheckout else { return }
        let isCheckout = action == "checked out"
        let emoji = isCheckout ? "📤" : "📥"

        if teamsEnabled && !teamsWebhookURL.isEmpty {
            let card: [String: Any] = [
                "@type": "MessageCard",
                "@context": "http://schema.org/extensions",
                "themeColor": isCheckout ? "2EA043" : "388BFD",
                "summary": "\(repoName) \(action)",
                "sections": [[
                    "activityTitle": "\(emoji) Repository \(action.capitalized)",
                    "facts": [
                        ["name": "Repository", "value": repoName],
                        ["name": "Developer", "value": user],
                        ["name": "Time", "value": DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .short)]
                    ],
                    "markdown": true
                ]]
            ]
            sendTeamsMessage(card)
        }

        if slackEnabled && !slackWebhookURL.isEmpty {
            let payload: [String: Any] = [
                "blocks": [
                    [
                        "type": "section",
                        "text": [
                            "type": "mrkdwn",
                            "text": "\(emoji) *\(repoName)* \(action) by *\(user)*"
                        ]
                    ]
                ]
            ]
            sendSlackMessage(payload)
        }
    }

    // MARK: - Build Notification

    func notifyBuildStatus(repoName: String, success: Bool, commitMessage: String?) {
        guard notifyOnBuild else { return }
        let emoji = success ? "✅" : "❌"
        let status = success ? "succeeded" : "failed"

        if teamsEnabled && !teamsWebhookURL.isEmpty {
            let card: [String: Any] = [
                "@type": "MessageCard",
                "@context": "http://schema.org/extensions",
                "themeColor": success ? "2EA043" : "F85149",
                "summary": "Build \(status): \(repoName)",
                "sections": [[
                    "activityTitle": "\(emoji) Build \(status.capitalized)",
                    "facts": [
                        ["name": "Repository", "value": repoName],
                        ["name": "Status", "value": status.capitalized],
                        ["name": "Commit", "value": commitMessage ?? "—"],
                        ["name": "Time", "value": DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .short)]
                    ],
                    "markdown": true
                ]]
            ]
            sendTeamsMessage(card)
        }

        if slackEnabled && !slackWebhookURL.isEmpty {
            let payload: [String: Any] = [
                "blocks": [
                    [
                        "type": "section",
                        "text": [
                            "type": "mrkdwn",
                            "text": "\(emoji) Build *\(status)* for *\(repoName)*\(commitMessage.map { "\n>_\($0)_" } ?? "")"
                        ]
                    ]
                ]
            ]
            sendSlackMessage(payload)
        }
    }

    // MARK: - Daily Sprint Summary

    func sendDailySummary(sprints: [SprintBurndownManager.Sprint]) {
        guard dailySummaryEnabled else { return }

        let activeSprints = sprints.filter { $0.status == .active }
        guard !activeSprints.isEmpty else { return }

        var summaryLines: [String] = []
        for sprint in activeSprints {
            let total = sprint.goals.count
            let done = sprint.goals.filter { $0.status == .done }.count
            let inProgress = sprint.goals.filter { $0.status == .inProgress }.count
            let blocked = sprint.goals.filter { $0.status == .blocked }.count
            let pct = total > 0 ? Int(Double(done) / Double(total) * 100) : 0
            summaryLines.append("**\(sprint.name)**: \(done)/\(total) done (\(pct)%) · \(inProgress) in progress · \(blocked) blocked")
        }

        let summary = summaryLines.joined(separator: "\n")

        if teamsEnabled && !teamsWebhookURL.isEmpty {
            let card: [String: Any] = [
                "@type": "MessageCard",
                "@context": "http://schema.org/extensions",
                "themeColor": "7C3AED",
                "summary": "Daily Sprint Summary",
                "sections": [[
                    "activityTitle": "📊 Daily Sprint Summary",
                    "activitySubtitle": DateFormatter.localizedString(from: Date(), dateStyle: .long, timeStyle: .none),
                    "text": summary,
                    "markdown": true
                ]]
            ]
            sendTeamsMessage(card)
        }

        if slackEnabled && !slackWebhookURL.isEmpty {
            let slackSummary = summaryLines.map { "> \($0.replacingOccurrences(of: "**", with: "*"))" }.joined(separator: "\n")
            let payload: [String: Any] = [
                "blocks": [
                    [
                        "type": "section",
                        "text": [
                            "type": "mrkdwn",
                            "text": "📊 *Daily Sprint Summary*\n\(slackSummary)"
                        ]
                    ]
                ]
            ]
            sendSlackMessage(payload)
        }
    }

    // MARK: - Asana Sync

    func syncGoalToAsana(title: String, status: String, assignee: String, notes: String) {
        guard !asanaAccessToken.isEmpty, !asanaProjectId.isEmpty else { return }

        // Search for existing task or create new one
        let searchURL = "https://app.asana.com/api/1.0/tasks?project=\(asanaProjectId)&opt_fields=name,completed"
        guard let url = URL(string: searchURL) else { return }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(asanaAccessToken)", forHTTPHeaderField: "Authorization")

        URLSession.shared.dataTask(with: request) { data, _, _ in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tasks = json["data"] as? [[String: Any]] else {
                self.createAsanaTask(title: title, status: status, notes: notes)
                return
            }

            if let existing = tasks.first(where: { ($0["name"] as? String) == title }),
               let gid = existing["gid"] as? String {
                self.updateAsanaTask(gid: gid, status: status, notes: notes)
            } else {
                self.createAsanaTask(title: title, status: status, notes: notes)
            }
        }.resume()
    }

    func importAsanaTasks(into sprintId: UUID) {
        guard !asanaAccessToken.isEmpty, !asanaProjectId.isEmpty else { return }

        let urlString = "https://app.asana.com/api/1.0/tasks?project=\(asanaProjectId)&opt_fields=name,notes,completed,assignee.name"
        guard let url = URL(string: urlString) else { return }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(asanaAccessToken)", forHTTPHeaderField: "Authorization")

        URLSession.shared.dataTask(with: request) { data, _, _ in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tasks = json["data"] as? [[String: Any]] else { return }

            DispatchQueue.main.async {
                for task in tasks {
                    let name = task["name"] as? String ?? "Untitled"
                    let notes = task["notes"] as? String ?? ""
                    let completed = task["completed"] as? Bool ?? false
                    let assigneeInfo = task["assignee"] as? [String: Any]
                    let assigneeName = assigneeInfo?["name"] as? String ?? ""

                    let status: SprintBurndownManager.SprintGoal.GoalStatus = completed ? .done : .backlog

                    SprintBurndownManager.shared.addGoal(
                        to: sprintId,
                        title: name,
                        description: notes,
                        storyPoints: 1,
                        assignedTo: assigneeName.isEmpty ? [] : [assigneeName]
                    )

                    if completed {
                        if let goal = SprintBurndownManager.shared.sprints
                            .first(where: { $0.id == sprintId })?
                            .goals.last {
                            SprintBurndownManager.shared.updateGoalStatus(goal.id, in: sprintId, newStatus: .done)
                        }
                    }
                }

                self.logNotification(service: "asana", message: "Imported \(tasks.count) tasks from Asana", success: true)
            }
        }.resume()
    }

    // MARK: - Test Connection

    func testTeamsConnection() {
        let card: [String: Any] = [
            "@type": "MessageCard",
            "@context": "http://schema.org/extensions",
            "themeColor": "7C3AED",
            "summary": "GitHub File Manager Connected",
            "sections": [[
                "activityTitle": "🔗 GitHub File Manager Connected",
                "text": "Your Microsoft Teams integration is working! You'll receive sprint updates, checkout notifications, and build status here.",
                "markdown": true
            ]]
        ]
        sendTeamsMessage(card)
    }

    func testSlackConnection() {
        let payload: [String: Any] = [
            "blocks": [
                [
                    "type": "section",
                    "text": [
                        "type": "mrkdwn",
                        "text": "🔗 *GitHub File Manager Connected*\nYour Slack integration is working! You'll receive sprint updates, checkout notifications, and build status here."
                    ]
                ]
            ]
        ]
        sendSlackMessage(payload)
    }

    // MARK: - Private Helpers

    private func sendTeamsMessage(_ payload: [String: Any]) {
        guard let url = URL(string: teamsWebhookURL) else { return }
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        URLSession.shared.dataTask(with: request) { _, response, error in
            let success = (response as? HTTPURLResponse)?.statusCode == 200 && error == nil
            DispatchQueue.main.async {
                self.logNotification(service: "teams", message: "Message sent", success: success)
            }
        }.resume()
    }

    private func sendSlackMessage(_ payload: [String: Any]) {
        guard let url = URL(string: slackWebhookURL) else { return }
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        URLSession.shared.dataTask(with: request) { _, response, error in
            let success = (response as? HTTPURLResponse)?.statusCode == 200 && error == nil
            DispatchQueue.main.async {
                self.logNotification(service: "slack", message: "Message sent", success: success)
            }
        }.resume()
    }

    private func createAsanaTask(title: String, status: String, notes: String) {
        guard let url = URL(string: "https://app.asana.com/api/1.0/tasks") else { return }

        let taskData: [String: Any] = [
            "data": [
                "name": title,
                "notes": "Status: \(status)\n\n\(notes)",
                "projects": [asanaProjectId],
                "completed": status == "Done"
            ]
        ]

        guard let body = try? JSONSerialization.data(withJSONObject: taskData) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(asanaAccessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        URLSession.shared.dataTask(with: request) { _, response, _ in
            let success = (response as? HTTPURLResponse)?.statusCode == 201
            DispatchQueue.main.async {
                self.logNotification(service: "asana", message: "Created task: \(title)", success: success)
            }
        }.resume()
    }

    private func updateAsanaTask(gid: String, status: String, notes: String) {
        guard let url = URL(string: "https://app.asana.com/api/1.0/tasks/\(gid)") else { return }

        let taskData: [String: Any] = [
            "data": [
                "notes": "Status: \(status)\n\n\(notes)",
                "completed": status == "Done"
            ]
        ]

        guard let body = try? JSONSerialization.data(withJSONObject: taskData) else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(asanaAccessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        URLSession.shared.dataTask(with: request) { _, response, _ in
            let success = (response as? HTTPURLResponse)?.statusCode == 200
            DispatchQueue.main.async {
                self.logNotification(service: "asana", message: "Updated task: \(status)", success: success)
            }
        }.resume()
    }

    private func statusEmoji(_ status: String) -> String {
        switch status {
        case "Backlog": return "📋"
        case "To Do": return "📝"
        case "In Progress": return "🔨"
        case "In Review": return "👀"
        case "Done": return "✅"
        case "Blocked": return "🚫"
        default: return "📌"
        }
    }

    private func logNotification(service: String, message: String, success: Bool) {
        let log = NotificationLog(timestamp: Date(), service: service, message: message, success: success)
        recentNotifications.insert(log, at: 0)
        if recentNotifications.count > 50 { recentNotifications.removeLast() }
    }
}
