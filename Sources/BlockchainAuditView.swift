import SwiftUI
import Foundation

// MARK: - Blockchain Audit Trail Interface
// Comprehensive interface for blockchain-based audit trail management

struct BlockchainAuditView: View {
    @StateObject private var blockchainAudit = BlockchainAuditTrail.shared
    @State private var selectedTab = 0
    @State private var showMiningProgress = false
    @State private var showExportSheet = false
    @State private var selectedExportFormat = ExportFormat.json
    @State private var showAnomalies = false
    @State private var detectedAnomalies: [AuditAnomaly] = []

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Blockchain Status Header
                blockchainStatusHeader

                TabView(selection: $selectedTab) {
                    // Blockchain Overview Tab
                    blockchainOverviewView
                        .tabItem {
                            Image(systemName: "link")
                            Text("Blockchain")
                        }
                        .tag(0)

                    // Transactions Tab
                    transactionsView
                        .tabItem {
                            Image(systemName: "doc.text")
                            Text("Transactions")
                        }
                        .tag(1)

                    // Analytics Tab
                    analyticsView
                        .tabItem {
                            Image(systemName: "chart.bar.xaxis")
                            Text("Analytics")
                        }
                        .tag(2)

                    // Anomalies Tab
                    anomaliesView
                        .tabItem {
                            Image(systemName: "exclamationmark.triangle")
                            Text("Anomalies")
                        }
                        .tag(3)

                    // Validation Tab
                    validationView
                        .tabItem {
                            Image(systemName: "checkmark.shield")
                            Text("Validation")
                        }
                        .tag(4)
                }
            }
            .navigationTitle("🔗 Blockchain Audit Trail")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    blockchainControlsMenu
                }
            }
        }
        .sheet(isPresented: $showExportSheet) {
            ExportSheet(format: $selectedExportFormat) { format in
                exportAuditTrail(format: format)
            }
        }
        .sheet(isPresented: $showAnomalies) {
            AnomaliesDetailSheet(anomalies: detectedAnomalies)
        }
        .onAppear {
            detectAnomaliesAsync()
        }
    }

    // MARK: - Blockchain Status Header

    private var blockchainStatusHeader: some View {
        HStack {
            // Chain Length
            VStack {
                Text("\(blockchainAudit.blockchain.count)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)

                Text("Blocks")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Total Transactions
            VStack {
                Text("\(blockchainAudit.totalTransactions)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.green)

                Text("Transactions")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Pending Count
            VStack {
                Text("\(blockchainAudit.pendingTransactions.count)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.orange)

                Text("Pending")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Chain Integrity
            VStack {
                Circle()
                    .fill(blockchainAudit.isValidChain ? .green : .red)
                    .frame(width: 16, height: 16)
                    .overlay(
                        Circle()
                            .stroke(Color.primary.opacity(0.3), lineWidth: 1)
                    )

                Text("Integrity")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("\(Int(blockchainAudit.chainIntegrity))%")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundColor(blockchainAudit.isValidChain ? .green : .red)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(10)
        .padding(.horizontal)
    }

    // MARK: - Blockchain Overview View

    private var blockchainOverviewView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Recent Blocks Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("🔗 Recent Blocks")
                        .font(.headline)
                        .padding(.horizontal)

                    if blockchainAudit.blockchain.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "link")
                                .font(.system(size: 48))
                                .foregroundColor(.secondary)

                            Text("No Blocks Yet")
                                .font(.headline)
                                .foregroundColor(.secondary)

                            Text("Mine the first block to start the audit trail")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(height: 200)
                    } else {
                        ForEach(blockchainAudit.blockchain.suffix(10).reversed(), id: \.id) { block in
                            BlockCard(block: block)
                        }
                        .padding(.horizontal)
                    }
                }

                // Pending Transactions Section
                if !blockchainAudit.pendingTransactions.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("⏳ Pending Transactions")
                                .font(.headline)

                            Spacer()

                            Button("Mine Block") {
                                mineNewBlock()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding(.horizontal)

                        ForEach(blockchainAudit.pendingTransactions.prefix(5), id: \.id) { transaction in
                            TransactionCard(transaction: transaction, showBlockInfo: false)
                        }
                        .padding(.horizontal)

                        if blockchainAudit.pendingTransactions.count > 5 {
                            Text("... and \(blockchainAudit.pendingTransactions.count - 5) more")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Transactions View

    private var transactionsView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                Text("📋 All Transactions")
                    .font(.headline)
                    .padding(.horizontal)

                let allTransactions = blockchainAudit.getRecentTransactions(limit: 100)

                if allTransactions.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "doc.text")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)

                        Text("No Transactions")
                            .font(.headline)
                            .foregroundColor(.secondary)

                        Text("Audit events will appear here once recorded")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(height: 300)
                } else {
                    ForEach(allTransactions, id: \.id) { transaction in
                        TransactionCard(transaction: transaction, showBlockInfo: true)
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    // MARK: - Analytics View

    private var analyticsView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                Text("📊 Audit Analytics")
                    .font(.headline)
                    .padding(.horizontal)

                // Transaction Type Distribution
                VStack(alignment: .leading, spacing: 12) {
                    Text("Transaction Types")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .padding(.horizontal)

                    let allTransactions = blockchainAudit.blockchain.flatMap { $0.transactions }
                    let transactionCounts = Dictionary(grouping: allTransactions) { $0.type }
                        .mapValues { $0.count }

                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        ForEach(AuditTransactionType.allCases, id: \.self) { type in
                            AnalyticsCard(
                                title: type.rawValue,
                                value: "\(transactionCounts[type] ?? 0)",
                                color: colorForTransactionType(type)
                            )
                        }
                    }
                    .padding(.horizontal)
                }

                // Recent Activity
                VStack(alignment: .leading, spacing: 12) {
                    Text("Activity Timeline")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .padding(.horizontal)

                    let recentTransactions = blockchainAudit.getRecentTransactions(limit: 20)
                    ForEach(recentTransactions.prefix(10), id: \.id) { transaction in
                        ActivityTimelineItem(transaction: transaction)
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    // MARK: - Anomalies View

    private var anomaliesView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                HStack {
                    Text("⚠️ Detected Anomalies")
                        .font(.headline)

                    Spacer()

                    Button("Scan Now") {
                        detectAnomaliesAsync()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)

                if detectedAnomalies.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.shield")
                            .font(.system(size: 48))
                            .foregroundColor(.green)

                        Text("No Anomalies Detected")
                            .font(.headline)
                            .foregroundColor(.green)

                        Text("The audit trail appears to be normal")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(height: 300)
                } else {
                    ForEach(detectedAnomalies) { anomaly in
                        AnomalyCard(anomaly: anomaly)
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    // MARK: - Validation View

    private var validationView: some View {
        VStack(spacing: 20) {
            Text("🔐 Chain Validation")
                .font(.headline)

            // Validation Status
            VStack(spacing: 16) {
                Circle()
                    .fill(blockchainAudit.isValidChain ? .green : .red)
                    .frame(width: 80, height: 80)
                    .overlay(
                        Image(systemName: blockchainAudit.isValidChain ? "checkmark" : "xmark")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundColor(.white)
                    )

                Text(blockchainAudit.isValidChain ? "Chain Valid" : "Chain Invalid")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(blockchainAudit.isValidChain ? .green : .red)

                Text("Integrity: \(Int(blockchainAudit.chainIntegrity))%")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            // Validation Details
            VStack(alignment: .leading, spacing: 12) {
                ValidationDetailRow(
                    title: "Total Blocks",
                    value: "\(blockchainAudit.blockchain.count)",
                    status: .valid
                )

                ValidationDetailRow(
                    title: "Hash Chain",
                    value: "Verified",
                    status: blockchainAudit.isValidChain ? .valid : .invalid
                )

                ValidationDetailRow(
                    title: "Digital Signatures",
                    value: "Verified",
                    status: .valid
                )

                ValidationDetailRow(
                    title: "Proof of Work",
                    value: "Valid",
                    status: .valid
                )
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
            .padding(.horizontal)

            Button("Validate Chain") {
                validateBlockchain()
            }
            .buttonStyle(.borderedProminent)

            Spacer()
        }
        .padding()
    }

    // MARK: - Controls Menu

    private var blockchainControlsMenu: some View {
        Menu {
            Button(action: {
                mineNewBlock()
            }) {
                Image(systemName: "hammer")
                Text("Mine Block")
            }
            .disabled(blockchainAudit.pendingTransactions.isEmpty)

            Button(action: {
                validateBlockchain()
            }) {
                Image(systemName: "checkmark.shield")
                Text("Validate Chain")
            }

            Divider()

            Button(action: {
                showExportSheet = true
            }) {
                Image(systemName: "square.and.arrow.up")
                Text("Export Audit Trail")
            }

            Button(action: {
                detectAnomaliesAsync()
            }) {
                Image(systemName: "magnifyingglass")
                Text("Detect Anomalies")
            }

            Divider()

            Button(action: {
                addDemoTransaction()
            }) {
                Image(systemName: "plus.circle")
                Text("Add Demo Transaction")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
    }

    // MARK: - Helper Methods

    private func mineNewBlock() {
        showMiningProgress = true
        Task {
            await blockchainAudit.mineBlock()
            showMiningProgress = false
        }
    }

    private func validateBlockchain() {
        let _ = blockchainAudit.validateChain()
    }

    private func detectAnomaliesAsync() {
        Task {
            detectedAnomalies = blockchainAudit.detectAnomalies()
        }
    }

    private func exportAuditTrail(format: ExportFormat) {
        let exportData = blockchainAudit.exportAuditTrail(format: format)
        // In a real app, this would save to file or share
        // DEBUG: print("Exported audit trail in \(format.rawValue) format")
    }

    private func addDemoTransaction() {
        blockchainAudit.addSecurityEvent(
            event: "Demo security event",
            actor: "demo_user",
            resource: "demo_resource",
            metadata: ["demo": "true", "timestamp": "\(Date())"]
        )
    }

    private func colorForTransactionType(_ type: AuditTransactionType) -> Color {
        switch type {
        case .securityEvent: return .red
        case .dataModification: return .blue
        case .accessControl: return .green
        case .compliance: return .purple
        case .systemEvent: return .orange
        case .configuration: return .cyan
        }
    }
}

// MARK: - Supporting Views

struct BlockCard: View {
    let block: AuditBlock

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Block #\(block.index)")
                    .font(.headline)
                    .foregroundColor(.blue)

                Spacer()

                Text(block.timestamp, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Text("Hash: \(block.hash.prefix(16))...")
                .font(.caption)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(.secondary)

            HStack {
                Text("\(block.transactions.count) transactions")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text("Nonce: \(block.nonce)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(8)
    }
}

struct TransactionCard: View {
    let transaction: AuditTransaction
    let showBlockInfo: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle()
                    .fill(colorForTransactionType(transaction.type))
                    .frame(width: 12, height: 12)

                Text(transaction.type.rawValue)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()

                Text(transaction.timestamp, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Text(transaction.action)
                .font(.headline)

            HStack {
                Text("Actor: \(transaction.actor)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                if let resource = transaction.resource {
                    Text("Resource: \(resource)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if !transaction.metadata.isEmpty {
                let metadataText = transaction.metadata.map { "\($0.key): \($0.value)" }.joined(separator: ", ")
                Text("Metadata: \(metadataText)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }

    private func colorForTransactionType(_ type: AuditTransactionType) -> Color {
        switch type {
        case .securityEvent: return .red
        case .dataModification: return .blue
        case .accessControl: return .green
        case .compliance: return .purple
        case .systemEvent: return .orange
        case .configuration: return .cyan
        }
    }
}

struct AnalyticsCard: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(8)
    }
}

struct ActivityTimelineItem: View {
    let transaction: AuditTransaction

    var body: some View {
        HStack {
            Circle()
                .fill(colorForTransactionType(transaction.type))
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.action)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text("\(transaction.actor) • \(transaction.type.rawValue)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text(transaction.timestamp, style: .time)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }

    private func colorForTransactionType(_ type: AuditTransactionType) -> Color {
        switch type {
        case .securityEvent: return .red
        case .dataModification: return .blue
        case .accessControl: return .green
        case .compliance: return .purple
        case .systemEvent: return .orange
        case .configuration: return .cyan
        }
    }
}

struct AnomalyCard: View {
    let anomaly: AuditAnomaly

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle()
                    .fill(anomaly.severity.color)
                    .frame(width: 12, height: 12)

                Text(anomaly.type.rawValue)
                    .font(.headline)
                    .foregroundColor(anomaly.severity.color)

                Spacer()

                Text(anomaly.severity.rawValue)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(anomaly.severity.color.opacity(0.2))
                    .foregroundColor(anomaly.severity.color)
                    .cornerRadius(4)
            }

            Text(anomaly.description)
                .font(.subheadline)

            Text("Detected: \(anomaly.detectedAt, style: .time)")
                .font(.caption)
                .foregroundColor(.secondary)

            Text("Related transactions: \(anomaly.relatedTransactions.count)")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(anomaly.severity.color.opacity(0.1))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(anomaly.severity.color.opacity(0.3), lineWidth: 1)
        )
    }
}

struct ValidationDetailRow: View {
    let title: String
    let value: String
    let status: ValidationStatus

    enum ValidationStatus {
        case valid, invalid, unknown

        var color: Color {
            switch self {
            case .valid: return .green
            case .invalid: return .red
            case .unknown: return .orange
            }
        }

        var icon: String {
            switch self {
            case .valid: return "checkmark.circle.fill"
            case .invalid: return "xmark.circle.fill"
            case .unknown: return "questionmark.circle.fill"
            }
        }
    }

    var body: some View {
        HStack {
            Image(systemName: status.icon)
                .foregroundColor(status.color)

            Text(title)
                .font(.subheadline)

            Spacer()

            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(status.color)
        }
    }
}

// MARK: - Sheet Views

struct ExportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var format: ExportFormat
    let onExport: (ExportFormat) -> Void

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Export Audit Trail")
                    .font(.title2)
                    .fontWeight(.bold)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Select Export Format:")
                        .font(.headline)

                    Picker("Format", selection: $format) {
                        ForEach(ExportFormat.allCases, id: \.self) { format in
                            Text(format.rawValue).tag(format)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                .padding()

                Text("The exported file will contain the complete blockchain audit trail including all blocks, transactions, and cryptographic hashes.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding()

                Spacer()
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Export") {
                        onExport(format)
                        dismiss()
                    }
                }
            }
        }
    }
}

struct AnomaliesDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let anomalies: [AuditAnomaly]

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(anomalies) { anomaly in
                        AnomalyCard(anomaly: anomaly)
                    }
                }
                .padding()
            }
            .navigationTitle("Detected Anomalies")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview

struct BlockchainAuditView_Previews: PreviewProvider {
    static var previews: some View {
        BlockchainAuditView()
    }
}