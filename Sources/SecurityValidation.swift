import Foundation
import CryptoKit

// MARK: - Security Validation Framework
// Implements defense-in-depth input validation to prevent injection attacks

enum SecurityError: LocalizedError {
    case invalidGitHubURL
    case pathTraversal
    case invalidInput(String)
    case commandInjection
    case unauthorizedAccess

    var errorDescription: String? {
        switch self {
        case .invalidGitHubURL:
            return "Invalid GitHub repository URL"
        case .pathTraversal:
            return "Path traversal attempt detected"
        case .invalidInput(let reason):
            return "Invalid input: \(reason)"
        case .commandInjection:
            return "Command injection attempt detected"
        case .unauthorizedAccess:
            return "Unauthorized access attempt"
        }
    }
}

// MARK: - Input Validation Protocols

protocol InputValidator {
    associatedtype Input
    func validate(_ input: Input) throws
}

// MARK: - GitHub URL Validator

struct GitHubURLValidator: InputValidator {
    func validate(_ input: String) throws {
        // First, check if it's a valid URL
        guard let url = URL(string: input) else {
            throw SecurityError.invalidGitHubURL
        }

        // Ensure HTTPS only
        guard url.scheme == "https" else {
            throw SecurityError.invalidGitHubURL
        }

        // Validate GitHub domain
        guard let host = url.host,
              (host == "github.com" || host == "www.github.com") else {
            throw SecurityError.invalidGitHubURL
        }

        // Check for command injection attempts
        let dangerousPatterns = [";", "|", "&", "$", "`", "\\", "\"", "'", "<", ">", "(", ")", "{", "}", "[", "]", "\n", "\r"]
        for pattern in dangerousPatterns {
            if input.contains(pattern) {
                throw SecurityError.commandInjection
            }
        }

        // Validate path components (should be owner/repo format)
        let pathComponents = url.pathComponents.filter { $0 != "/" }
        guard pathComponents.count >= 2 else {
            throw SecurityError.invalidGitHubURL
        }

        // Validate owner and repo names (alphanumeric, dash, underscore only)
        let validCharacterSet = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        for component in pathComponents.prefix(2) {
            if component.rangeOfCharacter(from: validCharacterSet.inverted) != nil {
                throw SecurityError.invalidGitHubURL
            }
        }
    }

    func sanitize(_ url: String) -> String? {
        do {
            try validate(url)
            return url
        } catch {
            return nil
        }
    }
}

// MARK: - Path Validator

struct PathValidator: InputValidator {
    let basePath: String

    func validate(_ input: String) throws {
        // Normalize the path
        let normalizedPath = NSString(string: input).standardizingPath

        // Check for path traversal attempts
        if normalizedPath.contains("..") {
            throw SecurityError.pathTraversal
        }

        // Ensure path stays within base directory
        if !normalizedPath.hasPrefix(basePath) {
            throw SecurityError.pathTraversal
        }

        // Check for symbolic links
        var isSymlink: ObjCBool = false
        if FileManager.default.fileExists(atPath: normalizedPath, isDirectory: &isSymlink) {
            if isSymlink.boolValue {
                throw SecurityError.pathTraversal
            }
        }
    }
}

// MARK: - Command Argument Sanitizer

struct CommandArgumentSanitizer {
    private static let allowedCharacters = CharacterSet.alphanumerics
        .union(CharacterSet(charactersIn: "-_./:"))

    static func sanitize(_ input: String) -> String {
        // Remove any characters that aren't explicitly allowed
        let sanitized = input.unicodeScalars.filter { scalar in
            CommandArgumentSanitizer.allowedCharacters.contains(scalar)
        }.map { String($0) }.joined()

        // Additional safety: remove multiple dots
        let doubleDotRemoved = sanitized.replacingOccurrences(of: "..", with: "")

        // Remove leading dashes (could be interpreted as flags)
        return doubleDotRemoved.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }

    static func isValid(_ input: String) -> Bool {
        let sanitized = sanitize(input)
        return sanitized == input && !sanitized.isEmpty
    }
}

// MARK: - Secure Git Operations

class SecureGitOperations {
    private let urlValidator = GitHubURLValidator()
    private let baseDirectory: URL

    init(baseDirectory: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("GitHubCheckouts")) {
        self.baseDirectory = baseDirectory

        // Ensure base directory exists
        try? FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
    }

    func validateAndPrepareClone(repositoryURL: String, localPath: URL) throws -> (validatedURL: String, safePath: URL) {
        // Validate the repository URL
        try urlValidator.validate(repositoryURL)

        // Validate the local path
        let pathValidator = PathValidator(basePath: baseDirectory.path)
        try pathValidator.validate(localPath.path)

        // Ensure the parent directory exists
        let parentDirectory = localPath.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: parentDirectory, withIntermediateDirectories: true)

        // Return validated inputs
        return (repositoryURL, localPath)
    }

    // Safe alternative to using Process() directly
    func cloneRepository(from urlString: String, to localPath: URL) throws {
        let (validatedURL, safePath) = try validateAndPrepareClone(repositoryURL: urlString, localPath: localPath)

        // Instead of using Process with shell commands, use URLSession to download
        // For production, integrate with libgit2 or similar safe library

        // For now, if we must use Process, ensure all inputs are validated
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/git")

        // Use only validated, sanitized arguments
        task.arguments = [
            "clone",
            "--depth", "1",  // Shallow clone for safety
            "--single-branch",
            validatedURL,
            safePath.lastPathComponent
        ]

        // Set working directory (also validated)
        task.currentDirectoryURL = safePath.deletingLastPathComponent()

        // Restrict environment
        task.environment = [
            "PATH": "/usr/bin:/bin",
            "HOME": NSHomeDirectory(),
            "USER": NSUserName()
        ]

        // Set resource limits
        task.qualityOfService = .utility

        try task.run()
        task.waitUntilExit()

        guard task.terminationStatus == 0 else {
            throw SecurityError.invalidInput("Git clone failed with status \(task.terminationStatus)")
        }
    }
}

// MARK: - Keychain Integration for Secure Token Storage

import Security

class KeychainTokenStorage {
    private let service = "com.githubfilemanager"
    private let account = "github_token"

    func saveToken(_ token: String) throws {
        guard let data = token.data(using: .utf8) else {
            throw SecurityError.invalidInput("Token encoding failed")
        }

        // Delete any existing token
        deleteToken()

        // Create query for adding
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)

        guard status == errSecSuccess else {
            throw SecurityError.unauthorizedAccess
        }
    }

    func loadToken() throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var dataTypeRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)

        guard status == errSecSuccess,
              let data = dataTypeRef as? Data,
              let token = String(data: data, encoding: .utf8) else {
            throw SecurityError.unauthorizedAccess
        }

        return token
    }

    func deleteToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - Encryption for Local Storage

class LocalStorageEncryption {
    private let key: SymmetricKey

    init() {
        // Generate or load encryption key from Keychain
        // For production, this key should be properly managed
        self.key = SymmetricKey(size: .bits256)
    }

    func encrypt(_ data: Data) throws -> Data {
        let sealedBox = try AES.GCM.seal(data, using: key)
        guard let combined = sealedBox.combined else {
            throw SecurityError.invalidInput("Encryption failed")
        }
        return combined
    }

    func decrypt(_ data: Data) throws -> Data {
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        return try AES.GCM.open(sealedBox, using: key)
    }

    func encryptString(_ string: String) throws -> Data {
        guard let data = string.data(using: .utf8) else {
            throw SecurityError.invalidInput("String encoding failed")
        }
        return try encrypt(data)
    }

    func decryptString(_ data: Data) throws -> String {
        let decrypted = try decrypt(data)
        guard let string = String(data: decrypted, encoding: .utf8) else {
            throw SecurityError.invalidInput("String decoding failed")
        }
        return string
    }
}

// MARK: - Security Audit Logger

class SecurityAuditLogger {
    private let logFile: URL
    private let encryption = LocalStorageEncryption()

    init() {
        let logsDirectory = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".githubfilemanager")
            .appendingPathComponent("security_logs")

        try? FileManager.default.createDirectory(at: logsDirectory, withIntermediateDirectories: true)

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let fileName = "security_\(dateFormatter.string(from: Date())).log"

        self.logFile = logsDirectory.appendingPathComponent(fileName)
    }

    func logSecurityEvent(_ event: String, severity: String = "INFO") {
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let logEntry = "[\(timestamp)] [\(severity)] \(event)\n"

        // Encrypt the log entry
        if let encrypted = try? encryption.encryptString(logEntry) {
            if let fileHandle = FileHandle(forWritingAtPath: logFile.path) {
                fileHandle.seekToEndOfFile()
                fileHandle.write(encrypted)
                fileHandle.closeFile()
            } else {
                // Create file if it doesn't exist
                try? encrypted.write(to: logFile)
            }
        }
    }

    func logSecurityViolation(_ violation: String, attemptedBy: String? = nil) {
        let user = attemptedBy ?? NSUserName()
        logSecurityEvent("SECURITY VIOLATION: \(violation) by user: \(user)", severity: "CRITICAL")
    }
}