import Foundation

// Enhanced service manager following error prevention and user control heuristics
class GitHubServiceManager: ObservableObject {
    // Shared instance for non-View helpers that need authenticated access
    static var shared: GitHubServiceManager?
    private let gitHubService = GitHubService()
    private let keychainStorage = KeychainTokenStorage()
    private let auditLogger = SecurityAuditLogger()

    @Published var accessToken: String?
    @Published var user: GitHubUser?
    @Published var repositories: [Repository] = []
    @Published var isAuthenticated = false

    // Rate limiting and error recovery
    private var lastRequestTime: Date?
    private let minimumRequestInterval: TimeInterval = 0.5 // Prevent API abuse

    init() {
        GitHubServiceManager.shared = self
        // Load saved credentials on startup
        loadSavedCredentials()
    }

    private func loadSavedCredentials() {
        // Load from Keychain for secure storage
        do {
            let token = try keychainStorage.loadToken()
            if !token.isEmpty {
                // DEBUG: print("🔑 Authentication state restored from Keychain")
                self.accessToken = token
                self.isAuthenticated = true
                auditLogger.logSecurityEvent("Token loaded from secure storage")

                // Fetch user profile to validate token and restore full state
                fetchUserProfile { [weak self] success in
                    if success {
                        // DEBUG: print("✅ Session restored - loading repositories")
                        // Auto-load repositories on successful auth restoration
                        self?.fetchRepositories { repoSuccess in
                            if repoSuccess {
                                // DEBUG: print("✅ Repositories loaded from saved session")
                            }
                        }
                    } else {
                        // Do NOT clear saved credentials on transient failures (e.g., offline at login)
                        // DEBUG: print("⚠️ Could not validate saved token now (possibly offline). Will keep token and retry later.")
                        // Schedule a light retry after delay
                        DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
                            self?.fetchUserProfile { _ in }
                        }
                    }
                }
            }
        } catch {
            // DEBUG: print("🔐 No saved credentials found or unable to access Keychain")
            auditLogger.logSecurityEvent("Failed to load token from Keychain: \(error)")
        }
    }

    private func saveCredentials() {
        if let token = accessToken {
            do {
                try keychainStorage.saveToken(token)
                // DEBUG: print("💾 Token securely stored in Keychain")
                auditLogger.logSecurityEvent("Token saved to secure storage")
            } catch {
                // DEBUG: print("❌ Failed to save token to Keychain: \(error)")
                auditLogger.logSecurityEvent("Failed to save token: \(error)", severity: "ERROR")
            }
        }
    }

    private func clearSavedCredentials() {
        keychainStorage.deleteToken()
        // DEBUG: print("🗑️ Cleared saved credentials from Keychain")
        auditLogger.logSecurityEvent("Token removed from secure storage")
    }

    func connectToGitHub() {
        gitHubService.pendingCompletion = { [weak self] accessToken in
            if let token = accessToken {
                self?.accessToken = token
                self?.isAuthenticated = true
                self?.fetchUserProfile { _ in }
            }
        }
        gitHubService.connectToGitHub()
    }

    func exchangeCodeForToken(code: String, completion: @escaping (Bool) -> Void) {
        gitHubService.exchangeCodeForToken(code: code) { [weak self] accessToken in
            DispatchQueue.main.async {
                if let token = accessToken {
                    // DEBUG: print("✅ Authentication successful")
                    self?.accessToken = token
                    self?.isAuthenticated = true
                    self?.saveCredentials() // Save credentials for next startup
                    self?.fetchUserProfile { _ in
                        completion(true)
                    }
                } else {
                    // DEBUG: print("❌ Failed to exchange code for token")
                    completion(false)
                }
            }
        }
    }

    // MARK: - Input Validation
    func validateRepositoryName(_ name: String) -> Bool {
        // GitHub allows letters, numbers, dashes, underscores, and dots.
        // Names cannot start or end with a dot or dash and must be 1-100 chars.
        let pattern = "^(?![.-])[A-Za-z0-9._-]{1,100}(?<![.-])$"
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(location: 0, length: name.utf16.count)
        return regex?.firstMatch(in: name, range: range) != nil
    }

    /// Sanitize an arbitrary string into a valid GitHub repository name.
    /// - Transforms spaces to dashes, removes invalid characters,
    ///   trims leading/trailing dots and dashes, collapses repeats, and limits to 100 chars.
    func sanitizeRepositoryName(_ name: String) -> String {
        var s = name.trimmingCharacters(in: .whitespacesAndNewlines)
        // Replace spaces with dashes
        s = s.replacingOccurrences(of: " ", with: "-")
        // Remove invalid characters
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-")
        s = String(s.unicodeScalars.filter { allowed.contains($0) })
        // Collapse repeated dashes and dots
        while s.contains("--") { s = s.replacingOccurrences(of: "--", with: "-") }
        while s.contains("..") { s = s.replacingOccurrences(of: "..", with: ".") }
        // Trim leading/trailing dot or dash
        while s.first == "." || s.first == "-" { s.removeFirst() }
        while s.last == "." || s.last == "-" { s.removeLast() }
        // Enforce maximum length
        if s.count > 100 { s = String(s.prefix(100)) }
        return s
    }

    func validateUsername(_ username: String) -> Bool {
        let pattern = "^[a-zA-Z0-9-]+$"
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(location: 0, length: username.utf16.count)
        return regex?.firstMatch(in: username, range: range) != nil
    }

    func validateOwnerRepo(_ fullName: String) -> Bool {
        let pattern = "^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$"
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(location: 0, length: fullName.utf16.count)
        return regex?.firstMatch(in: fullName, range: range) != nil
    }

    func validateContentPath(_ path: String) -> Bool {
        if path.isEmpty { return true }
        if path.hasPrefix("/") { return false }
        if path.contains("..") { return false }
        if path.contains("\\") { return false }
        // Basic allowed characters for path segments and slashes
        let pattern = "^[A-Za-z0-9._\\- /()%+@~]+$"
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(location: 0, length: path.utf16.count)
        if regex?.firstMatch(in: path, range: range) == nil { return false }
        // No trailing slash
        if path.hasSuffix("/") { return false }
        return true
    }

    func fetchUserProfile(completion: @escaping (Bool) -> Void) {
        guard let token = accessToken else {
            completion(false)
            return
        }

        // Rate limiting check
        if let lastRequest = lastRequestTime,
           Date().timeIntervalSince(lastRequest) < minimumRequestInterval {
            DispatchQueue.main.asyncAfter(deadline: .now() + minimumRequestInterval) {
                self.fetchUserProfile(completion: completion)
            }
            return
        }

        lastRequestTime = Date()

        gitHubService.fetchUser(accessToken: token) { [weak self] user in
            DispatchQueue.main.async {
                self?.user = user
                completion(user != nil)
            }
        }
    }

    func fetchRepositories(completion: @escaping (Bool) -> Void) {
        guard let token = accessToken else {
            completion(false)
            return
        }

        // Rate limiting check
        if let lastRequest = lastRequestTime,
           Date().timeIntervalSince(lastRequest) < minimumRequestInterval {
            DispatchQueue.main.asyncAfter(deadline: .now() + minimumRequestInterval) {
                self.fetchRepositories(completion: completion)
            }
            return
        }

        lastRequestTime = Date()

        gitHubService.fetchRepositories(accessToken: token) { [weak self] repositories in
            DispatchQueue.main.async {
                if let repos = repositories {
                    // DEBUG: print("✅ Successfully fetched \(repos.count) repositories")
                    self?.repositories = repos
                    completion(true)
                } else {
                    // DEBUG: print("❌ Failed to fetch repositories")
                    completion(false)
                }
            }
        }
    }

    func logout() {
        accessToken = nil
        user = nil
        repositories = []
        isAuthenticated = false
        clearSavedCredentials() // Clear saved credentials
        // DEBUG: print("👋 User logged out successfully")
    }

    // Search and filter functionality
    func searchRepositories(query: String) -> [Repository] {
        if query.isEmpty {
            return repositories
        }

        return repositories.filter { repo in
            repo.name.localizedCaseInsensitiveContains(query) ||
            repo.fullName.localizedCaseInsensitiveContains(query) ||
            (repo.description?.localizedCaseInsensitiveContains(query) ?? false) ||
            (repo.language?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    func sortRepositories(_ repositories: [Repository], by sortType: RepositorySortType) -> [Repository] {
        switch sortType {
        case .name:
            return repositories.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .updated:
            return repositories.sorted { $0.updatedAt > $1.updatedAt }
        case .size:
            return repositories.sorted { $0.size > $1.size }
        case .stars:
            return repositories.sorted { $0.stargazersCount > $1.stargazersCount }
        case .language:
            return repositories.sorted { ($0.language ?? "").localizedCaseInsensitiveCompare($1.language ?? "") == .orderedAscending }
        }
    }

    // MARK: - Repository Creation
    func createRepository(name: String, description: String?, isPrivate: Bool, completion: @escaping (Result<Repository, Error>) -> Void) {
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        // Validate repository name
        guard self.validateRepositoryName(name) else {
            completion(.failure(NSError(domain: "GitHubService", code: 422, userInfo: [NSLocalizedDescriptionKey: "Invalid repository name"])))
            return
        }

        // Rate limiting check
        if let lastRequest = lastRequestTime,
           Date().timeIntervalSince(lastRequest) < minimumRequestInterval {
            DispatchQueue.main.asyncAfter(deadline: .now() + minimumRequestInterval) {
                self.createRepository(name: name, description: description, isPrivate: isPrivate, completion: completion)
            }
            return
        }

        lastRequestTime = Date()

        gitHubService.createRepository(accessToken: token, name: name, description: description, isPrivate: isPrivate) { [weak self] repository in
            DispatchQueue.main.async {
                if let repo = repository {
                    // DEBUG: print("✅ Successfully created repository: \(repo.name)")
                    // Add to local repository list
                    self?.repositories.append(repo)
                    completion(.success(repo))
                } else {
                    // DEBUG: print("❌ Failed to create repository")
                    completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to create repository"])))
                }
            }
        }
    }

    func uploadProjectFolder(repository: Repository, folderURL: URL, completion: @escaping (Result<Void, Error>) -> Void) {
        guard accessToken != nil else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        // Get all files in the folder recursively
        let fileManager = FileManager.default
        guard let enumerator = fileManager.enumerator(at: folderURL, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) else {
            completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Cannot enumerate folder contents"])))
            return
        }

        var filesToUpload: [(url: URL, relativePath: String)] = []

        for case let fileURL as URL in enumerator {
            do {
                let resourceValues = try fileURL.resourceValues(forKeys: [.isRegularFileKey])
                if resourceValues.isRegularFile == true {
                    let relativePath = String(fileURL.path.dropFirst(folderURL.path.count + 1))
                    // Skip common files that shouldn't be uploaded
                    if !shouldSkipFile(relativePath) {
                        filesToUpload.append((url: fileURL, relativePath: relativePath))
                    }
                }
            } catch {
                // DEBUG: print("Error checking file: \(fileURL.path) - \(error)")
            }
        }

        // DEBUG: print("Found \(filesToUpload.count) files to upload")

        // Upload files sequentially to avoid rate limiting
        uploadFilesSequentially(repository: repository, files: filesToUpload, currentIndex: 0, completion: completion)
    }

    private func uploadFilesSequentially(repository: Repository, files: [(url: URL, relativePath: String)], currentIndex: Int, completion: @escaping (Result<Void, Error>) -> Void) {
        guard currentIndex < files.count else {
            // All files uploaded successfully
            completion(.success(()))
            return
        }

        let file = files[currentIndex]

        do {
            let fileData = try Data(contentsOf: file.url)
            let commitMessage = currentIndex == 0 ? "Initial commit: Upload project files" : "Add \(file.relativePath)"

            // Validate file path before upload
            guard self.self.validateContentPath(file.relativePath) else {
                // DEBUG: print("⚠️ Skipping invalid path: \(file.relativePath)")
                DispatchQueue.main.async { [weak self] in
                    self?.uploadFilesSequentially(repository: repository, files: files, currentIndex: currentIndex + 1, completion: completion)
                }
                return
            }

            gitHubService.uploadFileToRepository(
                accessToken: accessToken!,
                repository: repository,
                filePath: file.relativePath,
                content: fileData,
                message: commitMessage
            ) { [weak self] success in
                if success {
                    // DEBUG: print("✅ Uploaded: \(file.relativePath)")
                    // Upload next file
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { // Rate limiting delay
                        self?.uploadFilesSequentially(repository: repository, files: files, currentIndex: currentIndex + 1, completion: completion)
                    }
                } else {
                    // DEBUG: print("❌ Failed to upload: \(file.relativePath)")
                    completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to upload \(file.relativePath)"])))
                }
            }
        } catch {
            completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Cannot read file: \(file.relativePath)"])))
        }
    }

    private func shouldSkipFile(_ path: String) -> Bool {
        let skipPatterns = [
            ".DS_Store",
            ".git/",
            "node_modules/",
            ".build/",
            "build/",
            "target/",
            "*.xcuserstate",
            "*.xcworkspace/xcuserdata/",
            "DerivedData/",
            ".swiftpm/",
            "Pods/",
            ".env",
            "*.log"
        ]

        for pattern in skipPatterns {
            if pattern.hasSuffix("/") {
                if path.hasPrefix(pattern) {
                    return true
                }
            } else if pattern.contains("*") {
                // Simple wildcard matching
                let basePattern = pattern.replacingOccurrences(of: "*", with: "")
                if path.contains(basePattern) {
                    return true
                }
            } else {
                if path.hasSuffix(pattern) || path.contains(pattern) {
                    return true
                }
            }
        }
        return false
    }

    // MARK: - Single File Upload Helper
    func uploadFile(repository: Repository, path: String, content: Data, message: String, completion: @escaping (Bool) -> Void) {
        guard let token = accessToken else {
            completion(false)
            return
        }
        gitHubService.uploadFileToRepository(
            accessToken: token,
            repository: repository,
            filePath: path,
            content: content,
            message: message
        ) { success in
            completion(success)
        }
    }

    // MARK: - Collaborator Management
    func inviteCollaborator(to repository: Repository, username: String, permission: String = "push", completion: @escaping (Result<String, Error>) -> Void) {
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        // Validate username
        guard validateUsername(username) else {
            completion(.failure(NSError(domain: "GitHubService", code: 422, userInfo: [NSLocalizedDescriptionKey: "Invalid username"])))
            return
        }

        // Rate limiting check
        if let lastRequest = lastRequestTime,
           Date().timeIntervalSince(lastRequest) < minimumRequestInterval {
            DispatchQueue.main.asyncAfter(deadline: .now() + minimumRequestInterval) {
                self.inviteCollaborator(to: repository, username: username, permission: permission, completion: completion)
            }
            return
        }

        lastRequestTime = Date()

        gitHubService.inviteCollaborator(accessToken: token, repository: repository, username: username, permission: permission) { success, message in
            DispatchQueue.main.async {
                if success {
                    completion(.success(message ?? "Invitation sent successfully"))
                } else {
                    completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: message ?? "Failed to send invitation"])))
                }
            }
        }
    }

    func fetchCollaborators(for repository: Repository, completion: @escaping (Result<[GitHubCollaborator], Error>) -> Void) {
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        gitHubService.getRepositoryCollaborators(accessToken: token, repository: repository) { collaborators in
            DispatchQueue.main.async {
                if let collaborators = collaborators {
                    completion(.success(collaborators))
                } else {
                    completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to fetch collaborators"])))
                }
            }
        }
    }

    // MARK: - File Management
    // Download file data (works for public and private repos)
    func downloadFile(repository: Repository, path: String, completion: @escaping (Result<Data, Error>) -> Void) {
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        // Validate inputs
        guard validateOwnerRepo(repository.fullName), self.validateContentPath(path) else {
            completion(.failure(NSError(domain: "GitHubService", code: 422, userInfo: [NSLocalizedDescriptionKey: "Invalid repository or path"])))
            return
        }

        let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        let urlString = "https://api.github.com/repos/\(repository.fullName)/contents/\(encodedPath)?ref=\(repository.defaultBranch)"
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "GitHubService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let data = data else {
                completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }

            // Parse content response for base64 content
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let content = json["content"] as? String,
                   let encoding = json["encoding"] as? String {
                    if encoding == "base64", let decoded = Data(base64Encoded: content.replacingOccurrences(of: "\n", with: "")) {
                        completion(.success(decoded))
                    } else {
                        completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Unsupported encoding: \(encoding)"])))
                    }
                } else {
                    completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid content response"])))
                }
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }

    // MARK: - Create or Update File via GitHub API

    func createOrUpdateFile(repository: Repository, path: String, content: String, message: String, sha: String? = nil, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        guard validateOwnerRepo(repository.fullName), validateContentPath(path) else {
            completion(.failure(NSError(domain: "GitHubService", code: 422, userInfo: [NSLocalizedDescriptionKey: "Invalid repository or path"])))
            return
        }

        let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        let urlString = "https://api.github.com/repos/\(repository.fullName)/contents/\(encodedPath)"
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "GitHubService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }

        let base64Content = Data(content.utf8).base64EncodedString()
        var body: [String: Any] = [
            "message": message,
            "content": base64Content,
            "branch": repository.defaultBranch
        ]
        if let sha = sha {
            body["sha"] = sha
        }

        guard let bodyData = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to encode request"])))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = bodyData

        URLSession.shared.dataTask(with: request) { _, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            guard let httpResponse = response as? HTTPURLResponse else {
                completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])))
                return
            }
            if httpResponse.statusCode == 200 || httpResponse.statusCode == 201 {
                completion(.success(()))
            } else {
                completion(.failure(NSError(domain: "GitHubService", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "HTTP \(httpResponse.statusCode)"])))
            }
        }.resume()
    }

    func uploadFile(repository: Repository, localURL: URL, remotePath: String, message: String, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let data = try? Data(contentsOf: localURL) else {
            completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Could not read local file"])))
            return
        }
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        let encodedPath = remotePath.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? remotePath
        let urlString = "https://api.github.com/repos/\(repository.fullName)/contents/\(encodedPath)"
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "GitHubService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }

        let base64Content = data.base64EncodedString()
        let body: [String: Any] = [
            "message": message,
            "content": base64Content,
            "branch": repository.defaultBranch
        ]

        guard let bodyData = try? JSONSerialization.data(withJSONObject: body) else {
            completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to encode"])))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = bodyData

        URLSession.shared.dataTask(with: request) { _, response, error in
            if let error = error { completion(.failure(error)); return }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 200 || status == 201 {
                completion(.success(()))
            } else {
                completion(.failure(NSError(domain: "GitHubService", code: status, userInfo: [NSLocalizedDescriptionKey: "Upload failed: HTTP \(status)"])))
            }
        }.resume()
    }

    // Recursively download repository files into destination
    func downloadRepositoryToLocal(repository: Repository, destination: URL, progress: ((Double, String) -> Void)? = nil, completion: @escaping (Result<Void, Error>) -> Void) {
        let serialQueue = DispatchQueue(label: "com.githubfilemanager.download", qos: .userInitiated)
        var filesToDownload: [String] = []
        var dirsToEnumerate: [String] = [""]
        var completionCalled = false

        func safeComplete(_ result: Result<Void, Error>) {
            serialQueue.async {
                guard !completionCalled else { return }
                completionCalled = true
                completion(result)
            }
        }

        // Sequentially enumerate directories to avoid rate limiting and race conditions
        func enumerateNext() {
            serialQueue.async { [weak self] in
                guard let self = self else {
                    safeComplete(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Deallocated"])))
                    return
                }
                if dirsToEnumerate.isEmpty {
                    // Done enumerating — start downloading
                    if filesToDownload.isEmpty {
                        safeComplete(.success(()))
                        return
                    }
                    downloadNextFile(index: 0)
                    return
                }
                let dirPath = dirsToEnumerate.removeFirst()
                self.fetchRepositoryContents(repository: repository, path: dirPath) { result in
                    switch result {
                    case .failure(let error):
                        safeComplete(.failure(error))
                    case .success(let items):
                        serialQueue.async {
                            for item in items {
                                if item.type == "dir" {
                                    dirsToEnumerate.append(item.path)
                                } else {
                                    filesToDownload.append(item.path)
                                }
                            }
                            enumerateNext()
                        }
                    }
                }
            }
        }

        func downloadNextFile(index: Int) {
            serialQueue.async { [weak self] in
                guard let self = self else { safeComplete(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Deallocated"]))); return }
                if index >= filesToDownload.count {
                    safeComplete(.success(()))
                    return
                }
                let relativePath = filesToDownload[index]
                progress?(Double(index) / Double(filesToDownload.count), relativePath)

                self.downloadFile(repository: repository, path: relativePath) { result in
                    switch result {
                    case .failure(_):
                        // Skip failed files instead of aborting entire download
                        downloadNextFile(index: index + 1)
                    case .success(let data):
                        let fileURL = destination.appendingPathComponent(relativePath)
                        do {
                            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                            try data.write(to: fileURL)
                        } catch {
                            // File write failed — continue with remaining files
                        }
                        downloadNextFile(index: index + 1)
                    }
                }
            }
        }

        enumerateNext()
    }
    func fetchRepositoryContents(repository: Repository, path: String = "", completion: @escaping (Result<[GitHubFile], Error>) -> Void) {
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        // Validate repository and path
        guard self.validateOwnerRepo(repository.fullName) else {
            completion(.failure(NSError(domain: "GitHubService", code: 422, userInfo: [NSLocalizedDescriptionKey: "Invalid repository identifier"])))
            return
        }
        if !path.isEmpty && !self.validateContentPath(path) {
            completion(.failure(NSError(domain: "GitHubService", code: 422, userInfo: [NSLocalizedDescriptionKey: "Invalid path"])))
            return
        }

        // Rate limiting check
        if let lastRequest = lastRequestTime,
           Date().timeIntervalSince(lastRequest) < minimumRequestInterval {
            DispatchQueue.main.asyncAfter(deadline: .now() + minimumRequestInterval) {
                self.fetchRepositoryContents(repository: repository, path: path, completion: completion)
            }
            return
        }

        lastRequestTime = Date()

        let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        let pathComponent = path.isEmpty ? "" : "/\(encodedPath)"
        let urlString = "https://api.github.com/repos/\(repository.fullName)/contents\(pathComponent)"

        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "GitHubService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])))
                return
            }

            guard httpResponse.statusCode == 200 else {
                completion(.failure(NSError(domain: "GitHubService", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "HTTP \(httpResponse.statusCode)"])))
                return
            }

            guard let data = data else {
                completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }

            do {
                let files = try JSONDecoder().decode([GitHubFile].self, from: data)
                completion(.success(files))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }

    func fetchFileContent(file: GitHubFile, completion: @escaping (Result<String, Error>) -> Void) {
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        // For binary files or large files, use download URL
        if let downloadURL = file.downloadURL, let url = URL(string: downloadURL) {
            var request = URLRequest(url: url)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let data = data else {
                    completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                    return
                }

                if let content = String(data: data, encoding: .utf8) {
                    completion(.success(content))
                } else {
                    completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Unable to decode file content"])))
                }
            }.resume()
            return
        }

        // For files with content in the API response
        if let content = file.content, let encoding = file.encoding {
            if encoding == "base64" {
                if let data = Data(base64Encoded: content),
                   let decodedContent = String(data: data, encoding: .utf8) {
                    completion(.success(decodedContent))
                } else {
                    completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Unable to decode base64 content"])))
                }
            } else {
                completion(.success(content))
            }
            return
        }

        // Fetch file content via API
        guard let url = URL(string: file.url) else {
            completion(.failure(NSError(domain: "GitHubService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid file URL"])))
            return
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let data = data else {
                completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }

            do {
                let fileResponse = try JSONDecoder().decode(GitHubFile.self, from: data)
                if let content = fileResponse.content, let encoding = fileResponse.encoding {
                    if encoding == "base64" {
                        if let decodedData = Data(base64Encoded: content),
                           let decodedContent = String(data: decodedData, encoding: .utf8) {
                            completion(.success(decodedContent))
                        } else {
                            completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Unable to decode base64 content"])))
                        }
                    } else {
                        completion(.success(content))
                    }
                } else {
                    completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "No content in file response"])))
                }
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }

    func fetchCommitHistory(repository: Repository, filePath: String, completion: @escaping (Result<[GitCommit], Error>) -> Void) {
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        // Validate inputs
        guard validateOwnerRepo(repository.fullName), self.validateContentPath(filePath) else {
            completion(.failure(NSError(domain: "GitHubService", code: 422, userInfo: [NSLocalizedDescriptionKey: "Invalid repository or path"])))
            return
        }

        // GitHub API endpoint for commit history of a specific file
        let encodedPath = filePath.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? filePath
        let urlString = "https://api.github.com/repos/\(repository.fullName)/commits?path=\(encodedPath)&per_page=50"
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "GitHubService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(error))
                return
            }

            guard let httpResponse = response as? HTTPURLResponse else {
                completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])))
                return
            }

            guard httpResponse.statusCode == 200 else {
                let errorMessage = httpResponse.statusCode == 404 ? "File not found or no commit history available" : "HTTP \(httpResponse.statusCode)"
                completion(.failure(NSError(domain: "GitHubService", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: errorMessage])))
                return
            }

            guard let data = data else {
                completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                return
            }

            do {
                let commits = try JSONDecoder().decode([GitCommit].self, from: data)
                completion(.success(commits))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }

    func uploadFile(repository: Repository, filePath: String, content: Data, message: String, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        // Validate path and repo
        guard validateOwnerRepo(repository.fullName), self.validateContentPath(filePath) else {
            completion(.failure(NSError(domain: "GitHubService", code: 422, userInfo: [NSLocalizedDescriptionKey: "Invalid repository or path"])))
            return
        }

        // GitHub API endpoint for creating/updating files
        let encodedPath = filePath.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? filePath
        let urlString = "https://api.github.com/repos/\(repository.fullName)/contents/\(encodedPath)"
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "GitHubService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }

        // Base64 encode the content
        let base64Content = content.base64EncodedString()

        // First, check if file exists to get its SHA (required for updates)
        checkFileExists(repository: repository, filePath: filePath) { shaResult in
            var requestBody: [String: Any] = [
                "message": message,
                "content": base64Content
            ]

            // If file exists, include its SHA for update
            if case .success(let sha) = shaResult {
                requestBody["sha"] = sha
            }

            var request = URLRequest(url: url)
            request.httpMethod = "PUT"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            do {
                request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
            } catch {
                completion(.failure(error))
                return
            }

            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }

                guard let httpResponse = response as? HTTPURLResponse else {
                    completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])))
                    return
                }

                guard httpResponse.statusCode == 200 || httpResponse.statusCode == 201 else {
                    let errorMessage = "Upload failed with status \(httpResponse.statusCode)"
                    completion(.failure(NSError(domain: "GitHubService", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: errorMessage])))
                    return
                }

                completion(.success(()))
            }.resume()
        }
    }

    private func checkFileExists(repository: Repository, filePath: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let token = accessToken else {
            completion(.failure(NSError(domain: "GitHubService", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])))
            return
        }

        guard validateOwnerRepo(repository.fullName), self.validateContentPath(filePath) else {
            completion(.failure(NSError(domain: "GitHubService", code: 422, userInfo: [NSLocalizedDescriptionKey: "Invalid repository or path"])))
            return
        }

        let encodedPath = filePath.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? filePath
        let urlString = "https://api.github.com/repos/\(repository.fullName)/contents/\(encodedPath)"
        guard let url = URL(string: urlString) else {
            completion(.failure(NSError(domain: "GitHubService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])))
            return
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 404 {
                    // File doesn't exist, no SHA needed
                    completion(.failure(NSError(domain: "GitHubService", code: 404, userInfo: [NSLocalizedDescriptionKey: "File not found"])))
                    return
                } else if httpResponse.statusCode == 200 {
                    // File exists, extract SHA
                    guard let data = data else {
                        completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "No data received"])))
                        return
                    }

                    do {
                        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                           let sha = json["sha"] as? String {
                            completion(.success(sha))
                        } else {
                            completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])))
                        }
                    } catch {
                        completion(.failure(error))
                    }
                } else {
                    completion(.failure(NSError(domain: "GitHubService", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "Unexpected status code"])))
                }
            } else {
                completion(.failure(NSError(domain: "GitHubService", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])))
            }
        }.resume()
    }
}

enum RepositorySortType: String, CaseIterable {
    case name = "Name"
    case updated = "Recently Updated"
    case size = "Size"
    case stars = "Stars"
    case language = "Language"

    var icon: String {
        switch self {
        case .name: return "textformat.abc"
        case .updated: return "clock"
        case .size: return "externaldrive"
        case .stars: return "star"
        case .language: return "chevron.left.forwardslash.chevron.right"
        }
    }
}
