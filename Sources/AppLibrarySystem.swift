import SwiftUI
import Foundation

// App Library System - Check in/out apps like a library
struct AppLibraryItem: Identifiable, Codable {
    let id: UUID
    let name: String
    let description: String
    let category: AppCategory
    let version: String
    let developer: String
    let repository: Repository?
    var status: CheckoutStatus
    var checkedOutBy: String?
    var checkedOutDate: Date?
    var dueDate: Date?
    var tags: [String]
    let uploadedDate: Date
    var lastModified: Date
    var downloadCount: Int

    enum AppCategory: String, CaseIterable, Codable {
        case productivity = "Productivity"
        case utilities = "Utilities"
        case development = "Development"
        case design = "Design"
        case games = "Games"
        case education = "Education"
        case business = "Business"
        case entertainment = "Entertainment"
        case other = "Other"

        var icon: String {
            switch self {
            case .productivity: return "chart.bar.fill"
            case .utilities: return "wrench.and.screwdriver.fill"
            case .development: return "chevron.left.forwardslash.chevron.right"
            case .design: return "paintbrush.fill"
            case .games: return "gamecontroller.fill"
            case .education: return "graduationcap.fill"
            case .business: return "briefcase.fill"
            case .entertainment: return "tv.fill"
            case .other: return "square.grid.2x2.fill"
            }
        }

        var color: Color {
            switch self {
            case .productivity: return .blue
            case .utilities: return .orange
            case .development: return .purple
            case .design: return .pink
            case .games: return .green
            case .education: return .cyan
            case .business: return .indigo
            case .entertainment: return .red
            case .other: return .gray
            }
        }
    }

    enum CheckoutStatus: String, Codable {
        case available = "Available"
        case checkedOut = "Checked Out"
        case reserved = "Reserved"
        case maintenance = "Maintenance"
        case archived = "Archived"

        var icon: String {
            switch self {
            case .available: return "checkmark.circle.fill"
            case .checkedOut: return "person.crop.circle.badge.clock"
            case .reserved: return "bookmark.fill"
            case .maintenance: return "wrench.fill"
            case .archived: return "archivebox.fill"
            }
        }

        var color: Color {
            switch self {
            case .available: return .green
            case .checkedOut: return .orange
            case .reserved: return .blue
            case .maintenance: return .yellow
            case .archived: return .gray
            }
        }
    }
}

// App Library Manager
class AppLibraryManager: ObservableObject {
    @Published var apps: [AppLibraryItem] = []
    @Published var myCheckedOutApps: [AppLibraryItem] = []
    @Published var categories: [AppLibraryItem.AppCategory] = AppLibraryItem.AppCategory.allCases

    private let storageKey = "AppLibraryItems"
    private let currentUser = "current_user" // In production, get from auth

    init() {
        loadApps()
    }

    // MARK: - Core Library Functions

    func checkOutApp(_ app: AppLibraryItem, duration: Int = 7) {
        guard var updatedApp = apps.first(where: { $0.id == app.id }),
              updatedApp.status == .available else { return }

        updatedApp.status = .checkedOut
        updatedApp.checkedOutBy = currentUser
        updatedApp.checkedOutDate = Date()
        updatedApp.dueDate = Calendar.current.date(byAdding: .day, value: duration, to: Date())

        updateApp(updatedApp)
        myCheckedOutApps.append(updatedApp)

        // DEBUG: print("✅ Checked out: \(updatedApp.name)")
    }

    func checkInApp(_ app: AppLibraryItem, notes: String = "") {
        guard var updatedApp = apps.first(where: { $0.id == app.id }),
              updatedApp.status == .checkedOut else { return }

        updatedApp.status = .available
        updatedApp.checkedOutBy = nil
        updatedApp.checkedOutDate = nil
        updatedApp.dueDate = nil
        updatedApp.lastModified = Date()

        updateApp(updatedApp)
        myCheckedOutApps.removeAll { $0.id == app.id }

        // DEBUG: print("✅ Checked in: \(updatedApp.name)")

        // TODO: If notes provided, could trigger a commit/update to the repository
    }

    func uploadNewApp(name: String, description: String, category: AppLibraryItem.AppCategory,
                      version: String, developer: String, tags: [String], repository: Repository? = nil) {
        let newApp = AppLibraryItem(
            id: UUID(),
            name: name,
            description: description,
            category: category,
            version: version,
            developer: developer,
            repository: repository,
            status: .available,
            checkedOutBy: nil,
            checkedOutDate: nil,
            dueDate: nil,
            tags: tags,
            uploadedDate: Date(),
            lastModified: Date(),
            downloadCount: 0
        )

        apps.append(newApp)
        saveApps()

        // DEBUG: print("✅ Uploaded new app: \(name)")
    }

    func reserveApp(_ app: AppLibraryItem) {
        guard var updatedApp = apps.first(where: { $0.id == app.id }),
              updatedApp.status == .available else { return }

        updatedApp.status = .reserved
        updatedApp.checkedOutBy = currentUser
        updateApp(updatedApp)

        // DEBUG: print("📌 Reserved: \(updatedApp.name)")
    }

    // MARK: - Search and Filter

    func searchApps(query: String) -> [AppLibraryItem] {
        guard !query.isEmpty else { return apps }

        return apps.filter { app in
            app.name.localizedCaseInsensitiveContains(query) ||
            app.description.localizedCaseInsensitiveContains(query) ||
            app.developer.localizedCaseInsensitiveContains(query) ||
            app.tags.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }

    func apps(in category: AppLibraryItem.AppCategory) -> [AppLibraryItem] {
        apps.filter { $0.category == category }
    }

    func availableApps() -> [AppLibraryItem] {
        apps.filter { $0.status == .available }
    }

    func overdueApps() -> [AppLibraryItem] {
        apps.filter { app in
            guard let dueDate = app.dueDate else { return false }
            return dueDate < Date() && app.status == .checkedOut
        }
    }

    // MARK: - Private Methods

    private func updateApp(_ app: AppLibraryItem) {
        if let index = apps.firstIndex(where: { $0.id == app.id }) {
            apps[index] = app
            saveApps()
        }
    }

    private func saveApps() {
        if let encoded = try? JSONEncoder().encode(apps) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }

    private func loadApps() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([AppLibraryItem].self, from: data) {
            apps = decoded
            myCheckedOutApps = decoded.filter { $0.checkedOutBy == currentUser }
        } else {
            // Load sample apps for demo
            loadSampleApps()
        }
    }

    private func loadSampleApps() {
        apps = [
            AppLibraryItem(
                id: UUID(),
                name: "Task Master Pro",
                description: "Advanced task management with AI-powered scheduling",
                category: .productivity,
                version: "2.3.1",
                developer: "Productivity Labs",
                repository: nil,
                status: .available,
                checkedOutBy: nil,
                checkedOutDate: nil,
                dueDate: nil,
                tags: ["task", "productivity", "ai", "scheduling"],
                uploadedDate: Date().addingTimeInterval(-86400 * 30),
                lastModified: Date().addingTimeInterval(-86400 * 5),
                downloadCount: 234
            ),
            AppLibraryItem(
                id: UUID(),
                name: "Code Analyzer",
                description: "Static code analysis tool for Swift and Objective-C",
                category: .development,
                version: "1.8.0",
                developer: "DevTools Inc",
                repository: nil,
                status: .available,
                checkedOutBy: nil,
                checkedOutDate: nil,
                dueDate: nil,
                tags: ["development", "swift", "analysis", "debugging"],
                uploadedDate: Date().addingTimeInterval(-86400 * 15),
                lastModified: Date().addingTimeInterval(-86400 * 2),
                downloadCount: 567
            ),
            AppLibraryItem(
                id: UUID(),
                name: "Design Studio",
                description: "Professional design tools with collaborative features",
                category: .design,
                version: "4.0.2",
                developer: "Creative Suite",
                repository: nil,
                status: .checkedOut,
                checkedOutBy: "john.doe",
                checkedOutDate: Date().addingTimeInterval(-86400 * 3),
                dueDate: Date().addingTimeInterval(86400 * 4),
                tags: ["design", "graphics", "collaboration", "ui/ux"],
                uploadedDate: Date().addingTimeInterval(-86400 * 60),
                lastModified: Date().addingTimeInterval(-86400 * 10),
                downloadCount: 892
            )
        ]
        saveApps()
    }
}

// MARK: - UI Components

// App Library Dashboard
struct AppLibraryDashboard: View {
    @StateObject private var libraryManager = AppLibraryManager()
    @State private var selectedCategory: AppLibraryItem.AppCategory? = nil
    @State private var searchQuery = ""
    @State private var showingUploadSheet = false
    @State private var selectedApp: AppLibraryItem?

    var filteredApps: [AppLibraryItem] {
        var results = libraryManager.apps

        if let category = selectedCategory {
            results = libraryManager.apps(in: category)
        }

        if !searchQuery.isEmpty {
            results = libraryManager.searchApps(query: searchQuery)
        }

        return results
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            LibraryHeaderView(
                searchQuery: $searchQuery,
                showingUploadSheet: $showingUploadSheet
            )

            // Content
            HStack(spacing: 0) {
                // Sidebar with categories
                CategorySidebar(
                    selectedCategory: $selectedCategory,
                    categories: libraryManager.categories,
                    appCounts: getAppCounts()
                )

                // Main content area
                ScrollView {
                    LazyVStack(spacing: NNGDesignSystem.spacing.lg) {
                        // Stats overview
                        LibraryStatsView(libraryManager: libraryManager)

                        // My checked out apps
                        if !libraryManager.myCheckedOutApps.isEmpty {
                            MyCheckedOutSection(
                                apps: libraryManager.myCheckedOutApps,
                                libraryManager: libraryManager
                            )
                        }

                        // Available apps grid
                        AppGridView(
                            apps: filteredApps,
                            selectedApp: $selectedApp,
                            libraryManager: libraryManager
                        )
                    }
                    .padding(NNGDesignSystem.spacing.xl)
                }
            }
        }
        .sheet(isPresented: $showingUploadSheet) {
            UploadAppSheet(libraryManager: libraryManager)
        }
        .sheet(item: $selectedApp) { app in
            AppDetailSheet(app: app, libraryManager: libraryManager)
        }
    }

    private func getAppCounts() -> [AppLibraryItem.AppCategory: Int] {
        var counts: [AppLibraryItem.AppCategory: Int] = [:]
        for category in libraryManager.categories {
            counts[category] = libraryManager.apps(in: category).count
        }
        return counts
    }
}

// Library Header
struct LibraryHeaderView: View {
    @Binding var searchQuery: String
    @Binding var showingUploadSheet: Bool

    var body: some View {
        NNGCard {
            HStack {
                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)

                    TextField("Search apps...", text: $searchQuery)
                        .textFieldStyle(.plain)
                }
                .padding(NNGDesignSystem.spacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: NNGDesignSystem.radius.sm)
                        .fill(NNGDesignSystem.colors.textSecondary.opacity(0.1))
                )
                .frame(maxWidth: 300)

                Spacer()

                // Upload new app button
                Button {
                    showingUploadSheet = true
                } label: {
                    HStack(spacing: NNGDesignSystem.spacing.sm) {
                        Image(systemName: "plus.app.fill")
                        Text("Upload New App")
                    }
                }
                .buttonStyle(NNGPrimaryButton())
            }
        }
        .padding(.horizontal, NNGDesignSystem.spacing.xl)
        .padding(.top, NNGDesignSystem.spacing.lg)
    }
}

// Category Sidebar
struct CategorySidebar: View {
    @Binding var selectedCategory: AppLibraryItem.AppCategory?
    let categories: [AppLibraryItem.AppCategory]
    let appCounts: [AppLibraryItem.AppCategory: Int]

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
            Text("Categories")
                .font(NNGDesignSystem.typography.h3)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)
                .padding(.horizontal, NNGDesignSystem.spacing.lg)
                .padding(.top, NNGDesignSystem.spacing.lg)

            // All Apps
            Button {
                selectedCategory = nil
            } label: {
                HStack {
                    Image(systemName: "square.grid.2x2")
                        .frame(width: 20)
                    Text("All Apps")
                    Spacer()
                    Text("\(appCounts.values.reduce(0, +))")
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }
                .padding(.horizontal, NNGDesignSystem.spacing.lg)
                .padding(.vertical, NNGDesignSystem.spacing.xs)
                .background(selectedCategory == nil ? NNGDesignSystem.colors.primary.opacity(0.1) : Color.clear)
                .cornerRadius(NNGDesignSystem.radius.sm)
            }
            .buttonStyle(.plain)

            Divider()
                .padding(.vertical, NNGDesignSystem.spacing.xs)

            // Categories
            ForEach(categories, id: \.self) { category in
                Button {
                    selectedCategory = category
                } label: {
                    HStack {
                        Image(systemName: category.icon)
                            .foregroundColor(category.color)
                            .frame(width: 20)
                        Text(category.rawValue)
                        Spacer()
                        Text("\(appCounts[category] ?? 0)")
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }
                    .padding(.horizontal, NNGDesignSystem.spacing.lg)
                    .padding(.vertical, NNGDesignSystem.spacing.xs)
                    .background(selectedCategory == category ? category.color.opacity(0.1) : Color.clear)
                    .cornerRadius(NNGDesignSystem.radius.sm)
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
        .frame(width: 220)
        .background(.ultraThinMaterial)
    }
}

// Stats View
struct LibraryStatsView: View {
    @ObservedObject var libraryManager: AppLibraryManager

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.lg) {
            StatCard(
                title: "Total Apps",
                value: "\(libraryManager.apps.count)",
                icon: "square.stack.3d.up.fill",
                color: .blue
            )

            StatCard(
                title: "Available",
                value: "\(libraryManager.availableApps().count)",
                icon: "checkmark.circle.fill",
                color: .green
            )

            StatCard(
                title: "Checked Out",
                value: "\(libraryManager.myCheckedOutApps.count)",
                icon: "person.crop.circle.badge.clock",
                color: .orange
            )

            StatCard(
                title: "Overdue",
                value: "\(libraryManager.overdueApps().count)",
                icon: "exclamationmark.triangle.fill",
                color: .red
            )
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        NNGCard {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                HStack {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundColor(color)
                    Spacer()
                }

                Text(value)
                    .font(NNGDesignSystem.typography.h1)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Text(title)
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)
            }
        }
    }
}

// My Checked Out Section
struct MyCheckedOutSection: View {
    let apps: [AppLibraryItem]
    @ObservedObject var libraryManager: AppLibraryManager

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
            Text("My Checked Out Apps")
                .font(NNGDesignSystem.typography.h2)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: NNGDesignSystem.spacing.lg) {
                    ForEach(apps) { app in
                        CheckedOutAppCard(app: app, libraryManager: libraryManager)
                    }
                }
            }
        }
    }
}

struct CheckedOutAppCard: View {
    let app: AppLibraryItem
    @ObservedObject var libraryManager: AppLibraryManager

    var daysRemaining: Int {
        guard let dueDate = app.dueDate else { return 0 }
        return Calendar.current.dateComponents([.day], from: Date(), to: dueDate).day ?? 0
    }

    var body: some View {
        NNGCard {
            VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                HStack {
                    Image(systemName: app.category.icon)
                        .font(.title2)
                        .foregroundColor(app.category.color)

                    Spacer()

                    if daysRemaining < 0 {
                        Label("Overdue", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundColor(.red)
                    } else {
                        Text("\(daysRemaining) days left")
                            .font(.caption)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                    }
                }

                Text(app.name)
                    .font(NNGDesignSystem.typography.bodyDefault)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)
                    .lineLimit(1)

                Text("v\(app.version)")
                    .font(NNGDesignSystem.typography.bodySmall)
                    .foregroundColor(NNGDesignSystem.colors.textSecondary)

                Button {
                    libraryManager.checkInApp(app)
                } label: {
                    Text("Check In")
                        .font(.caption)
                }
                .buttonStyle(NNGSecondaryButton())
            }
        }
        .frame(width: 180)
    }
}

// App Grid View
struct AppGridView: View {
    let apps: [AppLibraryItem]
    @Binding var selectedApp: AppLibraryItem?
    @ObservedObject var libraryManager: AppLibraryManager

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
            Text("App Library")
                .font(NNGDesignSystem.typography.h2)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 250))], spacing: NNGDesignSystem.spacing.lg) {
                ForEach(apps) { app in
                    AppLibraryCard(
                        app: app,
                        onTap: { selectedApp = app },
                        onCheckOut: { libraryManager.checkOutApp(app) }
                    )
                }
            }
        }
    }
}

struct AppLibraryCard: View {
    let app: AppLibraryItem
    let onTap: () -> Void
    let onCheckOut: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onTap) {
            NNGCard {
                VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.lg) {
                    // Header
                    HStack {
                        Image(systemName: app.category.icon)
                            .font(.title2)
                            .foregroundColor(app.category.color)

                        Spacer()

                        LibraryStatusBadge(status: app.status)
                    }

                    // App Info
                    VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.sm) {
                        Text(app.name)
                            .font(NNGDesignSystem.typography.h3)
                            .foregroundColor(NNGDesignSystem.colors.textPrimary)
                            .lineLimit(1)

                        Text(app.description)
                            .font(NNGDesignSystem.typography.bodySmall)
                            .foregroundColor(NNGDesignSystem.colors.textSecondary)
                            .lineLimit(2)

                        HStack {
                            Label("v\(app.version)", systemImage: "tag")
                                .font(.caption)

                            Spacer()

                            Text(app.developer)
                                .font(.caption)
                                .foregroundColor(NNGDesignSystem.colors.textSecondary)
                        }
                    }

                    // Tags
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: NNGDesignSystem.spacing.xs) {
                            ForEach(app.tags.prefix(3), id: \.self) { tag in
                                Text(tag)
                                    .font(.caption)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        Capsule()
                                            .fill(NNGDesignSystem.colors.primary.opacity(0.1))
                                    )
                            }
                        }
                    }

                    // Action
                    if app.status == .available {
                        Button {
                            onCheckOut()
                        } label: {
                            HStack {
                                Image(systemName: "arrow.down.circle")
                                Text("Check Out")
                            }
                            .font(.caption)
                        }
                        .buttonStyle(NNGPrimaryButton())
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// Upload App Sheet
struct UploadAppSheet: View {
    @ObservedObject var libraryManager: AppLibraryManager
    @Environment(\.dismiss) private var dismiss

    @State private var appName = ""
    @State private var appDescription = ""
    @State private var selectedCategory: AppLibraryItem.AppCategory = .other
    @State private var version = "1.0.0"
    @State private var developer = ""
    @State private var tags = ""
    @State private var repositoryURL = ""

    var body: some View {
        VStack(spacing: NNGDesignSystem.spacing.xl) {
            // Header
            HStack {
                Text("Upload New App")
                    .font(NNGDesignSystem.typography.h1)
                    .foregroundColor(NNGDesignSystem.colors.textPrimary)

                Spacer()

                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.plain)
            }

            // Form
            Form {
                TextField("App Name", text: $appName)

                TextField("Description", text: $appDescription)

                Picker("Category", selection: $selectedCategory) {
                    ForEach(AppLibraryItem.AppCategory.allCases, id: \.self) { category in
                        Label(category.rawValue, systemImage: category.icon)
                            .tag(category)
                    }
                }

                TextField("Version", text: $version)

                TextField("Developer", text: $developer)

                TextField("Tags (comma separated)", text: $tags)

                TextField("Repository URL (optional)", text: $repositoryURL)
            }

            // Upload button
            Button {
                uploadApp()
            } label: {
                HStack {
                    Image(systemName: "arrow.up.circle.fill")
                    Text("Upload App")
                }
            }
            .buttonStyle(NNGPrimaryButton())
            .disabled(appName.isEmpty || appDescription.isEmpty || developer.isEmpty)
        }
        .padding(NNGDesignSystem.spacing.xxxl)
        .frame(width: 500, height: 400)
    }

    private func uploadApp() {
        let tagArray = tags.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }

        libraryManager.uploadNewApp(
            name: appName,
            description: appDescription,
            category: selectedCategory,
            version: version,
            developer: developer,
            tags: tagArray,
            repository: nil // TODO: Could link to actual repository if URL provided
        )

        dismiss()
    }
}

// App Detail Sheet
struct AppDetailSheet: View {
    let app: AppLibraryItem
    @ObservedObject var libraryManager: AppLibraryManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: NNGDesignSystem.spacing.xl) {
            // Header
            HStack {
                Image(systemName: app.category.icon)
                    .font(.largeTitle)
                    .foregroundColor(app.category.color)

                VStack(alignment: .leading) {
                    Text(app.name)
                        .font(NNGDesignSystem.typography.h1)
                        .foregroundColor(NNGDesignSystem.colors.textPrimary)

                    Text("v\(app.version) • \(app.developer)")
                        .font(NNGDesignSystem.typography.bodyDefault)
                        .foregroundColor(NNGDesignSystem.colors.textSecondary)
                }

                Spacer()

                LibraryStatusBadge(status: app.status)
            }

            // Description
            Text(app.description)
                .font(NNGDesignSystem.typography.bodyLarge)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)

            // Tags
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: NNGDesignSystem.spacing.sm) {
                    ForEach(app.tags, id: \.self) { tag in
                        Text(tag)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                Capsule()
                                    .fill(NNGDesignSystem.colors.primary.opacity(0.1))
                            )
                    }
                }
            }

            // Info Grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: NNGDesignSystem.spacing.lg) {
                AppInfoRow(label: "Category", value: app.category.rawValue)
                AppInfoRow(label: "Uploaded", value: formatDate(app.uploadedDate))
                AppInfoRow(label: "Last Modified", value: formatDate(app.lastModified))
                AppInfoRow(label: "Downloads", value: "\(app.downloadCount)")

                if let checkedOutBy = app.checkedOutBy {
                    AppInfoRow(label: "Checked Out By", value: checkedOutBy)
                }

                if let dueDate = app.dueDate {
                    AppInfoRow(label: "Due Date", value: formatDate(dueDate))
                }
            }

            Spacer()

            // Actions
            HStack(spacing: NNGDesignSystem.spacing.lg) {
                if app.status == .available {
                    Button {
                        libraryManager.checkOutApp(app)
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.down.circle")
                            Text("Check Out")
                        }
                    }
                    .buttonStyle(NNGPrimaryButton())

                    Button {
                        libraryManager.reserveApp(app)
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "bookmark")
                            Text("Reserve")
                        }
                    }
                    .buttonStyle(NNGSecondaryButton())
                }

                if app.status == .checkedOut && app.checkedOutBy == "current_user" {
                    Button {
                        libraryManager.checkInApp(app)
                        dismiss()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.up.circle")
                            Text("Check In")
                        }
                    }
                    .buttonStyle(NNGPrimaryButton())
                }

                Spacer()

                Button("Close") {
                    dismiss()
                }
                .buttonStyle(.plain)
            }
        }
        .padding(NNGDesignSystem.spacing.xxxl)
        .frame(width: 600, height: 500)
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

struct AppInfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(NNGDesignSystem.typography.bodySmall)
                .foregroundColor(NNGDesignSystem.colors.textSecondary)
            Spacer()
            Text(value)
                .font(NNGDesignSystem.typography.bodyDefault)
                .foregroundColor(NNGDesignSystem.colors.textPrimary)
        }
    }
}

// Library Status Badge
struct LibraryStatusBadge: View {
    let status: AppLibraryItem.CheckoutStatus

    var body: some View {
        HStack(spacing: NNGDesignSystem.spacing.xs) {
            Image(systemName: status.icon)
                .font(.caption)

            Text(status.rawValue)
                .font(.system(size: 10, weight: .medium))
        }
        .foregroundColor(status.color)
        .padding(.horizontal, NNGDesignSystem.spacing.sm)
        .padding(.vertical, NNGDesignSystem.spacing.xs)
        .background(
            Capsule()
                .fill(status.color.opacity(0.15))
                .overlay(
                    Capsule()
                        .stroke(status.color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}