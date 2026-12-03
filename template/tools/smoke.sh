#!/usr/bin/env bash
# Smoke test against a deployed environment. Prints markdown; exit 1 on any failure.
# Usage: tools/smoke.sh <base-url>
# Replace the checks with the app's real happy path (one request per user-facing feature).
set -uo pipefail
url="${1:?usage: smoke.sh <base-url>}"
failed=0

check() {  # check <name> <path> <expected-status>
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 300 "$url$2")
  if [ "$code" = "$3" ]; then echo "- ✅ $1 ($2 → $code)"; else echo "- ❌ $1 ($2 → $code, expected $3)"; failed=1; fi
}

check "health" "/health" 200
exit $failed
