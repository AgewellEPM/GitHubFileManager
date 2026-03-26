import SwiftUI

struct LibraryDashboardView: View {
    @StateObject private var database = LibraryDatabase.shared
    @EnvironmentObject var appState: AppState
    @State private var selectedTab = 0
    @State private var searchText = ""
    @State private var showingUserStats = false
    @State private var selectedUser: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Top bar with close button
            HStack {
                Text("Library Management System")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.gray)
                        .background(Circle().fill(Color.black))
                }
                .buttonStyle(.plain)
                .help("Close dashboard")
                .keyboardShortcut(.escape, modifiers: [])
            }
            .padding()
            .background(Color.black.opacity(0.8))

            // Header
            LibraryDashboardHeaderView()

            // Tab selector
            Picker("View", selection: $selectedTab) {
                Text("Active Checkouts").tag(0)
                Text("Activity Log").tag(1)
                Text("Reservations").tag(2)
                Text("Statistics").tag(3)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding()

            // Content
            switch selectedTab {
            case 0:
                ActiveCheckoutsView(searchText: $searchText)
            case 1:
                LibraryActivityLogView(searchText: $searchText)
            case 2:
                ReservationsView()
            case 3:
                StatisticsView()
            default:
                EmptyView()
            }
        }
        .background(Color.black)
    }
}

// MARK: - Header

struct LibraryDashboardHeaderView: View {
    @StateObject private var database = LibraryDatabase.shared

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("\(database.activeCheckouts.count) projects checked out • \(database.reservations.count) reservations")
                    .font(.body)
                    .foregroundColor(.gray)

                Spacer()

                // Quick stats
                HStack(spacing: 20) {
                    StatBadge(
                        icon: "clock.fill",
                        value: "\(overdueCount)",
                        label: "Overdue",
                        color: overdueCount > 0 ? .red : .green
                    )

                    StatBadge(
                        icon: "person.2.fill",
                        value: "\(activeUsers)",
                        label: "Active Users",
                        color: .blue
                    )

                    StatBadge(
                        icon: "lock.fill",
                        value: "\(lockedProjects)",
                        label: "Locked",
                        color: .orange
                    )
                }
            }
            .padding()
            .background(Color.black.opacity(0.5))

            Divider()
        }
    }

    private var overdueCount: Int {
        database.activeCheckouts.filter { checkout in
            if let returnDate = checkout.expectedReturnDate {
                return Date() > returnDate
            }
            return false
        }.count
    }

    private var activeUsers: Int {
        Set(database.activeCheckouts.map { $0.checkedOutBy }).count
    }

    private var lockedProjects: Int {
        database.activeCheckouts.filter { $0.isLocked }.count
    }
}

struct StatBadge: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption)
                Text(value)
                    .font(.title3)
                    .fontWeight(.bold)
            }
            .foregroundColor(color)

            Text(label)
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(color.opacity(0.1))
        )
    }
}

// MARK: - Active Checkouts View

struct ActiveCheckoutsView: View {
    @StateObject private var database = LibraryDatabase.shared
    @Binding var searchText: String

    private var filteredCheckouts: [ActiveCheckout] {
        if searchText.isEmpty {
            return database.activeCheckouts
        }
        return database.activeCheckouts.filter {
            $0.repositoryName.localizedCaseInsensitiveContains(searchText) ||
            $0.checkedOutBy.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(filteredCheckouts) { checkout in
                    ActiveCheckoutCard(checkout: checkout)
                }

                if filteredCheckouts.isEmpty {
                    EmptyStateView(
                        icon: "building.columns",
                        title: searchText.isEmpty ? "No Active Checkouts" : "No Results",
                        message: searchText.isEmpty ? "All projects are available for checkout" : "No checkouts match your search"
                    )
                    .padding(.top, 100)
                }
            }
            .padding()
        }
    }
}

struct ActiveCheckoutCard: View {
    let checkout: ActiveCheckout
    @State private var isExpanded = false
    @StateObject private var database = LibraryDatabase.shared

    private var isOverdue: Bool {
        if let returnDate = checkout.expectedReturnDate {
            return Date() > returnDate
        }
        return false
    }

    private var daysRemaining: Int {
        if let returnDate = checkout.expectedReturnDate {
            let days = Calendar.current.dateComponents([.day], from: Date(), to: returnDate).day ?? 0
            return max(0, days)
        }
        return 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Main info
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(checkout.repositoryName)
                            .font(.headline)
                            .foregroundColor(.white)

                        if checkout.isLocked {
                            Image(systemName: "lock.fill")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }

                        if isOverdue {
                            Label("OVERDUE", systemImage: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.red)
                                .cornerRadius(4)
                        }
                    }

                    HStack(spacing: 16) {
                        Label(checkout.checkedOutBy, systemImage: "person.fill")
                            .font(.caption)
                            .foregroundColor(.blue)

                        Label(checkout.deviceName, systemImage: "desktopcomputer")
                            .font(.caption)
                            .foregroundColor(.gray)

                        if !isOverdue {
                            Label("\(daysRemaining) days left", systemImage: "calendar")
                                .font(.caption)
                                .foregroundColor(daysRemaining < 2 ? .orange : .green)
                        }
                    }
                }

                Spacer()

                Button {
                    withAnimation {
                        isExpanded.toggle()
                    }
                } label: {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.gray)
                }
            }

            // Expanded details
            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Divider()

                    // Checkout details
                    DetailRow(label: "Checked Out", value: formatDate(checkout.checkoutDate))
                    DetailRow(label: "Expected Return", value: formatDate(checkout.expectedReturnDate ?? Date()))
                    DetailRow(label: "Last Activity", value: formatDate(checkout.lastActivity))

                    if let email = checkout.userEmail {
                        DetailRow(label: "Email", value: email)
                    }

                    // File changes
                    if checkout.filesModified > 0 || checkout.filesAdded > 0 || checkout.filesDeleted > 0 {
                        HStack(spacing: 16) {
                            FileChangeIndicator(count: checkout.filesModified, type: "Modified", color: .orange)
                            FileChangeIndicator(count: checkout.filesAdded, type: "Added", color: .green)
                            FileChangeIndicator(count: checkout.filesDeleted, type: "Deleted", color: .red)
                        }
                        .padding(.top, 4)
                    }

                    // Actions
                    HStack(spacing: 12) {
                        Button("Open Folder") {
                            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: checkout.localPath.path)
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        if checkout.isLocked {
                            Button("Unlock") {
                                // Unlock action
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }

                        if isOverdue {
                            Button("Send Reminder") {
                                // Send reminder
                            }
                            .buttonStyle(WarningButtonStyle())
                        }
                    }
                }
                .padding(.top, 8)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isOverdue ? Color.red.opacity(0.3) : Color.gray.opacity(0.2), lineWidth: 1)
                )
        )
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.gray)
            Text(value)
                .font(.caption)
                .foregroundColor(.white)
        }
    }
}

struct FileChangeIndicator: View {
    let count: Int
    let type: String
    let color: Color

    var body: some View {
        if count > 0 {
            HStack(spacing: 4) {
                Image(systemName: type == "Modified" ? "pencil.circle" : type == "Added" ? "plus.circle" : "minus.circle")
                    .foregroundColor(color)
                Text("\(count) \(type)")
                    .font(.caption)
                    .foregroundColor(color)
            }
        }
    }
}

// MARK: - Activity Log View

struct LibraryActivityLogView: View {
    @StateObject private var database = LibraryDatabase.shared
    @Binding var searchText: String

    private var filteredLogs: [CheckoutLog] {
        let logs = database.checkoutLogs.sorted { $0.timestamp > $1.timestamp }
        if searchText.isEmpty {
            return logs
        }
        return logs.filter {
            $0.repositoryName.localizedCaseInsensitiveContains(searchText) ||
            $0.userName.localizedCaseInsensitiveContains(searchText) ||
            $0.action.rawValue.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(filteredLogs) { log in
                    ActivityLogRow(log: log)
                }
            }
            .padding()
        }
    }
}

struct ActivityLogRow: View {
    let log: CheckoutLog

    private var actionIcon: String {
        switch log.action {
        case .checkedOut:
            return "arrow.down.circle.fill"
        case .checkedIn:
            return "arrow.up.circle.fill"
        case .lockedForEditing:
            return "lock.fill"
        case .unlocked:
            return "lock.open.fill"
        case .syncStarted:
            return "arrow.triangle.2.circlepath"
        case .syncCompleted:
            return "checkmark.circle.fill"
        case .syncFailed:
            return "xmark.circle.fill"
        }
    }

    private var actionColor: Color {
        switch log.action {
        case .checkedOut:
            return .blue
        case .checkedIn:
            return .green
        case .lockedForEditing:
            return .orange
        case .unlocked:
            return .yellow
        case .syncStarted:
            return .purple
        case .syncCompleted:
            return .green
        case .syncFailed:
            return .red
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: actionIcon)
                .foregroundColor(actionColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(log.repositoryName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)

                    Text("•")
                        .foregroundColor(.gray)

                    Text(log.action.rawValue)
                        .font(.system(size: 13))
                        .foregroundColor(actionColor)
                }

                HStack(spacing: 8) {
                    Text(log.userName)
                        .font(.caption)
                        .foregroundColor(.blue)

                    Text(formatTimestamp(log.timestamp))
                        .font(.caption)
                        .foregroundColor(.gray)

                    if let notes = log.notes {
                        Text("• \(notes)")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
            }

            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }

    private func formatTimestamp(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Helper Views

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 50))
                .foregroundColor(.gray)

            Text(title)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(.white)

            Text(message)
                .font(.body)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: 400)
    }
}

// MARK: - Button Styles

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption)
            .foregroundColor(.blue)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.blue.opacity(0.5), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
    }
}

struct WarningButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption)
            .foregroundColor(.orange)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.orange.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.orange.opacity(0.5), lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
    }
}

// MARK: - Reservations View

struct ReservationsView: View {
    @StateObject private var database = LibraryDatabase.shared

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(database.reservations) { reservation in
                    ReservationCard(reservation: reservation)
                }

                if database.reservations.isEmpty {
                    EmptyStateView(
                        icon: "bookmark",
                        title: "No Reservations",
                        message: "No projects are currently reserved"
                    )
                    .padding(.top, 100)
                }
            }
            .padding()
        }
    }
}

struct ReservationCard: View {
    let reservation: ProjectReservation

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(reservation.repositoryFullName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)

                HStack(spacing: 12) {
                    Label(reservation.reservedBy, systemImage: "person")
                        .font(.caption)
                        .foregroundColor(.blue)

                    Label("Priority \(reservation.priority)", systemImage: "flag")
                        .font(.caption)
                        .foregroundColor(reservation.priority > 0 ? .orange : .gray)

                    Text("Expires \(formatDate(reservation.expirationDate))")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }

            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.gray.opacity(0.1))
        )
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Statistics View

struct StatisticsView: View {
    @StateObject private var database = LibraryDatabase.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Top users
                TopUsersCard()

                // Repository popularity
                PopularRepositoriesCard()

                // Activity timeline
                ActivityTimelineCard()
            }
            .padding()
        }
    }
}

struct TopUsersCard: View {
    @StateObject private var database = LibraryDatabase.shared

    private var topUsers: [(String, Int)] {
        var userCounts: [String: Int] = [:]
        for log in database.checkoutLogs where log.action == .checkedOut {
            userCounts[log.userName, default: 0] += 1
        }
        return userCounts.sorted { $0.value > $1.value }.prefix(5).map { ($0.key, $0.value) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Most Active Users")
                .font(.headline)
                .foregroundColor(.white)

            ForEach(topUsers, id: \.0) { user, count in
                HStack {
                    Text(user)
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                    Spacer()
                    Text("\(count) checkouts")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(0.1))
        )
    }
}

struct PopularRepositoriesCard: View {
    @StateObject private var database = LibraryDatabase.shared

    private var popularRepos: [(String, Int)] {
        var repoCounts: [String: Int] = [:]
        for log in database.checkoutLogs where log.action == .checkedOut {
            repoCounts[log.repositoryName, default: 0] += 1
        }
        return repoCounts.sorted { $0.value > $1.value }.prefix(5).map { ($0.key, $0.value) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Most Popular Projects")
                .font(.headline)
                .foregroundColor(.white)

            ForEach(popularRepos, id: \.0) { repo, count in
                HStack {
                    Text(repo)
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                    Spacer()
                    Text("\(count) checkouts")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(0.1))
        )
    }
}

struct ActivityTimelineCard: View {
    @StateObject private var database = LibraryDatabase.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Activity Timeline")
                .font(.headline)
                .foregroundColor(.white)

            // Simple activity graph placeholder
            HStack(spacing: 4) {
                ForEach(0..<7, id: \.self) { day in
                    VStack {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.blue.opacity(Double.random(in: 0.2...1.0)))
                            .frame(width: 40, height: CGFloat.random(in: 20...80))
                        Text(dayLabel(day))
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(0.1))
        )
    }

    private func dayLabel(_ day: Int) -> String {
        let days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        return days[day]
    }
}