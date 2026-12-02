#!/usr/bin/env bash
# Copy the factory template into a target repo. Never overwrites existing files.
# Usage: bash install.sh <target-repo>
set -euo pipefail
src="$(cd "$(dirname "$0")/template" && pwd)"
dst="$(cd "${1:?usage: install.sh <target-repo>}" && pwd)"   # absolute: the loop below runs inside template/
[ -d "$dst/.git" ] || { echo "error: $dst is not a git repo (run git init first)" >&2; exit 1; }

cd "$src"
find . -type f | sort | while read -r f; do
  rel="${f#./}"
  out="$dst/${rel%.tmpl}"            # CLAUDE.md.tmpl -> CLAUDE.md, Makefile.tmpl -> Makefile
  if [ -e "$out" ]; then
    echo "skip   ${out#$dst/} (exists; merge by hand from template/$rel)"
  else
    mkdir -p "$(dirname "$out")"
    cp "$f" "$out"
    echo "add    ${out#$dst/}"
  fi
done
chmod +x "$dst/.claude/hooks/"* "$dst/tools/report.sh" 2>/dev/null || true
echo
echo "Next: fill CLAUDE.md, make 'make check' real for this stack, add requirements-dev.txt,"
echo "push to GitHub, protect main (require PR + 'ci' check), set up deploy.yml variables."
