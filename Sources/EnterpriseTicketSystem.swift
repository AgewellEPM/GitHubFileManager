import Foundation
import SwiftUI
import Combine

// MARK: - Ticket Data Models

/// Priority levels for tickets
enum TicketPriority: String, Codable, CaseIterable {
    case critical = "Critical"
    case high = "High"
    case medium = "Medium"
    case low = "Low"

    var color: Color {
        switch self {
        case .critical: return .red
        case .high: return .orange
        case .medium: return .yellow
        case .low: return .green
        }
    }

    var icon: String {
        switch self {
        case .critical: return "exclamationmark.triangle.fill"
        case .high: return "exclamationmark.circle.fill"
        case .medium: return "exclamationmark.circle"
        case .low: return "info.circle"
        }
    }
}

/// Status of a ticket through its lifecycle
enum TicketStatus: String, Codable, CaseIterable {
    case draft = "Draft"
    case submitted = "Submitted"
    case assigned = "Assigned"
    case inProgress = "In Progress"
    case blocked = "Blocked"
    case needsReview = "Needs Review"
    case resolved = "Resolved"
    case closed = "Closed"
    case reopened = "Reopened"

    var color: Color {
        switch self {
        case .draft: return .gray
        case .submitted: return .blue
        case .assigned: return .cyan
        case .inProgress: return .purple
        case .blocked: return .red
        case .needsReview: return .orange
        case .resolved: return .green
        case .closed: return Color.gray.opacity(0.5)
        case .reopened: return .pink
        }
    }

    var icon: String {
        switch self {
        case .draft: return "doc.text"
        case .submitted: return "paperplane.fill"
        case .assigned: return "person.badge.plus"
        case .inProgress: return "hammer.fill"
        case .blocked: return "hand.raised.fill"
        case .needsReview: return "eye.fill"
        case .resolved: return "checkmark.circle.fill"
        case .closed: return "lock.fill"
        case .reopened: return "arrow.counterclockwise.circle.fill"
        }
    }
}

/// Category/type of ticket
enum TicketCategory: String, Codable, CaseIterable {
    case bug = "Bug"
    case feature = "Feature Request"
    case enhancement = "Enhancement"
    case documentation = "Documentation"
    case question = "Question"
    case support = "Support"
    case security = "Security"
    case performance = "Performance"
    case infrastructure = "Infrastructure"

    var icon: String {
        switch self {
        case .bug: return "ladybug.fill"
        case .feature: return "star.fill"
        case .enhancement: return "sparkles"
        case .documentation: return "doc.text.fill"
        case .question: return "questionmark.circle.fill"
        case .support: return "person.fill.questionmark"
        case .security: return "lock.shield.fill"
        case .performance: return "speedometer"
        case .infrastructure: return "server.rack"
        }
    }
}

/// Team member who can be assigned tickets
struct TeamMember: Identifiable, Codable, Hashable {
    let id: UUID
    let username: String
    let displayName: String
    let email: String
    let role: String
    let avatarURL: String?
    let isOnline: Bool

    init(id: UUID = UUID(), username: String, displayName: String, email: String, role: String, avatarURL: String? = nil, isOnline: Bool = false) {
        self.id = id
        self.username = username
        self.displayName = displayName
        self.email = email
        self.role = role
        self.avatarURL = avatarURL
        self.isOnline = isOnline
    }
}

/// A ticket in the system
struct Ticket: Identifiable, Codable, Hashable {
    let id: UUID
    var ticketNumber: String
    var title: String
    var description: String
    var category: TicketCategory
    var priority: TicketPriority
    var status: TicketStatus

    let createdBy: TeamMember
    let createdAt: Date
    var updatedAt: Date

    var assignedTo: TeamMember?
    var assignedTeam: String?

    var watchers: [TeamMember]
    var tags: [String]

    var estimatedHours: Double?
    var actualHours: Double?
    var dueDate: Date?

    var relatedTickets: [UUID]
    var attachments: [TicketAttachment]

    var chatMessages: [ChatMessage]

    init(
        id: UUID = UUID(),
        ticketNumber: String,
        title: String,
        description: String,
        category: TicketCategory,
        priority: TicketPriority,
        status: TicketStatus = .draft,
        createdBy: TeamMember,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        assignedTo: TeamMember? = nil,
        assignedTeam: String? = nil,
        watchers: [TeamMember] = [],
        tags: [String] = [],
        estimatedHours: Double? = nil,
        actualHours: Double? = nil,
        dueDate: Date? = nil,
        relatedTickets: [UUID] = [],
        attachments: [TicketAttachment] = [],
        chatMessages: [ChatMessage] = []
    ) {
        self.id = id
        self.ticketNumber = ticketNumber
        self.title = title
        self.description = description
        self.category = category
        self.priority = priority
        self.status = status
        self.createdBy = createdBy
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.assignedTo = assignedTo
        self.assignedTeam = assignedTeam
        self.watchers = watchers
        self.tags = tags
        self.estimatedHours = estimatedHours
        self.actualHours = actualHours
        self.dueDate = dueDate
        self.relatedTickets = relatedTickets
        self.attachments = attachments
        self.chatMessages = chatMessages
    }
}

/// Attachment on a ticket
struct TicketAttachment: Identifiable, Codable, Hashable {
    let id: UUID
    let filename: String
    let fileURL: URL
    let fileSize: Int64
    let mimeType: String
    let uploadedBy: TeamMember
    let uploadedAt: Date

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
    }
}

/// Chat message in a ticket
struct ChatMessage: Identifiable, Codable, Hashable {
    let id: UUID
    let author: TeamMember
    let content: String
    let timestamp: Date
    var isEdited: Bool
    var editedAt: Date?
    var reactions: [MessageReaction]
    var attachments: [TicketAttachment]
    var mentions: [TeamMember]
    var isSystemMessage: Bool

    init(
        id: UUID = UUID(),
        author: TeamMember,
        content: String,
        timestamp: Date = Date(),
        isEdited: Bool = false,
        editedAt: Date? = nil,
        reactions: [MessageReaction] = [],
        attachments: [TicketAttachment] = [],
        mentions: [TeamMember] = [],
        isSystemMessage: Bool = false
    ) {
        self.id = id
        self.author = author
        self.content = content
        self.timestamp = timestamp
        self.isEdited = isEdited
        self.editedAt = editedAt
        self.reactions = reactions
        self.attachments = attachments
        self.mentions = mentions
        self.isSystemMessage = isSystemMessage
    }
}

/// Reaction to a chat message
struct MessageReaction: Identifiable, Codable, Hashable {
    let id: UUID
    let emoji: String
    let user: TeamMember

    init(id: UUID = UUID(), emoji: String, user: TeamMember) {
        self.id = id
        self.emoji = emoji
        self.user = user
    }
}

/// Activity log entry for ticket changes
struct TicketActivity: Identifiable, Codable {
    let id: UUID
    let ticketId: UUID
    let actor: TeamMember
    let action: String
    let oldValue: String?
    let newValue: String?
    let timestamp: Date

    var description: String {
        if let old = oldValue, let new = newValue {
            return "\(actor.displayName) changed \(action) from '\(old)' to '\(new)'"
        } else if let new = newValue {
            return "\(actor.displayName) set \(action) to '\(new)'"
        } else {
            return "\(actor.displayName) \(action)"
        }
    }
}

// MARK: - Ticket System Manager

/// Main manager for the enterprise ticket system
class EnterpriseTicketSystem: ObservableObject {
    static let shared = EnterpriseTicketSystem()

    @Published var tickets: [Ticket] = []
    @Published var currentUser: TeamMember?
    @Published var teamMembers: [TeamMember] = []
    @Published var teams: [String] = []
    @Published var activities: [TicketActivity] = []

    @Published var unreadNotifications: Int = 0

    // Real-time chat state
    @Published var activeTicketChat: UUID?
    @Published var typingUsers: [UUID: [TeamMember]] = [:]

    private var ticketCounter: Int = 1000

    init() {
        loadMockData()
    }

    // MARK: - Ticket Management

    func createTicket(
        title: String,
        description: String,
        category: TicketCategory,
        priority: TicketPriority,
        assignedTo: TeamMember? = nil,
        assignedTeam: String? = nil,
        tags: [String] = [],
        dueDate: Date? = nil
    ) -> Ticket {
        ticketCounter += 1
        let ticketNumber = "TKT-\(ticketCounter)"

        let creator = currentUser ?? TeamMember(
            username: "system",
            displayName: "System",
            email: "system@localhost",
            role: "Member"
        )

        let ticket = Ticket(
            ticketNumber: ticketNumber,
            title: title,
            description: description,
            category: category,
            priority: priority,
            status: .submitted,
            createdBy: creator,
            assignedTo: assignedTo,
            assignedTeam: assignedTeam,
            tags: tags,
            dueDate: dueDate
        )

        tickets.append(ticket)

        // Log activity
        logActivity(
            ticketId: ticket.id,
            actor: creator,
            action: "created ticket",
            oldValue: nil,
            newValue: ticketNumber
        )

        // Notify assignee
        if let assignee = assignedTo {
            notifyUser(assignee, about: ticket, message: "You've been assigned ticket \(ticketNumber)")
        }

        return ticket
    }

    func updateTicketStatus(_ ticketId: UUID, newStatus: TicketStatus) {
        guard let index = tickets.firstIndex(where: { $0.id == ticketId }),
              let user = currentUser else { return }

        let oldStatus = tickets[index].status.rawValue
        tickets[index].status = newStatus
        tickets[index].updatedAt = Date()

        logActivity(
            ticketId: ticketId,
            actor: user,
            action: "status",
            oldValue: oldStatus,
            newValue: newStatus.rawValue
        )

        // Add system message to chat
        addSystemMessage(
            to: ticketId,
            content: "\(user.displayName) changed status from \(oldStatus) to \(newStatus.rawValue)"
        )

        // Notify watchers
        notifyWatchers(of: tickets[index])
    }

    func assignTicket(_ ticketId: UUID, to member: TeamMember) {
        guard let index = tickets.firstIndex(where: { $0.id == ticketId }),
              let user = currentUser else { return }

        let oldAssignee = tickets[index].assignedTo?.displayName
        tickets[index].assignedTo = member
        tickets[index].updatedAt = Date()

        // Auto-update status if needed
        if tickets[index].status == .submitted {
            tickets[index].status = .assigned
        }

        logActivity(
            ticketId: ticketId,
            actor: user,
            action: "assignee",
            oldValue: oldAssignee,
            newValue: member.displayName
        )

        addSystemMessage(
            to: ticketId,
            content: "\(user.displayName) assigned this ticket to \(member.displayName)"
        )

        notifyUser(member, about: tickets[index], message: "You've been assigned ticket \(tickets[index].ticketNumber)")
    }

    func routeTicket(_ ticketId: UUID, toTeam team: String) {
        guard let index = tickets.firstIndex(where: { $0.id == ticketId }),
              let user = currentUser else { return }

        let oldTeam = tickets[index].assignedTeam
        tickets[index].assignedTeam = team
        tickets[index].updatedAt = Date()

        logActivity(
            ticketId: ticketId,
            actor: user,
            action: "team",
            oldValue: oldTeam,
            newValue: team
        )

        addSystemMessage(
            to: ticketId,
            content: "\(user.displayName) routed this ticket to \(team) team"
        )
    }

    func addWatcher(_ ticketId: UUID, watcher: TeamMember) {
        guard let index = tickets.firstIndex(where: { $0.id == ticketId }) else { return }

        if !tickets[index].watchers.contains(where: { $0.id == watcher.id }) {
            tickets[index].watchers.append(watcher)
            tickets[index].updatedAt = Date()
        }
    }

    func removeWatcher(_ ticketId: UUID, watcher: TeamMember) {
        guard let index = tickets.firstIndex(where: { $0.id == ticketId }) else { return }

        tickets[index].watchers.removeAll { $0.id == watcher.id }
        tickets[index].updatedAt = Date()
    }

    // MARK: - Real-Time Chat

    func sendMessage(to ticketId: UUID, content: String, mentions: [TeamMember] = []) {
        guard let index = tickets.firstIndex(where: { $0.id == ticketId }),
              let user = currentUser else { return }

        let message = ChatMessage(
            author: user,
            content: content,
            mentions: mentions
        )

        tickets[index].chatMessages.append(message)
        tickets[index].updatedAt = Date()

        // Notify mentioned users
        for mention in mentions {
            notifyUser(mention, about: tickets[index], message: "\(user.displayName) mentioned you in \(tickets[index].ticketNumber)")
        }

        // Notify watchers
        notifyWatchers(of: tickets[index])
    }

    func addReaction(to messageId: UUID, in ticketId: UUID, emoji: String) {
        guard let ticketIndex = tickets.firstIndex(where: { $0.id == ticketId }),
              let messageIndex = tickets[ticketIndex].chatMessages.firstIndex(where: { $0.id == messageId }),
              let user = currentUser else { return }

        let reaction = MessageReaction(emoji: emoji, user: user)
        tickets[ticketIndex].chatMessages[messageIndex].reactions.append(reaction)
    }

    func setTypingStatus(ticketId: UUID, isTyping: Bool) {
        guard let user = currentUser else { return }

        if isTyping {
            if var users = typingUsers[ticketId] {
                if !users.contains(where: { $0.id == user.id }) {
                    users.append(user)
                    typingUsers[ticketId] = users
                }
            } else {
                typingUsers[ticketId] = [user]
            }
        } else {
            typingUsers[ticketId]?.removeAll { $0.id == user.id }
        }
    }

    private func addSystemMessage(to ticketId: UUID, content: String) {
        guard let index = tickets.firstIndex(where: { $0.id == ticketId }),
              let user = currentUser else { return }

        let message = ChatMessage(
            author: user,
            content: content,
            isSystemMessage: true
        )

        tickets[index].chatMessages.append(message)
    }

    // MARK: - Search & Filter

    func searchTickets(query: String) -> [Ticket] {
        guard !query.isEmpty else { return tickets }

        return tickets.filter { ticket in
            ticket.title.localizedCaseInsensitiveContains(query) ||
            ticket.description.localizedCaseInsensitiveContains(query) ||
            ticket.ticketNumber.localizedCaseInsensitiveContains(query) ||
            ticket.tags.contains(where: { $0.localizedCaseInsensitiveContains(query) })
        }
    }

    func filterTickets(
        status: TicketStatus? = nil,
        priority: TicketPriority? = nil,
        category: TicketCategory? = nil,
        assignedTo: TeamMember? = nil,
        team: String? = nil
    ) -> [Ticket] {
        tickets.filter { ticket in
            (status == nil || ticket.status == status) &&
            (priority == nil || ticket.priority == priority) &&
            (category == nil || ticket.category == category) &&
            (assignedTo == nil || ticket.assignedTo?.id == assignedTo?.id) &&
            (team == nil || ticket.assignedTeam == team)
        }
    }

    func myTickets() -> [Ticket] {
        guard let user = currentUser else { return [] }
        return tickets.filter { $0.assignedTo?.id == user.id }
    }

    func myWatchedTickets() -> [Ticket] {
        guard let user = currentUser else { return [] }
        return tickets.filter { $0.watchers.contains(where: { $0.id == user.id }) }
    }

    // MARK: - Notifications

    private func notifyUser(_ user: TeamMember, about ticket: Ticket, message: String) {
        // In real implementation, this would send push notification or email
        // DEBUG: print("📬 Notification to \(user.displayName): \(message)")
        unreadNotifications += 1
    }

    private func notifyWatchers(of ticket: Ticket) {
        for watcher in ticket.watchers {
            if watcher.id != currentUser?.id {
                notifyUser(watcher, about: ticket, message: "Ticket \(ticket.ticketNumber) was updated")
            }
        }
    }

    // MARK: - Activity Logging

    private func logActivity(
        ticketId: UUID,
        actor: TeamMember,
        action: String,
        oldValue: String?,
        newValue: String?
    ) {
        let activity = TicketActivity(
            id: UUID(),
            ticketId: ticketId,
            actor: actor,
            action: action,
            oldValue: oldValue,
            newValue: newValue,
            timestamp: Date()
        )
        activities.append(activity)
    }

    func getActivities(for ticketId: UUID) -> [TicketActivity] {
        activities.filter { $0.ticketId == ticketId }.sorted { $0.timestamp > $1.timestamp }
    }

    // MARK: - Analytics

    func getTicketStats() -> TicketStatistics {
        TicketStatistics(
            total: tickets.count,
            open: tickets.filter { $0.status != .closed && $0.status != .resolved }.count,
            inProgress: tickets.filter { $0.status == .inProgress }.count,
            resolved: tickets.filter { $0.status == .resolved }.count,
            closed: tickets.filter { $0.status == .closed }.count,
            critical: tickets.filter { $0.priority == .critical }.count,
            avgResolutionTime: calculateAvgResolutionTime()
        )
    }

    private func calculateAvgResolutionTime() -> TimeInterval {
        let resolvedTickets = tickets.filter { $0.status == .resolved || $0.status == .closed }
        guard !resolvedTickets.isEmpty else { return 0 }

        let totalTime = resolvedTickets.reduce(0.0) { sum, ticket in
            sum + ticket.updatedAt.timeIntervalSince(ticket.createdAt)
        }

        return totalTime / Double(resolvedTickets.count)
    }

    // MARK: - Mock Data

    private func loadMockData() {
        // Create mock team members
        let john = TeamMember(username: "john", displayName: "John Smith", email: "john@company.com", role: "Product Manager", isOnline: true)
        let sarah = TeamMember(username: "sarah", displayName: "Sarah Johnson", email: "sarah@company.com", role: "Senior Developer", isOnline: true)
        let mike = TeamMember(username: "mike", displayName: "Mike Chen", email: "mike@company.com", role: "DevOps Engineer", isOnline: false)
        let emma = TeamMember(username: "emma", displayName: "Emma Davis", email: "emma@company.com", role: "QA Lead", isOnline: true)

        teamMembers = [john, sarah, mike, emma]
        teams = ["Engineering", "Product", "Design", "QA", "DevOps", "Support"]
        currentUser = john

        // Create sample tickets
        let ticket1 = createTicket(
            title: "Authentication fails after password reset",
            description: "Users are unable to log in after resetting their password. The reset email is sent successfully but login fails with 'Invalid credentials' error.",
            category: .bug,
            priority: .critical,
            assignedTo: sarah,
            assignedTeam: "Engineering",
            tags: ["auth", "critical", "user-facing"],
            dueDate: Date().addingTimeInterval(86400)
        )

        // Add some chat messages
        sendMessage(to: ticket1.id, content: "I've reproduced this issue. Looking into the session handling code.")
        sendMessage(to: ticket1.id, content: "Found the issue - password hash wasn't being updated in the session cache. Deploying fix now.")
    }
}

struct TicketStatistics {
    let total: Int
    let open: Int
    let inProgress: Int
    let resolved: Int
    let closed: Int
    let critical: Int
    let avgResolutionTime: TimeInterval

    var avgResolutionHours: Double {
        avgResolutionTime / 3600
    }
}