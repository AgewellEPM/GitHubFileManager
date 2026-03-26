import Foundation
import CryptoKit
import SwiftUI

// MARK: - Secure Data Storage Manager
// Provides encrypted storage for all application data

class SecureDataStorage: ObservableObject {
    static let shared = SecureDataStorage()

    private let encryption = LocalStorageEncryption()
    private let auditLogger = SecurityAuditLogger()
    private let storageDirectory: URL

    // Cache for performance
    private var encryptedCache: [String: Data] = [:]
    private let cacheQueue = DispatchQueue(label: "com.githubfilemanager.cache", attributes: .concurrent)

    init() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        storageDirectory = documentsPath.appendingPathComponent("GitHubLibrary/.secure")

        // Create secure storage directory with restricted permissions
        do {
            try FileManager.default.createDirectory(at: storageDirectory, withIntermediateDirectories: true)

            // Set directory permissions to user-only access
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o700],
                ofItemAtPath: storageDirectory.path
            )

            auditLogger.logSecurityEvent("Secure storage initialized at \(storageDirectory.path)")
        } catch {
            auditLogger.logSecurityEvent("Failed to initialize secure storage: \(error)", severity: "ERROR")
        }
    }

    // MARK: - Secure Read/Write

    func secureWrite<T: Codable>(_ object: T, to filename: String) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(object)

        // Encrypt the data
        let encryptedData = try encryption.encrypt(data)

        // Write to file
        let fileURL = storageDirectory.appendingPathComponent("\(filename).encrypted")
        try encryptedData.write(to: fileURL)

        // Update cache
        cacheQueue.async(flags: .barrier) {
            self.encryptedCache[filename] = encryptedData
        }

        // Audit log
        auditLogger.logSecurityEvent("Secure write to \(filename)")
    }

    func secureRead<T: Codable>(_ type: T.Type, from filename: String) throws -> T {
        // Check cache first
        var encryptedData: Data?
        cacheQueue.sync {
            encryptedData = encryptedCache[filename]
        }

        // If not in cache, read from file
        if encryptedData == nil {
            let fileURL = storageDirectory.appendingPathComponent("\(filename).encrypted")
            encryptedData = try Data(contentsOf: fileURL)

            // Update cache
            if let data = encryptedData {
                cacheQueue.async(flags: .barrier) {
                    self.encryptedCache[filename] = data
                }
            }
        }

        guard let encrypted = encryptedData else {
            throw SecurityError.invalidInput("File not found: \(filename)")
        }

        // Decrypt the data
        let decryptedData = try encryption.decrypt(encrypted)

        // Decode the object
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let object = try decoder.decode(type, from: decryptedData)

        auditLogger.logSecurityEvent("Secure read from \(filename)")
        return object
    }

    func secureDelete(_ filename: String) throws {
        let fileURL = storageDirectory.appendingPathComponent("\(filename).encrypted")

        // Securely overwrite the file before deletion
        if FileManager.default.fileExists(atPath: fileURL.path) {
            // Overwrite with random data
            let fileSize = try FileManager.default.attributesOfItem(atPath: fileURL.path)[.size] as? Int ?? 0
            let randomData = Data((0..<fileSize).map { _ in UInt8.random(in: 0...255) })
            try randomData.write(to: fileURL)

            // Delete the file
            try FileManager.default.removeItem(at: fileURL)

            // Remove from cache
            cacheQueue.async(flags: .barrier) {
                self.encryptedCache.removeValue(forKey: filename)
            }

            auditLogger.logSecurityEvent("Secure delete of \(filename)")
        }
    }

    // MARK: - Batch Operations

    func secureWriteBatch<T: Codable>(_ objects: [String: T]) throws {
        for (filename, object) in objects {
            try secureWrite(object, to: filename)
        }
    }

    func listSecureFiles() -> [String] {
        do {
            let files = try FileManager.default.contentsOfDirectory(at: storageDirectory, includingPropertiesForKeys: nil)
            return files.compactMap { url in
                let filename = url.lastPathComponent
                if filename.hasSuffix(".encrypted") {
                    return String(filename.dropLast(10)) // Remove .encrypted extension
                }
                return nil
            }
        } catch {
            auditLogger.logSecurityEvent("Failed to list secure files: \(error)", severity: "ERROR")
            return []
        }
    }

    // MARK: - Integrity Verification

    func verifyIntegrity(of filename: String) -> Bool {
        do {
            // Attempt to read and decrypt the file
            let fileURL = storageDirectory.appendingPathComponent("\(filename).encrypted")
            let encryptedData = try Data(contentsOf: fileURL)
            _ = try encryption.decrypt(encryptedData)
            return true
        } catch {
            auditLogger.logSecurityEvent("Integrity check failed for \(filename): \(error)", severity: "WARNING")
            return false
        }
    }

    func verifyAllFiles() -> (valid: Int, corrupted: Int, filenames: [String]) {
        let files = listSecureFiles()
        var valid = 0
        var corrupted = 0
        var corruptedFiles: [String] = []

        for file in files {
            if verifyIntegrity(of: file) {
                valid += 1
            } else {
                corrupted += 1
                corruptedFiles.append(file)
            }
        }

        auditLogger.logSecurityEvent("Integrity check: \(valid) valid, \(corrupted) corrupted")
        return (valid, corrupted, corruptedFiles)
    }
}

// MARK: - Secure Library Database Extension

extension LibraryDatabase {
    private var secureStorage: SecureDataStorage { SecureDataStorage.shared }

    func saveSecurely() {
        do {
            // Save each data type securely
            try secureStorage.secureWrite(checkoutLogs, to: "checkout_logs")
            try secureStorage.secureWrite(activeCheckouts, to: "active_checkouts")
            try secureStorage.secureWrite(reservations, to: "reservations")
            try secureStorage.secureWrite(Array(blockedUsers), to: "blocked_users")

            // DEBUG: print("✅ Database saved securely with encryption")
        } catch {
            // DEBUG: print("❌ Failed to save database securely: \(error)")
        }
    }

    func loadSecurely() {
        do {
            // Load each data type from secure storage
            checkoutLogs = try secureStorage.secureRead([CheckoutLog].self, from: "checkout_logs")
            activeCheckouts = try secureStorage.secureRead([ActiveCheckout].self, from: "active_checkouts")
            reservations = try secureStorage.secureRead([ProjectReservation].self, from: "reservations")
            let blockedArray = try secureStorage.secureRead([String].self, from: "blocked_users")
            blockedUsers = Set(blockedArray)

            // DEBUG: print("✅ Database loaded from secure storage")
        } catch {
            // DEBUG: print("⚠️ No secure data found, initializing empty database")
            // Initialize with empty data if no secure storage exists
            checkoutLogs = []
            activeCheckouts = []
            reservations = []
            blockedUsers = []
        }
    }
}

// MARK: - Certificate Pinning for Network Requests

class SecureNetworkManager: NSObject, ObservableObject {
    static let shared = SecureNetworkManager()

    private let auditLogger = SecurityAuditLogger()
    private var pinnedCertificates: [SecCertificate] = []

    // GitHub's certificate public key hashes (these should be updated periodically)
    private let githubPublicKeyHashes = [
        "WoiWRyIOVNa9ihaBciRSC7XHjliYS9VwUGOIud4PB18=", // GitHub primary
        "RRM1dGqnDFsCJXBTHky16vi1obOlCgFFn/yOhI/y+ho=", // GitHub backup
        "k2v657xBsOVe1PQRwOsHsw3bsGT2VzIqz5K+59sNQws="  // DigiCert root
    ]

    override init() {
        super.init()
        loadPinnedCertificates()
    }

    private func loadPinnedCertificates() {
        // Load certificates from bundle or keychain
        // For production, these should be embedded in the app bundle
        auditLogger.logSecurityEvent("Certificate pinning initialized")
    }

    func createSecureSession() -> URLSession {
        let configuration = URLSessionConfiguration.default

        // Security hardening
        configuration.tlsMinimumSupportedProtocolVersion = .TLSv12
        configuration.tlsMaximumSupportedProtocolVersion = .TLSv13
        configuration.httpShouldUsePipelining = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.httpShouldSetCookies = false

        // Timeout configuration
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 60

        // Cache policy
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData

        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
        return session
    }

    private func validateCertificateChain(_ trust: SecTrust) -> Bool {
        // Get the certificate chain
        guard let certificateChain = SecTrustCopyCertificateChain(trust) as? [SecCertificate] else {
            return false
        }

        // Verify at least one certificate in the chain matches our pins
        for certificate in certificateChain {
            if let publicKey = SecCertificateCopyKey(certificate) {
                // Calculate public key hash
                if let publicKeyData = SecKeyCopyExternalRepresentation(publicKey, nil) as Data? {
                    let hash = SHA256.hash(data: publicKeyData)
                    let hashString = Data(hash).base64EncodedString()

                    if githubPublicKeyHashes.contains(hashString) {
                        auditLogger.logSecurityEvent("Certificate pinning validation successful")
                        return true
                    }
                }
            }
        }

        auditLogger.logSecurityViolation("Certificate pinning validation failed")
        return false
    }
}

// MARK: - URLSession Delegate for Certificate Pinning

extension SecureNetworkManager: URLSessionDelegate {
    func urlSession(_ session: URLSession,
                   didReceive challenge: URLAuthenticationChallenge,
                   completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {

        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let serverTrust = challenge.protectionSpace.serverTrust else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        // Validate certificate pinning
        if validateCertificateChain(serverTrust) {
            let credential = URLCredential(trust: serverTrust)
            completionHandler(.useCredential, credential)
        } else {
            auditLogger.logSecurityViolation("SSL/TLS certificate validation failed for \(challenge.protectionSpace.host)")
            completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }
}

// MARK: - Session Management with Timeout

class SecureSessionManager: ObservableObject {
    @Published var isSessionActive = false
    @Published var sessionExpiresAt: Date?

    private let sessionTimeout: TimeInterval = 30 * 60 // 30 minutes
    private var sessionTimer: Timer?
    private let auditLogger = SecurityAuditLogger()

    func startSession(user: String) {
        isSessionActive = true
        sessionExpiresAt = Date().addingTimeInterval(sessionTimeout)

        // Start session timer
        sessionTimer?.invalidate()
        sessionTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in
            self.checkSessionExpiry()
        }

        auditLogger.logSecurityEvent("Session started for user: \(user)")
    }

    func refreshSession() {
        guard isSessionActive else { return }
        sessionExpiresAt = Date().addingTimeInterval(sessionTimeout)
        auditLogger.logSecurityEvent("Session refreshed")
    }

    func endSession() {
        isSessionActive = false
        sessionExpiresAt = nil
        sessionTimer?.invalidate()
        sessionTimer = nil

        auditLogger.logSecurityEvent("Session ended")
    }

    private func checkSessionExpiry() {
        guard let expiresAt = sessionExpiresAt else { return }

        if Date() > expiresAt {
            auditLogger.logSecurityEvent("Session expired due to timeout")
            endSession()

            // Post notification for UI to handle
            NotificationCenter.default.post(name: .sessionExpired, object: nil)
        }
    }
}

extension Notification.Name {
    static let sessionExpired = Notification.Name("sessionExpired")
}

// MARK: - CSRF Token Manager

class CSRFTokenManager {
    static let shared = CSRFTokenManager()

    private var tokens: [String: (token: String, expiry: Date)] = [:]
    private let tokenLifetime: TimeInterval = 60 * 60 // 1 hour
    private let auditLogger = SecurityAuditLogger()

    func generateToken(for action: String) -> String {
        // Generate cryptographically secure token
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        let token = Data(bytes).base64EncodedString()

        // Store with expiry
        tokens[action] = (token, Date().addingTimeInterval(tokenLifetime))

        auditLogger.logSecurityEvent("CSRF token generated for action: \(action)")
        return token
    }

    func validateToken(_ token: String, for action: String) -> Bool {
        guard let stored = tokens[action] else {
            auditLogger.logSecurityViolation("CSRF validation failed: no token for action \(action)")
            return false
        }

        // Check expiry
        if Date() > stored.expiry {
            tokens.removeValue(forKey: action)
            auditLogger.logSecurityViolation("CSRF validation failed: token expired for action \(action)")
            return false
        }

        // Validate token
        let isValid = stored.token == token
        if isValid {
            // Single-use token - remove after validation
            tokens.removeValue(forKey: action)
            auditLogger.logSecurityEvent("CSRF token validated for action: \(action)")
        } else {
            auditLogger.logSecurityViolation("CSRF validation failed: invalid token for action \(action)")
        }

        return isValid
    }

    func cleanupExpiredTokens() {
        let now = Date()
        tokens = tokens.filter { $0.value.expiry > now }
    }
}