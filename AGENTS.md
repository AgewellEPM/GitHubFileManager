# Repository Guidelines

## Project Structure & Module Organization
- `Sources/`: Main Swift executable target (`GitHubFileManager`) for macOS 13+. Key modules include `GitHubService`, `GitHubServiceManager`, `MenuBarManager`, `CLIInterface`, and SwiftUI views (`NNGMainView`, repository list/detail).
- Config: `Info.plist`, `GitHubFileManager.entitlements`.
- Scripts: `build-app.sh`, `create-app-bundle.sh`, `run_security_tests.sh`.
- Docs: `README.md`, `SECURITY.md`, `configure-github-oauth.md`.
- Note: `AISecurityEngine.swift` and `ZeroTrustArchitecture.swift` are excluded from the build (see `Package.swift`).

## Build, Test, and Development Commands
- Build (debug): `swift build` — compiles the executable target.
- Run (debug): `swift run GitHubFileManager` — launches the app/CLI.
- Create app bundle: `./create-app-bundle.sh` — produces `.app` in `GitHubFileManager.app/`.
- Release bundle: `./build-app.sh` — builds a distributable macOS app.
- Security checks: `./run_security_tests.sh` — runs basic launch and hardening checks.

## Coding Style & Naming Conventions
- Swift 5.7+, 4‑space indentation, no tabs. Follow Swift API Design Guidelines.
- Types `UpperCamelCase`; methods/vars `lowerCamelCase`.
- UI views end with `View`; services/managers end with `Service`/`Manager`.
- Avoid `force unwrap`/`try!`; use `guard`/`if let` and propagate errors via `Result`/completion.
- Network on background queues; UI updates on main thread.

## Testing Guidelines
- Add tests under `Tests/GitHubFileManagerTests/` when introducing new logic (e.g., path validation, JSON decoding).
- Manual smoke test: set OAuth, run app, authenticate, fetch repositories.
- Run `./run_security_tests.sh` before PRs to catch regressions.

## Commit & Pull Request Guidelines
- Small, focused changes with descriptive titles and clear commit messages.
- Suggested prefixes: `[UI]`, `[API]`, `[Security]`, `[Build]`, `[Docs]`.
- PRs must include: summary, linked issues, test steps, and screenshots/GIFs for UI changes.

## Security & Configuration Tips
- Do not hardcode secrets. Configure OAuth Client ID via:
  - `export GITHUB_CLIENT_ID='your_client_id'` (development), or
  - `defaults write com.githubfilemanager GitHubClientID 'your_client_id'` (replace with your bundle ID).
- OAuth redirect: `githubfilemanager://auth` (configure in your GitHub OAuth app).
- Tokens are stored in Keychain; do not include secrets in logs, issues, or PRs.

## Agent-Specific Instructions
- Keep patches minimal and aligned with existing structure.
- Do not modify files excluded in `Package.swift` unless asked.
- Update docs when adding commands, flags, or configuration.
