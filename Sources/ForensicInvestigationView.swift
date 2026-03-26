import SwiftUI
import Foundation

// MARK: - Forensic Investigation Interface
// Advanced digital forensics and incident response interface

struct ForensicInvestigationView: View {
    @StateObject private var forensicEngine = ForensicInvestigationEngine.shared
    @State private var selectedTab = 0
    @State private var showNewCaseSheet = false
    @State private var showEvidenceCollector = false
    @State private var selectedInvestigation: ForensicCase?

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Forensic Status Header
                forensicStatusHeader

                TabView(selection: $selectedTab) {
                    // Active Investigations Tab
                    investigationsView
                        .tabItem {
                            Image(systemName: "folder.badge.questionmark")
                            Text("Investigations")
                        }
                        .tag(0)

                    // Evidence Management Tab
                    evidenceManagementView
                        .tabItem {
                            Image(systemName: "archivebox")
                            Text("Evidence")
                        }
                        .tag(1)

                    // Live Analysis Tab
                    liveAnalysisView
                        .tabItem {
                            Image(systemName: "waveform.path.ecg")
                            Text("Live Analysis")
                        }
                        .tag(2)

                    // Reports Tab
                    reportsView
                        .tabItem {
                            Image(systemName: "doc.text.magnifyingglass")
                            Text("Reports")
                        }
                        .tag(3)

                    // Tools Tab
                    forensicToolsView
                        .tabItem {
                            Image(systemName: "hammer")
                            Text("Tools")
                        }
                        .tag(4)
                }
            }
            .navigationTitle("🔍 Digital Forensics")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    forensicControlsMenu
                }
            }
        }
        .sheet(isPresented: $showNewCaseSheet) {
            NewInvestigationSheet { investigationCase in
                forensicEngine.activeInvestigations.append(investigationCase)
            }
        }
        .sheet(isPresented: $showEvidenceCollector) {
            EvidenceCollectionSheet()
        }
    }

    // MARK: - Forensic Status Header

    private var forensicStatusHeader: some View {
        HStack {
            // Active Cases
            VStack {
                Text("\(forensicEngine.activeInvestigations.filter { $0.status == .active }.count)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)

                Text("Active Cases")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Evidence Items
            VStack {
                Text("\(forensicEngine.evidenceItems.count)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.green)

                Text("Evidence Items")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Live Capture Status
            VStack {
                Circle()
                    .fill(forensicEngine.isCapturingLiveData ? .green : .gray)
                    .frame(width: 16, height: 16)
                    .overlay(
                        Circle()
                            .stroke(Color.primary.opacity(0.3), lineWidth: 1)
                    )

                Text("Live Capture")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(forensicEngine.isCapturingLiveData ? "Active" : "Inactive")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundColor(forensicEngine.isCapturingLiveData ? .green : .gray)
            }

            Spacer()

            // System Health
            VStack {
                Image(systemName: "cpu")
                    .foregroundColor(.orange)

                Text("System Load")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("Normal")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(10)
        .padding(.horizontal)
    }

    // MARK: - Investigations View

    private var investigationsView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Critical Cases Section
                let criticalCases = forensicEngine.activeInvestigations.filter { $0.priority == .critical && $0.status == .active }
                if !criticalCases.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("🚨 Critical Investigations")
                                .font(.headline)
                                .foregroundColor(.red)

                            Spacer()

                            Text("\(criticalCases.count)")
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.red.opacity(0.2))
                                .foregroundColor(.red)
                                .cornerRadius(8)
                        }

                        ForEach(criticalCases) { investigation in
                            InvestigationCard(investigation: investigation) {
                                selectedInvestigation = investigation
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                // All Investigations
                VStack(alignment: .leading, spacing: 12) {
                    Text("📋 All Investigations")
                        .font(.headline)
                        .padding(.horizontal)

                    if forensicEngine.activeInvestigations.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "folder.badge.questionmark")
                                .font(.system(size: 48))
                                .foregroundColor(.secondary)

                            Text("No Active Investigations")
                                .font(.headline)
                                .foregroundColor(.secondary)

                            Text("Create a new investigation to begin digital forensic analysis")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(height: 300)
                    } else {
                        ForEach(forensicEngine.activeInvestigations) { investigation in
                            InvestigationCard(investigation: investigation) {
                                selectedInvestigation = investigation
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
        }
        .sheet(item: $selectedInvestigation) { investigation in
            InvestigationDetailView(investigation: investigation)
        }
    }

    // MARK: - Evidence Management View

    private var evidenceManagementView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Evidence Collection Tools
                VStack(alignment: .leading, spacing: 12) {
                    Text("🔧 Evidence Collection")
                        .font(.headline)
                        .padding(.horizontal)

                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 12) {
                        EvidenceCollectionButton(
                            title: "System Snapshot",
                            icon: "desktopcomputer",
                            description: "Capture complete system state"
                        ) {
                            Task {
                                await forensicEngine.collectSystemEvidence()
                            }
                        }

                        EvidenceCollectionButton(
                            title: "Memory Dump",
                            icon: "memorychip",
                            description: "Capture system memory"
                        ) {
                            Task {
                                await forensicEngine.collectMemoryDump()
                            }
                        }

                        EvidenceCollectionButton(
                            title: "File Collection",
                            icon: "doc.badge.arrow.up",
                            description: "Collect specific files"
                        ) {
                            showEvidenceCollector = true
                        }

                        EvidenceCollectionButton(
                            title: "Network Analysis",
                            icon: "network",
                            description: "Analyze network traffic"
                        ) {
                            Task {
                                await forensicEngine.analyzeNetworkTraffic()
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                Divider()

                // Evidence Inventory
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("📦 Evidence Inventory")
                            .font(.headline)

                        Spacer()

                        Text("\(forensicEngine.evidenceItems.count) items")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)

                    if forensicEngine.evidenceItems.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "archivebox")
                                .font(.system(size: 48))
                                .foregroundColor(.secondary)

                            Text("No Evidence Collected")
                                .font(.headline)
                                .foregroundColor(.secondary)

                            Text("Use the collection tools above to gather digital evidence")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(height: 200)
                    } else {
                        ForEach(forensicEngine.evidenceItems) { evidence in
                            EvidenceCard(evidence: evidence)
                        }
                        .padding(.horizontal)
                    }
                }
            }
        }
    }

    // MARK: - Live Analysis View

    private var liveAnalysisView: some View {
        VStack {
            // Live Capture Controls
            HStack {
                Text("📡 Live System Monitoring")
                    .font(.headline)

                Spacer()

                Button(action: {
                    if forensicEngine.isCapturingLiveData {
                        forensicEngine.stopLiveCapture()
                    } else {
                        forensicEngine.startLiveCapture()
                    }
                }) {
                    Label(
                        forensicEngine.isCapturingLiveData ? "Stop Capture" : "Start Capture",
                        systemImage: forensicEngine.isCapturingLiveData ? "stop.circle.fill" : "play.circle.fill"
                    )
                }
                .buttonStyle(.borderedProminent)
                .foregroundColor(forensicEngine.isCapturingLiveData ? .red : .green)
            }
            .padding()

            if forensicEngine.isCapturingLiveData {
                // Live Data Display
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(forensicEngine.systemSnapshots.suffix(20).reversed(), id: \.timestamp) { snapshot in
                            LiveSnapshotCard(snapshot: snapshot)
                        }
                    }
                    .padding(.horizontal)
                }
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)

                    Text("Live Monitoring Inactive")
                        .font(.headline)
                        .foregroundColor(.secondary)

                    Text("Start live capture to monitor system activity in real-time")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    // MARK: - Reports View

    private var reportsView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                Text("📋 Forensic Reports")
                    .font(.headline)
                    .padding(.horizontal)

                if forensicEngine.forensicReports.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)

                        Text("No Reports Generated")
                            .font(.headline)
                            .foregroundColor(.secondary)

                        Text("Complete investigations will automatically generate forensic reports")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(height: 300)
                } else {
                    ForEach(forensicEngine.forensicReports) { report in
                        ReportCard(report: report)
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    // MARK: - Forensic Tools View

    private var forensicToolsView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                Text("🔨 Forensic Analysis Tools")
                    .font(.headline)
                    .padding(.horizontal)

                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    ForensicToolCard(
                        title: "Hash Calculator",
                        icon: "number.square",
                        description: "Calculate file hashes for integrity verification"
                    ) {
                        // Launch hash calculator
                    }

                    ForensicToolCard(
                        title: "Timeline Analyzer",
                        icon: "clock.arrow.circlepath",
                        description: "Generate and analyze event timelines"
                    ) {
                        // Launch timeline analyzer
                    }

                    ForensicToolCard(
                        title: "Malware Scanner",
                        icon: "shield.checkerboard",
                        description: "Analyze files for malicious content"
                    ) {
                        // Launch malware scanner
                    }

                    ForensicToolCard(
                        title: "Network Tracer",
                        icon: "globe.americas",
                        description: "Trace network connections and activity"
                    ) {
                        // Launch network tracer
                    }

                    ForensicToolCard(
                        title: "Registry Analyzer",
                        icon: "list.bullet.rectangle",
                        description: "Analyze system registry changes"
                    ) {
                        // Launch registry analyzer
                    }

                    ForensicToolCard(
                        title: "Data Recovery",
                        icon: "arrow.uturn.backward.circle",
                        description: "Recover deleted files and data"
                    ) {
                        // Launch data recovery
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    // MARK: - Controls Menu

    private var forensicControlsMenu: some View {
        Menu {
            Button(action: {
                showNewCaseSheet = true
            }) {
                Image(systemName: "plus.circle")
                Text("New Investigation")
            }

            Button(action: {
                showEvidenceCollector = true
            }) {
                Image(systemName: "archivebox.circle")
                Text("Collect Evidence")
            }

            Divider()

            Button(action: {
                if forensicEngine.isCapturingLiveData {
                    forensicEngine.stopLiveCapture()
                } else {
                    forensicEngine.startLiveCapture()
                }
            }) {
                Image(systemName: forensicEngine.isCapturingLiveData ? "stop.circle" : "play.circle")
                Text(forensicEngine.isCapturingLiveData ? "Stop Live Capture" : "Start Live Capture")
            }

            Divider()

            Button(action: {
                // Export all evidence
            }) {
                Image(systemName: "square.and.arrow.up")
                Text("Export Evidence")
            }

            Button(action: {
                // Generate summary report
            }) {
                Image(systemName: "doc.text.below.ecg")
                Text("Generate Summary Report")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
    }
}

// MARK: - Supporting Views

struct InvestigationCard: View {
    let investigation: ForensicCase
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Circle()
                        .fill(investigation.priority.color)
                        .frame(width: 12, height: 12)

                    Text(investigation.title)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Spacer()

                    Text(investigation.status.rawValue)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(investigation.status == .active ? Color.green.opacity(0.2) : Color.gray.opacity(0.2))
                        .foregroundColor(investigation.status == .active ? .green : .gray)
                        .cornerRadius(8)
                }

                Text(investigation.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)

                HStack {
                    Text("Investigator: \(investigation.investigator)")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Spacer()

                    Text(investigation.createdAt, style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct EvidenceCollectionButton: View {
    let title: String
    let icon: String
    let description: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.blue)

                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)

                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(height: 100)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue.opacity(0.1))
            .cornerRadius(10)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct EvidenceCard: View {
    let evidence: DigitalEvidence

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: evidenceTypeIcon(evidence.type))
                    .foregroundColor(.blue)

                Text(evidence.name)
                    .font(.headline)

                Spacer()

                Text(evidence.type.rawValue)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.blue.opacity(0.2))
                    .foregroundColor(.blue)
                    .cornerRadius(4)
            }

            Text(evidence.description)
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack {
                Text("Size: \(ByteCountFormatter.string(fromByteCount: Int64(evidence.size), countStyle: .file))")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text(evidence.collectedAt, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Text("Hash: \(evidence.hash.prefix(16))...")
                .font(.caption)
                .foregroundColor(.secondary)
                .font(.system(.caption, design: .monospaced))
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }

    private func evidenceTypeIcon(_ type: EvidenceType) -> String {
        switch type {
        case .file: return "doc"
        case .systemSnapshot: return "desktopcomputer"
        case .memoryDump: return "memorychip"
        case .networkCapture: return "network"
        case .registryAnalysis: return "list.bullet.rectangle"
        case .logAnalysis: return "doc.text"
        }
    }
}

struct LiveSnapshotCard: View {
    let snapshot: SystemSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("System Snapshot")
                    .font(.headline)

                Spacer()

                Text(snapshot.timestamp, style: .time)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                VStack(alignment: .leading) {
                    Text("Processes: \(snapshot.processes.count)")
                        .font(.caption)
                    Text("Connections: \(snapshot.networkConnections.count)")
                        .font(.caption)
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text("Load: \(String(format: "%.2f", snapshot.systemLoad.oneMinute))")
                        .font(.caption)
                    Text("Memory: \(ByteCountFormatter.string(fromByteCount: snapshot.memoryUsage.used, countStyle: .memory))")
                        .font(.caption)
                }
            }
            .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.green.opacity(0.1))
        .cornerRadius(8)
    }
}

struct ReportCard: View {
    let report: ForensicReport

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(report.title)
                .font(.headline)

            Text(report.executiveSummary.prefix(100) + "...")
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack {
                Text("Evidence: \(report.evidence.count) items")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text(report.generatedAt, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

struct ForensicToolCard: View {
    let title: String
    let icon: String
    let description: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.purple)

                Text(title)
                    .font(.headline)
                    .foregroundColor(.primary)

                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(height: 100)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.purple.opacity(0.1))
            .cornerRadius(10)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Sheet Views

struct NewInvestigationSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var description = ""
    @State private var priority = ForensicPriority.medium
    @State private var investigator = "Current User"

    let onCreate: (ForensicCase) -> Void

    var body: some View {
        NavigationView {
            Form {
                Section("Investigation Details") {
                    TextField("Title", text: $title)
                    TextField("Description", text: $description)
                        .lineLimit(3)
                }

                Section("Classification") {
                    Picker("Priority", selection: $priority) {
                        ForEach(ForensicPriority.allCases, id: \.self) { priority in
                            Text(priority.rawValue).tag(priority)
                        }
                    }

                    TextField("Investigator", text: $investigator)
                }
            }
            .navigationTitle("New Investigation")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let newCase = ForensicCase(
                            id: UUID(),
                            title: title,
                            description: description,
                            priority: priority,
                            investigator: investigator,
                            createdAt: Date(),
                            status: .active
                        )
                        onCreate(newCase)
                        dismiss()
                    }
                    .disabled(title.isEmpty || description.isEmpty)
                }
            }
        }
    }
}

struct EvidenceCollectionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPath = ""

    var body: some View {
        NavigationView {
            VStack {
                Text("Evidence Collection")
                    .font(.title)
                    .padding()

                Text("Select files or directories to collect as evidence")
                    .foregroundColor(.secondary)

                // File picker would go here
                TextField("File Path", text: $selectedPath)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()

                Spacer()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Collect") {
                        Task {
                            await ForensicInvestigationEngine.shared.collectFileEvidence(at: selectedPath)
                        }
                        dismiss()
                    }
                    .disabled(selectedPath.isEmpty)
                }
            }
        }
    }
}

struct InvestigationDetailView: View {
    let investigation: ForensicCase
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Investigation Header
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Circle()
                                .fill(investigation.priority.color)
                                .frame(width: 16, height: 16)

                            Text(investigation.title)
                                .font(.title2)
                                .fontWeight(.bold)
                        }

                        Text(investigation.description)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)

                    // Investigation Timeline
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Timeline")
                            .font(.headline)

                        Text("Investigation created: \(investigation.createdAt.formatted())")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        if let closedAt = investigation.closedAt {
                            Text("Investigation closed: \(closedAt.formatted())")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)

                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Investigation Details")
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

struct ForensicInvestigationView_Previews: PreviewProvider {
    static var previews: some View {
        ForensicInvestigationView()
    }
}