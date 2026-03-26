import SwiftUI

struct SprintKanbanView: View {
    @StateObject private var sprintManager = SprintBurndownManager.shared
    @State private var selectedSprintId: UUID?
    @State private var showingNewSprint = false
    @State private var showingNewGoal = false
    @State private var draggedGoal: SprintBurndownManager.SprintGoal?
    @State private var showSuccessCelebration = false
    @State private var hoveredCard: UUID?

    private var selectedSprint: SprintBurndownManager.Sprint? {
        if let id = selectedSprintId {
            return sprintManager.sprints.first(where: { $0.id == id })
        }
        return sprintManager.currentSprint
    }

    var body: some View {
        HSplitView {
            // Left Sidebar - Sprints & Projects
            sidebar
                .frame(minWidth: 250, maxWidth: 300)

            // Main Kanban Board
            if let sprint = selectedSprint {
                kanbanBoard(for: sprint)
            } else {
                emptyState
            }
        }
        .sheet(isPresented: $showingNewSprint) {
            NewSprintSheet()
        }
        .sheet(isPresented: $showingNewGoal) {
            if let sprint = selectedSprint {
                NewGoalSheet(sprint: sprint)
            }
        }
        .overlay(
            SuccessCelebration(show: $showSuccessCelebration)
        )
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with glow
            HStack {
                Text("📊 Sprint Management")
                    .font(.headline)
                    .shimmer()
                Spacer()
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                        showingNewSprint = true
                    }
                }) {
                    Image(systemName: "plus.circle.fill")
                        .breathing()
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            // Active Sprint
            if let currentSprint = sprintManager.currentSprint {
                VStack(alignment: .leading, spacing: 8) {
                    Text("ACTIVE SPRINT")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    SprintCard(sprint: currentSprint, isSelected: selectedSprintId == currentSprint.id)
                        .onTapGesture {
                            selectedSprintId = currentSprint.id
                        }
                }
                .padding()

                Divider()
            }

            // All Sprints
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text("ALL SPRINTS")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)

                    ForEach(sprintManager.sprints) { sprint in
                        SprintCard(sprint: sprint, isSelected: selectedSprintId == sprint.id)
                            .onTapGesture {
                                selectedSprintId = sprint.id
                            }
                            .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
        }
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - Kanban Board

    private func kanbanBoard(for sprint: SprintBurndownManager.Sprint) -> some View {
        VStack(spacing: 0) {
            // Header
            header(for: sprint)

            Divider()

            // Kanban Columns
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(alignment: .top, spacing: 16) {
                    kanbanColumn(status: .backlog, sprint: sprint)
                    kanbanColumn(status: .todo, sprint: sprint)
                    kanbanColumn(status: .inProgress, sprint: sprint)
                    kanbanColumn(status: .review, sprint: sprint)
                    kanbanColumn(status: .done, sprint: sprint)
                    kanbanColumn(status: .blocked, sprint: sprint)
                }
                .padding()
            }
        }
    }

    private func header(for sprint: SprintBurndownManager.Sprint) -> some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading) {
                    Text(sprint.name)
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("\(sprint.startDate.formatted(date: .abbreviated, time: .omitted)) - \(sprint.endDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Status Badge
                Text(sprint.status.rawValue)
                    .font(.caption)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(statusColor(sprint.status))
                    .foregroundColor(.white)
                    .cornerRadius(12)

                // Days Remaining
                VStack {
                    Text("\(sprint.daysRemaining)")
                        .font(.title)
                        .fontWeight(.bold)
                    Text("days left")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)

                Button("Add Goal") {
                    showingNewGoal = true
                }
                .buttonStyle(.borderedProminent)
            }

            // Progress Bar
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Sprint Progress")
                        .font(.caption)
                    Spacer()
                    Text("\(Int(sprint.burndownPercentage * 100))%")
                        .font(.caption)
                        .fontWeight(.bold)
                }

                ProgressView(value: sprint.burndownPercentage)
                    .progressViewStyle(.linear)
                    .tint(.green)
            }
        }
        .padding()
        .background(Color(NSColor.windowBackgroundColor))
    }

    private func statusColor(_ status: SprintBurndownManager.Sprint.SprintStatus) -> Color {
        switch status {
        case .planning: return .orange
        case .active: return .green
        case .completed: return .blue
        case .archived: return .gray
        }
    }

    // MARK: - Kanban Column

    private func kanbanColumn(status: SprintBurndownManager.SprintGoal.GoalStatus, sprint: SprintBurndownManager.Sprint) -> some View {
        let goals = sprint.goals.filter { $0.status == status }
        let totalPoints = goals.reduce(0) { $0 + $1.storyPoints }

        return VStack(alignment: .leading, spacing: 12) {
            // Column Header
            HStack {
                Circle()
                    .fill(columnColor(status))
                    .frame(width: 8, height: 8)

                Text(status.rawValue)
                    .font(.headline)

                Spacer()

                Text("\(goals.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("(\(totalPoints) pts)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(6)

            // Goals - no ScrollView so drop targets work
            VStack(spacing: 8) {
                ForEach(goals) { goal in
                    GoalCard(goal: goal, sprint: sprint)
                        .onDrag {
                            self.draggedGoal = goal
                            return NSItemProvider(object: goal.id.uuidString as NSString)
                        }
                }
            }

            // Empty drop area to ensure column is always droppable
            Spacer()
                .frame(minHeight: 100)
        }
        .frame(width: 280)
        .frame(minHeight: 300)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.windowBackgroundColor).opacity(0.5))
        )
        .contentShape(Rectangle())
        .onDrop(of: [.text], delegate: DropDelegate(status: status, sprint: sprint, draggedGoal: $draggedGoal))
    }

    private func columnColor(_ status: SprintBurndownManager.SprintGoal.GoalStatus) -> Color {
        switch status {
        case .backlog: return .gray
        case .todo: return .blue
        case .inProgress: return .orange
        case .review: return .purple
        case .done: return .green
        case .blocked: return .red
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 64))
                .foregroundColor(.secondary)

            Text("No Active Sprint")
                .font(.title)
                .fontWeight(.bold)

            Text("Create a new sprint to start tracking your project goals")
                .foregroundColor(.secondary)

            Button("Create Sprint") {
                showingNewSprint = true
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Sprint Card

struct SprintCard: View {
    let sprint: SprintBurndownManager.Sprint
    let isSelected: Bool
    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(sprint.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Spacer()

                // Animated status indicator
                if sprint.status == .active {
                    PulsingView(color: .green, size: 8)
                } else {
                    Circle()
                        .fill(Color.gray)
                        .frame(width: 8, height: 8)
                }
            }

            HStack {
                Text("\(sprint.goals.count) goals")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text("\(Int(sprint.burndownPercentage * 100))%")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.green)
                    .glow(color: .green.opacity(0.5), radius: isHovered ? 5 : 0)
            }

            // Animated progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.green.opacity(0.2))
                        .frame(height: 6)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.green, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * sprint.burndownPercentage, height: 6)
                        .glow(color: .green, radius: 3)
                }
            }
            .frame(height: 6)
        }
        .padding()
        .background(
            ZStack {
                if isSelected {
                    GlassmorphicBackground(color: .accentColor)
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(NSColor.controlBackgroundColor))
                }
            }
        )
        .cornerRadius(12)
        .springScale(isActive: isHovered)
        .shadow(color: isSelected ? .blue.opacity(0.5) : .clear, radius: 10)
        .onHover { hovering in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isHovered = hovering
            }
        }
    }
}

// MARK: - Goal Card

struct GoalCard: View {
    let goal: SprintBurndownManager.SprintGoal
    let sprint: SprintBurndownManager.Sprint
    @State private var isHovered = false
    @State private var showParticles = false
    @State private var showingDetail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(goal.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()

                // Animated story points badge
                Text("\(goal.storyPoints) pts")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.blue, .purple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .glow(color: .blue.opacity(0.5), radius: isHovered ? 5 : 0)
                    )
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }

            if !goal.description.isEmpty {
                Text(goal.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            // Assignees with avatars
            if !goal.assignedTo.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "person.fill")
                        .font(.caption2)
                        .foregroundColor(.blue)
                    Text(goal.assignedTo.joined(separator: ", "))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            // Animated Subtasks Progress
            if !goal.subtasks.isEmpty {
                HStack {
                    Image(systemName: "checklist")
                        .font(.caption2)
                        .foregroundColor(.green)
                    Text("\(goal.subtasks.filter { $0.completed }.count)/\(goal.subtasks.count)")
                        .font(.caption2)
                    Spacer()

                    // Mini progress ring
                    ZStack {
                        Circle()
                            .stroke(Color.gray.opacity(0.2), lineWidth: 3)
                            .frame(width: 24, height: 24)

                        Circle()
                            .trim(from: 0, to: goal.completionPercentage)
                            .stroke(
                                LinearGradient(
                                    colors: [.green, .blue],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                style: StrokeStyle(lineWidth: 3, lineCap: .round)
                            )
                            .frame(width: 24, height: 24)
                            .rotationEffect(.degrees(-90))
                            .animation(.spring(response: 0.6), value: goal.completionPercentage)
                    }
                }
            }

            // Status indicator
            if goal.status == .done {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .glow(color: .green, radius: 5)
                    Text("Completed")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(.green)
                }
            } else if goal.status == .blocked {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                        .glow(color: .red, radius: 5)
                    Text("Blocked")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(.red)
                }
            }

            // Move buttons
            HStack(spacing: 6) {
                if goal.status != .backlog {
                    Button {
                        let prev = previousStatus(goal.status)
                        SprintBurndownManager.shared.updateGoalStatus(goal.id, in: sprint.id, newStatus: prev)
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "chevron.left")
                            Text(previousStatus(goal.status).rawValue)
                        }
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.2))
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                if goal.status != .done {
                    Button {
                        let next = nextStatus(goal.status)
                        SprintBurndownManager.shared.updateGoalStatus(goal.id, in: sprint.id, newStatus: next)
                    } label: {
                        HStack(spacing: 3) {
                            Text(nextStatus(goal.status).rawValue)
                            Image(systemName: "chevron.right")
                        }
                        .font(.caption2)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue)
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding()
        .background(
            ZStack {
                // Glassmorphic background
                RoundedRectangle(cornerRadius: 12)
                    .fill(.ultraThinMaterial)

                // Status glow
                if goal.status == .inProgress {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            LinearGradient(
                                colors: [.orange, .yellow],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                        .glow(color: .orange.opacity(0.5), radius: 5)
                }
            }
        )
        .cornerRadius(12)
        .springScale(isActive: isHovered)
        .shadow(
            color: goal.status == .done ? .green.opacity(0.3) : .black.opacity(0.1),
            radius: isHovered ? 8 : 4,
            y: isHovered ? 4 : 2
        )
        .overlay(
            ParticleSystem(trigger: showParticles)
        )
        .onHover { hovering in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                isHovered = hovering
            }
        }
        .onTapGesture(count: 2) {
            showingDetail = true
        }
        .sheet(isPresented: $showingDetail) {
            GoalDetailSheet(goal: goal, sprint: sprint)
        }
    }

    private func nextStatus(_ status: SprintBurndownManager.SprintGoal.GoalStatus) -> SprintBurndownManager.SprintGoal.GoalStatus {
        switch status {
        case .backlog: return .todo
        case .todo: return .inProgress
        case .inProgress: return .review
        case .review: return .done
        case .done: return .done
        case .blocked: return .inProgress
        }
    }

    private func previousStatus(_ status: SprintBurndownManager.SprintGoal.GoalStatus) -> SprintBurndownManager.SprintGoal.GoalStatus {
        switch status {
        case .backlog: return .backlog
        case .todo: return .backlog
        case .inProgress: return .todo
        case .review: return .inProgress
        case .done: return .review
        case .blocked: return .backlog
        }
    }
}

// MARK: - Goal Detail Sheet

struct GoalDetailSheet: View {
    let goal: SprintBurndownManager.SprintGoal
    let sprint: SprintBurndownManager.Sprint
    @Environment(\.dismiss) private var dismiss
    @State private var title: String = ""
    @State private var description: String = ""
    @State private var notes: String = ""
    @State private var assignedTo: String = ""
    @State private var storyPoints: Int = 1

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Goal Details")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text(goal.status.rawValue)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.blue.opacity(0.2)))
                }
                Spacer()
                Button("Close") { dismiss() }
                    .keyboardShortcut(.escape)
            }
            .padding()

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Title
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Title")
                            .font(.headline)
                        TextField("Goal title", text: $title)
                            .textFieldStyle(.roundedBorder)
                            .font(.title3)
                    }

                    // Description
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Description")
                            .font(.headline)
                        TextField("What needs to be done", text: $description)
                            .textFieldStyle(.roundedBorder)
                    }

                    // Notes
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Notes")
                            .font(.headline)
                        TextEditor(text: $notes)
                            .font(.body)
                            .frame(minHeight: 120)
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color(NSColor.controlBackgroundColor))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                    }

                    HStack(spacing: 20) {
                        // Assigned To
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Assigned To")
                                .font(.headline)
                            TextField("Names (comma separated)", text: $assignedTo)
                                .textFieldStyle(.roundedBorder)
                        }

                        // Story Points
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Story Points")
                                .font(.headline)
                            Stepper("\(storyPoints) pts", value: $storyPoints, in: 1...100)
                        }
                        .frame(width: 150)
                    }

                    // Subtasks
                    if !goal.subtasks.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Subtasks")
                                .font(.headline)
                            ForEach(goal.subtasks) { subtask in
                                HStack {
                                    Image(systemName: subtask.completed ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(subtask.completed ? .green : .gray)
                                    Text(subtask.title)
                                        .font(.body)
                                }
                            }
                        }
                    }

                    // Created date
                    HStack {
                        Text("Created:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(goal.createdDate, style: .date)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        if let completed = goal.completedDate {
                            Spacer()
                            Text("Completed:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(completed, style: .date)
                                .font(.caption)
                                .foregroundColor(.green)
                        }
                    }
                }
                .padding()
            }

            Divider()

            // Save button
            HStack {
                Spacer()
                Button("Save") {
                    let assignees = assignedTo.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }
                    SprintBurndownManager.shared.updateGoal(
                        goal.id,
                        in: sprint.id,
                        title: title,
                        description: description,
                        notes: notes,
                        assignedTo: assignees,
                        storyPoints: storyPoints
                    )
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return)
            }
            .padding()
        }
        .frame(width: 550, height: 600)
        .onAppear {
            title = goal.title
            description = goal.description
            notes = goal.notes ?? ""
            assignedTo = goal.assignedTo.joined(separator: ", ")
            storyPoints = goal.storyPoints
        }
    }
}

// MARK: - Drop Delegate

struct DropDelegate: SwiftUI.DropDelegate {
    let status: SprintBurndownManager.SprintGoal.GoalStatus
    let sprint: SprintBurndownManager.Sprint
    @Binding var draggedGoal: SprintBurndownManager.SprintGoal?

    func validateDrop(info: DropInfo) -> Bool {
        return draggedGoal != nil
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        guard let goal = draggedGoal else { return false }

        SprintBurndownManager.shared.updateGoalStatus(goal.id, in: sprint.id, newStatus: status)
        draggedGoal = nil
        return true
    }
}

// MARK: - New Sprint Sheet

struct NewSprintSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var startDate = Date()
    @State private var endDate = Date().addingTimeInterval(14 * 24 * 60 * 60) // 2 weeks
    @State private var velocity = 30

    var body: some View {
        VStack(spacing: 20) {
            Text("Create New Sprint")
                .font(.title2)
                .fontWeight(.bold)

            Form {
                TextField("Sprint Name", text: $name)
                DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                DatePicker("End Date", selection: $endDate, displayedComponents: .date)
                Stepper("Velocity: \(velocity) pts/day", value: $velocity, in: 1...100)
            }
            .padding()

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.escape)

                Button("Create") {
                    let _ = SprintBurndownManager.shared.createSprint(
                        name: name,
                        startDate: startDate,
                        endDate: endDate,
                        velocity: velocity
                    )
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.isEmpty)
            }
        }
        .padding()
        .frame(width: 400)
    }
}

// MARK: - New Goal Sheet

struct NewGoalSheet: View {
    @Environment(\.dismiss) private var dismiss
    let sprint: SprintBurndownManager.Sprint

    @State private var title = ""
    @State private var description = ""
    @State private var storyPoints = 3
    @State private var assignees = ""

    var body: some View {
        VStack(spacing: 20) {
            Text("Add Goal to \(sprint.name)")
                .font(.title2)
                .fontWeight(.bold)

            Form {
                TextField("Goal Title", text: $title)
                TextField("Description", text: $description)
                    .lineLimit(5)
                Stepper("Story Points: \(storyPoints)", value: $storyPoints, in: 1...21)
                TextField("Assignees (comma separated)", text: $assignees)
            }
            .padding()

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.escape)

                Button("Add Goal") {
                    let assigneeList = assignees.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
                    SprintBurndownManager.shared.addGoal(
                        to: sprint,
                        title: title,
                        description: description,
                        storyPoints: storyPoints,
                        assignedTo: assigneeList
                    )
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(title.isEmpty)
            }
        }
        .padding()
        .frame(width: 500)
    }
}