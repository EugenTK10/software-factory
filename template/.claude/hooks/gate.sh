#!/usr/bin/env bash
# Stop hook: Claude may not finish while `make check` fails on changed work.
# Exit 2 blocks the stop and feeds the failure back to Claude.
# After 3 consecutive blocked stops it lets go, so a stuck agent can report BLOCKED
# instead of looping forever.
set -uo pipefail
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0

base=$(git merge-base HEAD main 2>/dev/null || echo HEAD)
if [ -z "$(git status --porcelain)" ] && [ "$(git rev-parse HEAD)" = "$(git rev-parse "$base")" ]; then
  exit 0  # nothing changed, nothing to gate
fi

counter="$(git rev-parse --git-dir)/factory-gate-failures"
if out=$(make check 2>&1); then
  rm -f "$counter"
  exit 0
fi

fails=$(( $(cat "$counter" 2>/dev/null || echo 0) + 1 ))
echo "$fails" > "$counter"
if [ "$fails" -ge 3 ]; then
  rm -f "$counter"
  echo "factory gate: make check still failing after 3 attempts. Stop and mark the report BLOCKED." >&2
  exit 0
fi
echo "factory gate: make check failed (attempt $fails/3). Fix it before finishing:" >&2
echo "$out" | tail -n 40 >&2
exit 2
