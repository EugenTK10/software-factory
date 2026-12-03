# Software factory for Claude Code

Claude takes a ticket through spec → plan → build → gate → review and opens a PR
with a **release report**. You read the report and decide: **merge = accept and
deploy to prod**, close or comment = reject. You approve the spec and plan up front;
you don't review the code line by line.

Deterministic checks decide pass/fail. The model only writes code and explains it.
CI re-posts the deterministic half of the report, so you can check the PR body
against facts the agent didn't produce.

## Install into a repo
```
bash install.sh ../my-repo
```
Copies `template/` without overwriting anything. Then:
1. Fill `CLAUDE.md`. Make `make check` real for the stack (lint, types, test) and add
   `requirements-dev.txt` (or replace `make install`).
2. Push to GitHub and protect `main`: require a PR and the `ci` status check.
   With 0 required approvals, since you can't approve your own PR, your merge click is the acceptance.
3. For deploys, follow the setup comment in `.github/workflows/deploy.yml` (Azure OIDC by default).
4. Install `gh` and run `gh auth login`.

## Use
```
/intake T12 add rate limiting to /api/score    # interactive: interview, spec + plan, your OK
bash tools/status.sh                           # all runs: running/finished, PR link, last step
/report                                        # refresh a report after changes
```
Flow: **interactive** researcher → interview → spec + plan → your one OK → `/intake` starts
`tools/run.sh`. **Headless from there**, in the background, in its own worktree `.worktrees/<id>`:
draft PR with a live checklist → build → `make check` → reviewer (≤2 fix loops, else BLOCKED) →
report → PR marked ready (GitHub notifies you) → CI brings up an ephemeral staging env,
smoke-tests it, posts the result, tears it down → you merge (= prod) or not.

Headless runs on your laptop as you, with no permission prompts. While a run is going the
laptop must stay awake. The guard is stricter there: no `az`/`azd`, only `gh pr …` commands,
no sudo, no credential folders, and no edits to `.claude/`.

## What enforces what
| rule | enforced by |
|------|-------------|
| no finishing while `make check` fails | Stop hook `.claude/hooks/gate.sh` (gives up after 3 tries → BLOCKED) |
| no secret files, no edits outside repo | PreToolUse `.claude/hooks/guard.py` (blocks) |
| infra/, workflows, .claude/ edits | guard.py asks you each time |
| no force-push, no push to main, no `azd deploy`, no `git add -A` | guard.py + settings.json deny |
| no merge by the agent | settings.json deny `gh pr merge` + branch protection |
| gates pass before deploy | ci.yml required check + `make check` in deploy.yml |

## Release report
- **Deterministic** (`tools/report.sh`): lint / types / tests pass-fail with counts, diff
  stat, risk flags (infra, CI, deps, migrations, auth paths, `.claude/`, deleted tests).
- **Model-written**: what & why, each acceptance criterion → the test proving it, review
  findings, deploy impact & rollback, verdict `READY` / `READY WITH RISKS` / `BLOCKED`.

## Tradeoffs
- Merging on a report means you trust the tests. Weak tests produce a green report that's
  wrong. Read the "criterion → test" section and the risk flags first.
- The Stop hook runs the full `make check`. That's fine for small repos; switch to changed-file
  tests when it gets slow.
- Regex guards catch common mistakes, not a determined bypass (e.g. a script that
  pushes, or Python that reads `~/.azure`). Branch protection and CI-only deploys are the
  real backstop. A headless run still has your user's file access; GitHub Actions would
  sandbox it, at the cost of a token setup.
- Deliberately missing: unattended triggers, parallel worktrees, more agents. Add them
  only when you find yourself waiting on the factory rather than the other way round.
