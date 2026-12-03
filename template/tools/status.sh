#!/usr/bin/env bash
# One line per factory run: running/finished, PR state, last thing the agent did.
# Usage: tools/status.sh
set -uo pipefail
root="$(git rev-parse --show-toplevel)"
shopt -s nullglob
pids=("$root"/.worktrees/*.pid)
[ ${#pids[@]} -eq 0 ] && { echo "no factory runs"; exit 0; }

for pidfile in "${pids[@]}"; do
  id="$(basename "$pidfile" .pid)"
  if kill -0 "$(cat "$pidfile")" 2>/dev/null; then run="🏗️ running"; else run="⏹ finished"; fi
  pr="$(gh pr view "factory/$id" --json url,isDraft,state \
        -q '"\(.url) \(if .state != "OPEN" then .state elif .isDraft then "draft" else "ready for review" end)"' 2>/dev/null \
        || echo "no PR yet")"
  last="$(grep -o '"text":"[^"]*"' "$root/.worktrees/$id.log" 2>/dev/null | tail -n 1 | sed 's/^"text":"//; s/"$//' | cut -c1-110)"
  printf '%-8s %-12s %s\n         last: %s\n' "$id" "$run" "$pr" "${last:-…}"
done
echo
echo "Merged/closed? Clean up with: git worktree remove .worktrees/<id> && rm .worktrees/<id>.*"
