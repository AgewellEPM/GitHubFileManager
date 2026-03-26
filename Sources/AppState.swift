import Foundation

// Centralized state management following consistency and standards heuristic
class AppState: ObservableObject {
    @Published var currentView: AppView = .welcome
    @Published var user: GitHubUser?
    @Published var repositories: [Repository] = []
    @Published var selectedRepository: Repository?
    @Published var isLoading = false {
        didSet {
            // DEBUG: print("🔄 isLoading changed to: \(isLoading), message: '\(loadingMessage)'")
            // Auto-clear loading after 30 seconds to prevent UI blocking
            if isLoading {
                DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in
                    if self?.isLoading == true {
                        // DEBUG: print("⚠️ Auto-clearing stuck loading state")
                        self?.isLoading = false
                        self?.loadingMessage = ""
                    }
                }
            }
        }
    }
    @Published var errorMessage: String?
    @Published var successMessage: String?
    // Context for actionable success messages
    @Published var lastCreatedRepository: Repository?
    @Published var lastCheckout: ActiveCheckout?
    // AI Assistant prompt injection (to open panel with context)
    @Published var aiPrompt: String?

    // Navigation state for breadcrumbs
    @Published var navigationPath: [NavigationItem] = []

    enum AppView {
        case welcome
        case connecting
        case projectDashboard
        case repositoryList
        case repositoryDetail
        case fileBrowser
        case library
        case settings
        case enterpriseSecurity
        case securityDashboard
        case forensicInvestigation
        case blockchainAudit
        case pullRequests
        case sprintKanban
    }

    struct NavigationItem: Hashable {
        let title: String
        let view: AppView
    }

    // NN/g enhanced feedback methods with better visibility of system status
    @Published var loadingMessage: String = ""
    @Published var retryAction: (() -> Void)?
    @Published var canCancel: Bool = false
    @Published var cancelAction: (() -> Void)?

    func setLoading(_ message: String, canCancel: Bool = false, cancelAction: (() -> Void)? = nil) {
        isLoading = true
        loadingMessage = message
        self.canCancel = canCancel
        self.cancelAction = cancelAction
        errorMessage = nil
        successMessage = nil
        retryAction = nil
    }

    func setError(_ message: String, retryAction: (() -> Void)? = nil) {
        isLoading = false
        errorMessage = message
        successMessage = nil
        loadingMessage = ""
        self.retryAction = retryAction
        canCancel = false
        cancelAction = nil
    }

    func setSuccess(_ message: String) {
        isLoading = false
        errorMessage = nil
        successMessage = message
        loadingMessage = ""
        retryAction = nil
        canCancel = false
        cancelAction = nil
    }

    func clearMessages() {
        isLoading = false
        errorMessage = nil
        successMessage = nil
    }

    func clearLoading() {
        // DEBUG: print("🧹 Clearing loading state")
        isLoading = false
        loadingMessage = ""
        canCancel = false
        cancelAction = nil
    }

    func ensureNotLoading() {
        // Force clear any stuck loading state on app launch
        if isLoading && loadingMessage.isEmpty {
            // DEBUG: print("⚠️ Found stuck loading state with no message, clearing...")
            clearLoading()
        }
    }

    // Navigation helpers
    func navigateTo(_ view: AppView, title: String) {
        currentView = view
        navigationPath.append(NavigationItem(title: title, view: view))
    }

    func navigateBack() {
        if navigationPath.count > 1 {
            navigationPath.removeLast()
            currentView = navigationPath.last?.view ?? .welcome
        }
    }

    func resetNavigation() {
        navigationPath = [NavigationItem(title: "GitHub File Manager", view: .welcome)]
        currentView = .welcome
    }
}

// Enhanced user model
struct GitHubUser: Codable {
    let id: Int
    let login: String
    let name: String?
    let email: String?
    let avatarURL: String?
    let publicRepos: Int?
    let followers: Int?
    let following: Int?

    enum CodingKeys: String, CodingKey {
        case id, login, name, email
        case avatarURL = "avatar_url"
        case publicRepos = "public_repos"
        case followers, following
    }
}
