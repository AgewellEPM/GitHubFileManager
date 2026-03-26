import Foundation

/// Comprehensive security utilities for GitHubFileManager
/// Implements OWASP security best practices
class SecurityUtilities {
    static let shared = SecurityUtilities()

    // MARK: - Input Validation

    /// Validates and sanitizes project names
    /// Prevents command injection via project names
    func sanitizeProjectName(_ name: String) throws -> String {
        // Validate length
        guard name.count > 0 && name.count <= 100 else {
            throw InputSecurityError.invalidLength("Project name must be between 1 and 100 characters")
        }

        // Only allow alphanumeric, hyphens, underscores, and dots
        let allowed = CharacterSet.alphanumerics
            .union(CharacterSet(charactersIn: "-_. "))

        guard name.rangeOfCharacter(from: allowed.inverted) == nil else {
            throw InputSecurityError.invalidCharacters("Project name contains invalid characters")
        }

        // Prevent command injection patterns
        let dangerousPatterns = [";", "|", "&", "$", "`", "\\", "\"", "'", "<", ">", "\n", "\r"]
        for pattern in dangerousPatterns {
            if name.contains(pattern) {
                throw InputSecurityError.dangerousPattern("Project name contains dangerous character: \(pattern)")
            }
        }

        return name
    }

    /// Validates and sanitizes commit messages
    func sanitizeCommitMessage(_ message: String) throws -> String {
        // Validate length
        guard message.count > 0 && message.count <= 500 else {
            throw InputSecurityError.invalidLength("Commit message must be between 1 and 500 characters")
        }

        // Remove any command injection attempts
        var sanitized = message
        let dangerousPatterns = ["`", "$(" , "$(", "${"]
        for pattern in dangerousPatterns {
            sanitized = sanitized.replacingOccurrences(of: pattern, with: "")
        }

        return sanitized
    }

    // MARK: - Path Safety Validation

    /// Validates that a path is safe to access
    /// Prevents path traversal attacks
    func validatePath(_ url: URL) throws {
        let fileManager = FileManager.default
        let home = fileManager.homeDirectoryForCurrentUser

        // Resolve symbolic links
        let canonical = url.standardizedFileURL.resolvingSymlinksInPath()

        // Must be within home directory
        guard canonical.path.hasPrefix(home.path) else {
            throw InputSecurityError.pathTraversal("Path is outside home directory: \(url.path)")
        }

        // Block access to sensitive system directories
        let blockedPaths = [
            "/etc",
            "/usr/bin",
            "/usr/sbin",
            "/System",
            "/private",
            "/var",
            home.appendingPathComponent(".ssh").path,
            home.appendingPathComponent(".gnupg").path
        ]

        for blocked in blockedPaths {
            if canonical.path.hasPrefix(blocked) {
                throw InputSecurityError.forbiddenPath("Access to system directory is forbidden: \(blocked)")
            }
        }

        // Block hidden files except .git
        let components = canonical.pathComponents
        for component in components {
            if component.hasPrefix(".") && component != "." && component != ".." && component != ".git" && component != ".github" {
                throw InputSecurityError.forbiddenPath("Access to hidden directory is forbidden: \(component)")
            }
        }
    }

    /// Checks if a path is safe (non-throwing version)
    func isPathSafe(_ url: URL) -> Bool {
        do {
            try validatePath(url)
            return true
        } catch {
            return false
        }
    }

    // MARK: - Sensitive File Detection

    /// Patterns for sensitive files that should never be committed
    private let sensitiveFilePatterns = [
        ".env",
        ".env.local",
        ".env.production",
        "*.key",
        "*.pem",
        "*.p12",
        "*.pfx",
        "*password*",
        "*secret*",
        "*credential*",
        "credentials.json",
        "config/database.yml",
        "id_rsa",
        "id_dsa",
        "id_ecdsa",
        "id_ed25519",
        ".aws/credentials",
        ".npmrc",
        ".pypirc"
    ]

    /// Secret patterns in file content
    private let secretPatterns = [
        ("GitHub Token", "ghp_[a-zA-Z0-9]{36}"),
        ("GitHub OAuth", "gho_[a-zA-Z0-9]{36}"),
        ("AWS Access Key", "AKIA[0-9A-Z]{16}"),
        ("AWS Secret Key", "(?i)aws(.{0,20})?['\"][0-9a-zA-Z/+]{40}['\"]"),
        ("Stripe Key", "sk_live_[a-zA-Z0-9]{24}"),
        ("Slack Token", "xox[baprs]-[0-9a-zA-Z]{10,48}"),
        ("Private Key", "-----BEGIN (RSA |DSA |EC )?PRIVATE KEY-----"),
        ("Generic API Key", "(?i)api[_-]?key['\"]?\\s*[:=]\\s*['\"]?[a-zA-Z0-9]{20,}"),
        ("Password", "(?i)password['\"]?\\s*[:=]\\s*['\"]?[^\\s'\"]+")
    ]

    /// Scans files about to be committed for sensitive content
    func scanForSensitiveFiles(in directory: URL) throws -> [String] {
        var sensitiveFiles: [String] = []

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = ["status", "--porcelain"]
        process.currentDirectoryURL = directory

        let pipe = Pipe()
        process.standardOutput = pipe

        try process.run()
        process.waitUntilExit()

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: data, encoding: .utf8) ?? ""

        // Parse git status output
        let lines = output.components(separatedBy: .newlines)
        for line in lines {
            guard line.count > 3 else { continue }

            let filename = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
            if filename.isEmpty { continue }

            // Check against sensitive patterns
            for pattern in sensitiveFilePatterns {
                if filename.contains(pattern.replacingOccurrences(of: "*", with: "")) {
                    sensitiveFiles.append(filename)
                    break
                }
            }

            // Scan file content for secrets
            let fileURL = directory.appendingPathComponent(filename)
            if FileManager.default.fileExists(atPath: fileURL.path) {
                if let secrets = try? scanFileForSecrets(fileURL), !secrets.isEmpty {
                    sensitiveFiles.append("\(filename) (contains: \(secrets.joined(separator: ", ")))")
                }
            }
        }

        return sensitiveFiles
    }

    /// Scans a single file for secret patterns
    private func scanFileForSecrets(_ url: URL) throws -> [String] {
        // Only scan text files
        guard let content = try? String(contentsOf: url, encoding: .utf8) else {
            return []
        }

        // Don't scan huge files
        guard content.count < 1_000_000 else {
            return []
        }

        var foundSecrets: [String] = []

        for (secretType, pattern) in secretPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
                let range = NSRange(content.startIndex..., in: content)
                if regex.firstMatch(in: content, options: [], range: range) != nil {
                    foundSecrets.append(secretType)
                }
            }
        }

        return foundSecrets
    }

    // MARK: - Process Execution Safety

    /// Safely executes a process with validation
    func safeExecute(command: String, args: [String], workingDir: URL? = nil, timeout: TimeInterval = 30) throws -> (status: Int32, output: String) {
        // Whitelist allowed commands
        let allowedCommands = ["git", "gh", "swift", "xcodebuild"]
        guard allowedCommands.contains(command) else {
            throw InputSecurityError.unauthorizedCommand("Command not allowed: \(command)")
        }

        // Validate all arguments
        for arg in args {
            guard arg.count <= 1000 else {
                throw InputSecurityError.invalidArgument("Argument too long")
            }
        }

        // Validate working directory if provided
        if let workingDir = workingDir {
            try validatePath(workingDir)
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/\(command)")
        process.arguments = args

        if let workingDir = workingDir {
            process.currentDirectoryURL = workingDir
        }

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        try process.run()

        // Enforce timeout
        var timedOut = false
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
            if process.isRunning {
                process.terminate()
                timedOut = true
            }
        }

        process.waitUntilExit()

        if timedOut {
            throw InputSecurityError.timeout("Process execution timed out after \(timeout) seconds")
        }

        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let errorData = errorPipe.fileHandleForReading.readDataToEndOfFile()

        let output = String(data: outputData, encoding: .utf8) ?? ""
        let error = String(data: errorData, encoding: .utf8) ?? ""

        let fullOutput = output + (error.isEmpty ? "" : "\n" + error)

        return (process.terminationStatus, sanitizeOutput(fullOutput))
    }

    /// Sanitizes process output to prevent ANSI injection
    private func sanitizeOutput(_ output: String) -> String {
        // Remove ANSI escape codes
        let ansiPattern = "\\x1B\\[[0-9;]*[a-zA-Z]"
        guard let regex = try? NSRegularExpression(pattern: ansiPattern, options: []) else {
            return output
        }

        let range = NSRange(output.startIndex..., in: output)
        let sanitized = regex.stringByReplacingMatches(
            in: output,
            options: [],
            range: range,
            withTemplate: ""
        )

        return sanitized
    }

    // MARK: - Rate Limiting

    private var activeProcesses = 0
    private let maxConcurrentProcesses = 5
    private let processQueue = DispatchQueue(label: "com.githubfilemanager.processlimit")

    /// Execute with rate limiting
    func executeWithRateLimit(_ block: @escaping () throws -> Void) async throws {
        return try await withCheckedThrowingContinuation { continuation in
            processQueue.async {
                while self.activeProcesses >= self.maxConcurrentProcesses {
                    Thread.sleep(forTimeInterval: 0.1)
                }

                self.activeProcesses += 1

                do {
                    try block()
                    self.activeProcesses -= 1
                    continuation.resume()
                } catch {
                    self.activeProcesses -= 1
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}

// MARK: - Security Errors

enum InputSecurityError: LocalizedError {
    case invalidLength(String)
    case invalidCharacters(String)
    case dangerousPattern(String)
    case pathTraversal(String)
    case forbiddenPath(String)
    case unauthorizedCommand(String)
    case invalidArgument(String)
    case timeout(String)
    case sensitiveFileDetected(String)

    var errorDescription: String? {
        switch self {
        case .invalidLength(let msg): return "Invalid length: \(msg)"
        case .invalidCharacters(let msg): return "Invalid characters: \(msg)"
        case .dangerousPattern(let msg): return "Dangerous pattern: \(msg)"
        case .pathTraversal(let msg): return "Path traversal: \(msg)"
        case .forbiddenPath(let msg): return "Forbidden path: \(msg)"
        case .unauthorizedCommand(let msg): return "Unauthorized command: \(msg)"
        case .invalidArgument(let msg): return "Invalid argument: \(msg)"
        case .timeout(let msg): return "Timeout: \(msg)"
        case .sensitiveFileDetected(let msg): return "Sensitive file: \(msg)"
        }
    }
}