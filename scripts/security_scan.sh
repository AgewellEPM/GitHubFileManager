#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "Running static security checks in $ROOT_DIR"

EXIT=0

scan() {
  local pattern="$1"; shift
  local desc="$1"; shift
  local results
  if results=$(rg -n "$pattern" "$ROOT_DIR" --glob '!**/.build/**' --glob '!**/.swiftpm/**' --glob '!**/node_modules/**' --glob '!**/*.app/**' -S); then
    if [[ -n "$results" ]]; then
      echo "[FAIL] $desc"
      echo "$results"
      EXIT=1
    else
      echo "[OK] $desc"
    fi
  else
    echo "[OK] $desc"
  fi
}

scan "clientSecret\s*=\s*\"[A-Za-z0-9_\-]+\"" "No hardcoded client secrets"
scan "UserDefaults\.standard\.set\(.*access_token" "No access tokens stored in UserDefaults"
scan "print\(.*access token" "No token mentions in logs"
scan "fatalError\(\"GITHUB_CLIENT_SECRET environment variable not set\"\)" "Reminder: env var is required"

if [[ $EXIT -eq 0 ]]; then
  echo "All checks passed."
else
  echo "Security scan found issues."
fi

exit $EXIT

