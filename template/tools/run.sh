#!/usr/bin/env bash
# Start the headless build of an approved ticket in its worktree, in the background.
# Usage: tools/run.sh <ticket-id>    (normally called by /intake)
# Log: .worktrees/<id>.log   PID: .worktrees/<id>.pid   Progress: tools/status.sh or the draft PR.
set -euo pipefail
id="${1:?usage: run.sh <ticket-id>}"
root="$(git rev-parse --show-toplevel)"
wt="$root/.worktrees/$id"
pidfile="$root/.worktrees/$id.pid"
log="$root/.worktrees/$id.log"

[ -d "$wt" ] || { echo "no worktree $wt (run /intake first)" >&2; exit 1; }
for f in spec plan; do
  git -C "$wt" ls-files --error-unmatch "specs/$id/$f.md" >/dev/null 2>&1 \
    || { echo "specs/$id/$f.md is not committed in the worktree" >&2; exit 1; }
done
if [ -f "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
  echo "run $id is already going (pid $(cat "$pidfile"))" >&2; exit 1
fi

# The command file is the prompt: strip its frontmatter, fill in the ticket id.
prompt="$(awk 'NR==1 && /^---$/ {fm=1; next} fm && /^---$/ {fm=0; next} !fm' \
  "$wt/.claude/commands/build.md" | sed "s/\$ARGUMENTS/$id/g")"

cd "$wt"
# bypassPermissions: no prompts. Safety comes from the guard hook (stricter when headless),
# the Stop gate, branch protection, and deploys running only in CI.
FACTORY_HEADLESS=1 CLAUDE_PROJECT_DIR="$wt" nohup claude -p "$prompt" \
  --permission-mode bypassPermissions --output-format stream-json --verbose \
  > "$log" 2>&1 < /dev/null &
echo $! > "$pidfile"
echo "started $id (pid $!). Progress: bash tools/status.sh, log: $log"
