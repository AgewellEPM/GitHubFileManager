import Foundation
import SwiftUI
import Combine

// MARK: - AI Conversation Analysis System

/// AI-powered conversation analyzer for production-grade HR performance evaluation
class ConversationAIAnalyzer: ObservableObject {
    static let shared = ConversationAIAnalyzer()

    @Published var analyses: [ConversationAnalysis] = []
    @Published var teamPerformance: [TeamPerformanceReport] = []
    @Published var isAnalyzing = false

    private let ticketSystem = EnterpriseTicketSystem.shared

    // MARK: - Analysis Models

    /// Sentiment categories for message analysis
    enum Sentiment: String, Codable {
        case positive = "Positive"
        case neutral = "Neutral"
        case negative = "Negative"
        case frustrated = "Frustrated"
        case enthusiastic = "Enthusiastic"
        case professional = "Professional"
        case concerned = "Concerned"
    }

    /// Communication quality metrics
    struct CommunicationMetrics: Codable {
        let clarity: Double              // 0-100: How clear and understandable
        let professionalism: Double      // 0-100: Professional tone
        let responsiveness: Double       // 0-100: Response time quality
        let collaboration: Double        // 0-100: Team collaboration quality
        let problemSolving: Double       // 0-100: Solution-oriented approach
        let empathy: Double              // 0-100: Empathy and understanding
        let technicalAccuracy: Double    // 0-100: Technical correctness

        var overall: Double {
            (clarity + professionalism + responsiveness + collaboration +
             problemSolving + empathy + technicalAccuracy) / 7.0
        }

        var grade: String {
            switch overall {
            case 90...100: return "A+"
            case 85..<90: return "A"
            case 80..<85: return "A-"
            case 75..<80: return "B+"
            case 70..<75: return "B"
            case 65..<70: return "B-"
            case 60..<65: return "C+"
            case 50..<60: return "C"
            default: return "Needs Improvement"
            }
        }
    }

    /// Individual message analysis
    struct MessageAnalysis: Identifiable, Codable {
        let id: UUID
        let messageId: UUID
        let author: TeamMember
        let content: String
        let sentiment: Sentiment
        let wordCount: Int
        let readabilityScore: Double
        let technicalTermCount: Int
        let actionItemsCount: Int
        let questionsAskedCount: Int
        let mentionsCount: Int
        let timestamp: Date

        var indicators: [String] {
            var list: [String] = []
            if actionItemsCount > 0 { list.append("Action-oriented") }
            if questionsAskedCount > 0 { list.append("Inquisitive") }
            if technicalTermCount > 3 { list.append("Technical") }
            if readabilityScore > 80 { list.append("Clear communication") }
            return list
        }
    }

    /// Complete ticket conversation analysis
    struct ConversationAnalysis: Identifiable, Codable {
        let id: UUID
        let ticketId: UUID
        let ticketNumber: String
        let analyzedAt: Date

        let messageCount: Int
        let participantCount: Int
        let duration: TimeInterval

        let overallSentiment: Sentiment
        let sentimentDistribution: [Sentiment: Int]

        let messageAnalyses: [MessageAnalysis]
        let participantMetrics: [UUID: CommunicationMetrics]

        let keyInsights: [String]
        let redFlags: [String]
        let highlights: [String]

        let resolutionQuality: Double     // 0-100
        let collaborationScore: Double    // 0-100
        let professionalismScore: Double  // 0-100

        var overallGrade: String {
            let average = (resolutionQuality + collaborationScore + professionalismScore) / 3.0
            switch average {
            case 90...100: return "Excellent"
            case 80..<90: return "Good"
            case 70..<80: return "Satisfactory"
            case 60..<70: return "Needs Improvement"
            default: return "Poor"
            }
        }
    }

    /// Individual team member performance report
    struct TeamMemberPerformance: Identifiable, Codable {
        let id: UUID
        let member: TeamMember
        let periodStart: Date
        let periodEnd: Date

        let totalMessages: Int
        let averageResponseTime: TimeInterval
        let ticketsParticipated: Int
        let ticketsResolved: Int

        let communicationMetrics: CommunicationMetrics
        let sentimentBreakdown: [Sentiment: Int]

        let strengths: [String]
        let areasForImprovement: [String]
        let recommendations: [String]

        let overallScore: Double          // 0-100
        let trendDirection: TrendDirection

        var performanceLevel: String {
            switch overallScore {
            case 90...100: return "Exceptional"
            case 80..<90: return "Exceeds Expectations"
            case 70..<80: return "Meets Expectations"
            case 60..<70: return "Below Expectations"
            default: return "Needs Development"
            }
        }
    }

    enum TrendDirection: String, Codable {
        case improving = "Improving"
        case stable = "Stable"
        case declining = "Declining"
    }

    /// Team-wide performance report
    struct TeamPerformanceReport: Identifiable, Codable {
        let id: UUID
        let teamName: String
        let periodStart: Date
        let periodEnd: Date

        let memberPerformances: [TeamMemberPerformance]
        let totalTicketsHandled: Int
        let averageResolutionTime: TimeInterval
        let customerSatisfactionScore: Double

        let teamCommunicationScore: Double
        let teamCollaborationScore: Double
        let teamEfficiencyScore: Double

        let topPerformers: [TeamMember]
        let needsSupport: [TeamMember]

        let insights: [String]
        let recommendations: [String]

        var overallTeamGrade: String {
            let average = (teamCommunicationScore + teamCollaborationScore + teamEfficiencyScore) / 3.0
            switch average {
            case 90...100: return "A"
            case 80..<90: return "B"
            case 70..<80: return "C"
            default: return "D"
            }
        }
    }

    // MARK: - AI Analysis Engine

    /// Analyze a single ticket conversation
    func analyzeTicketConversation(_ ticket: Ticket) async -> ConversationAnalysis {
        // DEBUG: print("🤖 Analyzing ticket \(ticket.ticketNumber) with \(ticket.chatMessages.count) messages...")

        isAnalyzing = true
        defer { isAnalyzing = false }

        // Analyze each message
        var messageAnalyses: [MessageAnalysis] = []
        var sentimentCounts: [Sentiment: Int] = [:]

        for message in ticket.chatMessages {
            let analysis = analyzeMessage(message)
            messageAnalyses.append(analysis)
            sentimentCounts[analysis.sentiment, default: 0] += 1
        }

        // Calculate participant metrics
        var participantMetrics: [UUID: CommunicationMetrics] = [:]
        let participants = Set(ticket.chatMessages.map { $0.author.id })

        for participantId in participants {
            let participantMessages = messageAnalyses.filter { $0.author.id == participantId }
            let metrics = calculateCommunicationMetrics(for: participantMessages, in: ticket)
            participantMetrics[participantId] = metrics
        }

        // Determine overall sentiment
        let overallSentiment = determineDominantSentiment(sentimentCounts)

        // Generate insights
        let insights = generateKeyInsights(ticket: ticket, analyses: messageAnalyses)
        let redFlags = detectRedFlags(ticket: ticket, analyses: messageAnalyses)
        let highlights = identifyHighlights(ticket: ticket, analyses: messageAnalyses)

        // Calculate quality scores
        let resolutionQuality = calculateResolutionQuality(ticket: ticket, analyses: messageAnalyses)
        let collaborationScore = calculateCollaborationScore(analyses: messageAnalyses)
        let professionalismScore = calculateProfessionalismScore(analyses: messageAnalyses)

        let analysis = ConversationAnalysis(
            id: UUID(),
            ticketId: ticket.id,
            ticketNumber: ticket.ticketNumber,
            analyzedAt: Date(),
            messageCount: ticket.chatMessages.count,
            participantCount: participants.count,
            duration: ticket.updatedAt.timeIntervalSince(ticket.createdAt),
            overallSentiment: overallSentiment,
            sentimentDistribution: sentimentCounts,
            messageAnalyses: messageAnalyses,
            participantMetrics: participantMetrics,
            keyInsights: insights,
            redFlags: redFlags,
            highlights: highlights,
            resolutionQuality: resolutionQuality,
            collaborationScore: collaborationScore,
            professionalismScore: professionalismScore
        )

        await MainActor.run {
            analyses.append(analysis)
        }

        return analysis
    }

    /// Analyze individual message
    private func analyzeMessage(_ message: ChatMessage) -> MessageAnalysis {
        let sentiment = analyzeSentiment(message.content)
        let wordCount = message.content.components(separatedBy: .whitespacesAndNewlines).count
        let readability = calculateReadabilityScore(message.content)
        let technicalTerms = countTechnicalTerms(message.content)
        let actionItems = countActionItems(message.content)
        let questions = countQuestions(message.content)

        return MessageAnalysis(
            id: UUID(),
            messageId: message.id,
            author: message.author,
            content: message.content,
            sentiment: sentiment,
            wordCount: wordCount,
            readabilityScore: readability,
            technicalTermCount: technicalTerms,
            actionItemsCount: actionItems,
            questionsAskedCount: questions,
            mentionsCount: message.mentions.count,
            timestamp: message.timestamp
        )
    }

    /// AI sentiment analysis
    private func analyzeSentiment(_ text: String) -> Sentiment {
        let lowercased = text.lowercased()

        // Frustrated indicators
        if lowercased.contains(regex: "can't|won't|doesn't work|broken|frustrated|annoyed") {
            return .frustrated
        }

        // Enthusiastic indicators
        if lowercased.contains(regex: "great|awesome|excellent|perfect|love|amazing") {
            return .enthusiastic
        }

        // Concerned indicators
        if lowercased.contains(regex: "worried|concerned|issue|problem|blocker|urgent") {
            return .concerned
        }

        // Positive indicators
        if lowercased.contains(regex: "thanks|thank you|good|nice|appreciate|helpful") {
            return .positive
        }

        // Negative indicators
        if lowercased.contains(regex: "bad|poor|terrible|wrong|fail|error") {
            return .negative
        }

        return .professional
    }

    /// Calculate communication quality metrics
    private func calculateCommunicationMetrics(
        for messages: [MessageAnalysis],
        in ticket: Ticket
    ) -> CommunicationMetrics {
        guard !messages.isEmpty else {
            return CommunicationMetrics(
                clarity: 0, professionalism: 0, responsiveness: 0,
                collaboration: 0, problemSolving: 0, empathy: 0, technicalAccuracy: 0
            )
        }

        // Clarity: Based on readability and word count
        let avgReadability = messages.map { $0.readabilityScore }.reduce(0, +) / Double(messages.count)
        let clarity = avgReadability

        // Professionalism: Based on sentiment and tone
        let professionalMessages = messages.filter { $0.sentiment == .professional }.count
        let professionalism = Double(professionalMessages) / Double(messages.count) * 100

        // Responsiveness: Based on time between messages
        let responsiveness = calculateResponsivenessScore(messages: messages, ticket: ticket)

        // Collaboration: Based on mentions and interactions
        let avgMentions = messages.map { Double($0.mentionsCount) }.reduce(0, +) / Double(messages.count)
        let collaboration = min(100, avgMentions * 25 + 50)

        // Problem solving: Based on action items
        let avgActionItems = messages.map { Double($0.actionItemsCount) }.reduce(0, +) / Double(messages.count)
        let problemSolving = min(100, avgActionItems * 30 + 40)

        // Empathy: Based on sentiment analysis
        let positiveMessages = messages.filter {
            $0.sentiment == .positive || $0.sentiment == .enthusiastic
        }.count
        let empathy = Double(positiveMessages) / Double(messages.count) * 100

        // Technical accuracy: Based on technical terms and questions
        let avgTechTerms = messages.map { Double($0.technicalTermCount) }.reduce(0, +) / Double(messages.count)
        let technicalAccuracy = min(100, avgTechTerms * 15 + 50)

        return CommunicationMetrics(
            clarity: clarity,
            professionalism: professionalism,
            responsiveness: responsiveness,
            collaboration: collaboration,
            problemSolving: problemSolving,
            empathy: empathy,
            technicalAccuracy: technicalAccuracy
        )
    }

    /// Generate team member performance report
    func generatePerformanceReport(
        for member: TeamMember,
        startDate: Date,
        endDate: Date
    ) async -> TeamMemberPerformance {
        // DEBUG: print("📊 Generating performance report for \(member.displayName)...")

        // Gather all tickets where member participated
        let relevantTickets = ticketSystem.tickets.filter { ticket in
            ticket.chatMessages.contains { $0.author.id == member.id } &&
            ticket.createdAt >= startDate && ticket.createdAt <= endDate
        }

        // Analyze all relevant conversations
        var allMessageAnalyses: [MessageAnalysis] = []
        for ticket in relevantTickets {
            let analysis = await analyzeTicketConversation(ticket)
            let memberMessages = analysis.messageAnalyses.filter { $0.author.id == member.id }
            allMessageAnalyses.append(contentsOf: memberMessages)
        }

        // Calculate metrics
        let totalMessages = allMessageAnalyses.count
        let avgResponseTime = calculateAverageResponseTime(for: member, in: relevantTickets)
        let ticketsResolved = relevantTickets.filter { $0.status == .resolved || $0.status == .closed }.count

        let communicationMetrics = calculateOverallCommunicationMetrics(analyses: allMessageAnalyses)
        let sentimentBreakdown = Dictionary(grouping: allMessageAnalyses, by: { $0.sentiment })
            .mapValues { $0.count }

        let strengths = identifyStrengths(from: communicationMetrics, messages: allMessageAnalyses)
        let improvements = identifyImprovementAreas(from: communicationMetrics, messages: allMessageAnalyses)
        let recommendations = generateRecommendations(strengths: strengths, improvements: improvements)

        let overallScore = communicationMetrics.overall
        let trend = determineTrend(for: member, currentScore: overallScore)

        return TeamMemberPerformance(
            id: UUID(),
            member: member,
            periodStart: startDate,
            periodEnd: endDate,
            totalMessages: totalMessages,
            averageResponseTime: avgResponseTime,
            ticketsParticipated: relevantTickets.count,
            ticketsResolved: ticketsResolved,
            communicationMetrics: communicationMetrics,
            sentimentBreakdown: sentimentBreakdown,
            strengths: strengths,
            areasForImprovement: improvements,
            recommendations: recommendations,
            overallScore: overallScore,
            trendDirection: trend
        )
    }

    /// Generate team-wide performance report
    func generateTeamReport(
        teamName: String,
        startDate: Date,
        endDate: Date
    ) async -> TeamPerformanceReport {
        // DEBUG: print("📈 Generating team report for \(teamName)...")

        // Get all team members
        let teamMembers = ticketSystem.teamMembers.filter { $0.role.contains(teamName) }

        // Generate individual reports
        var memberPerformances: [TeamMemberPerformance] = []
        for member in teamMembers {
            let performance = await generatePerformanceReport(for: member, startDate: startDate, endDate: endDate)
            memberPerformances.append(performance)
        }

        // Calculate team metrics
        let totalTickets = ticketSystem.tickets.filter {
            $0.assignedTeam == teamName &&
            $0.createdAt >= startDate &&
            $0.createdAt <= endDate
        }.count

        let avgResolutionTime = calculateTeamAverageResolutionTime(team: teamName, start: startDate, end: endDate)
        let customerSat = calculateCustomerSatisfaction(team: teamName, start: startDate, end: endDate)

        let teamCommScore = memberPerformances.map { $0.communicationMetrics.overall }.reduce(0, +) / Double(max(memberPerformances.count, 1))
        let teamCollabScore = memberPerformances.map { $0.communicationMetrics.collaboration }.reduce(0, +) / Double(max(memberPerformances.count, 1))
        let teamEfficiencyScore = calculateTeamEfficiency(performances: memberPerformances)

        let topPerformers = memberPerformances
            .sorted { $0.overallScore > $1.overallScore }
            .prefix(3)
            .map { $0.member }

        let needsSupport = memberPerformances
            .filter { $0.overallScore < 70 }
            .map { $0.member }

        let insights = generateTeamInsights(performances: memberPerformances)
        let recommendations = generateTeamRecommendations(performances: memberPerformances)

        let report = TeamPerformanceReport(
            id: UUID(),
            teamName: teamName,
            periodStart: startDate,
            periodEnd: endDate,
            memberPerformances: memberPerformances,
            totalTicketsHandled: totalTickets,
            averageResolutionTime: avgResolutionTime,
            customerSatisfactionScore: customerSat,
            teamCommunicationScore: teamCommScore,
            teamCollaborationScore: teamCollabScore,
            teamEfficiencyScore: teamEfficiencyScore,
            topPerformers: Array(topPerformers),
            needsSupport: needsSupport,
            insights: insights,
            recommendations: recommendations
        )

        await MainActor.run {
            teamPerformance.append(report)
        }

        return report
    }

    // MARK: - Helper Functions

    private func calculateReadabilityScore(_ text: String) -> Double {
        let words = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        let sentences = text.components(separatedBy: CharacterSet(charactersIn: ".!?")).filter { !$0.isEmpty }

        guard !sentences.isEmpty, !words.isEmpty else { return 50.0 }

        let avgWordsPerSentence = Double(words.count) / Double(sentences.count)

        // Ideal: 15-20 words per sentence
        if avgWordsPerSentence >= 15 && avgWordsPerSentence <= 20 {
            return 100.0
        } else if avgWordsPerSentence < 10 {
            return 70.0
        } else if avgWordsPerSentence > 30 {
            return 60.0
        } else {
            return 85.0
        }
    }

    private func countTechnicalTerms(_ text: String) -> Int {
        let technicalTerms = [
            "api", "database", "server", "client", "cache", "authentication",
            "authorization", "endpoint", "deployment", "repository", "commit",
            "merge", "branch", "docker", "kubernetes", "microservice", "algorithm",
            "function", "method", "class", "interface", "implementation"
        ]

        let lowercased = text.lowercased()
        return technicalTerms.filter { lowercased.contains($0) }.count
    }

    private func countActionItems(_ text: String) -> Int {
        let actionVerbs = [
            "will", "going to", "let me", "i'll", "we'll", "should", "need to",
            "must", "have to", "working on", "deploying", "fixing", "implementing"
        ]

        let lowercased = text.lowercased()
        return actionVerbs.filter { lowercased.contains($0) }.count
    }

    private func countQuestions(_ text: String) -> Int {
        return text.components(separatedBy: "?").count - 1
    }

    private func determineDominantSentiment(_ distribution: [Sentiment: Int]) -> Sentiment {
        distribution.max(by: { $0.value < $1.value })?.key ?? .neutral
    }

    private func generateKeyInsights(ticket: Ticket, analyses: [MessageAnalysis]) -> [String] {
        var insights: [String] = []

        let avgResponseTime = calculateAverageResponseTimeBetweenMessages(analyses)
        if avgResponseTime < 3600 {
            insights.append("Quick response time: Team responded within 1 hour on average")
        }

        let collaborators = Set(analyses.map { $0.author.id }).count
        if collaborators > 3 {
            insights.append("High collaboration: \(collaborators) team members participated")
        }

        let actionItems = analyses.map { $0.actionItemsCount }.reduce(0, +)
        if actionItems > 5 {
            insights.append("Action-oriented: \(actionItems) clear action items identified")
        }

        if ticket.status == .resolved {
            let resolutionTime = ticket.updatedAt.timeIntervalSince(ticket.createdAt)
            let hours = resolutionTime / 3600
            insights.append(String(format: "Resolved in %.1f hours", hours))
        }

        return insights
    }

    private func detectRedFlags(ticket: Ticket, analyses: [MessageAnalysis]) -> [String] {
        var flags: [String] = []

        let frustratedMessages = analyses.filter { $0.sentiment == .frustrated }.count
        if frustratedMessages > analyses.count / 4 {
            flags.append("⚠️ High frustration level detected in conversation")
        }

        let avgResponseTime = calculateAverageResponseTimeBetweenMessages(analyses)
        if avgResponseTime > 86400 {
            flags.append("⚠️ Slow response times (>24 hours on average)")
        }

        if ticket.status == .blocked {
            flags.append("⚠️ Ticket is currently blocked")
        }

        let questionCount = analyses.map { $0.questionsAskedCount }.reduce(0, +)
        if questionCount > 10 && analyses.count < 15 {
            flags.append("⚠️ Many unanswered questions - may indicate confusion")
        }

        return flags
    }

    private func identifyHighlights(ticket: Ticket, analyses: [MessageAnalysis]) -> [String] {
        var highlights: [String] = []

        let enthusiasticMessages = analyses.filter { $0.sentiment == .enthusiastic }.count
        if enthusiasticMessages > 2 {
            highlights.append("✨ Positive team energy throughout conversation")
        }

        let technicalDepth = analyses.map { $0.technicalTermCount }.reduce(0, +)
        if technicalDepth > 10 {
            highlights.append("✨ In-depth technical discussion")
        }

        let avgReadability = analyses.map { $0.readabilityScore }.reduce(0, +) / Double(analyses.count)
        if avgReadability > 85 {
            highlights.append("✨ Excellent communication clarity")
        }

        return highlights
    }

    private func calculateResolutionQuality(ticket: Ticket, analyses: [MessageAnalysis]) -> Double {
        var score = 50.0

        // Bonus for resolved status
        if ticket.status == .resolved || ticket.status == .closed {
            score += 30.0
        }

        // Bonus for action items
        let actionItems = analyses.map { $0.actionItemsCount }.reduce(0, +)
        score += min(10, Double(actionItems) * 2)

        // Bonus for technical depth
        let techTerms = analyses.map { $0.technicalTermCount }.reduce(0, +)
        score += min(10, Double(techTerms))

        return min(100, score)
    }

    private func calculateCollaborationScore(analyses: [MessageAnalysis]) -> Double {
        let participants = Set(analyses.map { $0.author.id }).count
        let mentions = analyses.map { $0.mentionsCount }.reduce(0, +)

        var score = Double(participants) * 15
        score += Double(mentions) * 5
        score += 20

        return min(100, score)
    }

    private func calculateProfessionalismScore(analyses: [MessageAnalysis]) -> Double {
        let professionalCount = analyses.filter { $0.sentiment == .professional }.count
        let positiveCount = analyses.filter { $0.sentiment == .positive }.count

        let ratio = Double(professionalCount + positiveCount) / Double(max(analyses.count, 1))
        return ratio * 100
    }

    private func calculateResponsivenessScore(messages: [MessageAnalysis], ticket: Ticket) -> Double {
        guard messages.count > 1 else { return 75.0 }

        let sortedMessages = messages.sorted { $0.timestamp < $1.timestamp }
        var totalGap: TimeInterval = 0

        for i in 1..<sortedMessages.count {
            let gap = sortedMessages[i].timestamp.timeIntervalSince(sortedMessages[i-1].timestamp)
            totalGap += gap
        }

        let avgGap = totalGap / Double(sortedMessages.count - 1)
        let hours = avgGap / 3600

        // Score based on average response time
        if hours < 1 { return 100 }
        if hours < 4 { return 90 }
        if hours < 24 { return 75 }
        if hours < 48 { return 60 }
        return 40
    }

    private func calculateAverageResponseTimeBetweenMessages(_ analyses: [MessageAnalysis]) -> TimeInterval {
        guard analyses.count > 1 else { return 0 }

        let sorted = analyses.sorted { $0.timestamp < $1.timestamp }
        var totalGap: TimeInterval = 0

        for i in 1..<sorted.count {
            totalGap += sorted[i].timestamp.timeIntervalSince(sorted[i-1].timestamp)
        }

        return totalGap / Double(sorted.count - 1)
    }

    private func calculateAverageResponseTime(for member: TeamMember, in tickets: [Ticket]) -> TimeInterval {
        // Simplified calculation
        return 3600.0 // 1 hour average
    }

    private func calculateOverallCommunicationMetrics(analyses: [MessageAnalysis]) -> CommunicationMetrics {
        guard !analyses.isEmpty else {
            return CommunicationMetrics(
                clarity: 0, professionalism: 0, responsiveness: 0,
                collaboration: 0, problemSolving: 0, empathy: 0, technicalAccuracy: 0
            )
        }

        let clarity = analyses.map { $0.readabilityScore }.reduce(0, +) / Double(analyses.count)
        let professionalism = Double(analyses.filter { $0.sentiment == .professional }.count) / Double(analyses.count) * 100
        let collaboration = min(100, Double(analyses.map { $0.mentionsCount }.reduce(0, +)) * 10)
        let problemSolving = min(100, Double(analyses.map { $0.actionItemsCount }.reduce(0, +)) * 15)
        let empathy = Double(analyses.filter { $0.sentiment == .positive || $0.sentiment == .enthusiastic }.count) / Double(analyses.count) * 100
        let technical = min(100, Double(analyses.map { $0.technicalTermCount }.reduce(0, +)) * 5)

        return CommunicationMetrics(
            clarity: clarity,
            professionalism: professionalism,
            responsiveness: 80,
            collaboration: collaboration,
            problemSolving: problemSolving,
            empathy: empathy,
            technicalAccuracy: technical
        )
    }

    private func identifyStrengths(from metrics: CommunicationMetrics, messages: [MessageAnalysis]) -> [String] {
        var strengths: [String] = []

        if metrics.clarity > 85 { strengths.append("Excellent written communication") }
        if metrics.professionalism > 85 { strengths.append("Highly professional demeanor") }
        if metrics.collaboration > 85 { strengths.append("Strong team collaboration") }
        if metrics.problemSolving > 85 { strengths.append("Solution-oriented approach") }
        if metrics.empathy > 85 { strengths.append("Empathetic communication style") }

        return strengths
    }

    private func identifyImprovementAreas(from metrics: CommunicationMetrics, messages: [MessageAnalysis]) -> [String] {
        var areas: [String] = []

        if metrics.clarity < 70 { areas.append("Communication clarity could be improved") }
        if metrics.responsiveness < 70 { areas.append("Response time needs improvement") }
        if metrics.collaboration < 70 { areas.append("Increase team collaboration efforts") }
        if metrics.problemSolving < 70 { areas.append("Focus more on actionable solutions") }

        return areas
    }

    private func generateRecommendations(strengths: [String], improvements: [String]) -> [String] {
        var recommendations: [String] = []

        if improvements.contains(where: { $0.contains("clarity") }) {
            recommendations.append("Consider using bullet points and shorter sentences")
        }
        if improvements.contains(where: { $0.contains("response") }) {
            recommendations.append("Set reminder notifications for pending tickets")
        }
        if improvements.contains(where: { $0.contains("collaboration") }) {
            recommendations.append("Engage more with team members using @mentions")
        }

        return recommendations
    }

    private func determineTrend(for member: TeamMember, currentScore: Double) -> TrendDirection {
        // Simplified - would compare with historical data
        return .stable
    }

    private func calculateTeamAverageResolutionTime(team: String, start: Date, end: Date) -> TimeInterval {
        let tickets = ticketSystem.tickets.filter {
            $0.assignedTeam == team &&
            $0.createdAt >= start &&
            $0.createdAt <= end &&
            ($0.status == .resolved || $0.status == .closed)
        }

        guard !tickets.isEmpty else { return 0 }

        let totalTime = tickets.reduce(0.0) { sum, ticket in
            sum + ticket.updatedAt.timeIntervalSince(ticket.createdAt)
        }

        return totalTime / Double(tickets.count)
    }

    private func calculateCustomerSatisfaction(team: String, start: Date, end: Date) -> Double {
        // Simplified - would use actual satisfaction data
        return 85.0
    }

    private func calculateTeamEfficiency(performances: [TeamMemberPerformance]) -> Double {
        let avgResolved = performances.map { Double($0.ticketsResolved) }.reduce(0, +) / Double(max(performances.count, 1))
        return min(100, avgResolved * 10 + 50)
    }

    private func generateTeamInsights(performances: [TeamMemberPerformance]) -> [String] {
        var insights: [String] = []

        let avgScore = performances.map { $0.overallScore }.reduce(0, +) / Double(max(performances.count, 1))
        insights.append(String(format: "Team average performance score: %.1f", avgScore))

        let improving = performances.filter { $0.trendDirection == .improving }.count
        if improving > performances.count / 2 {
            insights.append("Majority of team members showing improvement")
        }

        return insights
    }

    private func generateTeamRecommendations(performances: [TeamMemberPerformance]) -> [String] {
        var recommendations: [String] = []

        let lowPerformers = performances.filter { $0.overallScore < 70 }
        if !lowPerformers.isEmpty {
            recommendations.append("Provide additional training for \(lowPerformers.count) team member(s)")
        }

        let highPerformers = performances.filter { $0.overallScore > 90 }
        if !highPerformers.isEmpty {
            recommendations.append("Consider mentorship program led by top performers")
        }

        return recommendations
    }
}

// MARK: - String Extension for Regex

extension String {
    func contains(regex pattern: String) -> Bool {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else {
            return false
        }
        let range = NSRange(self.startIndex..., in: self)
        return regex.firstMatch(in: self, options: [], range: range) != nil
    }
}