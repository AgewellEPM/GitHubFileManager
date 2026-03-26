import Foundation
import SwiftUI

// MARK: - Enterprise License Management System
// Handles enterprise feature licensing and access control

class EnterpriseLicenseManager: ObservableObject {
    static let shared = EnterpriseLicenseManager()

    @Published var isEnterpriseEnabled = false
    @Published var licenseKey: String = ""
    @Published var licenseStatus: LicenseStatus = .inactive
    @Published var licenseInfo: LicenseInfo?
    @Published var featureAccess: [EnterpriseFeature: Bool] = [:]

    private let secureStorage = SecureDataStorage.shared

    // License validation patterns (in production, these would be server-validated)
    private let validLicensePatterns = [
        "ENT-GITHUB-FM-2024-SECURITY-",
        "ENT-GITHUB-FM-2024-PREMIUM-",
        "ENT-GITHUB-FM-2024-ULTIMATE-"
    ]

    init() {
        loadStoredLicense()
        initializeFeatureAccess()
    }

    // MARK: - License Management

    func validateLicense(_ key: String) -> LicenseValidationResult {
        guard !key.isEmpty else {
            return .invalid(reason: "License key cannot be empty")
        }

        // Demo license keys for testing
        if key.hasPrefix("DEMO-") {
            return handleDemoLicense(key)
        }

        // Validate license key format
        let isValidFormat = validLicensePatterns.contains { pattern in
            key.hasPrefix(pattern) && key.count >= 40
        }

        guard isValidFormat else {
            return .invalid(reason: "Invalid license key format")
        }

        // In production, this would make an API call to license server
        return validateWithServer(key)
    }

    func activateLicense(_ key: String) async -> Bool {
        await MainActor.run {
            licenseKey = key
        }

        let result = validateLicense(key)

        await MainActor.run {
            switch result {
            case .valid(let info):
                self.licenseInfo = info
                self.licenseStatus = .active
                self.isEnterpriseEnabled = true
                self.updateFeatureAccess(for: info.tier)
                self.storeLicense(key)

                // DEBUG: print("🔐 Enterprise license activated: \(info.tier.rawValue)")

            case .expired(let info):
                self.licenseInfo = info
                self.licenseStatus = .expired
                self.isEnterpriseEnabled = false
                self.disableAllFeatures()

            case .invalid(let reason):
                self.licenseStatus = .invalid(reason: reason)
                self.isEnterpriseEnabled = false
                self.disableAllFeatures()
            }
        }

        return isEnterpriseEnabled
    }

    func deactivateLicense() {
        licenseKey = ""
        licenseInfo = nil
        licenseStatus = .inactive
        isEnterpriseEnabled = false
        disableAllFeatures()
        clearStoredLicense()

        // DEBUG: print("🔐 Enterprise license deactivated")
    }

    // MARK: - Feature Access Control

    func hasFeatureAccess(_ feature: EnterpriseFeature) -> Bool {
        return featureAccess[feature] ?? false
    }

    func requiresEnterpriseLicense(for feature: EnterpriseFeature) -> Bool {
        return !hasFeatureAccess(feature)
    }

    func getFeatureUpgradeMessage(for feature: EnterpriseFeature) -> String {
        switch feature {
        case .advancedSecurity:
            return "Advanced Security features require an Enterprise license. Upgrade to access quantum-safe cryptography, threat detection, and forensic investigation tools."
        case .blockchainAudit:
            return "Blockchain Audit Trail requires an Enterprise license. Upgrade to access immutable audit logging and compliance features."
        case .quantumCryptography:
            return "Quantum-Safe Cryptography requires an Enterprise license. Upgrade to access post-quantum encryption algorithms."
        case .threatDetection:
            return "Advanced Threat Detection requires an Enterprise license. Upgrade to access real-time security monitoring."
        case .forensicInvestigation:
            return "Digital Forensic Investigation requires an Enterprise license. Upgrade to access evidence collection and analysis tools."
        case .complianceReporting:
            return "Compliance Reporting requires an Enterprise license. Upgrade to access SOC2, ISO 27001, and GDPR compliance features."
        case .ssoIntegration:
            return "Single Sign-On Integration requires an Enterprise license. Upgrade to access enterprise authentication features."
        case .advancedAnalytics:
            return "Advanced Analytics requires an Enterprise license. Upgrade to access detailed repository insights and performance metrics."
        }
    }

    // MARK: - Private Methods

    private func handleDemoLicense(_ key: String) -> LicenseValidationResult {
        let demoInfo = LicenseInfo(
            licenseKey: key,
            tier: .ultimate,
            organization: "Demo Organization",
            issuedDate: Date(),
            expiryDate: Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date(),
            maxUsers: 10,
            features: EnterpriseFeature.allCases
        )

        return .valid(info: demoInfo)
    }

    private func validateWithServer(_ key: String) -> LicenseValidationResult {
        // Simulate server validation
        // In production, this would be an actual API call

        let tier: LicenseTier
        if key.contains("ULTIMATE") {
            tier = .ultimate
        } else if key.contains("PREMIUM") {
            tier = .premium
        } else {
            tier = .security
        }

        let info = LicenseInfo(
            licenseKey: key,
            tier: tier,
            organization: "Enterprise Customer",
            issuedDate: Date(),
            expiryDate: Calendar.current.date(byAdding: .year, value: 1, to: Date()) ?? Date(),
            maxUsers: tier == .ultimate ? 100 : (tier == .premium ? 50 : 25),
            features: tier.availableFeatures
        )

        return .valid(info: info)
    }

    private func updateFeatureAccess(for tier: LicenseTier) {
        featureAccess.removeAll()

        for feature in tier.availableFeatures {
            featureAccess[feature] = true
        }
    }

    private func disableAllFeatures() {
        for feature in EnterpriseFeature.allCases {
            featureAccess[feature] = false
        }
    }

    private func initializeFeatureAccess() {
        // Initialize all features as disabled by default
        disableAllFeatures()
    }

    // MARK: - Persistence

    private func loadStoredLicense() {
        do {
            let storedKey = try secureStorage.secureRead(String.self, from: "enterprise_license_key")
            if !storedKey.isEmpty {
                Task {
                    await activateLicense(storedKey)
                }
            }
        } catch {
            // DEBUG: print("🔐 No stored enterprise license found")
        }
    }

    private func storeLicense(_ key: String) {
        do {
            try secureStorage.secureWrite(key, to: "enterprise_license_key")
        } catch {
            // DEBUG: print("❌ Failed to store enterprise license: \(error)")
        }
    }

    private func clearStoredLicense() {
        do {
            try secureStorage.secureWrite("", to: "enterprise_license_key")
        } catch {
            // DEBUG: print("❌ Failed to clear stored license: \(error)")
        }
    }
}

// MARK: - Data Models

enum LicenseStatus: Equatable {
    case inactive
    case active
    case expired
    case invalid(reason: String)

    var displayText: String {
        switch self {
        case .inactive: return "Inactive"
        case .active: return "Active"
        case .expired: return "Expired"
        case .invalid(let reason): return "Invalid: \(reason)"
        }
    }

    var color: Color {
        switch self {
        case .inactive: return .gray
        case .active: return .green
        case .expired: return .orange
        case .invalid: return .red
        }
    }
}

enum LicenseValidationResult {
    case valid(info: LicenseInfo)
    case expired(info: LicenseInfo)
    case invalid(reason: String)
}

enum LicenseTier: String, CaseIterable, Codable {
    case security = "Security"
    case premium = "Premium"
    case ultimate = "Ultimate"

    var displayName: String {
        return rawValue
    }

    var availableFeatures: [EnterpriseFeature] {
        switch self {
        case .security:
            return [.advancedSecurity, .quantumCryptography, .threatDetection]
        case .premium:
            return [.advancedSecurity, .quantumCryptography, .threatDetection, .blockchainAudit, .forensicInvestigation, .complianceReporting]
        case .ultimate:
            return EnterpriseFeature.allCases
        }
    }

    var color: Color {
        switch self {
        case .security: return .blue
        case .premium: return .purple
        case .ultimate: return .gold
        }
    }
}

enum EnterpriseFeature: String, CaseIterable, Codable {
    case advancedSecurity = "Advanced Security"
    case blockchainAudit = "Blockchain Audit Trail"
    case quantumCryptography = "Quantum-Safe Cryptography"
    case threatDetection = "Threat Detection"
    case forensicInvestigation = "Forensic Investigation"
    case complianceReporting = "Compliance Reporting"
    case ssoIntegration = "SSO Integration"
    case advancedAnalytics = "Advanced Analytics"

    var icon: String {
        switch self {
        case .advancedSecurity: return "shield.checkered"
        case .blockchainAudit: return "link.circle"
        case .quantumCryptography: return "lock.shield"
        case .threatDetection: return "eye.trianglebadge.exclamationmark"
        case .forensicInvestigation: return "magnifyingglass.circle"
        case .complianceReporting: return "checkmark.seal"
        case .ssoIntegration: return "person.2.badge.key"
        case .advancedAnalytics: return "chart.bar.xaxis"
        }
    }

    var description: String {
        switch self {
        case .advancedSecurity:
            return "Comprehensive security management with enterprise-grade protection"
        case .blockchainAudit:
            return "Immutable audit trail using blockchain technology"
        case .quantumCryptography:
            return "Post-quantum cryptographic algorithms for future-proof security"
        case .threatDetection:
            return "Real-time threat monitoring and automated response"
        case .forensicInvestigation:
            return "Digital forensic tools for security incident investigation"
        case .complianceReporting:
            return "SOC2, ISO 27001, GDPR, and other compliance frameworks"
        case .ssoIntegration:
            return "Single Sign-On integration with enterprise identity providers"
        case .advancedAnalytics:
            return "Detailed insights and performance analytics for repositories"
        }
    }
}

struct LicenseInfo: Codable {
    let licenseKey: String
    let tier: LicenseTier
    let organization: String
    let issuedDate: Date
    let expiryDate: Date
    let maxUsers: Int
    let features: [EnterpriseFeature]

    var isExpired: Bool {
        return Date() > expiryDate
    }

    var daysUntilExpiry: Int {
        return Calendar.current.dateComponents([.day], from: Date(), to: expiryDate).day ?? 0
    }

    var formattedExpiryDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: expiryDate)
    }
}

// MARK: - Color Extension

extension Color {
    static let gold = Color(red: 1.0, green: 0.84, blue: 0.0)
}