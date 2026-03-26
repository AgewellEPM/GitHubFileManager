
import Foundation

class ConnectionViewModel: ObservableObject {
    let gitHubService = GitHubService()

    @Published var accessToken: String?
    @Published var repositories: [Repository] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    init() {
        print("ConnectionViewModel initialized")
    }

    func exchangeCodeForToken(code: String) {
        isLoading = true
        errorMessage = nil

        gitHubService.exchangeCodeForToken(code: code) { [weak self] accessToken in
            DispatchQueue.main.async {
                self?.isLoading = false
                self?.accessToken = accessToken
                if let token = accessToken {
                    self?.fetchRepositories(accessToken: token)
                } else {
                    self?.errorMessage = "Failed to get access token"
                }
            }
        }
    }

    func fetchRepositories(accessToken: String) {
        isLoading = true
        errorMessage = nil

        gitHubService.fetchRepositories(accessToken: accessToken) { [weak self] repositories in
            DispatchQueue.main.async {
                self?.isLoading = false
                if let repositories = repositories {
                    print("Fetched \(repositories.count) repositories.")
                    self?.repositories = repositories
                } else {
                    print("No repositories fetched.")
                    self?.repositories = []
                    self?.errorMessage = "Failed to fetch repositories"
                }
            }
        }
    }

    func refreshRepositories() {
        guard let token = accessToken else { return }
        fetchRepositories(accessToken: token)
    }
}
