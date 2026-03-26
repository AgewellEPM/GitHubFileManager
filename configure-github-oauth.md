# GitHub OAuth App Configuration

To fix the OAuth connection issues, you need to configure the GitHub OAuth app properly:

## Steps:

1. **Go to GitHub Developer Settings:**
   - Visit: https://github.com/settings/developers
   - Click on "OAuth Apps"
   - Find the app with Client ID: `Ov23liFga6gV7vTKuLn0`

2. **Configure the OAuth App:**
   - **Application name:** GitHub Project Manager
   - **Homepage URL:** `https://github.com/your-username/GitHubFileManager` (or any valid URL)
   - **Authorization callback URL:**
     ```
     http://localhost:8080/callback
     ```

3. **Alternative Setup (if you want custom URL scheme):**
   - You can also add: `githubfilemanager://auth`
   - But localhost is more reliable for desktop apps

## Current Configuration:
- **Client ID:** `Ov23liFga6gV7vTKuLn0`
- **Redirect URI (Primary):** `http://localhost:8080/callback`
- **Redirect URI (Fallback):** `githubfilemanager://auth`

Important: Do NOT hardcode your Client Secret in the app. Set it via environment variable before running:

```bash
export GITHUB_CLIENT_SECRET="<your_client_secret>"
```

## The App Will:
1. First try the custom URL scheme (`githubfilemanager://auth`)
2. If that fails after 5 seconds, automatically fall back to localhost
3. Start a local server on port 8080 to capture the OAuth callback
4. Show a success page and automatically close the browser

This dual approach ensures maximum compatibility across different macOS versions and security settings.

## Test the Setup:
After configuring the OAuth app, build and run:
```bash
./build-app.sh
open GitHubFileManager.app
```

The OAuth flow should now work properly and connect to your GitHub repositories!
