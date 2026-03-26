import Foundation
import SwiftUI

/// Kanban Sprint Burndown System for tracking project progress
class SprintBurndownManager: ObservableObject {
    static let shared = SprintBurndownManager()

    @Published var sprints: [Sprint] = []
    @Published var projects: [TrackedProject] = []
    @Published var currentSprint: Sprint?

    private let storageURL: URL

    struct Sprint: Codable, Identifiable {
        var id = UUID()
        var name: String
        var startDate: Date
        var endDate: Date
        var goals: [SprintGoal]
        var notes: String
        var teamMembers: [String]
        var status: SprintStatus
        var velocity: Int // Story points per day

        enum SprintStatus: String, Codable {
            case planning = "Planning"
            case active = "Active"
            case completed = "Completed"
            case archived = "Archived"
        }

        var daysRemaining: Int {
            let calendar = Calendar.current
            let now = Date()
            let days = calendar.dateComponents([.day], from: now, to: endDate).day ?? 0
            return max(0, days)
        }

        var totalDays: Int {
            let calendar = Calendar.current
            return calendar.dateComponents([.day], from: startDate, to: endDate).day ?? 0
        }

        var burndownPercentage: Double {
            let completed = goals.filter { $0.status == .done }.reduce(0) { $0 + $1.storyPoints }
            let total = goals.reduce(0) { $0 + $1.storyPoints }
            return total > 0 ? Double(completed) / Double(total) : 0
        }
    }

    struct SprintGoal: Codable, Identifiable {
        var id = UUID()
        var title: String
        var description: String
        var storyPoints: Int
        var assignedTo: [String]
        var projectName: String?
        var status: GoalStatus
        var createdDate: Date
        var completedDate: Date?
        var blockers: [String]
        var notes: String?
        var subtasks: [Subtask]

        enum GoalStatus: String, Codable {
            case backlog = "Backlog"
            case todo = "To Do"
            case inProgress = "In Progress"
            case review = "In Review"
            case done = "Done"
            case blocked = "Blocked"
        }

        struct Subtask: Codable, Identifiable {
            var id = UUID()
            var title: String
            var completed: Bool
        }

        var completionPercentage: Double {
            guard !subtasks.isEmpty else { return status == .done ? 1.0 : 0.0 }
            let completed = subtasks.filter { $0.completed }.count
            return Double(completed) / Double(subtasks.count)
        }
    }

    struct TrackedProject: Codable, Identifiable {
        var id = UUID()
        var name: String
        var repositoryURL: String?
        var description: String
        var status: ProjectStatus
        var startDate: Date
        var estimatedEndDate: Date?
        var actualEndDate: Date?
        var teamMembers: [String]
        var sprints: [UUID] // Sprint IDs
        var notes: String

        enum ProjectStatus: String, Codable {
            case active = "Active"
            case onHold = "On Hold"
            case completed = "Completed"
            case cancelled = "Cancelled"
        }
    }

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let sprintDir = appSupport.appendingPathComponent("GitHubFileManager/Sprints")
        try? FileManager.default.createDirectory(at: sprintDir, withIntermediateDirectories: true)

        self.storageURL = sprintDir.appendingPathComponent("sprints.json")

        loadSprints()
        // DEBUG: print("📊 Sprint Burndown Manager initialized")
    }

    // MARK: - Storage

    private func loadSprints() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else { return }

        do {
            let data = try Data(contentsOf: storageURL)
            let decoded = try JSONDecoder().decode(StorageData.self, from: data)
            self.sprints = decoded.sprints
            self.projects = decoded.projects

            // Set current sprint to the active one
            self.currentSprint = sprints.first { $0.status == .active }

            // DEBUG: print("✅ Loaded \(sprints.count) sprints and \(projects.count) projects")
        } catch {
            // DEBUG: print("❌ Failed to load sprints: \(error)")
        }
    }

    func saveSprints() {
        let data = StorageData(sprints: sprints, projects: projects)

        do {
            let encoded = try JSONEncoder().encode(data)
            try encoded.write(to: storageURL)
            // DEBUG: print("💾 Saved sprints")
        } catch {
            // DEBUG: print("❌ Failed to save: \(error)")
        }
    }

    private struct StorageData: Codable {
        let sprints: [Sprint]
        let projects: [TrackedProject]
    }

    // MARK: - Sprint Management

    func createSprint(name: String, startDate: Date, endDate: Date, velocity: Int = 30) -> Sprint {
        let sprint = Sprint(
            name: name,
            startDate: startDate,
            endDate: endDate,
            goals: [],
            notes: "",
            teamMembers: [],
            status: .planning,
            velocity: velocity
        )

        sprints.append(sprint)
        saveSprints()

        // DEBUG: print("✅ Created sprint: \(name)")
        return sprint
    }

    func startSprint(_ sprint: Sprint) {
        if let index = sprints.firstIndex(where: { $0.id == sprint.id }) {
            // End any currently active sprint
            for i in 0..<sprints.count {
                if sprints[i].status == .active {
                    sprints[i].status = .completed
                }
            }

            sprints[index].status = .active
            currentSprint = sprints[index]
            saveSprints()

            // DEBUG: print("🚀 Started sprint: \(sprint.name)")
        }
    }

    func completeSprint(_ sprint: Sprint) {
        if let index = sprints.firstIndex(where: { $0.id == sprint.id }) {
            sprints[index].status = .completed
            if currentSprint?.id == sprint.id {
                currentSprint = nil
            }
            saveSprints()

            // DEBUG: print("✅ Completed sprint: \(sprint.name)")
        }
    }

    func extendSprintDeadline(_ sprint: Sprint, newEndDate: Date) {
        if let index = sprints.firstIndex(where: { $0.id == sprint.id }) {
            sprints[index].endDate = newEndDate
            saveSprints()

            // DEBUG: print("📅 Extended sprint deadline to: \(newEndDate)")
        }
    }

    // MARK: - Goal Management

    func addGoal(to sprintId: UUID, title: String, description: String, storyPoints: Int, assignedTo: [String] = [], projectName: String? = nil) {
        guard let sprint = sprints.first(where: { $0.id == sprintId }) else { return }
        addGoal(to: sprint, title: title, description: description, storyPoints: storyPoints, assignedTo: assignedTo, projectName: projectName)
    }

    func addGoal(to sprint: Sprint, title: String, description: String, storyPoints: Int, assignedTo: [String] = [], projectName: String? = nil) {
        let goal = SprintGoal(
            title: title,
            description: description,
            storyPoints: storyPoints,
            assignedTo: assignedTo,
            projectName: projectName,
            status: .backlog,
            createdDate: Date(),
            blockers: [],
            notes: nil,
            subtasks: []
        )

        if let index = sprints.firstIndex(where: { $0.id == sprint.id }) {
            sprints[index].goals.append(goal)
            saveSprints()

            // DEBUG: print("📝 Added goal: \(title)")
        }
    }

    func updateGoalStatus(_ goalId: UUID, in sprintId: UUID, newStatus: SprintGoal.GoalStatus) {
        if let sprintIndex = sprints.firstIndex(where: { $0.id == sprintId }),
           let goalIndex = sprints[sprintIndex].goals.firstIndex(where: { $0.id == goalId }) {

            let oldStatus = sprints[sprintIndex].goals[goalIndex].status
            let goal = sprints[sprintIndex].goals[goalIndex]
            sprints[sprintIndex].goals[goalIndex].status = newStatus

            if newStatus == .done && sprints[sprintIndex].goals[goalIndex].completedDate == nil {
                sprints[sprintIndex].goals[goalIndex].completedDate = Date()
            }

            saveSprints()

            // Notify integrations
            TeamIntegrationsManager.shared.notifyGoalMoved(
                goalTitle: goal.title,
                from: oldStatus.rawValue,
                to: newStatus.rawValue,
                assignee: goal.assignedTo.joined(separator: ", "),
                sprintName: sprints[sprintIndex].name,
                repoName: goal.projectName
            )
        }
    }

    func updateGoal(_ goalId: UUID, in sprintId: UUID, title: String, description: String, notes: String, assignedTo: [String], storyPoints: Int) {
        if let sprintIndex = sprints.firstIndex(where: { $0.id == sprintId }),
           let goalIndex = sprints[sprintIndex].goals.firstIndex(where: { $0.id == goalId }) {
            sprints[sprintIndex].goals[goalIndex].title = title
            sprints[sprintIndex].goals[goalIndex].description = description
            sprints[sprintIndex].goals[goalIndex].notes = notes
            sprints[sprintIndex].goals[goalIndex].assignedTo = assignedTo
            sprints[sprintIndex].goals[goalIndex].storyPoints = storyPoints
            saveSprints()
        }
    }

    func moveGoal(_ goalId: UUID, from fromSprint: UUID, to toSprint: UUID) {
        guard let fromIndex = sprints.firstIndex(where: { $0.id == fromSprint }),
              let toIndex = sprints.firstIndex(where: { $0.id == toSprint }),
              let goalIndex = sprints[fromIndex].goals.firstIndex(where: { $0.id == goalId }) else {
            return
        }

        let goal = sprints[fromIndex].goals.remove(at: goalIndex)
        sprints[toIndex].goals.append(goal)
        saveSprints()

        // DEBUG: print("📦 Moved goal between sprints")
    }

    // MARK: - Project Management

    func createProject(name: String, description: String, teamMembers: [String], estimatedEndDate: Date?) -> TrackedProject {
        let project = TrackedProject(
            name: name,
            description: description,
            status: .active,
            startDate: Date(),
            estimatedEndDate: estimatedEndDate,
            teamMembers: teamMembers,
            sprints: [],
            notes: ""
        )

        projects.append(project)
        saveSprints()

        // DEBUG: print("✅ Created project: \(name)")
        return project
    }

    // MARK: - Analytics

    func calculateBurndown(for sprint: Sprint) -> [BurndownPoint] {
        var points: [BurndownPoint] = []

        let calendar = Calendar.current
        var currentDate = sprint.startDate

        while currentDate <= sprint.endDate {
            let completedByDate = sprint.goals.filter {
                if let completedDate = $0.completedDate {
                    return completedDate <= currentDate
                }
                return false
            }.reduce(0) { $0 + $1.storyPoints }

            let totalPoints = sprint.goals.reduce(0) { $0 + $1.storyPoints }
            let remaining = totalPoints - completedByDate

            points.append(BurndownPoint(
                date: currentDate,
                remainingPoints: remaining,
                idealRemaining: calculateIdealBurndown(currentDate: currentDate, sprint: sprint)
            ))

            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate) ?? currentDate
        }

        return points
    }

    private func calculateIdealBurndown(currentDate: Date, sprint: Sprint) -> Int {
        let totalPoints = sprint.goals.reduce(0) { $0 + $1.storyPoints }
        let totalDays = Double(sprint.totalDays)
        let daysPassed = Calendar.current.dateComponents([.day], from: sprint.startDate, to: currentDate).day ?? 0

        let idealBurned = Double(totalPoints) * (Double(daysPassed) / totalDays)
        return max(0, totalPoints - Int(idealBurned))
    }

    struct BurndownPoint: Identifiable {
        let id = UUID()
        let date: Date
        let remainingPoints: Int
        let idealRemaining: Int
    }

    // MARK: - Reporting

    func generateSprintReport(_ sprint: Sprint) -> String {
        let completed = sprint.goals.filter { $0.status == .done }
        let inProgress = sprint.goals.filter { $0.status == .inProgress }
        let blocked = sprint.goals.filter { $0.status == .blocked }

        let completedPoints = completed.reduce(0) { $0 + $1.storyPoints }
        let totalPoints = sprint.goals.reduce(0) { $0 + $1.storyPoints }

        return """
        📊 SPRINT REPORT: \(sprint.name)

        Duration: \(sprint.startDate.formatted(date: .abbreviated, time: .omitted)) - \(sprint.endDate.formatted(date: .abbreviated, time: .omitted))
        Status: \(sprint.status.rawValue)
        Days Remaining: \(sprint.daysRemaining)

        PROGRESS:
        ✅ Completed: \(completed.count) goals (\(completedPoints) points)
        🔄 In Progress: \(inProgress.count) goals
        🚫 Blocked: \(blocked.count) goals
        📈 Completion: \(Int(sprint.burndownPercentage * 100))%

        VELOCITY: \(sprint.velocity) points/day
        Total Points: \(totalPoints)

        TEAM: \(sprint.teamMembers.joined(separator: ", "))

        NOTES:
        \(sprint.notes)
        """
    }
}