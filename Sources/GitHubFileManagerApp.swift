
import SwiftUI
import ServiceManagement
import UserNotifications
// Temporarily disabled Sparkle to fix text field focus issues
// import Sparkle

@main
struct GitHubFileManagerApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var gitHubService = GitHubServiceManager()
    @StateObject private var homeProtection = HomeDirectoryProtection.shared
    @StateObject private var autoUploader = AutoProjectUploader.shared
    // @StateObject private var sparkleUpdater = SparkleUpdaterManager.shared

    // Track if running in CLI mode
    private static var isCLIMode = false

    init() {
        // Check if running in CLI mode BEFORE StateObject initialization
        if CommandLine.arguments.count > 1 {
            GitHubFileManagerApp.isCLIMode = true
            // Handle CLI and exit immediately
            CLIInterface.shared.handleCLIArguments()
            // This line won't be reached as CLIInterface calls exit()
        }

        // GUI mode - continue with normal setup
        // Setup menu bar on launch
        MenuBarManager.shared.setupMenuBar()

        // Initialize Sparkle auto-updater
        // DEBUG: print("🔄 Initializing Sparkle auto-update system...")
        // Sparkle is initialized via @StateObject

        // Enable auto-launch at login
        enableLaunchAtLogin()

        // Background services disabled by default - user can enable from settings
        // AutoProjectUploader.shared.startMonitoring()
        // BuildCommitMonitor.shared.startMonitoring()
        // DEBUG: print("ℹ️ Background monitoring disabled by default (enable in settings)")

        // Auto-install build wrappers on first launch
        autoInstallBuildWrappers()

        // Check for home directory git repo on launch
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            Task { @MainActor in
                HomeDirectoryProtection.shared.showHomeDirectoryWarning()
            }
        }
    }

    private func autoInstallBuildWrappers() {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        let binDir = homeDir.appendingPathComponent("bin")
        let xcodebuildWrapper = binDir.appendingPathComponent("xcodebuild-autocommit")

        // Check if already installed
        if FileManager.default.fileExists(atPath: xcodebuildWrapper.path) {
            // DEBUG: print("✅ Build wrappers already installed")
            return
        }

        // Auto-install
        // DEBUG: print("🔧 Auto-installing build wrappers...")
        do {
            try BuildHooks.shared.installWrappers()
            // DEBUG: print("✅ Build wrappers auto-installed successfully!")

            // Show welcome notification
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                Self.showNotification(
                    title: "🎉 Auto-Commit Ready!",
                    message: """
                    Build wrappers installed automatically.
                    Your builds will now auto-commit on success!

                    Use: xcodebuild-autocommit or swift-build-autocommit
                    """
                )
            }
        } catch {
            // DEBUG: print("⚠️ Failed to auto-install wrappers: \(error)")
        }
    }

    private func enableLaunchAtLogin() {
        // Only available on macOS 13+
        if #available(macOS 13.0, *) {
            if SMAppService.mainApp.status != .enabled {
                do {
                    try SMAppService.mainApp.register()
                    // DEBUG: print("✅ Enabled launch at login")
                } catch {
                    // DEBUG: print("⚠️ Could not enable launch at login: \(error.localizedDescription)")
                }
            }
        } else {
            // For macOS 12, use LSSharedFileList (legacy method)
            createLaunchAgentPlist()
        }
    }

    private func createLaunchAgentPlist() {
        let appPath = Bundle.main.bundlePath
        let launchAgentsPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents")
        let plistPath = launchAgentsPath.appendingPathComponent("com.agewellepm.githubfilemanager.plist")

        // Create LaunchAgents directory if it doesn't exist
        try? FileManager.default.createDirectory(at: launchAgentsPath, withIntermediateDirectories: true)

        let plistContent = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>Label</key>
            <string>com.agewellepm.githubfilemanager</string>
            <key>ProgramArguments</key>
            <array>
                <string>\(appPath)/Contents/MacOS/GitHubFileManager</string>
            </array>
            <key>RunAtLoad</key>
            <true/>
            <key>KeepAlive</key>
            <false/>
        </dict>
        </plist>
        """

        do {
            try plistContent.write(to: plistPath, atomically: true, encoding: .utf8)
            // DEBUG: print("✅ Created launch agent at: \(plistPath.path)")
        } catch {
            // DEBUG: print("⚠️ Could not create launch agent: \(error.localizedDescription)")
        }
    }

    var body: some Scene {
        WindowGroup {
            NNGMainView()
                .environmentObject(appState)
                .environmentObject(gitHubService)
                .frame(minWidth: 1200, minHeight: 800)
                .onOpenURL { url in
                    handleOAuthCallback(url: url)
                }
                .onAppear {
                    // Force clear any stuck loading states immediately
                    appState.isLoading = false
                    appState.loadingMessage = ""
                    appState.errorMessage = nil
                    appState.successMessage = nil

                    appState.resetNavigation()
                    setupNotifications()
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1400, height: 900)
    }

    private func setupNotifications() {
        // Listen for menu bar actions
        NotificationCenter.default.addObserver(forName: Notification.Name("ShowMainWindow"), object: nil, queue: .main) { _ in
            NSApp.activate(ignoringOtherApps: true)
            // Show or create main window
            if let window = NSApp.windows.first {
                window.makeKeyAndOrderFront(nil)
            }
        }

        NotificationCenter.default.addObserver(forName: Notification.Name("NavigateToSettings"), object: nil, queue: .main) { _ in
            self.appState.navigateTo(.settings, title: "Settings")
        }
    }

    private func handleOAuthCallback(url: URL) {
        guard let scheme = url.scheme, scheme == "githubfilemanager" else { return }
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return }

        if let code = components.queryItems?.first(where: { $0.name == "code" })?.value {
            appState.setLoading("Authenticating with GitHub...")
            appState.navigateTo(.connecting, title: "Connecting")

            gitHubService.exchangeCodeForToken(code: code) { success in
                DispatchQueue.main.async {
                    // DEBUG: print("🔐 Token exchange result: \(success)")
                    if success {
                        // Fetch repositories immediately after authentication
                        appState.setLoading("Loading repositories...")
                        // DEBUG: print("📡 Fetching repositories...")
                        gitHubService.fetchRepositories { reposSuccess in
                            DispatchQueue.main.async {
                                // DEBUG: print("📦 Repository fetch result: \(reposSuccess)")
                                if reposSuccess {
                                    appState.setSuccess("Loaded \(gitHubService.repositories.count) repositories")
                                    appState.navigateTo(.repositoryList, title: "Repositories")
                                } else {
                                    appState.setError("Connected to GitHub but failed to load repositories")
                                    appState.navigateTo(.welcome, title: "Welcome")
                                }
                            }
                        }
                    } else {
                        appState.setError("Failed to authenticate with GitHub")
                        appState.navigateTo(.welcome, title: "Welcome")
                    }
                }
            }
        } else if let error = components.queryItems?.first(where: { $0.name == "error" })?.value {
            appState.setError("Authentication failed: \(error)")
        }
    }

    // MARK: - Notification Helper

    /// Modern notification helper using UserNotifications framework
    private static func showNotification(title: String, message: String) {
        let center = UNUserNotificationCenter.current()

        // Request permission
        center.requestAuthorization(options: [.alert, .sound]) { granted, error in
            guard granted else { return }

            // Create notification content
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = message
            content.sound = .default

            // Create trigger (immediately)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)

            // Create request
            let request = UNNotificationRequest(
                identifier: UUID().uuidString,
                content: content,
                trigger: trigger
            )

            // Schedule notification
            center.add(request)
        }
    }
}
