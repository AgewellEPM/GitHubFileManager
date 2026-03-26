import Foundation

/// Command-line interface for GitHubFileManager
class CLIInterface {
    static let shared = CLIInterface()

    func handleCLIArguments() {
        let args = CommandLine.arguments

        // If no CLI args, run as GUI
        if args.count <= 1 {
            return
        }

        // CLI mode detected
        // DEBUG: print("🚀 GitHubFileManager CLI")

        let command = args[1].lowercased()

        switch command {
        case "upload", "push":
            handleUpload(args: Array(args.dropFirst(2)))
            exit(0)

        case "create-repo", "create":
            handleCreateRepo(args: Array(args.dropFirst(2)))
            exit(0)

        case "commit":
            handleCommit(args: Array(args.dropFirst(2)))
            exit(0)

        case "sync":
            handleSync(args: Array(args.dropFirst(2)))
            exit(0)

        case "status":
            handleStatus()
            exit(0)

        case "help", "--help", "-h":
            printHelp()
            exit(0)

        default:
            // DEBUG: print("❌ Unknown command: \(command)")
            printHelp()
            exit(1)
        }
    }

    // MARK: - CLI Commands

    private func handleUpload(args: [String]) {
        // DEBUG: print("📤 Uploading project to GitHub (using API)...")

        let path = args.isEmpty ? FileManager.default.currentDirectoryPath : args[0]
        let projectURL = URL(fileURLWithPath: path)

        // DEBUG: print("📍 Project path: \(path)")

        // Check if it's a git repo
        let gitPath = projectURL.appendingPathComponent(".git")
        guard FileManager.default.fileExists(atPath: gitPath.path) else {
            // DEBUG: print("❌ Not a git repository")
            exit(1)
        }

        let projectName = projectURL.lastPathComponent

        // Get token from UserDefaults (saved by GUI)
        guard let token = UserDefaults.standard.string(forKey: "github_token"), !token.isEmpty else {
            // DEBUG: print("❌ Not authenticated. Please open the GUI app and authenticate first:")
            // DEBUG: print("   open /Applications/GitHubFileManager.app")
            exit(1)
        }

        // Get username from GitHub API
        // DEBUG: print("🔍 Fetching GitHub username...")
        guard let username = fetchUsername(token: token) else {
            // DEBUG: print("❌ Failed to fetch username from GitHub API")
            exit(1)
        }

        // DEBUG: print("✅ Authenticated as: \(username)")

        // Check if remote already exists
        let existingRemote = getGitRemoteInPath(path: path)
        let remoteURL: String

        if let existing = existingRemote {
            // DEBUG: print("ℹ️  Using existing remote: \(existing)")
            remoteURL = existing
        } else {
            // DEBUG: print("🔧 Creating GitHub repository...")

            // Create repo using GitHub API
            let success = createRepoWithAPI(name: projectName, token: token)

            if !success {
                // DEBUG: print("❌ Failed to create repository")
                exit(1)
            }

            // Add remote with token embedded
            // DEBUG: print("🔗 Adding remote...")
            remoteURL = "https://github.com/\(username)/\(projectName).git"
            _ = runCommand(["git", "-C", path, "remote", "add", "origin", remoteURL])
        }

        // Get current branch
        let currentBranch = getCurrentBranch(path: path) ?? "main"
        // DEBUG: print("📍 Current branch: \(currentBranch)")

        // Push using token in URL
        // DEBUG: print("⬆️ Pushing to GitHub...")
        let authenticatedURL = "https://\(username):\(token)@github.com/\(username)/\(projectName).git"

        // Temporarily set remote URL with token
        _ = runCommand(["git", "-C", path, "remote", "set-url", "origin", authenticatedURL])

        let pushSuccess = runCommand(["git", "-C", path, "push", "-u", "origin", currentBranch])

        // Restore remote URL without token
        _ = runCommand(["git", "-C", path, "remote", "set-url", "origin", remoteURL])

        if pushSuccess {
            // DEBUG: print("✅ Project uploaded to GitHub successfully!")
            // DEBUG: print("🔗 \(remoteURL)")
        } else {
            // DEBUG: print("❌ Failed to push to branch '\(currentBranch)'")
            exit(1)
        }
    }

    private func fetchUsername(token: String) -> String? {
        let semaphore = DispatchSemaphore(value: 0)
        var username: String?

        let url = URL(string: "https://api.github.com/user")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let data = data,
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let login = json["login"] as? String {
                username = login
            }
            semaphore.signal()
        }

        task.resume()
        semaphore.wait()

        return username
    }

    private func createRepoWithAPI(name: String, token: String) -> Bool {
        let semaphore = DispatchSemaphore(value: 0)
        var success = false

        let url = URL(string: "https://api.github.com/user/repos")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "name": name,
            "private": false,
            "auto_init": false
        ]

        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let httpResponse = response as? HTTPURLResponse {
                success = httpResponse.statusCode == 201
                if !success {
                    // DEBUG: print("⚠️ API response: \(httpResponse.statusCode)")
                    if let data = data, let message = String(data: data, encoding: .utf8) {
                        // DEBUG: print("   \(message)")
                    }
                }
            }
            semaphore.signal()
        }

        task.resume()
        semaphore.wait()

        return success
    }

    private func handleCreateRepo(args: [String]) {
        guard !args.isEmpty else {
            // DEBUG: print("❌ Usage: GitHubFileManager create-repo <name>")
            exit(1)
        }

        let repoName = args[0]
        // DEBUG: print("🔧 Creating GitHub repository: \(repoName)")

        let success = runCommand([
            "gh", "repo", "create", repoName,
            "--public"
        ])

        if success {
            // DEBUG: print("✅ Repository created: \(repoName)")
        } else {
            // DEBUG: print("❌ Failed to create repository")
            exit(1)
        }
    }

    private func handleCommit(args: [String]) {
        let message = args.isEmpty ? "Auto-commit via GitHubFileManager CLI" : args.joined(separator: " ")

        // DEBUG: print("📝 Creating commit...")

        // Add all changes
        _ = runCommand(["git", "add", "."])

        // Check for changes
        let statusCheck = Process()
        statusCheck.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        statusCheck.arguments = ["status", "--porcelain"]
        let pipe = Pipe()
        statusCheck.standardOutput = pipe

        do {
            try statusCheck.run()
            statusCheck.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""

            if output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                // DEBUG: print("✨ No changes to commit")
                return
            }
        } catch {
            // DEBUG: print("❌ Failed to check git status")
            exit(1)
        }

        // Create commit
        let success = runCommand(["git", "commit", "-m", message])

        if success {
            // DEBUG: print("✅ Commit created")

            // Auto-push if remote exists
            let pushSuccess = runCommand(["git", "push"])
            if pushSuccess {
                // DEBUG: print("⬆️ Pushed to GitHub")
            }
        } else {
            // DEBUG: print("❌ Failed to create commit")
            exit(1)
        }
    }

    private func handleSync(args: [String]) {
        // DEBUG: print("🔄 Syncing projects...")

        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        let directories = [
            homeDir.appendingPathComponent("Documents"),
            homeDir.appendingPathComponent("Developer"),
            homeDir.appendingPathComponent("Projects"),
            homeDir.appendingPathComponent("Desktop")
        ]

        var foundProjects = 0

        for dir in directories {
            guard FileManager.default.fileExists(atPath: dir.path) else { continue }

            // DEBUG: print("📁 Scanning \(dir.lastPathComponent)...")

            guard let enumerator = FileManager.default.enumerator(
                at: dir,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for case let url as URL in enumerator {
                let gitPath = url.appendingPathComponent(".git")
                if FileManager.default.fileExists(atPath: gitPath.path) {
                    // Check if it has a remote
                    let hasRemote = checkHasRemote(at: url)
                    if !hasRemote {
                        foundProjects += 1
                        // DEBUG: print("  🆕 Found: \(url.lastPathComponent)")

                        // Auto-upload
                        let projectName = url.lastPathComponent
                        // DEBUG: print("  📤 Uploading \(projectName)...")

                        let success = runCommandInDirectory(
                            ["gh", "repo", "create", projectName, "--public", "--source=.", "--remote=origin", "--push"],
                            directory: url
                        )

                        if success {
                            // DEBUG: print("  ✅ Uploaded \(projectName)")
                        }
                    }
                }

                // Limit depth
                if url.pathComponents.count - dir.pathComponents.count > 3 {
                    enumerator.skipDescendants()
                }
            }
        }

        // DEBUG: print("\n✅ Sync complete! Found \(foundProjects) new projects")
    }

    private func handleStatus() {
        // DEBUG: print("📊 GitHubFileManager Status")
        // DEBUG: print("─────────────────────────────")

        // Check gh CLI
        let hasGH = runCommand(["which", "gh"], silent: true)
        // DEBUG: print("gh CLI: \(hasGH ? "✅ Installed" : "❌ Not installed")")

        // Check git
        let hasGit = runCommand(["which", "git"], silent: true)
        // DEBUG: print("git: \(hasGit ? "✅ Installed" : "❌ Not installed")")

        // Check if in git repo
        let inRepo = FileManager.default.fileExists(atPath: ".git")
        // DEBUG: print("Current directory: \(inRepo ? "✅ Git repository" : "⚠️ Not a git repository")")

        if inRepo {
            // Show repo info
            let remote = getGitRemote()
            if let remote = remote {
                // DEBUG: print("Remote: \(remote)")
            } else {
                // DEBUG: print("Remote: ⚠️ No remote configured")
            }
        }

        // DEBUG: print("\n💡 Run 'GitHubFileManager help' for available commands")
    }

    private func printHelp() {
        // Help message disabled for production
    }

    // MARK: - Helper Methods

    private func runCommand(_ args: [String], silent: Bool = false) -> Bool {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        task.arguments = args

        if silent {
            task.standardOutput = Pipe()
            task.standardError = Pipe()
        }

        do {
            try task.run()
            task.waitUntilExit()
            return task.terminationStatus == 0
        } catch {
            return false
        }
    }

    private func runCommandWithEnv(_ args: [String], env: [String: String], silent: Bool = false) -> Bool {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        task.arguments = args
        var environment = Foundation.ProcessInfo.processInfo.environment
        for (key, value) in env {
            environment[key] = value
        }
        task.environment = environment

        if silent {
            task.standardOutput = Pipe()
            task.standardError = Pipe()
        }

        do {
            try task.run()
            task.waitUntilExit()
            return task.terminationStatus == 0
        } catch {
            return false
        }
    }

    private func runCommandInDirectory(_ args: [String], directory: URL) -> Bool {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        task.arguments = args
        task.currentDirectoryURL = directory

        do {
            try task.run()
            task.waitUntilExit()
            return task.terminationStatus == 0
        } catch {
            return false
        }
    }

    private func checkHasRemote(at path: URL) -> Bool {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["-C", path.path, "remote", "-v"]
        task.currentDirectoryURL = path

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
            task.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""
            return !output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } catch {
            return false
        }
    }

    private func getGitRemote() -> String? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["remote", "get-url", "origin"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
            task.waitUntilExit()

            if task.terminationStatus == 0 {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        } catch {}

        return nil
    }

    private func getGitRemoteInPath(path: String) -> String? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["-C", path, "remote", "get-url", "origin"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
            task.waitUntilExit()

            if task.terminationStatus == 0 {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        } catch {}

        return nil
    }

    private func getCurrentBranch(path: String) -> String? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        task.arguments = ["-C", path, "branch", "--show-current"]

        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
            task.waitUntilExit()

            if task.terminationStatus == 0 {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        } catch {}

        return nil
    }
}