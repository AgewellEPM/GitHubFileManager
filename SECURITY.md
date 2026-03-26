# Security Overview

This app follows security best practices for GitHub OAuth on macOS.

Key protections:
- No hardcoded client secrets. `GITHUB_CLIENT_SECRET` must be set in the environment.
- Access tokens stored in macOS Keychain via `SecureTokenManager` (never in UserDefaults).
- Sensitive logs removed and token/raw responses are not printed.
- Input validation for repository names, usernames, repo full name, and content paths.
- URL path/query components percent-encoded before requests.

Build requirement:
- Export `GITHUB_CLIENT_SECRET` before running `./build-app.sh`.

Developer checks:
- Run `bash scripts/security_scan.sh` to scan for common mistakes (hardcoded secrets, token logging, etc.).

Operational guidance:
- Rotate OAuth client secrets if exposed and revoke compromised tokens.
- Prefer environment variables or CI secret stores for local development.

