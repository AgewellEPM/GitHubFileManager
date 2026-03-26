// swift-tools-version: 5.7
import PackageDescription

let package = Package(
    name: "GitHubFileManager",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "GitHubFileManager",
            targets: ["GitHubFileManager"])
    ],
    dependencies: [
        // No external dependencies for Mac App Store compliance
    ],
    targets: [
        .executableTarget(
            name: "GitHubFileManager",
            dependencies: [
                // No dependencies needed
            ],
            path: "Sources",
            exclude: [
                "AISecurityEngine.swift",
                "ZeroTrustArchitecture.swift"
            ],
            sources: [
                "GitHubFileManagerApp.swift",
                "AppState.swift",
                "Repository.swift",
                "GitHubService.swift",
                "GitHubServiceManager.swift",
                "NNGMainView.swift",
                "NNGRepositoryListView.swift",
                "NNGRepositoryDetailView.swift",
                "ProjectStatus.swift",
                "ProjectDashboardView.swift",
                "ProjectCard.swift",
                "LocalOAuthServer.swift",
                "GitHubCredentials.swift",
                "FileBrowserView.swift",
                "FileViewerSheet.swift",
                "AppLibrarySystem.swift",
                "EnhancedFileBrowser.swift",
                "UICustomizationPanel.swift",
                "AIAssistantPanel.swift",
                "NNGDesignSystem.swift",
                "NNGDesignSystemEnhanced.swift",
                "OnboardingFlow.swift",
                "RefinedAnimationSystem.swift",
                "LibrarySystem.swift",
                "LibraryView.swift",
                "FileTransferAnimation.swift",
                "LibraryDatabase.swift",
                "LibraryDashboardView.swift",
                "GitCommitHistoryView.swift",
                "SecurityValidation.swift",
                "SecureDataStorage.swift",
                "SecurityDashboardView.swift",
                "EnterpriseSecurityView.swift",
                "PullRequestManager.swift",
                "PullRequestView.swift",
                "EnterpriseLicenseManager.swift",
                "AIBuildMonitor.swift",
                "MenuBarManager.swift",
                "AIUploadMatcher.swift",
                "AppBranding.swift",
                "AppIconGenerator.swift",
                "SafetyConfiguration.swift",
                "HomeDirectoryProtection.swift",
                "AutoProjectUploader.swift",
                "SprintBurndownManager.swift",
                "SprintKanbanView.swift",
                "EmotionalAnimations.swift",
                "UploadProgressView.swift",
                "ReadmeView.swift",
                "BuildCommitMonitor.swift",
                "BuildHooks.swift",
                "CLIInterface.swift",
                "SecurityUtilities.swift",
                "EnterpriseTicketSystem.swift",
                "EnterpriseTicketView.swift",
                "SparkleUpdaterManager.swift",
                "TeamIntegrationsManager.swift",
                "IntegrationsView.swift"
            ]
        ),
        .testTarget(
            name: "GitHubFileManagerTests",
            dependencies: ["GitHubFileManager"]
        )
    ]
)
