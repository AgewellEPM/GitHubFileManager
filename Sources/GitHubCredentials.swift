import Foundation

// GitHub OAuth Credentials
// SECURITY: Never hardcode credentials in source code
struct GitHubCredentials {
    // Hub Project Manager OAuth App
    // Client ID should be loaded from environment or secure configuration
    static var clientID: String {
        // Try environment variable first
        if let envClientID = Foundation.ProcessInfo.processInfo.environment["GITHUB_CLIENT_ID"], !envClientID.isEmpty {
            return envClientID
        }

        // Try from UserDefaults (can be set via CLI)
        if let storedClientID = UserDefaults.standard.string(forKey: "GitHubClientID"), !storedClientID.isEmpty {
            return storedClientID
        }

        // SECURITY: No hardcoded credentials in any build configuration
        // Users must configure their own GitHub OAuth app
        #if DEBUG
        // Development mode: Check for environment variable or fail gracefully
        // DEBUG: print("⚠️ GitHub Client ID not configured. Set GITHUB_CLIENT_ID environment variable.")
        // DEBUG: print("   Example: export GITHUB_CLIENT_ID='your_client_id'")
        // DEBUG: print("   Or run: defaults write com.githubfilemanager GitHubClientID 'your_client_id'")
        return "" // Return empty string to allow app to show setup instructions
        #else
        // Production mode: Fail gracefully instead of crashing
        // Keep running so the app can display setup instructions
        // DEBUG: print("⚠️ GitHub Client ID not configured (production). Some features will be disabled until configured.")
        // DEBUG: print("   Set GITHUB_CLIENT_ID env var or run:")
        // DEBUG: print("   defaults write com.githubfilemanager GitHubClientID 'your_client_id'")
        return ""
        #endif
    }

    // Client Secret for Hub Project Manager (not needed for Personal Access Token auth)
    static var clientSecret: String {
        // Since we're using Personal Access Tokens, we don't need the OAuth client secret
        return "not_needed_for_pat_auth"
    }

    // Redirect URI - Uses custom URL scheme for security
    // SECURITY: Custom URI scheme instead of localhost HTTP to prevent MITM attacks
    static let redirectURI = "githubfilemanager://auth"

    // Deprecated: Localhost redirect (insecure HTTP)
    // Keep for backward compatibility but prefer custom URI scheme
    @available(*, deprecated, message: "Use redirectURI instead - custom scheme is more secure")
    static let localhostRedirectURI = "http://localhost:8080/callback"
}

/*
INSTRUCTIONS TO SET UP GITHUB OAUTH APP:

1. Go to: https://github.com/settings/applications/new

2. Fill in:
   - Application name: GitHub File Manager
   - Homepage URL: https://your-company-website.com
   - Authorization callback URL: githubfilemanager://auth

3. Click "Register application"

4. Copy the Client ID

5. Configure the Client ID (choose one method):

   Option A - Environment Variable (recommended for development):
   export GITHUB_CLIENT_ID='your_client_id_here'

   Option B - UserDefaults (persistent):
   defaults write com.agewellepm.githubfilemanager GitHubClientID 'your_client_id_here'

   Option C - Xcode Scheme (for development):
   Edit Scheme → Run → Arguments → Environment Variables
   Add: GITHUB_CLIENT_ID = your_client_id_here

6. Build and run:
   swift build --configuration release
   ./.build/release/GitHubFileManager

SECURITY NOTES:
- Never hardcode credentials in source code
- Use custom URI scheme (githubfilemanager://auth) not localhost HTTP
- Store tokens in Keychain, never in UserDefaults
- Enable App Sandbox and Hardened Runtime for production
*/
