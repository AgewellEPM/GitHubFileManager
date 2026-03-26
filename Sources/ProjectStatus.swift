import Foundation

// Project check-in/check-out system models
struct ProjectItem: Identifiable, Codable {
    let id: UUID
    let repository: Repository
    var status: ProjectStatus
    var assignedTo: String?
    var checkedOutBy: String?
    var checkedOutDate: Date?
    var dueDate: Date?
    var priority: Priority
    var notes: String
    var lastUpdate: Date

    enum ProjectStatus: String, CaseIterable, Codable {
        case available = "Available"
        case checkedOut = "Checked Out"
        case inProgress = "In Progress"
        case underReview = "Under Review"
        case completed = "Completed"
        case onHold = "On Hold"

        var color: String {
            switch self {
            case .available: return "green"
            case .checkedOut: return "blue"
            case .inProgress: return "orange"
            case .underReview: return "purple"
            case .completed: return "gray"
            case .onHold: return "red"
            }
        }

        var icon: String {
            switch self {
            case .available: return "checkmark.circle"
            case .checkedOut: return "arrow.down.circle"
            case .inProgress: return "gearshape"
            case .underReview: return "eye.circle"
            case .completed: return "checkmark.circle.fill"
            case .onHold: return "pause.circle"
            }
        }
    }

    enum Priority: String, CaseIterable, Codable {
        case low = "Low"
        case medium = "Medium"
        case high = "High"
        case urgent = "Urgent"

        var color: String {
            switch self {
            case .low: return "green"
            case .medium: return "yellow"
            case .high: return "orange"
            case .urgent: return "red"
            }
        }
    }

    var canCheckOut: Bool {
        return status == .available
    }

    var canCheckIn: Bool {
        return status == .checkedOut || status == .inProgress
    }

    mutating func checkOut(by user: String) {
        guard canCheckOut else { return }
        status = .checkedOut
        checkedOutBy = user
        checkedOutDate = Date()
        lastUpdate = Date()
    }

    mutating func checkIn(notes: String = "") {
        guard canCheckIn else { return }
        status = .available
        checkedOutBy = nil
        checkedOutDate = nil
        if !notes.isEmpty {
            self.notes = notes
        }
        lastUpdate = Date()
    }

    mutating func updateStatus(to newStatus: ProjectStatus, notes: String = "") {
        status = newStatus
        if !notes.isEmpty {
            self.notes = notes
        }
        lastUpdate = Date()
    }
}

// Project management service
class ProjectManager: ObservableObject {
    @Published var projects: [ProjectItem] = []
    @Published var currentUser: String = "Developer" // Could be fetched from GitHub user

    private let userDefaults = UserDefaults.standard
    private let projectsKey = "SavedProjects"

    init() {
        loadProjects()
    }

    func addRepository(repository: Repository, priority: ProjectItem.Priority = .medium) {
        let project = ProjectItem(
            id: UUID(),
            repository: repository,
            status: .available,
            priority: priority,
            notes: "",
            lastUpdate: Date()
        )
        projects.append(project)
        saveProjects()
    }

    func checkOutProject(_ project: ProjectItem) {
        if let index = projects.firstIndex(where: { $0.id == project.id }) {
            projects[index].checkOut(by: currentUser)
            saveProjects()
        }
    }

    func checkInProject(_ project: ProjectItem, notes: String = "") {
        if let index = projects.firstIndex(where: { $0.id == project.id }) {
            projects[index].checkIn(notes: notes)
            saveProjects()
        }
    }

    func updateProjectStatus(_ project: ProjectItem, to status: ProjectItem.ProjectStatus, notes: String = "") {
        if let index = projects.firstIndex(where: { $0.id == project.id }) {
            projects[index].updateStatus(to: status, notes: notes)
            saveProjects()
        }
    }

    func removeProject(_ project: ProjectItem) {
        projects.removeAll { $0.id == project.id }
        saveProjects()
    }

    // Filter projects by status
    func projects(with status: ProjectItem.ProjectStatus) -> [ProjectItem] {
        return projects.filter { $0.status == status }
    }

    // Get projects assigned to current user
    var myProjects: [ProjectItem] {
        return projects.filter { $0.checkedOutBy == currentUser }
    }

    // Get available projects
    var availableProjects: [ProjectItem] {
        return projects.filter { $0.status == .available }
    }

    // Persistence
    private func saveProjects() {
        if let encoded = try? JSONEncoder().encode(projects) {
            userDefaults.set(encoded, forKey: projectsKey)
        }
    }

    private func loadProjects() {
        if let data = userDefaults.data(forKey: projectsKey),
           let decoded = try? JSONDecoder().decode([ProjectItem].self, from: data) {
            projects = decoded
        }
    }
}