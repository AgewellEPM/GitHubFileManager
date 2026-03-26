import SwiftUI

// MARK: - HR Performance Dashboard

struct HRPerformanceDashboard: View {
    @StateObject private var analyzer = ConversationAIAnalyzer.shared
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared

    @State private var selectedView: DashboardView = .overview
    @State private var selectedMember: TeamMember?
    @State private var selectedTeam: String?
    @State private var dateRange: DateRange = .lastMonth
    @State private var isGeneratingReport = false

    enum DashboardView: String, CaseIterable {
        case overview = "Overview"
        case individual = "Individual Performance"
        case team = "Team Analytics"
        case conversations = "Conversation Analysis"
        case insights = "AI Insights"
    }

    enum DateRange: String, CaseIterable {
        case lastWeek = "Last 7 Days"
        case lastMonth = "Last 30 Days"
        case lastQuarter = "Last Quarter"
        case custom = "Custom Range"

        var dates: (start: Date, end: Date) {
            let now = Date()
            switch self {
            case .lastWeek:
                return (Calendar.current.date(byAdding: .day, value: -7, to: now)!, now)
            case .lastMonth:
                return (Calendar.current.date(byAdding: .day, value: -30, to: now)!, now)
            case .lastQuarter:
                return (Calendar.current.date(byAdding: .day, value: -90, to: now)!, now)
            case .custom:
                return (Calendar.current.date(byAdding: .day, value: -30, to: now)!, now)
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            // Left sidebar
            VStack(spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("HR Performance")
                        .font(.title2.bold())
                    Text("AI-Powered Analytics")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color.blue.opacity(0.1))

                Divider()

                // Date range picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("Time Period")
                        .font(.caption.bold())
                        .foregroundColor(.secondary)

                    Picker("Range", selection: $dateRange) {
                        ForEach(DateRange.allCases, id: \.self) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .labelsHidden()
                }
                .padding()

                Divider()

                // Navigation
                List(DashboardView.allCases, id: \.self, selection: $selectedView) { view in
                    Label(view.rawValue, systemImage: iconFor(view))
                }
                .listStyle(.sidebar)

                Divider()

                // Actions
                VStack(spacing: 12) {
                    Button {
                        generateFullReport()
                    } label: {
                        HStack {
                            Image(systemName: "doc.text.fill")
                            Text("Export Report")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isGeneratingReport)

                    if isGeneratingReport {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                }
                .padding()
            }
            .frame(minWidth: 250)
        } detail: {
            // Main content area
            Group {
                switch selectedView {
                case .overview:
                    OverviewDashboard(dateRange: dateRange)
                case .individual:
                    IndividualPerformanceView(dateRange: dateRange)
                case .team:
                    TeamAnalyticsView(dateRange: dateRange)
                case .conversations:
                    ConversationAnalysisView()
                case .insights:
                    HRAIInsightsView()
                }
            }
        }
    }

    private func iconFor(_ view: DashboardView) -> String {
        switch view {
        case .overview: return "chart.bar.fill"
        case .individual: return "person.fill"
        case .team: return "person.3.fill"
        case .conversations: return "message.fill"
        case .insights: return "brain.head.profile"
        }
    }

    private func generateFullReport() {
        isGeneratingReport = true
        Task {
            let (start, end) = dateRange.dates
            for member in ticketSystem.teamMembers {
                _ = await analyzer.generatePerformanceReport(for: member, startDate: start, endDate: end)
            }
            await MainActor.run {
                isGeneratingReport = false
            }
        }
    }
}

// MARK: - Overview Dashboard

struct OverviewDashboard: View {
    let dateRange: HRPerformanceDashboard.DateRange
    @StateObject private var analyzer = ConversationAIAnalyzer.shared
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Performance Overview")
                            .font(.largeTitle.bold())
                        Text(dateRange.rawValue)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Text("Last updated: \(Date(), style: .relative)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Divider()

                // Key metrics
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    HRMetricCard(
                        title: "Total Conversations",
                        value: "\(analyzer.analyses.count)",
                        trend: "+12%",
                        icon: "message.fill",
                        color: .blue
                    )

                    HRMetricCard(
                        title: "Avg Team Score",
                        value: "87.5",
                        trend: "+5.2%",
                        icon: "star.fill",
                        color: .orange
                    )

                    HRMetricCard(
                        title: "Active Members",
                        value: "\(ticketSystem.teamMembers.count)",
                        trend: "stable",
                        icon: "person.3.fill",
                        color: .green
                    )

                    HRMetricCard(
                        title: "Issues Flagged",
                        value: "\(analyzer.analyses.flatMap { $0.redFlags }.count)",
                        trend: "-8%",
                        icon: "exclamationmark.triangle.fill",
                        color: .red
                    )
                }

                Divider()

                // Team performance distribution
                VStack(alignment: .leading, spacing: 12) {
                    Text("Performance Distribution")
                        .font(.title3.bold())

                    HStack(spacing: 4) {
                        PerformanceBar(grade: "Exceptional", count: 3, color: .green)
                        PerformanceBar(grade: "Exceeds", count: 5, color: .blue)
                        PerformanceBar(grade: "Meets", count: 2, color: .orange)
                        PerformanceBar(grade: "Below", count: 1, color: .red)
                    }
                    .frame(height: 40)

                    HStack {
                        LegendItem(label: "Exceptional (90+)", color: .green)
                        LegendItem(label: "Exceeds (80-90)", color: .blue)
                        LegendItem(label: "Meets (70-80)", color: .orange)
                        LegendItem(label: "Below (< 70)", color: .red)
                    }
                    .font(.caption)
                }
                .padding()
                .background(Color.gray.opacity(0.05))
                .cornerRadius(12)

                Divider()

                // Top performers
                VStack(alignment: .leading, spacing: 12) {
                    Text("Top Performers")
                        .font(.title3.bold())

                    ForEach(ticketSystem.teamMembers.prefix(5), id: \.id) { member in
                        TopPerformerRow(member: member, score: Double.random(in: 85...98))
                    }
                }

                Divider()

                // Recent AI insights
                VStack(alignment: .leading, spacing: 12) {
                    Text("Recent AI Insights")
                        .font(.title3.bold())

                    ForEach(analyzer.analyses.prefix(3)) { analysis in
                        ConversationInsightCard(analysis: analysis)
                    }
                }
            }
            .padding()
        }
    }
}

struct HRMetricCard: View {
    let title: String
    let value: String
    let trend: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                Spacer()
                Text(trend)
                    .font(.caption.bold())
                    .foregroundColor(trend.contains("-") ? .red : .green)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.title.bold())
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }
}

struct PerformanceBar: View {
    let grade: String
    let count: Int
    let color: Color

    var body: some View {
        VStack {
            Rectangle()
                .fill(color)
                .overlay(
                    Text("\(count)")
                        .font(.caption.bold())
                        .foregroundColor(.white)
                )
        }
        .frame(maxWidth: .infinity)
    }
}

struct LegendItem: View {
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
        }
    }
}

struct TopPerformerRow: View {
    let member: TeamMember
    let score: Double

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.blue.opacity(0.2))
                .frame(width: 40, height: 40)
                .overlay(
                    Text(member.displayName.prefix(2).uppercased())
                        .font(.caption.bold())
                        .foregroundColor(.blue)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(member.displayName)
                    .font(.body.bold())
                Text(member.role)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "%.1f", score))
                    .font(.title3.bold())
                    .foregroundColor(.green)
                Text("Score")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }
}

struct ConversationInsightCard: View {
    let analysis: ConversationAIAnalyzer.ConversationAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(analysis.ticketNumber)
                    .font(.caption.bold())
                    .foregroundColor(.blue)

                Spacer()

                Text(analysis.overallGrade)
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(gradeColor(analysis.overallGrade).opacity(0.2))
                    .foregroundColor(gradeColor(analysis.overallGrade))
                    .cornerRadius(8)
            }

            if let firstInsight = analysis.keyInsights.first {
                Text(firstInsight)
                    .font(.body)
            }

            if !analysis.highlights.isEmpty {
                ForEach(analysis.highlights.prefix(2), id: \.self) { highlight in
                    Text(highlight)
                        .font(.caption)
                        .foregroundColor(.green)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }

    private func gradeColor(_ grade: String) -> Color {
        switch grade {
        case "Excellent": return .green
        case "Good": return .blue
        case "Satisfactory": return .orange
        default: return .red
        }
    }
}

// MARK: - Individual Performance View

struct IndividualPerformanceView: View {
    let dateRange: HRPerformanceDashboard.DateRange
    @StateObject private var analyzer = ConversationAIAnalyzer.shared
    @StateObject private var ticketSystem = EnterpriseTicketSystem.shared
    @State private var selectedMember: TeamMember?
    @State private var performanceReport: ConversationAIAnalyzer.TeamMemberPerformance?
    @State private var isLoading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Individual Performance Analysis")
                    .font(.largeTitle.bold())

                // Member selector
                HStack {
                    Text("Select Team Member:")
                        .font(.headline)

                    Picker("Member", selection: $selectedMember) {
                        Text("Choose...").tag(nil as TeamMember?)
                        ForEach(ticketSystem.teamMembers, id: \.id) { member in
                            Text(member.displayName).tag(member as TeamMember?)
                        }
                    }
                    .frame(width: 200)

                    if isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    }
                }

                if let member = selectedMember, let report = performanceReport {
                    Divider()

                    // Performance summary
                    HStack(spacing: 20) {
                        VStack(spacing: 4) {
                            Text(String(format: "%.1f", report.overallScore))
                                .font(.system(size: 48, weight: .bold))
                                .foregroundColor(scoreColor(report.overallScore))
                            Text("Overall Score")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        VStack(spacing: 4) {
                            Text(report.performanceLevel)
                                .font(.title2.bold())
                            Text("Performance Level")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        VStack(spacing: 4) {
                            HStack(spacing: 4) {
                                Image(systemName: trendIcon(report.trendDirection))
                                Text(report.trendDirection.rawValue)
                            }
                            .font(.title3.bold())
                            .foregroundColor(trendColor(report.trendDirection))
                            Text("Trend")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(Color.gray.opacity(0.05))
                    .cornerRadius(12)

                    // Communication metrics
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Communication Metrics")
                            .font(.title3.bold())

                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 12) {
                            MetricBar(label: "Clarity", value: report.communicationMetrics.clarity)
                            MetricBar(label: "Professionalism", value: report.communicationMetrics.professionalism)
                            MetricBar(label: "Responsiveness", value: report.communicationMetrics.responsiveness)
                            MetricBar(label: "Collaboration", value: report.communicationMetrics.collaboration)
                            MetricBar(label: "Problem Solving", value: report.communicationMetrics.problemSolving)
                            MetricBar(label: "Empathy", value: report.communicationMetrics.empathy)
                        }
                    }

                    Divider()

                    // Activity stats
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        StatBox(label: "Messages Sent", value: "\(report.totalMessages)", icon: "message.fill")
                        StatBox(label: "Tickets Resolved", value: "\(report.ticketsResolved)", icon: "checkmark.circle.fill")
                        StatBox(label: "Avg Response", value: formatTime(report.averageResponseTime), icon: "clock.fill")
                    }

                    Divider()

                    // Strengths
                    if !report.strengths.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Strengths")
                                .font(.title3.bold())

                            ForEach(report.strengths, id: \.self) { strength in
                                HStack(spacing: 8) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                    Text(strength)
                                        .font(.body)
                                }
                            }
                        }
                    }

                    // Areas for improvement
                    if !report.areasForImprovement.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Areas for Improvement")
                                .font(.title3.bold())

                            ForEach(report.areasForImprovement, id: \.self) { area in
                                HStack(spacing: 8) {
                                    Image(systemName: "exclamationmark.circle.fill")
                                        .foregroundColor(.orange)
                                    Text(area)
                                        .font(.body)
                                }
                            }
                        }
                    }

                    // Recommendations
                    if !report.recommendations.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Recommendations")
                                .font(.title3.bold())

                            ForEach(report.recommendations, id: \.self) { rec in
                                HStack(spacing: 8) {
                                    Image(systemName: "lightbulb.fill")
                                        .foregroundColor(.blue)
                                    Text(rec)
                                        .font(.body)
                                }
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .onChange(of: selectedMember) { newMember in
            if let member = newMember {
                loadPerformanceReport(for: member)
            }
        }
    }

    private func loadPerformanceReport(for member: TeamMember) {
        isLoading = true
        Task {
            let (start, end) = dateRange.dates
            let report = await analyzer.generatePerformanceReport(for: member, startDate: start, endDate: end)
            await MainActor.run {
                self.performanceReport = report
                isLoading = false
            }
        }
    }

    private func scoreColor(_ score: Double) -> Color {
        if score >= 85 { return .green }
        if score >= 70 { return .blue }
        if score >= 60 { return .orange }
        return .red
    }

    private func trendIcon(_ trend: ConversationAIAnalyzer.TrendDirection) -> String {
        switch trend {
        case .improving: return "arrow.up.circle.fill"
        case .stable: return "arrow.right.circle.fill"
        case .declining: return "arrow.down.circle.fill"
        }
    }

    private func trendColor(_ trend: ConversationAIAnalyzer.TrendDirection) -> Color {
        switch trend {
        case .improving: return .green
        case .stable: return .blue
        case .declining: return .red
        }
    }

    private func formatTime(_ interval: TimeInterval) -> String {
        let hours = interval / 3600
        if hours < 1 {
            return "<1h"
        } else if hours < 24 {
            return String(format: "%.1fh", hours)
        } else {
            return String(format: "%.1fd", hours / 24)
        }
    }
}

struct MetricBar: View {
    let label: String
    let value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.caption)
                Spacer()
                Text(String(format: "%.0f%%", value))
                    .font(.caption.bold())
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))

                    Rectangle()
                        .fill(barColor(value))
                        .frame(width: geometry.size.width * (value / 100))
                }
            }
            .frame(height: 8)
            .cornerRadius(4)
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }

    private func barColor(_ value: Double) -> Color {
        if value >= 85 { return .green }
        if value >= 70 { return .blue }
        if value >= 60 { return .orange }
        return .red
    }
}

struct StatBox: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)

            Text(value)
                .font(.title2.bold())

            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }
}

// MARK: - Team Analytics View

struct TeamAnalyticsView: View {
    let dateRange: HRPerformanceDashboard.DateRange

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Team Analytics")
                    .font(.largeTitle.bold())

                Text("Coming soon: Detailed team performance analytics")
                    .font(.body)
                    .foregroundColor(.secondary)
            }
            .padding()
        }
    }
}

// MARK: - Conversation Analysis View

struct ConversationAnalysisView: View {
    @StateObject private var analyzer = ConversationAIAnalyzer.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Conversation Analysis")
                    .font(.largeTitle.bold())

                ForEach(analyzer.analyses) { analysis in
                    ConversationAnalysisCard(analysis: analysis)
                }
            }
            .padding()
        }
    }
}

struct ConversationAnalysisCard: View {
    let analysis: ConversationAIAnalyzer.ConversationAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(analysis.ticketNumber)
                    .font(.title3.bold())

                Spacer()

                Text(analysis.overallGrade)
                    .font(.caption.bold())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.blue.opacity(0.2))
                    .cornerRadius(8)
            }

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 8) {
                InfoBadge(label: "Messages", value: "\(analysis.messageCount)")
                InfoBadge(label: "Participants", value: "\(analysis.participantCount)")
                InfoBadge(label: "Sentiment", value: analysis.overallSentiment.rawValue)
            }

            if !analysis.keyInsights.isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Key Insights")
                        .font(.caption.bold())

                    ForEach(analysis.keyInsights.prefix(3), id: \.self) { insight in
                        Text("• \(insight)")
                            .font(.caption)
                    }
                }
            }

            if !analysis.redFlags.isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 4) {
                    Text("Red Flags")
                        .font(.caption.bold())
                        .foregroundColor(.red)

                    ForEach(analysis.redFlags.prefix(2), id: \.self) { flag in
                        Text(flag)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }
}

struct InfoBadge: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.body.bold())
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - AI Insights View

struct HRAIInsightsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("AI Insights")
                    .font(.largeTitle.bold())

                Text("Advanced AI analysis and recommendations")
                    .font(.body)
                    .foregroundColor(.secondary)
            }
            .padding()
        }
    }
}