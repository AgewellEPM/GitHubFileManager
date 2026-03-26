
import Foundation
import AppKit

class GitHubService {
    let clientID = GitHubCredentials.clientID
    let clientSecret = GitHubCredentials.clientSecret
    private let redirectURI = GitHubCredentials.customRedirectURI

    func connectToGitHub() {
        let scope = "repo"
        let authURLString = "https://github.com/login/oauth/authorize?client_id=\(clientID)&redirect_uri=\(redirectURI)&scope=\(scope)"
        guard let authURL = URL(string: authURLString) else {
            print("Invalid auth URL")
            return
        }
        
        DispatchQueue.main.async {
            NSWorkspace.shared.open(authURL)
        }
    }

    func exchangeCodeForToken(code: String, completion: @escaping (String?) -> Void) {
        let tokenURLString = "https://github.com/login/oauth/access_token"
        guard let tokenURL = URL(string: tokenURLString) else {
            print("Invalid token URL")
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

        request.httpBody = try? JSONEncoder().encode(params)

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Error exchanging code for token: \(error)")
                completion(nil)
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                print("Token exchange HTTP status: \(httpResponse.statusCode)")
                if httpResponse.statusCode != 200 {
                    print("HTTP error: \(httpResponse.statusCode)")
                    completion(nil)
                    return
                }
            }

            guard let data = data else {
                print("No data received")
                completion(nil)
                return
            }

            // Do not log raw token responses

            do {
                if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
                    if let accessToken = json["access_token"] as? String {
                        print("✅ Authentication successful")
                        completion(accessToken)
                    } else if let error = json["error"] as? String {
                        print("GitHub auth error: \(error)")
                        completion(nil)
                    } else {
                        print("No access token in response")
                        completion(nil)
                    }
                } else {
                    print("Invalid JSON response")
                    completion(nil)
                }
            } catch {
                print("Error parsing token response: \(error)")
                completion(nil)
            }
        }
        task.resume()
    }

    func fetchRepositories(accessToken: String, completion: @escaping ([Repository]?) -> Void) {
        let reposURLString = "https://api.github.com/user/repos?per_page=100"
        guard let reposURL = URL(string: reposURLString) else {
            print("Invalid repositories URL")
            completion(nil)
            return
        }

        var request = URLRequest(url: reposURL)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")
        request.setValue("GitHubFileManager/1.0", forHTTPHeaderField: "User-Agent")

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Error fetching repositories: \(error)")
                completion(nil)
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                print("Repository fetch HTTP status: \(httpResponse.statusCode)")
                if httpResponse.statusCode == 401 {
                    print("Unauthorized - invalid access token")
                    completion(nil)
                    return
                } else if httpResponse.statusCode != 200 {
                    print("HTTP error: \(httpResponse.statusCode)")
                    completion(nil)
                    return
                }
            }

            guard let data = data else {
                print("No data received while fetching repositories")
                completion(nil)
                return
            }

            if let dataString = String(data: data, encoding: .utf8) {
                print("Received repository data (first 500 chars): \(String(dataString.prefix(500)))")
            }

            do {
                let decoder = JSONDecoder()
                let repositories = try decoder.decode([Repository].self, from: data)
                print("Successfully decoded \(repositories.count) repositories")
                completion(repositories)
            } catch {
                print("Error decoding repositories: \(error)")
                if let dataString = String(data: data, encoding: .utf8) {
                    print("Raw response that failed to decode: \(dataString)")
                }
                completion(nil)
            }
        }
        task.resume()
    }
}
