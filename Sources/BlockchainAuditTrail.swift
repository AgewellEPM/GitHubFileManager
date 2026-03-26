import SwiftUI
import Foundation
import CryptoKit

// MARK: - Blockchain Audit Trail System
// Immutable, cryptographically verifiable audit trail using blockchain principles

class BlockchainAuditTrail: ObservableObject {
    static let shared = BlockchainAuditTrail()

    @Published var blockchain: [AuditBlock] = []
    @Published var pendingTransactions: [AuditTransaction] = []
    @Published var isValidChain = true
    @Published var totalTransactions = 0
    @Published var chainIntegrity = 100.0

    private let genesis: AuditBlock
    private let difficulty = 2 // Number of leading zeros required for valid hash
    private let secureStorage = SecureDataStorage.shared
    private let auditLogger = SecurityAuditLogger()

    private init() {
        // Create genesis block
        genesis = AuditBlock(
            index: 0,
            timestamp: Date(),
            transactions: [],
            previousHash: String(repeating: "0", count: 64),
            nonce: 0
        )

        blockchain.append(genesis)
        loadBlockchainFromStorage()
        auditLogger.logSecurityEvent("Blockchain audit trail initialized", severity: "INFO")
    }

    // MARK: - Transaction Management

    func addTransaction(_ transaction: AuditTransaction) {
        pendingTransactions.append(transaction)
        auditLogger.logSecurityEvent("New audit transaction added: \(transaction.type)", severity: "INFO")
    }

    func addSecurityEvent(
        event: String,
        actor: String,
        resource: String? = nil,
        metadata: [String: String] = [:]
    ) {
        let transaction = AuditTransaction(
            id: UUID(),
            timestamp: Date(),
            type: .securityEvent,
            actor: actor,
            action: event,
            resource: resource,
            previousState: nil,
            newState: nil,
            metadata: metadata,
            signature: nil
        )

        addTransaction(transaction)
    }

    func addDataModification(
        action: String,
        actor: String,
        resource: String,
        previousState: String?,
        newState: String?,
        metadata: [String: String] = [:]
    ) {
        let transaction = AuditTransaction(
            id: UUID(),
            timestamp: Date(),
            type: .dataModification,
            actor: actor,
            action: action,
            resource: resource,
            previousState: previousState,
            newState: newState,
            metadata: metadata,
            signature: nil
        )

        addTransaction(transaction)
    }

    func addAccessEvent(
        action: String,
        actor: String,
        resource: String,
        success: Bool,
        metadata: [String: String] = [:]
    ) {
        var eventMetadata = metadata
        eventMetadata["success"] = String(success)

        let transaction = AuditTransaction(
            id: UUID(),
            timestamp: Date(),
            type: .accessControl,
            actor: actor,
            action: action,
            resource: resource,
            previousState: nil,
            newState: nil,
            metadata: eventMetadata,
            signature: nil
        )

        addTransaction(transaction)
    }

    func addComplianceEvent(
        requirement: String,
        actor: String,
        status: Bool,
        evidence: String,
        metadata: [String: String] = [:]
    ) {
        var eventMetadata = metadata
        eventMetadata["requirement"] = requirement
        eventMetadata["status"] = String(status)
        eventMetadata["evidence"] = evidence

        let transaction = AuditTransaction(
            id: UUID(),
            timestamp: Date(),
            type: .compliance,
            actor: actor,
            action: "Compliance Check",
            resource: requirement,
            previousState: nil,
            newState: String(status),
            metadata: eventMetadata,
            signature: nil
        )

        addTransaction(transaction)
    }

    // MARK: - Block Mining

    func mineBlock() async -> AuditBlock? {
        guard !pendingTransactions.isEmpty else {
            auditLogger.logSecurityEvent("No pending transactions to mine", severity: "WARNING")
            return nil
        }

        let lastBlock = blockchain.last ?? genesis
        let newIndex = lastBlock.index + 1

        // Sign all transactions
        let signedTransactions = await signTransactions(pendingTransactions)

        var newBlock = AuditBlock(
            index: newIndex,
            timestamp: Date(),
            transactions: signedTransactions,
            previousHash: lastBlock.hash,
            nonce: 0
        )

        // Mine the block (find valid hash)
        newBlock = await mineBlockWithProofOfWork(newBlock)

        // Add to blockchain
        blockchain.append(newBlock)
        totalTransactions += signedTransactions.count

        // Clear pending transactions
        pendingTransactions.removeAll()

        // Save to secure storage
        await saveBlockchainToStorage()

        auditLogger.logSecurityEvent("New block mined: \(newBlock.hash.prefix(16))", severity: "INFO")

        return newBlock
    }

    private func mineBlockWithProofOfWork(_ block: AuditBlock) async -> AuditBlock {
        var minedBlock = block
        let target = String(repeating: "0", count: difficulty)

        while !minedBlock.hash.hasPrefix(target) {
            minedBlock.nonce += 1
            minedBlock.calculateHash()

            // Yield control to prevent UI blocking
            if minedBlock.nonce % 1000 == 0 {
                await Task.yield()
            }
        }

        return minedBlock
    }

    private func signTransactions(_ transactions: [AuditTransaction]) async -> [AuditTransaction] {
        return transactions.map { transaction in
            var signedTransaction = transaction

            // Create signature using transaction data
            let transactionData = "\(transaction.id.uuidString)\(transaction.timestamp.timeIntervalSince1970)\(transaction.action)"
            let signature = createDigitalSignature(for: transactionData)
            signedTransaction.signature = signature

            return signedTransaction
        }
    }

    private func createDigitalSignature(for data: String) -> String {
        let key = SymmetricKey(size: .bits256)
        let signature = HMAC<SHA256>.authenticationCode(for: Data(data.utf8), using: key)
        return Data(signature).base64EncodedString()
    }

    // MARK: - Chain Validation

    func validateChain() -> Bool {
        for i in 1..<blockchain.count {
            let currentBlock = blockchain[i]
            let previousBlock = blockchain[i - 1]

            // Check if current block's hash is valid
            let recalculatedHash = currentBlock.calculateHashValue()
            if currentBlock.hash != recalculatedHash {
                auditLogger.logSecurityEvent("Invalid block hash detected at index \(i)", severity: "CRITICAL")
                isValidChain = false
                return false
            }

            // Check if current block points to previous block
            if currentBlock.previousHash != previousBlock.hash {
                auditLogger.logSecurityEvent("Invalid previous hash at index \(i)", severity: "CRITICAL")
                isValidChain = false
                return false
            }

            // Validate proof of work
            let target = String(repeating: "0", count: difficulty)
            if !currentBlock.hash.hasPrefix(target) {
                auditLogger.logSecurityEvent("Invalid proof of work at index \(i)", severity: "CRITICAL")
                isValidChain = false
                return false
            }
        }

        isValidChain = true
        chainIntegrity = 100.0
        auditLogger.logSecurityEvent("Blockchain validation successful", severity: "INFO")
        return true
    }

    func validateTransaction(_ transaction: AuditTransaction) -> Bool {
        guard let signature = transaction.signature else {
            return false
        }

        let transactionData = "\(transaction.id.uuidString)\(transaction.timestamp.timeIntervalSince1970)\(transaction.action)"
        let expectedSignature = createDigitalSignature(for: transactionData)

        return signature == expectedSignature
    }

    // MARK: - Query Operations

    func getTransactionsByActor(_ actor: String) -> [AuditTransaction] {
        return blockchain.flatMap { $0.transactions }.filter { $0.actor == actor }
    }

    func getTransactionsByResource(_ resource: String) -> [AuditTransaction] {
        return blockchain.flatMap { $0.transactions }.filter { $0.resource == resource }
    }

    func getTransactionsByType(_ type: AuditTransactionType) -> [AuditTransaction] {
        return blockchain.flatMap { $0.transactions }.filter { $0.type == type }
    }

    func getTransactionsInTimeRange(from: Date, to: Date) -> [AuditTransaction] {
        return blockchain.flatMap { $0.transactions }.filter { transaction in
            transaction.timestamp >= from && transaction.timestamp <= to
        }
    }

    func getBlockByHash(_ hash: String) -> AuditBlock? {
        return blockchain.first { $0.hash == hash }
    }

    func getRecentTransactions(limit: Int = 50) -> [AuditTransaction] {
        let allTransactions = blockchain.flatMap { $0.transactions }
        return Array(allTransactions.suffix(limit).reversed())
    }

    // MARK: - Analytics

    func generateAuditReport(for timeRange: DateInterval) -> BlockchainAuditReport {
        let transactions = getTransactionsInTimeRange(from: timeRange.start, to: timeRange.end)

        let securityEvents = transactions.filter { $0.type == .securityEvent }.count
        let dataModifications = transactions.filter { $0.type == .dataModification }.count
        let accessEvents = transactions.filter { $0.type == .accessControl }.count
        let complianceEvents = transactions.filter { $0.type == .compliance }.count

        let uniqueActors = Set(transactions.map { $0.actor }).count
        let uniqueResources = Set(transactions.compactMap { $0.resource }).count

        return BlockchainAuditReport(
            timeRange: timeRange,
            totalTransactions: transactions.count,
            securityEvents: securityEvents,
            dataModifications: dataModifications,
            accessEvents: accessEvents,
            complianceEvents: complianceEvents,
            uniqueActors: uniqueActors,
            uniqueResources: uniqueResources,
            chainIntegrity: chainIntegrity,
            blocksInRange: blockchain.filter { block in
                block.timestamp >= timeRange.start && block.timestamp <= timeRange.end
            }.count,
            generatedAt: Date()
        )
    }

    func detectAnomalies() -> [AuditAnomaly] {
        var anomalies: [AuditAnomaly] = []
        let recentTransactions = getRecentTransactions(limit: 1000)

        // Detect unusual access patterns
        let accessesByActor = Dictionary(grouping: recentTransactions.filter { $0.type == .accessControl }) { $0.actor }

        for (actor, accesses) in accessesByActor {
            if accesses.count > 100 { // Threshold for excessive access
                anomalies.append(AuditAnomaly(
                    type: .excessiveAccess,
                    description: "Actor \(actor) has \(accesses.count) access events",
                    severity: .high,
                    detectedAt: Date(),
                    relatedTransactions: Array(accesses.prefix(10))
                ))
            }
        }

        // Detect failed access attempts
        let failedAccesses = recentTransactions.filter { transaction in
            transaction.type == .accessControl &&
            transaction.metadata["success"] == "false"
        }

        if failedAccesses.count > 20 {
            anomalies.append(AuditAnomaly(
                type: .suspiciousAccess,
                description: "\(failedAccesses.count) failed access attempts detected",
                severity: .critical,
                detectedAt: Date(),
                relatedTransactions: Array(failedAccesses.prefix(5))
            ))
        }

        // Detect off-hours activity
        let offHoursTransactions = recentTransactions.filter { transaction in
            let hour = Calendar.current.component(.hour, from: transaction.timestamp)
            return hour < 6 || hour > 22 // Outside business hours
        }

        if offHoursTransactions.count > 50 {
            anomalies.append(AuditAnomaly(
                type: .offHoursActivity,
                description: "\(offHoursTransactions.count) transactions outside business hours",
                severity: .medium,
                detectedAt: Date(),
                relatedTransactions: Array(offHoursTransactions.prefix(5))
            ))
        }

        return anomalies
    }

    // MARK: - Persistence

    private func saveBlockchainToStorage() async {
        do {
            try secureStorage.secureWrite(blockchain, to: "blockchain_audit_trail")
            auditLogger.logSecurityEvent("Blockchain saved to secure storage", severity: "INFO")
        } catch {
            auditLogger.logSecurityEvent("Failed to save blockchain: \(error)", severity: "ERROR")
        }
    }

    private func loadBlockchainFromStorage() {
        guard let loadedBlockchain = try? secureStorage.secureRead([AuditBlock].self, from: "blockchain_audit_trail") else {
            auditLogger.logSecurityEvent("No existing blockchain found, starting fresh", severity: "INFO")
            return
        }

        // Verify loaded blockchain
        let tempBlockchain = blockchain
        blockchain = loadedBlockchain

        if validateChain() {
            totalTransactions = blockchain.flatMap { $0.transactions }.count
            auditLogger.logSecurityEvent("Blockchain loaded and validated successfully", severity: "INFO")
        } else {
            blockchain = tempBlockchain
            auditLogger.logSecurityEvent("Loaded blockchain failed validation, reverting", severity: "ERROR")
        }
    }

    // MARK: - Export Operations

    func exportAuditTrail(format: ExportFormat = .json) -> String {
        switch format {
        case .json:
            return exportAsJSON()
        case .csv:
            return exportAsCSV()
        case .xml:
            return exportAsXML()
        }
    }

    private func exportAsJSON() -> String {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601

            let data = try encoder.encode(blockchain)
            return String(data: data, encoding: .utf8) ?? "Export failed"
        } catch {
            return "JSON export error: \(error)"
        }
    }

    private func exportAsCSV() -> String {
        var csv = "Block Index,Timestamp,Transaction ID,Type,Actor,Action,Resource,Metadata\n"

        for block in blockchain {
            for transaction in block.transactions {
                let metadata = transaction.metadata.map { "\($0.key)=\($0.value)" }.joined(separator: ";")
                csv += "\(block.index),\(transaction.timestamp),\(transaction.id),\(transaction.type),\(transaction.actor),\(transaction.action),\(transaction.resource ?? ""),\(metadata)\n"
            }
        }

        return csv
    }

    private func exportAsXML() -> String {
        var xml = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<blockchain>\n"

        for block in blockchain {
            xml += "  <block index=\"\(block.index)\" timestamp=\"\(block.timestamp)\" hash=\"\(block.hash)\">\n"
            for transaction in block.transactions {
                xml += "    <transaction id=\"\(transaction.id)\" type=\"\(transaction.type)\" actor=\"\(transaction.actor)\" action=\"\(transaction.action)\">\n"
                if let resource = transaction.resource {
                    xml += "      <resource>\(resource)</resource>\n"
                }
                xml += "    </transaction>\n"
            }
            xml += "  </block>\n"
        }

        xml += "</blockchain>"
        return xml
    }
}

// MARK: - Data Models

struct AuditBlock: Identifiable, Codable {
    let id = UUID()
    let index: Int
    let timestamp: Date
    let transactions: [AuditTransaction]
    let previousHash: String
    var nonce: Int
    var hash: String = ""

    init(index: Int, timestamp: Date, transactions: [AuditTransaction], previousHash: String, nonce: Int) {
        self.index = index
        self.timestamp = timestamp
        self.transactions = transactions
        self.previousHash = previousHash
        self.nonce = nonce
        self.hash = calculateHashValue()
    }

    mutating func calculateHash() {
        hash = calculateHashValue()
    }

    func calculateHashValue() -> String {
        let transactionHashes = transactions.map { $0.id.uuidString }.joined()
        let data = "\(index)\(timestamp.timeIntervalSince1970)\(transactionHashes)\(previousHash)\(nonce)"
        return SHA256.hash(data: Data(data.utf8)).compactMap { String(format: "%02x", $0) }.joined()
    }
}

struct AuditTransaction: Identifiable, Codable {
    let id: UUID
    let timestamp: Date
    let type: AuditTransactionType
    let actor: String
    let action: String
    let resource: String?
    let previousState: String?
    let newState: String?
    let metadata: [String: String]
    var signature: String?
}

enum AuditTransactionType: String, Codable, CaseIterable {
    case securityEvent = "Security Event"
    case dataModification = "Data Modification"
    case accessControl = "Access Control"
    case compliance = "Compliance"
    case systemEvent = "System Event"
    case configuration = "Configuration"
}

struct BlockchainAuditReport: Identifiable {
    let id = UUID()
    let timeRange: DateInterval
    let totalTransactions: Int
    let securityEvents: Int
    let dataModifications: Int
    let accessEvents: Int
    let complianceEvents: Int
    let uniqueActors: Int
    let uniqueResources: Int
    let chainIntegrity: Double
    let blocksInRange: Int
    let generatedAt: Date
}

struct AuditAnomaly: Identifiable {
    let id = UUID()
    let type: AnomalyType
    let description: String
    let severity: AnomalySeverity
    let detectedAt: Date
    let relatedTransactions: [AuditTransaction]
}

enum AnomalyType: String, CaseIterable {
    case excessiveAccess = "Excessive Access"
    case suspiciousAccess = "Suspicious Access"
    case offHoursActivity = "Off-Hours Activity"
    case dataInconsistency = "Data Inconsistency"
    case patternDeviation = "Pattern Deviation"
}

enum AnomalySeverity: String, CaseIterable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case critical = "Critical"

    var color: Color {
        switch self {
        case .low: return .green
        case .medium: return .yellow
        case .high: return .orange
        case .critical: return .red
        }
    }
}

enum ExportFormat: String, CaseIterable {
    case json = "JSON"
    case csv = "CSV"
    case xml = "XML"
}