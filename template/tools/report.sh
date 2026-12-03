#!/usr/bin/env bash
# Deterministic half of the release report. Prints markdown; exit 1 if any check fails.
# Runs the same way locally (/feature) and in CI, so the PR body can be checked against it.
# Usage: tools/report.sh [base-ref]   (default: origin/main, else main)
set -uo pipefail
base=${1:-$(git rev-parse --verify -q origin/main >/dev/null && echo origin/main || echo main)}
mb=$(git merge-base HEAD "$base")
failed=0
failures=""

echo "## Gate results (tools/report.sh)"
echo
echo "| check | result |"
echo "|-------|--------|"
for target in lint types test; do
  if out=$(make "$target" 2>&1); then res="✅ pass"; else
    res="❌ FAIL"; failed=1
    failures+=$'\n'"<details><summary>$target output</summary>"$'\n\n```\n'"$(echo "$out" | tail -n 40)"$'\n```\n</details>\n'
  fi
  if [ "$target" = test ]; then
    summary=$(echo "$out" | grep -E '[0-9]+ (passed|failed|error)' | tail -n 1 | tr -d '=' | xargs)
    [ -n "$summary" ] && res="$res ($summary)"
  fi
  echo "| $target | $res |"
done
[ -n "$failures" ] && echo "$failures"

echo
echo "## Diff vs \`$base\`"
echo
echo '```'
git diff --stat "$mb" HEAD | tail -n 25
echo '```'

files=$(git diff --name-only "$mb" HEAD)
deleted_tests=$(git diff --name-only --diff-filter=D "$mb" HEAD | grep -Ei '(^|/)tests?/|test_' || true)
flags=()
grep -Eq '^infra/' <<<"$files" && flags+=("touches infra/")
grep -Eq '^\.github/' <<<"$files" && flags+=("touches CI/deploy workflows")
grep -Eq '(^|/)(requirements[^/]*\.txt|pyproject\.toml|package(-lock)?\.json|go\.(mod|sum))$' <<<"$files" && flags+=("changes dependencies")
grep -Eiq 'migration' <<<"$files" && flags+=("contains migrations")
grep -Eiq '(auth|secret|credential|token)' <<<"$files" && flags+=("touches auth/secret-related paths")
grep -Eq '^\.claude/' <<<"$files" && flags+=("changes factory config (.claude/)")
[ -n "$deleted_tests" ] && flags+=("DELETES TESTS: $(echo $deleted_tests)")

echo
echo "## Risk flags"
echo
if [ ${#flags[@]} -eq 0 ]; then echo "- none"; else printf -- '- ⚠️ %s\n' "${flags[@]}"; fi
exit $failed
