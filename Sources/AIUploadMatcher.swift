import Foundation
import AppKit

/// AI-powered file upload matcher that intelligently determines which repository a file belongs to
class AIUploadMatcher {
    static let shared = AIUploadMatcher()

    private init() {}

    /// Analyzes a file and suggests the best repository to upload it to
    func matchFileToRepository(_ fileURL: URL, repositories: [Repository], completion: @escaping (Repository?, String) -> Void) {
        // Get file information
        let fileName = fileURL.lastPathComponent
        let fileExtension = fileURL.pathExtension
        let fileDirectory = fileURL.deletingLastPathComponent().lastPathComponent

        // Read file content (first 1000 characters for analysis)
        var fileContent = ""
        if let content = try? String(contentsOf: fileURL, encoding: .utf8) {
            fileContent = String(content.prefix(1000))
        }

        // Score each repository
        var scores: [(repository: Repository, score: Int, reason: String)] = []

        for repo in repositories {
            var score = 0
            var reasons: [String] = []

            // 1. Name matching (highest priority)
            if fileName.lowercased().contains(repo.name.lowercased()) {
                score += 50
                reasons.append("filename matches repo name")
            }

            if fileDirectory.lowercased().contains(repo.name.lowercased()) {
                score += 40
                reasons.append("directory matches repo name")
            }

            // 2. Language/technology matching
            let repoLanguage = (repo.language ?? "").lowercased()

            // Swift projects
            if fileExtension == "swift" && repoLanguage == "swift" {
                score += 30
                reasons.append("Swift file for Swift project")
            }

            // JavaScript/TypeScript projects
            if ["js", "jsx", "ts", "tsx"].contains(fileExtension) && ["javascript", "typescript"].contains(repoLanguage) {
                score += 30
                reasons.append("\(fileExtension) file for \(repoLanguage) project")
            }

            // Python projects
            if fileExtension == "py" && repoLanguage == "python" {
                score += 30
                reasons.append("Python file for Python project")
            }

            // 3. Content analysis - look for project-specific keywords
            let repoKeywords = extractKeywords(from: repo.name)
            for keyword in repoKeywords {
                if fileContent.lowercased().contains(keyword.lowercased()) {
                    score += 10
                    reasons.append("contains '\(keyword)'")
                }
            }

            // 4. Recent activity bonus (more likely to be working on recently active repos)
            let dateFormatter = ISO8601DateFormatter()
            if let updatedDate = dateFormatter.date(from: repo.updatedAt) {
                let daysSinceUpdate = Calendar.current.dateComponents([.day], from: updatedDate, to: Date()).day ?? 999
                if daysSinceUpdate < 7 {
                    score += 20
                    reasons.append("recently updated")
                } else if daysSinceUpdate < 30 {
                    score += 10
                    reasons.append("updated this month")
                }
            }

            // 5. Description matching
            if let description = repo.description {
                let descKeywords = extractKeywords(from: description)
                for keyword in descKeywords {
                    if fileName.lowercased().contains(keyword.lowercased()) {
                        score += 15
                        reasons.append("filename matches description keyword")
                    }
                }
            }

            // 6. Currently checked out bonus
            if LibrarySystem.shared.checkedOutProjects.contains(where: { $0.repositoryFullName == repo.fullName }) {
                score += 25
                reasons.append("currently checked out")
            }

            if score > 0 {
                let reasonText = reasons.joined(separator: ", ")
                scores.append((repository: repo, score: score, reason: reasonText))
            }
        }

        // Sort by score
        scores.sort { $0.score > $1.score }

        // Return best match
        if let best = scores.first {
            let confidence = calculateConfidence(score: best.score)
            let message = "Best match: \(best.repository.name) (\(confidence)%)\nReason: \(best.reason)"
            completion(best.repository, message)
        } else {
            // No good match found - suggest creating new repo or manual selection
            completion(nil, "No strong match found. Please select repository manually or create a new one.")
        }
    }

    /// Upload file with AI-powered repository matching
    func uploadFileWithAI(_ fileURL: URL, completion: @escaping (Bool, String) -> Void) {
        guard let gitHubService = GitHubServiceManager.shared else {
            completion(false, "GitHub service not available")
            return
        }

        guard gitHubService.isAuthenticated else {
            completion(false, "Not connected to GitHub. Please authenticate first.")
            return
        }

        let repositories = gitHubService.repositories

        if repositories.isEmpty {
            completion(false, "No repositories found. Please create a repository first.")
            return
        }

        // Use AI to match file to repository
        matchFileToRepository(fileURL, repositories: repositories) { [weak self] matchedRepo, message in
            DispatchQueue.main.async {
                if let repository = matchedRepo {
                    // Show confirmation dialog
                    self?.confirmAndUpload(fileURL: fileURL, repository: repository, aiReason: message, repositories: repositories, completion: completion)
                } else {
                    // Show manual selection dialog
                    self?.showManualSelection(fileURL: fileURL, repositories: repositories, completion: completion)
                }
            }
        }
    }

    private func confirmAndUpload(fileURL: URL, repository: Repository, aiReason: String, repositories: [Repository], completion: @escaping (Bool, String) -> Void) {
        let alert = NSAlert()
        alert.messageText = "🤖 AI Matched Repository"
        alert.informativeText = "\(aiReason)\n\nUpload '\(fileURL.lastPathComponent)' to this repository?"
        alert.alertStyle = .informational

        // Add commit message field
        let inputField = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
        inputField.placeholderString = "Update \(fileURL.lastPathComponent)"
        inputField.stringValue = "Update \(fileURL.lastPathComponent)"
        alert.accessoryView = inputField

        alert.addButton(withTitle: "Upload")
        alert.addButton(withTitle: "Choose Different Repo")
        alert.addButton(withTitle: "Cancel")

        let response = alert.runModal()

        if response == .alertFirstButtonReturn {
            // Upload to matched repository
            performUpload(fileURL: fileURL, repository: repository, commitMessage: inputField.stringValue, completion: completion)
        } else if response == .alertSecondButtonReturn {
            // Show manual selection
            showManualSelection(fileURL: fileURL, repositories: repositories, completion: completion)
        } else {
            completion(false, "Upload cancelled")
        }
    }

    private func showManualSelection(fileURL: URL, repositories: [Repository], completion: @escaping (Bool, String) -> Void) {
        guard !repositories.isEmpty else {
            completion(false, "No repositories available")
            return
        }

        let alert = NSAlert()
        alert.messageText = "Select Repository"
        alert.informativeText = "Choose which repository to upload '\(fileURL.lastPathComponent)' to:"
        alert.alertStyle = .informational

        let popup = NSPopUpButton(frame: NSRect(x: 0, y: 30, width: 300, height: 25))
        for repo in repositories {
            popup.addItem(withTitle: repo.fullName)
        }

        let inputField = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
        inputField.placeholderString = "Update \(fileURL.lastPathComponent)"
        inputField.stringValue = "Update \(fileURL.lastPathComponent)"

        let stackView = NSStackView(frame: NSRect(x: 0, y: 0, width: 300, height: 60))
        stackView.orientation = .vertical
        stackView.spacing = 8
        stackView.addArrangedSubview(popup)
        stackView.addArrangedSubview(inputField)

        alert.accessoryView = stackView
        alert.addButton(withTitle: "Upload")
        alert.addButton(withTitle: "Cancel")

        let response = alert.runModal()

        if response == .alertFirstButtonReturn,
           popup.indexOfSelectedItem >= 0,
           popup.indexOfSelectedItem < repositories.count {
            performUpload(fileURL: fileURL, repository: repositories[popup.indexOfSelectedItem], commitMessage: inputField.stringValue, completion: completion)
        } else {
            completion(false, "Upload cancelled")
        }
    }

    private func performUpload(fileURL: URL, repository: Repository, commitMessage: String, completion: @escaping (Bool, String) -> Void) {
        guard let fileData = try? Data(contentsOf: fileURL) else {
            completion(false, "Failed to read file")
            return
        }

        let fileName = fileURL.lastPathComponent
        let message = commitMessage.isEmpty ? "Update \(fileName)" : commitMessage

        // Upload to GitHub
        guard let gitHubService = GitHubServiceManager.shared,
              let token = gitHubService.accessToken else {
            completion(false, "Not authenticated")
            return
        }

        GitHubService().uploadFileToRepository(
            accessToken: token,
            repository: repository,
            filePath: fileName,
            content: fileData,
            message: message
        ) { success in
            if success {
                completion(true, "✅ Successfully uploaded '\(fileName)' to \(repository.name)")
            } else {
                completion(false, "❌ Failed to upload file")
            }
        }
    }

    private func extractKeywords(from text: String) -> [String] {
        // Remove common words and split
        let commonWords = ["the", "a", "an", "and", "or", "but", "in", "on", "at", "to", "for", "of", "with", "by"]
        let words = text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty && !commonWords.contains($0) && $0.count > 2 }
        return Array(Set(words)) // Remove duplicates
    }

    private func calculateConfidence(score: Int) -> Int {
        // Convert score to confidence percentage
        if score >= 100 { return 95 }
        if score >= 80 { return 90 }
        if score >= 60 { return 80 }
        if score >= 40 { return 70 }
        if score >= 20 { return 60 }
        return 50
    }
}

