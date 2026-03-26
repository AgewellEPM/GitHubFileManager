import Foundation
import SwiftUI

// MARK: - Library Database Models

struct CheckoutLog: Codable, Identifiable {
    var id = UUID()
    let timestamp: Date
    let action: CheckoutAction
    let repositoryName: String
    let repositoryFullName: String
    let userName: String
    let userEmail: String?
    let deviceName: String
    let notes: String?

    enum CheckoutAction: String, Codable {
        case checkedOut = "Checked Out"
        case checkedIn = "Checked In"
        case lockedForEditing = "Locked for Editing"
        case unlocked = "Unlocked"
        case syncStarted = "Sync Started"
        case syncCompleted = "Sync Completed"
        case syncFailed = "Sync Failed"
    }
}

struct ActiveCheckout: Codable, Identifiable {
    var id = UUID()
    let repositoryFullName: String
    let repositoryName: String
    let checkedOutBy: String
    let userEmail: String?
    let checkoutDate: Date
    let expectedReturnDate: Date?
    let deviceName: String
    let localPath: URL
    var isLocked: Bool
    var lastActivity: Date
    var filesModified: Int
    var filesAdded: Int
    var filesDeleted: Int
}

struct ProjectReservation: Codable, Identifiable {
    var id = UUID()
    let repositoryFullName: String
    let reservedBy: String
    let reservationDate: Date
    let expirationDate: Date
    let priority: Int
}

// MARK: - Library Database Manager

class LibraryDatabase: ObservableObject {
    static let shared = LibraryDatabase()

    @Published var checkoutLogs: [CheckoutLog] = []
    @Published var activeCheckouts: [ActiveCheckout] = []
    @Published var reservations: [ProjectReservation] = []
    @Published var blockedUsers: Set<String> = []

    private let databaseDirectory: URL
    private let logsFile: URL
    private let activeCheckoutsFile: URL
    private let reservationsFile: URL
    private let blockedUsersFile: URL
    private let secureStorage = SecureDataStorage.shared
    private let auditLogger = SecurityAuditLogger()

    // Configuration
    let maxCheckoutDuration: TimeInterval = 7 * 24 * 60 * 60 // 7 days
    let maxSimultaneousCheckouts = 5
    let autoLockAfterInactivity: TimeInterval = 30 * 60 // 30 minutes

    init() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        databaseDirectory = documentsPath.appendingPathComponent("GitHubLibrary/.database")

        logsFile = databaseDirectory.appendingPathComponent("checkout_logs.json")
        activeCheckoutsFile = databaseDirectory.appendingPathComponent("active_checkouts.json")
        reservationsFile = databaseDirectory.appendingPathComponent("reservations.json")
        blockedUsersFile = databaseDirectory.appendingPathComponent("blocked_users.json")

        // Create database directory
        try? FileManager.default.createDirectory(at: databaseDirectory, withIntermediateDirectories: true)

        // Load existing data
        loadDatabase()

        // Start monitoring for overdue checkouts
        startOverdueMonitoring()
    }

    // MARK: - Check Out System

    func canCheckOut(repository: Repository, user: String) -> (allowed: Bool, reason: String?) {
        // Check if user is blocked
        if blockedUsers.contains(user) {
            return (false, "Your checkout privileges have been suspended. Please contact the administrator.")
        }

        // Check if already checked out by someone else
        if let existingCheckout = activeCheckouts.first(where: { $0.repositoryFullName == repository.fullName }) {
            if existingCheckout.checkedOutBy == user {
                return (false, "You already have this project checked out.")
            } else {
                return (false, "This project is currently checked out by \(existingCheckout.checkedOutBy). Expected return: \(formatDate(existingCheckout.expectedReturnDate ?? Date()))")
            }
        }

        // Check user's checkout limit
        let userCheckouts = activeCheckouts.filter { $0.checkedOutBy == user }
        if userCheckouts.count >= maxSimultaneousCheckouts {
            return (false, "You have reached the maximum number of simultaneous checkouts (\(maxSimultaneousCheckouts)). Please return a project before checking out another.")
        }

        // Check for overdue items
        let overdueCount = userCheckouts.filter { checkout in
            if let returnDate = checkout.expectedReturnDate {
                return Date() > returnDate
            }
            return false
        }.count

        if overdueCount > 0 {
            return (false, "You have \(overdueCount) overdue project(s). Please return them before checking out new projects.")
        }

        return (true, nil)
    }

    func checkOut(repository: Repository, user: String, userEmail: String?, duration: TimeInterval? = nil) -> Result<ActiveCheckout, LibraryDatabaseError> {
        // Validate checkout permission
        let permission = canCheckOut(repository: repository, user: user)
        if !permission.allowed {
            return .failure(.checkoutDenied(permission.reason ?? "Checkout denied"))
        }

        // Create local directory
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let libraryPath = documentsPath.appendingPathComponent("GitHubLibrary/Projects")
        let projectPath = libraryPath.appendingPathComponent(repository.name)

        do {
            try FileManager.default.createDirectory(at: projectPath, withIntermediateDirectories: true)
        } catch {
            return .failure(.fileSystemError(error.localizedDescription))
        }

        // Create checkout record
        let checkout = ActiveCheckout(
            repositoryFullName: repository.fullName,
            repositoryName: repository.name,
            checkedOutBy: user,
            userEmail: userEmail,
            checkoutDate: Date(),
            expectedReturnDate: Date().addingTimeInterval(duration ?? maxCheckoutDuration),
            deviceName: Host.current().localizedName ?? "Unknown Device",
            localPath: projectPath,
            isLocked: false,
            lastActivity: Date(),
            filesModified: 0,
            filesAdded: 0,
            filesDeleted: 0
        )

        // Add to active checkouts
        activeCheckouts.append(checkout)

        // Log the action
        let log = CheckoutLog(
            timestamp: Date(),
            action: .checkedOut,
            repositoryName: repository.name,
            repositoryFullName: repository.fullName,
            userName: user,
            userEmail: userEmail,
            deviceName: checkout.deviceName,
            notes: "Duration: \(Int((duration ?? maxCheckoutDuration) / 86400)) days"
        )
        checkoutLogs.append(log)

        // Save database
        saveDatabase()

        // Send notification to watchers
        notifyWatchers(repository: repository, action: "checked out by \(user)")

        return .success(checkout)
    }

    // MARK: - Check In System

    func checkIn(checkout: ActiveCheckout, user: String, notes: String?) -> Result<Void, LibraryDatabaseError> {
        // Verify the user is the one who checked it out
        if checkout.checkedOutBy != user {
            return .failure(.unauthorized("Only \(checkout.checkedOutBy) can check in this project"))
        }

        // Log the check-in
        let log = CheckoutLog(
            timestamp: Date(),
            action: .checkedIn,
            repositoryName: checkout.repositoryName,
            repositoryFullName: checkout.repositoryFullName,
            userName: user,
            userEmail: checkout.userEmail,
            deviceName: checkout.deviceName,
            notes: notes
        )
        checkoutLogs.append(log)

        // Remove from active checkouts
        activeCheckouts.removeAll { $0.id == checkout.id }

        // Process any waiting reservations
        processReservations(for: checkout.repositoryFullName)

        // Save database
        saveDatabase()

        return .success(())
    }

    // MARK: - Locking System

    func lockForEditing(checkout: ActiveCheckout, user: String) -> Result<Void, LibraryDatabaseError> {
        guard checkout.checkedOutBy == user else {
            return .failure(.unauthorized("Only the person who checked out the project can lock it"))
        }

        if let index = activeCheckouts.firstIndex(where: { $0.id == checkout.id }) {
            activeCheckouts[index].isLocked = true
            activeCheckouts[index].lastActivity = Date()

            // Log the lock
            let log = CheckoutLog(
                timestamp: Date(),
                action: .lockedForEditing,
                repositoryName: checkout.repositoryName,
                repositoryFullName: checkout.repositoryFullName,
                userName: user,
                userEmail: checkout.userEmail,
                deviceName: checkout.deviceName,
                notes: "Project locked for exclusive editing"
            )
            checkoutLogs.append(log)

            saveDatabase()
            return .success(())
        }

        return .failure(.notFound("Checkout not found"))
    }

    // MARK: - Reservation System

    func reserveProject(repository: Repository, user: String, priority: Int = 0) -> Result<ProjectReservation, LibraryDatabaseError> {
        // Check if project is available
        if activeCheckouts.first(where: { $0.repositoryFullName == repository.fullName }) == nil {
            return .failure(.alreadyAvailable("Project is already available for checkout"))
        }

        // Check if user already has a reservation
        if reservations.first(where: { $0.repositoryFullName == repository.fullName && $0.reservedBy == user }) != nil {
            return .failure(.duplicateReservation("You already have a reservation for this project"))
        }

        let reservation = ProjectReservation(
            repositoryFullName: repository.fullName,
            reservedBy: user,
            reservationDate: Date(),
            expirationDate: Date().addingTimeInterval(24 * 60 * 60), // 24 hours
            priority: priority
        )

        reservations.append(reservation)
        reservations.sort { $0.priority > $1.priority || ($0.priority == $1.priority && $0.reservationDate < $1.reservationDate) }

        saveDatabase()
        return .success(reservation)
    }

    // MARK: - Activity Tracking

    func updateActivity(for checkoutId: UUID, filesModified: Int, filesAdded: Int, filesDeleted: Int) {
        if let index = activeCheckouts.firstIndex(where: { $0.id == checkoutId }) {
            activeCheckouts[index].lastActivity = Date()
            activeCheckouts[index].filesModified = filesModified
            activeCheckouts[index].filesAdded = filesAdded
            activeCheckouts[index].filesDeleted = filesDeleted
            saveDatabase()
        }
    }

    // MARK: - Overdue Management

    private func startOverdueMonitoring() {
        Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { _ in // Check every hour
            self.checkForOverdueItems()
        }
    }

    private func checkForOverdueItems() {
        let now = Date()
        var overdueUsers = Set<String>()

        for checkout in activeCheckouts {
            if let returnDate = checkout.expectedReturnDate, now > returnDate {
                overdueUsers.insert(checkout.checkedOutBy)

                // Log overdue status
                let daysOverdue = Calendar.current.dateComponents([.day], from: returnDate, to: now).day ?? 0
                if daysOverdue > 7 {
                    // Block user after 7 days overdue
                    blockedUsers.insert(checkout.checkedOutBy)
                }

                // Send notification
                notifyOverdue(checkout: checkout, daysOverdue: daysOverdue)
            }
        }

        if !overdueUsers.isEmpty {
            saveDatabase()
        }
    }

    // MARK: - Notifications

    private func notifyWatchers(repository: Repository, action: String) {
        // In a real system, this would send notifications to users watching this repository
        // DEBUG: print("📢 Notification: \(repository.name) was \(action)")
    }

    private func notifyOverdue(checkout: ActiveCheckout, daysOverdue: Int) {
        // DEBUG: print("⚠️ Overdue: \(checkout.repositoryName) is \(daysOverdue) days overdue (checked out by \(checkout.checkedOutBy))")
    }

    private func processReservations(for repositoryFullName: String) {
        // Find the next reservation for this repository
        if let nextReservation = reservations.first(where: { $0.repositoryFullName == repositoryFullName }) {
            // Notify the user their reservation is ready
            // DEBUG: print("✅ Reservation ready: \(repositoryFullName) is now available for \(nextReservation.reservedBy)")

            // Remove the processed reservation
            reservations.removeAll { $0.id == nextReservation.id }
        }
    }

    // MARK: - Statistics

    func getUserStatistics(for user: String) -> UserLibraryStats {
        let userLogs = checkoutLogs.filter { $0.userName == user }
        let userCheckouts = activeCheckouts.filter { $0.checkedOutBy == user }

        let totalCheckouts = userLogs.filter { $0.action == .checkedOut }.count
        let onTimeReturns = userLogs.filter { log in
            log.action == .checkedIn
            // Check if it was returned on time (simplified logic)
        }.count

        return UserLibraryStats(
            userName: user,
            totalCheckouts: totalCheckouts,
            currentCheckouts: userCheckouts.count,
            overdueItems: userCheckouts.filter { checkout in
                if let returnDate = checkout.expectedReturnDate {
                    return Date() > returnDate
                }
                return false
            }.count,
            onTimeReturnRate: totalCheckouts > 0 ? Double(onTimeReturns) / Double(totalCheckouts) : 1.0,
            isBlocked: blockedUsers.contains(user)
        )
    }

    // MARK: - Persistence

    private func saveDatabase() {
        // Use secure encrypted storage
        do {
            try secureStorage.secureWrite(checkoutLogs, to: "checkout_logs")
            try secureStorage.secureWrite(activeCheckouts, to: "active_checkouts")
            try secureStorage.secureWrite(reservations, to: "reservations")
            try secureStorage.secureWrite(Array(blockedUsers), to: "blocked_users")

            auditLogger.logSecurityEvent("Database saved with encryption")
            // DEBUG: print("✅ Database saved securely with encryption")
        } catch {
            auditLogger.logSecurityEvent("Failed to save database: \(error)", severity: "ERROR")
            // DEBUG: print("❌ Failed to save database: \(error)")

            // Fallback to legacy save for backward compatibility
            saveLegacyDatabase()
        }
    }

    private func saveLegacyDatabase() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted

        do {
            // Save logs
            let logsData = try encoder.encode(checkoutLogs)
            try logsData.write(to: logsFile)

            // Save active checkouts
            let checkoutsData = try encoder.encode(activeCheckouts)
            try checkoutsData.write(to: activeCheckoutsFile)

            // Save reservations
            let reservationsData = try encoder.encode(reservations)
            try reservationsData.write(to: reservationsFile)

            // Save blocked users
            let blockedData = try encoder.encode(Array(blockedUsers))
            try blockedData.write(to: blockedUsersFile)
        } catch {
            // DEBUG: print("Failed to save legacy database: \(error)")
        }
    }

    private func loadDatabase() {
        // Try to load from secure storage first
        do {
            checkoutLogs = try secureStorage.secureRead([CheckoutLog].self, from: "checkout_logs")
            activeCheckouts = try secureStorage.secureRead([ActiveCheckout].self, from: "active_checkouts")
            reservations = try secureStorage.secureRead([ProjectReservation].self, from: "reservations")
            let blockedArray = try secureStorage.secureRead([String].self, from: "blocked_users")
            blockedUsers = Set(blockedArray)

            auditLogger.logSecurityEvent("Database loaded from encrypted storage")
            // DEBUG: print("✅ Database loaded from secure storage")
            return
        } catch {
            auditLogger.logSecurityEvent("Secure storage not found, trying legacy format")
            // DEBUG: print("⚠️ No secure data found, trying legacy format")
        }

        // Fallback to legacy loading for migration
        loadLegacyDatabase()
    }

    private func loadLegacyDatabase() {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        // Load logs
        if let data = try? Data(contentsOf: logsFile) {
            checkoutLogs = (try? decoder.decode([CheckoutLog].self, from: data)) ?? []
        }

        // Load active checkouts
        if let data = try? Data(contentsOf: activeCheckoutsFile) {
            activeCheckouts = (try? decoder.decode([ActiveCheckout].self, from: data)) ?? []
        }

        // Load reservations
        if let data = try? Data(contentsOf: reservationsFile) {
            reservations = (try? decoder.decode([ProjectReservation].self, from: data)) ?? []
        }

        // Load blocked users
        if let data = try? Data(contentsOf: blockedUsersFile) {
            let blockedArray = (try? decoder.decode([String].self, from: data)) ?? []
            blockedUsers = Set(blockedArray)
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Supporting Types

struct UserLibraryStats {
    let userName: String
    let totalCheckouts: Int
    let currentCheckouts: Int
    let overdueItems: Int
    let onTimeReturnRate: Double
    let isBlocked: Bool
}

enum LibraryDatabaseError: LocalizedError {
    case checkoutDenied(String)
    case unauthorized(String)
    case notFound(String)
    case alreadyAvailable(String)
    case duplicateReservation(String)
    case fileSystemError(String)
    case overdue(String)

    var errorDescription: String? {
        switch self {
        case .checkoutDenied(let reason):
            return "Checkout denied: \(reason)"
        case .unauthorized(let message):
            return "Unauthorized: \(message)"
        case .notFound(let message):
            return "Not found: \(message)"
        case .alreadyAvailable(let message):
            return message
        case .duplicateReservation(let message):
            return message
        case .fileSystemError(let message):
            return "File system error: \(message)"
        case .overdue(let message):
            return "Overdue: \(message)"
        }
    }
}
