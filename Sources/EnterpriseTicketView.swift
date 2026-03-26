import SwiftUI

// MARK: - Main Ticket Dashboard View

struct EnterpriseTicketView: View {
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared
    @State private var selectedTicket: Ticket?
    @State private var showingCreateTicket = false
    @State private var searchQuery = ""
    @State private var filterStatus: TicketStatus?
    @State private var filterPriority: TicketPriority?
    @State private var selectedTab: TicketTab = .all

    enum TicketTab: String, CaseIterable {
        case all = "All Tickets"
        case myTickets = "My Tickets"
        case watching = "Watching"
        case team = "Team"
    }

    var filteredTickets: [Ticket] {
        var tickets = ticketSystem.tickets

        // Apply tab filter
        switch selectedTab {
        case .all:
            break
        case .myTickets:
            tickets = ticketSystem.myTickets()
        case .watching:
            tickets = ticketSystem.myWatchedTickets()
        case .team:
            if let userTeam = ticketSystem.currentUser?.role {
                tickets = tickets.filter { $0.assignedTeam == userTeam }
            }
        }

        // Apply search
        if !searchQuery.isEmpty {
            tickets = tickets.filter { ticket in
                ticket.title.localizedCaseInsensitiveContains(searchQuery) ||
                ticket.ticketNumber.localizedCaseInsensitiveContains(searchQuery)
            }
        }

        // Apply filters
        if let status = filterStatus {
            tickets = tickets.filter { $0.status == status }
        }
        if let priority = filterPriority {
            tickets = tickets.filter { $0.priority == priority }
        }

        return tickets.sorted { $0.updatedAt > $1.updatedAt }
    }

    var body: some View {
        NavigationSplitView {
            // Left sidebar - Ticket list
            VStack(spacing: 0) {
                // Header with stats
                TicketStatsHeader()

                Divider()

                // Tab selector
                Picker("View", selection: $selectedTab) {
                    ForEach(TicketTab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding()

                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    TextField("Search tickets...", text: $searchQuery)
                        .textFieldStyle(.plain)
                }
                .padding(8)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
                .padding(.horizontal)

                // Filters
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        FilterChip(
                            title: "Status",
                            selection: $filterStatus,
                            options: TicketStatus.allCases
                        )

                        FilterChip(
                            title: "Priority",
                            selection: $filterPriority,
                            options: TicketPriority.allCases
                        )
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 8)

                Divider()

                // Ticket list
                List(filteredTickets, selection: $selectedTicket) { ticket in
                    TicketListRow(ticket: ticket)
                        .tag(ticket)
                }
                .listStyle(.plain)

                Divider()

                // Create button
                Button {
                    showingCreateTicket = true
                } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Create Ticket")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .buttonStyle(.plain)
                .padding()
            }
            .frame(minWidth: 350)
            .navigationTitle("Tickets")
        } detail: {
            // Right panel - Ticket detail
            if let ticket = selectedTicket {
                TicketDetailView(ticket: ticket)
            } else {
                EmptyTicketView()
            }
        }
        .sheet(isPresented: $showingCreateTicket) {
            CreateTicketSheet()
        }
    }
}

// MARK: - Ticket Stats Header

struct TicketStatsHeader: View {
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared

    var stats: TicketStatistics {
        ticketSystem.getTicketStats()
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 20) {
                TicketStatBadge(value: stats.open, label: "Open", color: .blue)
                TicketStatBadge(value: stats.inProgress, label: "In Progress", color: .purple)
                TicketStatBadge(value: stats.critical, label: "Critical", color: .red)
            }
            .padding(.top, 12)

            HStack {
                Text("Avg Resolution: \(String(format: "%.1f", stats.avgResolutionHours))h")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                if ticketSystem.unreadNotifications > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "bell.badge.fill")
                        Text("\(ticketSystem.unreadNotifications)")
                    }
                    .font(.caption)
                    .foregroundColor(.orange)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .background(Color.gray.opacity(0.05))
    }
}

struct TicketStatBadge: View {
    let value: Int
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title2.bold())
                .foregroundColor(color)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Filter Chip

struct FilterChip<T: RawRepresentable & CaseIterable & Hashable>: View where T.RawValue == String {
    let title: String
    @Binding var selection: T?
    let options: [T]

    var body: some View {
        Menu {
            Button("All") {
                selection = nil
            }

            Divider()

            ForEach(Array(options), id: \.self) { option in
                Button(option.rawValue) {
                    selection = option
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(title)
                if let selected = selection {
                    Text(":")
                    Text(selected.rawValue)
                        .fontWeight(.semibold)
                }
                Image(systemName: "chevron.down")
                    .font(.caption)
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(selection != nil ? Color.blue.opacity(0.2) : Color.gray.opacity(0.1))
            .foregroundColor(selection != nil ? .blue : .primary)
            .cornerRadius(16)
        }
    }
}

// MARK: - Ticket List Row

struct TicketListRow: View {
    let ticket: Ticket

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                // Priority indicator
                Circle()
                    .fill(ticket.priority.color)
                    .frame(width: 8, height: 8)

                Text(ticket.ticketNumber)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)

                Spacer()

                // Status badge
                Text(ticket.status.rawValue)
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(ticket.status.color.opacity(0.2))
                    .foregroundColor(ticket.status.color)
                    .cornerRadius(8)
            }

            Text(ticket.title)
                .font(.body)
                .fontWeight(.medium)
                .lineLimit(2)

            HStack(spacing: 12) {
                // Category
                HStack(spacing: 4) {
                    Image(systemName: ticket.category.icon)
                    Text(ticket.category.rawValue)
                }
                .font(.caption)
                .foregroundColor(.secondary)

                if let assignee = ticket.assignedTo {
                    HStack(spacing: 4) {
                        Image(systemName: "person.fill")
                        Text(assignee.displayName)
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }

                Spacer()

                // Unread messages indicator
                if !ticket.chatMessages.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "message.fill")
                        Text("\(ticket.chatMessages.count)")
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                }
            }

            // Tags
            if !ticket.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(ticket.tags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(4)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Empty State

struct EmptyTicketView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 64))
                .foregroundColor(.gray)

            Text("Select a ticket")
                .font(.title2)
                .foregroundColor(.secondary)

            Text("Choose a ticket from the list to view details and chat")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Ticket Detail View

struct TicketDetailView: View {
    let ticket: Ticket
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared
    @State private var selectedDetailTab: DetailTab = .details

    enum DetailTab: String, CaseIterable {
        case details = "Details"
        case chat = "Chat"
        case activity = "Activity"
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            TicketDetailHeader(ticket: ticket)

            Divider()

            // Tab selector
            Picker("View", selection: $selectedDetailTab) {
                ForEach(DetailTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            // Content based on selected tab
            switch selectedDetailTab {
            case .details:
                TicketDetailsTab(ticket: ticket)
            case .chat:
                TicketChatTab(ticket: ticket)
            case .activity:
                TicketActivityTab(ticket: ticket)
            }
        }
        .navigationTitle(ticket.ticketNumber)
    }
}

// MARK: - Ticket Detail Header

struct TicketDetailHeader: View {
    let ticket: Ticket
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(ticket.ticketNumber)
                            .font(.title3.bold())

                        Image(systemName: ticket.priority.icon)
                            .foregroundColor(ticket.priority.color)
                    }

                    Text(ticket.title)
                        .font(.title2)
                        .fontWeight(.semibold)
                }

                Spacer()

                // Status menu
                Menu {
                    ForEach(TicketStatus.allCases, id: \.self) { status in
                        Button {
                            ticketSystem.updateTicketStatus(ticket.id, newStatus: status)
                        } label: {
                            HStack {
                                Image(systemName: status.icon)
                                Text(status.rawValue)
                            }
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: ticket.status.icon)
                        Text(ticket.status.rawValue)
                        Image(systemName: "chevron.down")
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(ticket.status.color.opacity(0.2))
                    .foregroundColor(ticket.status.color)
                    .cornerRadius(8)
                }
            }

            // Metadata
            HStack(spacing: 20) {
                HStack(spacing: 4) {
                    Image(systemName: "person.fill")
                    Text(ticket.createdBy.displayName)
                }

                if let assignee = ticket.assignedTo {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.right")
                        Text(assignee.displayName)
                        if assignee.isOnline {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 6, height: 6)
                        }
                    }
                }

                if let team = ticket.assignedTeam {
                    HStack(spacing: 4) {
                        Image(systemName: "person.3.fill")
                        Text(team)
                    }
                }

                Spacer()

                Text(ticket.createdAt, style: .relative)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.gray.opacity(0.05))
    }
}

// MARK: - Details Tab

struct TicketDetailsTab: View {
    let ticket: Ticket
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared
    @State private var showingAssignMenu = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Description
                VStack(alignment: .leading, spacing: 8) {
                    Text("Description")
                        .font(.headline)

                    Text(ticket.description)
                        .font(.body)
                        .foregroundColor(.primary)
                        .textSelection(.enabled)
                }

                Divider()

                // Metadata grid
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    MetadataField(label: "Category", value: ticket.category.rawValue, icon: ticket.category.icon)
                    MetadataField(label: "Priority", value: ticket.priority.rawValue, icon: ticket.priority.icon)

                    if let hours = ticket.estimatedHours {
                        MetadataField(label: "Estimated", value: "\(Int(hours))h", icon: "clock")
                    }

                    if let hours = ticket.actualHours {
                        MetadataField(label: "Actual", value: "\(Int(hours))h", icon: "clock.fill")
                    }

                    if let dueDate = ticket.dueDate {
                        MetadataField(label: "Due Date", value: dueDate.formatted(date: .abbreviated, time: .omitted), icon: "calendar")
                    }
                }

                Divider()

                // Assignment section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Assignment")
                        .font(.headline)

                    HStack {
                        if let assignee = ticket.assignedTo {
                            TeamMemberCard(member: assignee)
                        } else {
                            Button {
                                showingAssignMenu = true
                            } label: {
                                HStack {
                                    Image(systemName: "person.badge.plus")
                                    Text("Assign to someone")
                                }
                                .foregroundColor(.blue)
                            }
                        }

                        Spacer()

                        Menu {
                            ForEach(ticketSystem.teamMembers, id: \.id) { member in
                                Button(member.displayName) {
                                    ticketSystem.assignTicket(ticket.id, to: member)
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.title3)
                                .foregroundColor(.blue)
                        }
                    }

                    if let team = ticket.assignedTeam {
                        HStack {
                            Image(systemName: "person.3.fill")
                            Text(team)
                            Text("Team")
                        }
                        .font(.callout)
                        .foregroundColor(.secondary)
                    }
                }

                Divider()

                // Watchers
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Watchers")
                            .font(.headline)

                        Text("(\(ticket.watchers.count))")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Spacer()

                        Button {
                            // Add watcher
                        } label: {
                            Image(systemName: "plus.circle")
                        }
                    }

                    if ticket.watchers.isEmpty {
                        Text("No watchers yet")
                            .font(.callout)
                            .foregroundColor(.secondary)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(ticket.watchers, id: \.id) { watcher in
                                    TeamMemberChip(member: watcher)
                                }
                            }
                        }
                    }
                }

                Divider()

                // Tags
                VStack(alignment: .leading, spacing: 12) {
                    Text("Tags")
                        .font(.headline)

                    if ticket.tags.isEmpty {
                        Text("No tags")
                            .font(.callout)
                            .foregroundColor(.secondary)
                    } else {
                        FlowLayout(spacing: 8) {
                            ForEach(ticket.tags, id: \.self) { tag in
                                Text("#\(tag)")
                                    .font(.caption)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.blue.opacity(0.2))
                                    .foregroundColor(.blue)
                                    .cornerRadius(12)
                            }
                        }
                    }
                }

                // Attachments
                if !ticket.attachments.isEmpty {
                    Divider()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Attachments")
                            .font(.headline)

                        ForEach(ticket.attachments) { attachment in
                            AttachmentRow(attachment: attachment)
                        }
                    }
                }
            }
            .padding()
        }
    }
}

struct MetadataField: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)

            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(value)
            }
            .font(.callout)
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

struct TeamMemberCard: View {
    let member: TeamMember

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.blue.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay(
                    Text(member.displayName.prefix(2).uppercased())
                        .font(.caption.bold())
                        .foregroundColor(.blue)
                )

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(member.displayName)
                        .font(.body.bold())

                    if member.isOnline {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 6, height: 6)
                    }
                }

                Text(member.role)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

struct TeamMemberChip: View {
    let member: TeamMember

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Color.blue.opacity(0.2))
                .frame(width: 24, height: 24)
                .overlay(
                    Text(member.displayName.prefix(1).uppercased())
                        .font(.caption2.bold())
                        .foregroundColor(.blue)
                )

            Text(member.displayName)
                .font(.caption)

            if member.isOnline {
                Circle()
                    .fill(Color.green)
                    .frame(width: 4, height: 4)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(16)
    }
}

struct AttachmentRow: View {
    let attachment: TicketAttachment

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "doc.fill")
                .font(.title2)
                .foregroundColor(.blue)

            VStack(alignment: .leading, spacing: 2) {
                Text(attachment.filename)
                    .font(.body)

                HStack(spacing: 8) {
                    Text(attachment.formattedSize)
                    Text("•")
                    Text("by \(attachment.uploadedBy.displayName)")
                    Text("•")
                    Text(attachment.uploadedAt, style: .relative)
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }

            Spacer()

            Button {
                // Download attachment
            } label: {
                Image(systemName: "arrow.down.circle")
                    .font(.title3)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }
}

// MARK: - Chat Tab

struct TicketChatTab: View {
    let ticket: Ticket
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared
    @State private var messageText = ""
    @State private var isTyping = false
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Messages list
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(ticket.chatMessages) { message in
                            ChatMessageRow(message: message, ticketId: ticket.id)
                                .id(message.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: ticket.chatMessages.count) { _ in
                    if let lastMessage = ticket.chatMessages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }

            // Typing indicators
            if let typingUsers = ticketSystem.typingUsers[ticket.id], !typingUsers.isEmpty {
                HStack {
                    Text("\(typingUsers.map { $0.displayName }.joined(separator: ", ")) \(typingUsers.count == 1 ? "is" : "are") typing...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.vertical, 4)
            }

            Divider()

            // Message input
            HStack(spacing: 12) {
                Button {
                    // Attach file
                } label: {
                    Image(systemName: "paperclip")
                        .font(.title3)
                        .foregroundColor(.blue)
                }

                TextField("Type a message...", text: $messageText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .focused($isTextFieldFocused)
                    .onChange(of: messageText) { newValue in
                        if !newValue.isEmpty && !isTyping {
                            isTyping = true
                            ticketSystem.setTypingStatus(ticketId: ticket.id, isTyping: true)
                        } else if newValue.isEmpty && isTyping {
                            isTyping = false
                            ticketSystem.setTypingStatus(ticketId: ticket.id, isTyping: false)
                        }
                    }
                    .lineLimit(1...5)

                Button {
                    sendMessage()
                } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.title3)
                        .foregroundColor(messageText.isEmpty ? .gray : .blue)
                }
                .disabled(messageText.isEmpty)
            }
            .padding()
            .background(Color.gray.opacity(0.05))
        }
        .onAppear {
            ticketSystem.activeTicketChat = ticket.id
        }
        .onDisappear {
            if isTyping {
                ticketSystem.setTypingStatus(ticketId: ticket.id, isTyping: false)
            }
        }
    }

    private func sendMessage() {
        guard !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        ticketSystem.sendMessage(to: ticket.id, content: messageText)
        messageText = ""
        isTyping = false
        ticketSystem.setTypingStatus(ticketId: ticket.id, isTyping: false)
    }
}

struct ChatMessageRow: View {
    let message: ChatMessage
    let ticketId: UUID
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared

    var isCurrentUser: Bool {
        message.author.id == ticketSystem.currentUser?.id
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if !isCurrentUser && !message.isSystemMessage {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 36, height: 36)
                    .overlay(
                        Text(message.author.displayName.prefix(2).uppercased())
                            .font(.caption.bold())
                            .foregroundColor(.blue)
                    )
            }

            VStack(alignment: isCurrentUser ? .trailing : .leading, spacing: 4) {
                if !message.isSystemMessage {
                    Text(message.author.displayName)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                }

                HStack(spacing: 8) {
                    if isCurrentUser && !message.isSystemMessage {
                        Spacer()
                    }

                    Text(message.content)
                        .font(message.isSystemMessage ? .caption : .body)
                        .foregroundColor(message.isSystemMessage ? .secondary : .primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            message.isSystemMessage ? Color.clear :
                            isCurrentUser ? Color.blue.opacity(0.2) : Color.gray.opacity(0.1)
                        )
                        .cornerRadius(16)
                        .textSelection(.enabled)

                    if !isCurrentUser && !message.isSystemMessage {
                        Spacer()
                    }
                }

                HStack(spacing: 8) {
                    Text(message.timestamp, style: .time)
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    if message.isEdited {
                        Text("(edited)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                // Reactions
                if !message.reactions.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(Array(Dictionary(grouping: message.reactions, by: \.emoji).sorted(by: { $0.key < $1.key })), id: \.key) { emoji, reactions in
                            Button {
                                ticketSystem.addReaction(to: message.id, in: ticketId, emoji: emoji)
                            } label: {
                                HStack(spacing: 4) {
                                    Text(emoji)
                                    Text("\(reactions.count)")
                                        .font(.caption2)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(12)
                            }
                        }
                    }
                }
            }

            if isCurrentUser && !message.isSystemMessage {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 36, height: 36)
                    .overlay(
                        Text(message.author.displayName.prefix(2).uppercased())
                            .font(.caption.bold())
                            .foregroundColor(.blue)
                    )
            }
        }
    }
}

// MARK: - Activity Tab

struct TicketActivityTab: View {
    let ticket: Ticket
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared

    var activities: [TicketActivity] {
        ticketSystem.getActivities(for: ticket.id)
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                ForEach(activities) { activity in
                    TicketActivityRow(activity: activity)
                }

                if activities.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "clock")
                            .font(.largeTitle)
                            .foregroundColor(.gray)

                        Text("No activity yet")
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
                }
            }
            .padding()
        }
    }
}

struct TicketActivityRow: View {
    let activity: TicketActivity

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(Color.blue.opacity(0.2))
                .frame(width: 32, height: 32)
                .overlay(
                    Image(systemName: activityIcon)
                        .font(.caption)
                        .foregroundColor(.blue)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(activity.description)
                    .font(.body)

                Text(activity.timestamp, style: .relative)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
    }

    var activityIcon: String {
        if activity.action.contains("status") {
            return "arrow.right.circle.fill"
        } else if activity.action.contains("assigned") {
            return "person.badge.plus.fill"
        } else if activity.action.contains("created") {
            return "plus.circle.fill"
        } else {
            return "pencil.circle.fill"
        }
    }
}

// MARK: - Create Ticket Sheet

struct CreateTicketSheet: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared

    @State private var title = ""
    @State private var description = ""
    @State private var category: TicketCategory = .bug
    @State private var priority: TicketPriority = .medium
    @State private var assignee: TeamMember?
    @State private var team: String?
    @State private var tags: [String] = []
    @State private var newTag = ""

    var body: some View {
        NavigationView {
            Form {
                Section("Basic Information") {
                    TextField("Title", text: $title)

                    Picker("Category", selection: $category) {
                        ForEach(TicketCategory.allCases, id: \.self) { cat in
                            Label(cat.rawValue, systemImage: cat.icon).tag(cat)
                        }
                    }

                    Picker("Priority", selection: $priority) {
                        ForEach(TicketPriority.allCases, id: \.self) { pri in
                            Label(pri.rawValue, systemImage: pri.icon).tag(pri)
                        }
                    }
                }

                Section("Description") {
                    TextEditor(text: $description)
                        .frame(minHeight: 100)
                }

                Section("Assignment") {
                    Picker("Assign to", selection: $assignee) {
                        Text("Unassigned").tag(nil as TeamMember?)
                        ForEach(ticketSystem.teamMembers, id: \.id) { member in
                            Text(member.displayName).tag(member as TeamMember?)
                        }
                    }

                    Picker("Team", selection: $team) {
                        Text("No team").tag(nil as String?)
                        ForEach(ticketSystem.teams, id: \.self) { team in
                            Text(team).tag(team as String?)
                        }
                    }
                }

                Section("Tags") {
                    ForEach(tags, id: \.self) { tag in
                        HStack {
                            Text("#\(tag)")
                            Spacer()
                            Button(role: .destructive) {
                                tags.removeAll { $0 == tag }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                            }
                        }
                    }

                    HStack {
                        TextField("Add tag", text: $newTag)
                        Button("Add") {
                            if !newTag.isEmpty {
                                tags.append(newTag)
                                newTag = ""
                            }
                        }
                        .disabled(newTag.isEmpty)
                    }
                }
            }
            .navigationTitle("Create Ticket")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createTicket()
                    }
                    .disabled(title.isEmpty || description.isEmpty)
                }
            }
        }
    }

    private func createTicket() {
        _ = ticketSystem.createTicket(
            title: title,
            description: description,
            category: category,
            priority: priority,
            assignedTo: assignee,
            assignedTeam: team,
            tags: tags
        )
        dismiss()
    }
}

// MARK: - Flow Layout (for tags)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(
            in: proposal.replacingUnspecifiedDimensions().width,
            subviews: subviews,
            spacing: spacing
        )
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(
            in: bounds.width,
            subviews: subviews,
            spacing: spacing
        )
        for (index, frame) in result.frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    struct FlowResult {
        var frames: [CGRect] = []
        var size: CGSize = .zero

        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var currentX: CGFloat = 0
            var currentY: CGFloat = 0
            var lineHeight: CGFloat = 0

            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)

                if currentX + size.width > maxWidth && currentX > 0 {
                    currentX = 0
                    currentY += lineHeight + spacing
                    lineHeight = 0
                }

                frames.append(CGRect(x: currentX, y: currentY, width: size.width, height: size.height))

                currentX += size.width + spacing
                lineHeight = max(lineHeight, size.height)
            }

            self.size = CGSize(width: maxWidth, height: currentY + lineHeight)
        }
    }
}