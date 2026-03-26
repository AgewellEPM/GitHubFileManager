
import Foundation
import AppKit

class GitHubService {
    let clientID = GitHubCredentials.clientID
    let clientSecret = GitHubCredentials.clientSecret
    private let redirectURI = GitHubCredentials.redirectURI

    // Deprecated: Keep localhost for backward compatibility
    private let localhostRedirectURI = GitHubCredentials.localhostRedirectURI

    private var oauthServer: LocalOAuthServer?
    var pendingCompletion: ((String?) -> Void)?

    func connectToGitHub() {
        // DEBUG: print("GitHubService.connectToGitHub() called")

        // SECURITY: Use custom URI scheme (preferred) with localhost fallback
        connectWithCustomScheme()
    }

    private func connectWithCustomScheme() {
        let scope = "repo"
        let authURLString = "https://github.com/login/oauth/authorize?client_id=\(clientID)&redirect_uri=\(redirectURI)&scope=\(scope)"
        // DEBUG: print("🔐 Auth URL (custom scheme - secure): \(authURLString)")

        guard let authURL = URL(string: authURLString) else {
            // DEBUG: print("❌ Invalid auth URL, falling back to localhost")
            connectWithLocalhost()
            return
        }

        DispatchQueue.main.async {
            // DEBUG: print("🚀 Opening GitHub authorization in browser (custom URI scheme)...")
            NSWorkspace.shared.open(authURL)
        }
    }

    private func connectWithLocalhost() {
        // DEBUG: print("⚠️ Using localhost fallback (less secure than custom URI scheme)")
        oauthServer = LocalOAuthServer()

        oauthServer?.startServer { [weak self] code in
            // DEBUG: print("✅ Received OAuth code from localhost callback")

            // Always exchange the code, even if pendingCompletion is nil
            self?.exchangeCodeForToken(code: code) { token in
                // DEBUG: print("🔑 Token exchange result: \(token != nil ? "Success" : "Failed")")
                if let completion = self?.pendingCompletion {
                    completion(token)
                    self?.pendingCompletion = nil
                } else {
                    // DEBUG: print("⚠️ Warning: No pending completion handler, token may be lost")
                }
            }
        }

        // Give the server a moment to start
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let scope = "repo"
            let authURLString = "https://github.com/login/oauth/authorize?client_id=\(self.clientID)&redirect_uri=\(self.localhostRedirectURI)&scope=\(scope)"
            // DEBUG: print("🌐 Auth URL (localhost fallback): \(authURLString)")

            guard let authURL = URL(string: authURLString) else {
                // DEBUG: print("❌ Invalid localhost auth URL")
                return
            }

            // DEBUG: print("🚀 Opening GitHub authorization in browser (localhost fallback)...")
            NSWorkspace.shared.open(authURL)
        }
    }

    func exchangeCodeForToken(code: String, completion: @escaping (String?) -> Void) {
        // DEBUG: print("🔄 Starting token exchange")
        let tokenURLString = "https://github.com/login/oauth/access_token"
        guard let tokenURL = URL(string: tokenURLString) else {
            // DEBUG: print("❌ Invalid token URL")
            completion(nil)
            return
        }

        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let params = [
            "client_id": clientID,
            "client_secret": clientSecret,
            "code": code
        ]

        // DEBUG: print("📤 Sending token request with client_id: \(clientID)")
        request.httpBody = try? JSONEncoder().encode(params)

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                // DEBUG: print("Error exchanging code for token: \(error)")
                completion(nil)
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                // DEBUG: print("📊 Token exchange HTTP status: \(httpResponse.statusCode)")
                if httpResponse.statusCode != 200 {
                    // DEBUG: print("❌ HTTP error: \(httpResponse.statusCode)")
                    completion(nil)
                    return
                }
            }

            guard let data = data else {
                // DEBUG: print("❌ No data received")
                completion(nil)
                return
            }

        // Do not log raw token responses

            do {
                if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
                    if let accessToken = json["access_token"] as? String {
                        // DEBUG: print("✅ Authentication successful")
                        completion(accessToken)
                    } else if let error = json["error"] as? String {
                        // DEBUG: print("GitHub auth error: \(error)")
                        completion(nil)
                    } else {
                        // DEBUG: print("No access token in response")
                        completion(nil)
                    }
                } else {
                    // DEBUG: print("Invalid JSON response")
                    completion(nil)
                }
            } catch {
                // DEBUG: print("Error parsing token response: \(error)")
                completion(nil)
            }
        }
        task.resume()
    }

    func fetchUser(accessToken: String, completion: @escaping (GitHubUser?) -> Void) {
        let userURLString = "https://api.github.com/user"
        guard let userURL = URL(string: userURLString) else {
            // DEBUG: print("Invalid user URL")
            completion(nil)
            return
        }

        var request = URLRequest(url: userURL)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
        request.setValue("GitHubFileManager/1.0", forHTTPHeaderField: "User-Agent")

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                // DEBUG: print("Error fetching user: \(error)")
                completion(nil)
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                // DEBUG: print("User fetch HTTP status: \(httpResponse.statusCode)")
                if httpResponse.statusCode == 401 {
                    // DEBUG: print("Unauthorized - invalid access token")
                    completion(nil)
                    return
                } else if httpResponse.statusCode != 200 {
                    // DEBUG: print("HTTP error: \(httpResponse.statusCode)")
                    completion(nil)
                    return
                }
            }

            guard let data = data else {
                // DEBUG: print("No data received while fetching user")
                completion(nil)
                return
            }

            do {
                let decoder = JSONDecoder()
                let user = try decoder.decode(GitHubUser.self, from: data)
                // DEBUG: print("Successfully decoded user: \(user.login)")
                completion(user)
            } catch {
                // DEBUG: print("Error decoding user: \(error)")
                completion(nil)
            }
        }
        task.resume()
    }

    func fetchRepositories(accessToken: String, completion: @escaping ([Repository]?) -> Void) {
        let reposURLString = "https://api.github.com/user/repos?per_page=100&sort=updated"
        guard let reposURL = URL(string: reposURLString) else {
            // DEBUG: print("Invalid repositories URL")
            completion(nil)
            return
        }

        var request = URLRequest(url: reposURL)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
        request.setValue("GitHubFileManager/1.0", forHTTPHeaderField: "User-Agent")

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                // DEBUG: print("Error fetching repositories: \(error)")
                completion(nil)
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                // DEBUG: print("Repository fetch HTTP status: \(httpResponse.statusCode)")
                if httpResponse.statusCode == 401 {
                    // DEBUG: print("Unauthorized - invalid access token")
                    completion(nil)
                    return
                } else if httpResponse.statusCode != 200 {
                    // DEBUG: print("HTTP error: \(httpResponse.statusCode)")
                    completion(nil)
                    return
                }
            }

            guard let data = data else {
                // DEBUG: print("No data received while fetching repositories")
                completion(nil)
                return
            }

            if let dataString = String(data: data, encoding: .utf8) {
                // DEBUG: print("Received repository data (first 500 chars): \(String(dataString.prefix(500)))")
            }

            do {
                let decoder = JSONDecoder()
                let repositories = try decoder.decode([Repository].self, from: data)
                // DEBUG: print("Successfully decoded \(repositories.count) repositories")
                completion(repositories)
            } catch {
                // DEBUG: print("Error decoding repositories: \(error)")
                if let dataString = String(data: data, encoding: .utf8) {
                    // DEBUG: print("Raw response that failed to decode: \(dataString)")
                }
                completion(nil)
            }
        }
        task.resume()
    }

    // MARK: - Repository Creation
    func createRepository(accessToken: String, name: String, description: String?, isPrivate: Bool, completion: @escaping (Repository?) -> Void) {
        let createRepoURLString = "https://api.github.com/user/repos"
        guard let createRepoURL = URL(string: createRepoURLString) else {
            // DEBUG: print("Invalid create repository URL")
            completion(nil)
            return
        }

        // Create request body
        var requestBody: [String: Any] = [
            "name": name,
            "private": isPrivate,
            "auto_init": true, // Create with README
            "has_issues": true,
            "has_projects": true,
            "has_wiki": true
        ]

        if let description = description, !description.isEmpty {
            requestBody["description"] = description
        }

        var request = URLRequest(url: createRepoURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("GitHubFileManager/1.0", forHTTPHeaderField: "User-Agent")

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            // DEBUG: print("Error serializing request body: \(error)")
            completion(nil)
            return
        }

        // DEBUG: print("Creating repository '\(name)' with private=\(isPrivate)")

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                // DEBUG: print("Error creating repository: \(error)")
                completion(nil)
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                // DEBUG: print("Create repository HTTP status: \(httpResponse.statusCode)")
                if httpResponse.statusCode == 201 {
                    // DEBUG: print("✅ Repository created successfully")
                } else if httpResponse.statusCode == 422 {
                    // DEBUG: print("❌ Repository name already exists or validation failed")
                    completion(nil)
                    return
                } else if httpResponse.statusCode == 401 {
                    // DEBUG: print("❌ Unauthorized - invalid access token")
                    completion(nil)
                    return
                } else {
                    // DEBUG: print("❌ HTTP error: \(httpResponse.statusCode)")
                    if let data = data, let errorString = String(data: data, encoding: .utf8) {
                        // DEBUG: print("Error response: \(errorString)")
                    }
                    completion(nil)
                    return
                }
            }

            guard let data = data else {
                // DEBUG: print("No data received while creating repository")
                completion(nil)
                return
            }

            do {
                let decoder = JSONDecoder()
                let repository = try decoder.decode(Repository.self, from: data)
                // DEBUG: print("✅ Successfully created repository: \(repository.name)")
                completion(repository)
            } catch {
                // DEBUG: print("Error decoding created repository: \(error)")
                if let dataString = String(data: data, encoding: .utf8) {
                    // DEBUG: print("Raw response: \(dataString)")
                }
                completion(nil)
            }
        }
        task.resume()
    }

    // MARK: - File Upload
    func uploadFileToRepository(accessToken: String, repository: Repository, filePath: String, content: Data, message: String, completion: @escaping (Bool) -> Void) {
        // Basic path validation defense-in-depth
        guard isValidContentPath(filePath) else {
            // DEBUG: print("❌ Invalid file path: \(filePath)")
            completion(false)
            return
        }
        let encodedPath = filePath.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? filePath
        let uploadURLString = "https://api.github.com/repos/\(repository.fullName)/contents/\(encodedPath)"

        guard let uploadURL = URL(string: uploadURLString) else {
            // DEBUG: print("Invalid upload URL")
            completion(false)
            return
        }

        let base64Content = content.base64EncodedString()
        let requestBody: [String: Any] = [
            "message": message,
            "content": base64Content
        ]

        var request = URLRequest(url: uploadURL)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("GitHubFileManager/1.0", forHTTPHeaderField: "User-Agent")

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            // DEBUG: print("Error serializing upload request: \(error)")
            completion(false)
            return
        }

        // DEBUG: print("Uploading file: \(filePath)")

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                // DEBUG: print("Error uploading file: \(error)")
                completion(false)
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                // DEBUG: print("Upload HTTP status: \(httpResponse.statusCode)")
                if httpResponse.statusCode == 201 {
                    // DEBUG: print("✅ File uploaded successfully: \(filePath)")
                    completion(true)
                } else {
                    // DEBUG: print("❌ Upload failed with status: \(httpResponse.statusCode)")
                    if let data = data, let errorString = String(data: data, encoding: .utf8) {
                        // DEBUG: print("Error response: \(errorString)")
                    }
                    completion(false)
                }
            } else {
                completion(false)
            }
        }
        task.resume()
    }

    private func isValidContentPath(_ path: String) -> Bool {
        if path.isEmpty { return false }
        if path.hasPrefix("/") { return false }
        if path.contains("..") { return false }
        if path.contains("\\") { return false }
        let pattern = "^[A-Za-z0-9._\\- /()%+@~]+$"
        let regex = try? NSRegularExpression(pattern: pattern)
        let range = NSRange(location: 0, length: path.utf16.count)
        if regex?.firstMatch(in: path, range: range) == nil { return false }
        if path.hasSuffix("/") { return false }
        return true
    }

    // MARK: - Collaborator Management
    func inviteCollaborator(accessToken: String, repository: Repository, username: String, permission: String = "push", completion: @escaping (Bool, String?) -> Void) {
        let inviteURLString = "https://api.github.com/repos/\(repository.fullName)/collaborators/\(username)"
        guard let inviteURL = URL(string: inviteURLString) else {
            completion(false, "Invalid invite URL")
            return
        }

        let requestBody: [String: Any] = [
            "permission": permission
        ]

        var request = URLRequest(url: inviteURL)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("GitHubFileManager/1.0", forHTTPHeaderField: "User-Agent")

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            completion(false, "Error serializing request: \(error.localizedDescription)")
            return
        }

        // DEBUG: print("Inviting \(username) to \(repository.fullName) with \(permission) permission")

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(false, "Network error: \(error.localizedDescription)")
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                // DEBUG: print("Invite collaborator HTTP status: \(httpResponse.statusCode)")
                switch httpResponse.statusCode {
                case 201:
                    completion(true, "Invitation sent successfully")
                case 204:
                    completion(true, "User is already a collaborator")
                case 403:
                    completion(false, "Permission denied - you may not have admin access to this repository")
                case 404:
                    completion(false, "User '\(username)' not found")
                case 422:
                    if let data = data,
                       let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                       let message = json["message"] as? String {
                        completion(false, message)
                    } else {
                        completion(false, "Invalid request - check username and permissions")
                    }
                default:
                    if let data = data, let errorString = String(data: data, encoding: .utf8) {
                        // DEBUG: print("Error response: \(errorString)")
                        completion(false, "HTTP \(httpResponse.statusCode): Request failed")
                    } else {
                        completion(false, "HTTP \(httpResponse.statusCode): Unknown error")
                    }
                }
            } else {
                completion(false, "Invalid response")
            }
        }
        task.resume()
    }

    func getRepositoryCollaborators(accessToken: String, repository: Repository, completion: @escaping ([GitHubCollaborator]?) -> Void) {
        let collaboratorsURLString = "https://api.github.com/repos/\(repository.fullName)/collaborators"
        guard let collaboratorsURL = URL(string: collaboratorsURLString) else {
            completion(nil)
            return
        }

        var request = URLRequest(url: collaboratorsURL)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
        request.setValue("GitHubFileManager/1.0", forHTTPHeaderField: "User-Agent")

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                // DEBUG: print("Error fetching collaborators: \(error)")
                completion(nil)
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                guard httpResponse.statusCode == 200 else {
                    // DEBUG: print("Failed to fetch collaborators: HTTP \(httpResponse.statusCode)")
                    completion(nil)
                    return
                }
            }

            guard let data = data else {
                completion(nil)
                return
            }

            do {
                let collaborators = try JSONDecoder().decode([GitHubCollaborator].self, from: data)
                // DEBUG: print("✅ Fetched \(collaborators.count) collaborators")
                completion(collaborators)
            } catch {
                // DEBUG: print("Error decoding collaborators: \(error)")
                completion(nil)
            }
        }
        task.resume()
    }
}
