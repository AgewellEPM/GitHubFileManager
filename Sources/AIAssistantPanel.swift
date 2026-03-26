import SwiftUI
import Foundation

// MARK: - AI Assistant Service
class AIAssistantService: ObservableObject {
    @Published var isAnalyzing = false
    @Published var currentAnalysis: ProjectAnalysis?
    @Published var chatHistory: [ChatMessage] = []
    @Published var suggestions: [AISuggestion] = []
    @Published var codeReviews: [CodeReview] = []

    struct ProjectAnalysis {
        let id = UUID()
        let projectName: String
        let summary: String
        let healthScore: Int
        let languages: [LanguageStats]
        let recommendations: [String]
        let potentialIssues: [Issue]
        let lastAnalyzed: Date

        struct LanguageStats {
            let name: String
            let percentage: Double
            let linesOfCode: Int
            let color: Color
        }

        struct Issue {
            let severity: Severity
            let title: String
            let description: String
            let file: String?

            enum Severity: String {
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

                var icon: String {
                    switch self {
                    case .low: return "info.circle"
                    case .medium: return "exclamationmark.triangle"
                    case .high: return "exclamationmark.2"
                    case .critical: return "xmark.octagon"
                    }
                }
            }
        }
    }

    struct ChatMessage: Identifiable {
        let id = UUID()
        let text: String
        let isUser: Bool
        let timestamp: Date
        let type: MessageType

        enum MessageType {
            case text
            case code
            case analysis
            case suggestion
        }
    }

    struct AISuggestion: Identifiable {
        let id = UUID()
        let title: String
        let description: String
        let impact: String
        let effort: EffortLevel
        let category: SuggestionCategory

        enum EffortLevel: String {
            case easy = "Easy"
            case medium = "Medium"
            case hard = "Hard"

            var color: Color {
                switch self {
                case .easy: return .green
                case .medium: return .yellow
                case .hard: return .red
                }
            }
        }

        enum SuggestionCategory: String {
            case performance = "Performance"
            case security = "Security"
            case architecture = "Architecture"
            case documentation = "Documentation"
            case testing = "Testing"
            case refactoring = "Refactoring"

            var icon: String {
                switch self {
                case .performance: return "speedometer"
                case .security: return "lock.shield"
                case .architecture: return "building.2"
                case .documentation: return "doc.text"
                case .testing: return "checkmark.shield"
                case .refactoring: return "arrow.triangle.2.circlepath"
                }
            }
        }
    }

    struct CodeReview {
        let fileName: String
        let issues: [ReviewIssue]
        let suggestions: [String]

        struct ReviewIssue {
            let line: Int
            let code: String
            let issue: String
            let suggestion: String
        }
    }

    func analyzeProject(_ repository: Repository) {
        isAnalyzing = true

        // Simulate AI analysis
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            self.currentAnalysis = ProjectAnalysis(
                projectName: repository.name,
                summary: "This \(repository.language ?? "project") repository shows good overall structure. The codebase is actively maintained with recent commits. Consider implementing automated testing and improving documentation coverage.",
                healthScore: 78,
                languages: [
                    ProjectAnalysis.LanguageStats(name: repository.language ?? "Swift", percentage: 65, linesOfCode: 12453, color: .orange),
                    ProjectAnalysis.LanguageStats(name: "JavaScript", percentage: 20, linesOfCode: 3821, color: .yellow),
                    ProjectAnalysis.LanguageStats(name: "CSS", percentage: 15, linesOfCode: 2867, color: .blue)
                ],
                recommendations: [
                    "Add comprehensive unit tests for core functionality",
                    "Implement CI/CD pipeline for automated deployments",
                    "Update dependencies to latest stable versions",
                    "Add API documentation using DocC or similar",
                    "Consider implementing error tracking system"
                ],
                potentialIssues: [
                    ProjectAnalysis.Issue(
                        severity: .high,
                        title: "Security: Outdated dependencies",
                        description: "3 dependencies have known security vulnerabilities",
                        file: "Package.swift"
                    ),
                    ProjectAnalysis.Issue(
                        severity: .medium,
                        title: "Performance: Large bundle size",
                        description: "Main bundle exceeds recommended size by 40%",
                        file: nil
                    ),
                    ProjectAnalysis.Issue(
                        severity: .low,
                        title: "Code Quality: Missing documentation",
                        description: "30% of public APIs lack documentation",
                        file: nil
                    )
                ],
                lastAnalyzed: Date()
            )

            self.generateSuggestions()
            self.isAnalyzing = false

            // Add initial AI message
            self.addAIMessage("I've completed analyzing your project '\(repository.name)'. The overall health score is 78/100. Would you like me to explain any specific aspects of the analysis?")
        }
    }

    func sendMessage(_ text: String) {
        // Add user message
        chatHistory.append(ChatMessage(
            text: text,
            isUser: true,
            timestamp: Date(),
            type: .text
        ))

        // Simulate AI response
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            let response = self.generateAIResponse(for: text)
            self.addAIMessage(response)
        }
    }

    private func addAIMessage(_ text: String) {
        chatHistory.append(ChatMessage(
            text: text,
            isUser: false,
            timestamp: Date(),
            type: .text
        ))
    }

    private func generateAIResponse(for query: String) -> String {
        let lowercased = query.lowercased()

        if lowercased.contains("health") || lowercased.contains("score") {
            return "Your project health score of 78/100 is based on several factors:\n\n• Code quality: Good structure but needs more tests\n• Documentation: 70% coverage\n• Security: 3 vulnerabilities need attention\n• Performance: Generally good, some optimization opportunities\n\nFocus on adding tests and updating dependencies to improve the score."
        } else if lowercased.contains("security") {
            return "I found 3 security issues in your dependencies:\n\n1. **lodash** (4.17.19): Prototype pollution vulnerability\n2. **axios** (0.21.0): Server-side request forgery\n3. **node-fetch** (2.6.0): Denial of service vulnerability\n\nRun `npm audit fix` to automatically update these packages."
        } else if lowercased.contains("performance") {
            return "Performance analysis shows:\n\n• Initial load time: 3.2s (target: <2s)\n• Bundle size: 2.8MB (40% over target)\n• Largest dependencies: React (45%), Three.js (30%)\n\nConsider code splitting and lazy loading for better performance."
        } else if lowercased.contains("test") {
            return "Your test coverage is currently at 45%. Here's the breakdown:\n\n• Unit tests: 60% coverage\n• Integration tests: 30% coverage\n• E2E tests: Missing\n\nI recommend focusing on critical business logic first, then adding integration tests for main user flows."
        } else {
            return "I can help you with:\n\n• Project health analysis\n• Security vulnerability scanning\n• Performance optimization tips\n• Code quality improvements\n• Testing strategies\n• Architecture recommendations\n\nWhat would you like to know more about?"
        }
    }

    private func generateSuggestions() {
        suggestions = [
            AISuggestion(
                title: "Implement Automated Testing",
                description: "Add Jest/Mocha for unit tests and Cypress for E2E tests",
                impact: "Reduce bugs by 40%, improve confidence in deployments",
                effort: .medium,
                category: .testing
            ),
            AISuggestion(
                title: "Enable Code Splitting",
                description: "Split large bundles using dynamic imports",
                impact: "Reduce initial load time by 50%",
                effort: .easy,
                category: .performance
            ),
            AISuggestion(
                title: "Add API Rate Limiting",
                description: "Implement rate limiting to prevent API abuse",
                impact: "Improve security and server stability",
                effort: .medium,
                category: .security
            ),
            AISuggestion(
                title: "Refactor Legacy Components",
                description: "Update class components to functional components with hooks",
                impact: "Improve maintainability and performance",
                effort: .hard,
                category: .refactoring
            ),
            AISuggestion(
                title: "Generate API Documentation",
                description: "Use SwiftDoc or similar to auto-generate API docs",
                impact: "Improve developer experience and onboarding",
                effort: .easy,
                category: .documentation
            )
        ]
    }
}

// MARK: - Movable AI Assistant Window
struct MovableAIAssistant: View {
    @Binding var isShowing: Bool
    let repository: Repository?
    @State private var position = CGPoint(x: 600, y: 300)
    @State private var isDragging = false
    @State private var dragOffset = CGSize.zero
    @State private var isMinimized = false

    var body: some View {
        GeometryReader { geometry in
            if isShowing {
                VStack(spacing: 0) {
                    // Draggable header
                    HStack {
                        // AI Avatar
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [.blue, .purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ))
                                .frame(width: 30, height: 30)

                            Image(systemName: "brain")
                                .foregroundColor(.white)
                                .font(.system(size: 16))
                        }

                        Text("AI Assistant")
                            .font(.headline)
                            .foregroundColor(.primary)

                        Spacer()

                        // Minimize button
                        Button {
                            withAnimation(.spring()) {
                                isMinimized.toggle()
                            }
                        } label: {
                            Image(systemName: isMinimized ? "chevron.up" : "chevron.down")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)

                        // Close button
                        Button {
                            withAnimation(.spring()) {
                                isShowing = false
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(NNGDesignSystem.colors.backgroundSecondary)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                if !isDragging {
                                    isDragging = true
                                }
                                dragOffset = value.translation
                            }
                            .onEnded { value in
                                // Update final position
                                position.x += value.translation.width
                                position.y += value.translation.height

                                // Keep within screen bounds with padding
                                let panelWidth: CGFloat = 450
                                let panelHeight: CGFloat = isMinimized ? 60 : 600
                                position.x = max(panelWidth/2, min(position.x, geometry.size.width - panelWidth/2))
                                position.y = max(panelHeight/2, min(position.y, geometry.size.height - panelHeight/2))

                                dragOffset = .zero
                                isDragging = false
                            }
                    )

                    // AI Panel Content (only when not minimized)
                    if !isMinimized {
                        AIAssistantPanel(
                            isShowing: $isShowing,
                            repository: repository
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .frame(width: 450, height: isMinimized ? 60 : 600)
                .background(NNGDesignSystem.colors.backgroundPrimary)
                .cornerRadius(12)
                .shadow(color: .black.opacity(isDragging ? 0.4 : 0.2), radius: isDragging ? 20 : 10, x: 0, y: isDragging ? 12 : 6)
                .scaleEffect(isDragging ? 1.02 : 1.0)
                .position(x: position.x + dragOffset.width, y: position.y + dragOffset.height)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isDragging)
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: isMinimized)
                .zIndex(1000)
                .transition(.scale.combined(with: .opacity))
            }
        }
    }
}


// MARK: - AI Assistant Panel View
struct AIAssistantPanel: View {
    @StateObject private var aiService = AIAssistantService()
    @EnvironmentObject var appState: AppState
    @State private var messageText = ""
    @State private var selectedTab: AITab = .chat
    @Binding var isShowing: Bool
    let repository: Repository?

    enum AITab: String, CaseIterable {
        case chat = "Chat"
        case analysis = "Analysis"
        case suggestions = "Suggestions"
        case codeReview = "Code Review"

        var icon: String {
            switch self {
            case .chat: return "message"
            case .analysis: return "chart.bar.xaxis"
            case .suggestions: return "lightbulb"
            case .codeReview: return "doc.text.magnifyingglass"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Tab Selector (NN/g: Clear navigation)
            tabSelector

            // Content Area
            ScrollView {
                switch selectedTab {
                case .chat:
                    chatView
                case .analysis:
                    analysisView
                case .suggestions:
                    suggestionsView
                case .codeReview:
                    codeReviewView
                }
            }
            .frame(maxHeight: .infinity)

            // Input Area (for chat)
            if selectedTab == .chat {
                chatInputArea
            }
        }
        .frame(width: 450)
        .background(NNGDesignSystem.colors.backgroundPrimary)
        .onAppear {
            if let repo = repository, aiService.currentAnalysis == nil {
                aiService.analyzeProject(repo)
            }
        }
        .onChange(of: appState.aiPrompt) { newVal in
            if let text = newVal, !text.isEmpty {
                aiService.chatHistory.append(
                    AIAssistantService.ChatMessage(text: text, isUser: true, timestamp: Date(), type: .text)
                )
                selectedTab = .chat
                appState.aiPrompt = nil
            }
        }
    }

    private var aiHeader: some View {
        HStack {
            // AI Avatar with pulse animation
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.3), lineWidth: 2)
                            .scaleEffect(aiService.isAnalyzing ? 1.2 : 1.0)
                            .opacity(aiService.isAnalyzing ? 0 : 1)
                            .animation(
                                aiService.isAnalyzing ?
                                    .easeInOut(duration: 1).repeatForever(autoreverses: true) :
                                    .default,
                                value: aiService.isAnalyzing
                            )
                    )

                Image(systemName: "brain")
                    .foregroundColor(.white)
                    .font(.system(size: 20))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("AI Assistant")
                    .font(.headline)

                Text(aiService.isAnalyzing ? "Analyzing..." : "Ready to help")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button {
                withAnimation(.spring()) {
                    isShowing = false
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(Color(NSColor.windowBackgroundColor))
        .shadow(color: .black.opacity(0.1), radius: 2, y: 2)
    }

    private var tabSelector: some View {
        HStack(spacing: 0) {
            ForEach(AITab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 16))
                        Text(tab.rawValue)
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        selectedTab == tab ?
                            Color.accentColor.opacity(0.1) :
                            Color.clear
                    )
                    .foregroundColor(
                        selectedTab == tab ?
                            .accentColor :
                            .secondary
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .background(Color(NSColor.controlBackgroundColor))
    }

    private var chatView: some View {
        LazyVStack(alignment: .leading, spacing: 12) {
            ForEach(aiService.chatHistory) { message in
                ChatBubble(message: message)
            }
        }
        .padding()
    }

    private var analysisView: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let analysis = aiService.currentAnalysis {
                // Health Score Card (NN/g: Recognition rather than recall)
                HealthScoreCard(score: analysis.healthScore)

                // Summary
                VStack(alignment: .leading, spacing: 8) {
                    Label("Summary", systemImage: "doc.text")
                        .font(.headline)

                    Text(analysis.summary)
                        .font(.body)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(NSColor.textBackgroundColor))
                        .cornerRadius(8)
                }

                // Language Distribution
                VStack(alignment: .leading, spacing: 8) {
                    Label("Language Distribution", systemImage: "chart.pie")
                        .font(.headline)

                    ForEach(analysis.languages, id: \.name) { lang in
                        LanguageBar(language: lang)
                    }
                }

                // Issues
                VStack(alignment: .leading, spacing: 8) {
                    Label("Potential Issues", systemImage: "exclamationmark.triangle")
                        .font(.headline)

                    ForEach(analysis.potentialIssues, id: \.title) { issue in
                        IssueCard(issue: issue)
                    }
                }

                // Recommendations
                VStack(alignment: .leading, spacing: 8) {
                    Label("Recommendations", systemImage: "checkmark.seal")
                        .font(.headline)

                    ForEach(analysis.recommendations, id: \.self) { recommendation in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "arrow.right.circle.fill")
                                .foregroundColor(.accentColor)
                                .font(.caption)
                            Text(recommendation)
                                .font(.body)
                        }
                        .padding(.vertical, 4)
                    }
                }
            } else if aiService.isAnalyzing {
                ProgressView("Analyzing project...")
                    .frame(maxWidth: .infinity, maxHeight: 200)
            } else {
                Text("Select a project to analyze")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: 200)
            }
        }
        .padding()
    }

    private var suggestionsView: some View {
        LazyVStack(spacing: 12) {
            ForEach(aiService.suggestions) { suggestion in
                SuggestionCard(suggestion: suggestion)
            }
        }
        .padding()
    }

    private var codeReviewView: some View {
        VStack(spacing: 16) {
            if aiService.codeReviews.isEmpty {
                ContentUnavailableView(
                    label: {
                        Label("No Code Reviews", systemImage: "doc.text.magnifyingglass")
                    },
                    description: {
                        Text("Select files to review or run automatic code review")
                    },
                    actions: {
                        Button("Run Code Review") {
                            // Trigger code review
                        }
                        .buttonStyle(.borderedProminent)
                    }
                )
                .frame(maxWidth: .infinity, minHeight: 200)
            } else {
                ForEach(aiService.codeReviews, id: \.fileName) { review in
                    CodeReviewCard(review: review)
                }
            }
        }
        .padding()
    }

    private var chatInputArea: some View {
        HStack(spacing: 8) {
            TextField("Ask me anything about your project...", text: $messageText)
                .textFieldStyle(.plain)
                .padding(8)
                .background(Color(NSColor.textBackgroundColor))
                .cornerRadius(8)
                .onSubmit {
                    sendMessage()
                }

            Button {
                sendMessage()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundColor(messageText.isEmpty ? .secondary : .accentColor)
            }
            .buttonStyle(.plain)
            .disabled(messageText.isEmpty)
        }
        .padding()
        .background(Color(NSColor.windowBackgroundColor))
    }

    private func sendMessage() {
        guard !messageText.isEmpty else { return }
        aiService.sendMessage(messageText)
        messageText = ""
    }
}

// MARK: - Component Views
struct ChatBubble: View {
    let message: AIAssistantService.ChatMessage

    var body: some View {
        HStack {
            if message.isUser { Spacer() }

            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                Text(message.text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        message.isUser ?
                            Color.accentColor :
                            Color(NSColor.controlBackgroundColor)
                    )
                    .foregroundColor(
                        message.isUser ? .white : .primary
                    )
                    .cornerRadius(12)
                    .overlay(
                        message.isUser ? nil :
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                    )

                Text(message.timestamp, style: .time)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            if !message.isUser { Spacer() }
        }
    }
}

struct HealthScoreCard: View {
    let score: Int

    var scoreColor: Color {
        switch score {
        case 80...100: return .green
        case 60..<80: return .yellow
        case 40..<60: return .orange
        default: return .red
        }
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("Health Score")
                    .font(.headline)
                Text("Based on code quality, security, and performance")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.2), lineWidth: 8)
                    .frame(width: 80, height: 80)

                Circle()
                    .trim(from: 0, to: CGFloat(score) / 100)
                    .stroke(scoreColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 1), value: score)

                VStack(spacing: 0) {
                    Text("\(score)")
                        .font(.title2)
                        .bold()
                    Text("/ 100")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(NSColor.textBackgroundColor))
        .cornerRadius(12)
    }
}

struct LanguageBar: View {
    let language: AIAssistantService.ProjectAnalysis.LanguageStats

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Circle()
                    .fill(language.color)
                    .frame(width: 8, height: 8)
                Text(language.name)
                    .font(.caption)
                Spacer()
                Text("\(Int(language.percentage))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.secondary.opacity(0.1))
                        .frame(height: 4)

                    Rectangle()
                        .fill(language.color)
                        .frame(width: geometry.size.width * language.percentage / 100, height: 4)
                        .animation(.easeInOut(duration: 0.5), value: language.percentage)
                }
            }
            .frame(height: 4)
        }
        .padding(.vertical, 4)
    }
}

struct IssueCard: View {
    let issue: AIAssistantService.ProjectAnalysis.Issue

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: issue.severity.icon)
                .foregroundColor(issue.severity.color)
                .font(.title3)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(issue.title)
                        .font(.headline)

                    Text(issue.severity.rawValue)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(issue.severity.color.opacity(0.2))
                        .foregroundColor(issue.severity.color)
                        .cornerRadius(4)
                }

                Text(issue.description)
                    .font(.body)
                    .foregroundColor(.secondary)

                if let file = issue.file {
                    Label(file, systemImage: "doc")
                        .font(.caption)
                        .foregroundColor(.accentColor)
                }
            }

            Spacer()
        }
        .padding()
        .background(Color(NSColor.textBackgroundColor))
        .cornerRadius(8)
    }
}

struct SuggestionCard: View {
    let suggestion: AIAssistantService.AISuggestion
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: suggestion.category.icon)
                    .foregroundColor(.accentColor)

                VStack(alignment: .leading, spacing: 2) {
                    Text(suggestion.title)
                        .font(.headline)

                    HStack(spacing: 8) {
                        Label(suggestion.category.rawValue, systemImage: "tag")
                            .font(.caption)

                        Label(suggestion.effort.rawValue, systemImage: "speedometer")
                            .font(.caption)
                            .foregroundColor(suggestion.effort.color)
                    }
                }

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isExpanded.toggle()
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .buttonStyle(.plain)
            }

            if isExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    Text(suggestion.description)
                        .font(.body)

                    Label(suggestion.impact, systemImage: "chart.line.uptrend.xyaxis")
                        .font(.caption)
                        .foregroundColor(.green)

                    HStack {
                        Button("Apply") {
                            // Apply suggestion
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)

                        Button("Learn More") {
                            // Show more info
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .padding(.top, 8)
            }
        }
        .padding()
        .background(Color(NSColor.textBackgroundColor))
        .cornerRadius(8)
    }
}

struct CodeReviewCard: View {
    let review: AIAssistantService.CodeReview

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(review.fileName, systemImage: "doc.text")
                .font(.headline)

            ForEach(review.issues, id: \.line) { issue in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Line \(issue.line)")
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.2))
                            .cornerRadius(4)

                        Spacer()
                    }

                    Text(issue.code)
                        .font(.system(.caption, design: .monospaced))
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(4)

                    Text(issue.issue)
                        .font(.caption)
                        .foregroundColor(.red)

                    Text(issue.suggestion)
                        .font(.caption)
                        .foregroundColor(.green)
                }
                .padding(.vertical, 4)
            }
        }
        .padding()
        .background(Color(NSColor.textBackgroundColor))
        .cornerRadius(8)
    }
}

// ContentUnavailableView for macOS
struct ContentUnavailableView<Label: View, Description: View, Actions: View>: View {
    let label: () -> Label
    let description: () -> Description
    let actions: () -> Actions

    var body: some View {
        VStack(spacing: 16) {
            label()
                .font(.headline)
                .foregroundColor(.secondary)

            description()
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            actions()
        }
        .padding()
    }
}
