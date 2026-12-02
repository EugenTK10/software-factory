---
description: Run a ticket through the factory: intake interview → (your one OK) → build → review → staging → PR with release report
argument-hint: <ticket-id> <rough description>
---
Ticket: $ARGUMENTS

## Phase A: intake (the only time you need me before the PR)
1. **Research.** Launch the `researcher` subagent on the ticket. Keep its notes.
2. **Interview.** Ask me questions with AskUserQuestion until nothing that would change
   the design is still open. Ask in rounds of up to 4 questions, offer concrete options, and
   put your recommended option first. Cover, where relevant:
   - goal and who it is for; what "done" looks like (acceptance criteria)
   - inputs/outputs, edge cases, error behaviour
   - UI/UX or API shape; data and persistence; auth/permissions
   - non-functional needs: performance, cost, security
   - out of scope; constraints from CLAUDE.md or the researcher's risks
   Don't ask what the code or CLAUDE.md already answers.
3. **Spec + plan.** Write `specs/<ticket-id>/spec.md` (goal, testable acceptance criteria,
   out of scope, decisions from the interview) and `specs/<ticket-id>/plan.md` (files,
   steps, which test proves each criterion, risks, deploy impact).
4. **One OK.** Show me a 10-line summary and wait for my OK. If I change either file in the
   diff view, re-read it. After my OK, run Phase B without stopping for me.

## Phase B: pipeline (autonomous)
5. **Build.** `git switch -c factory/<ticket-id>` from up-to-date `main`. Implement only the
   approved plan. Write the test for each criterion first. Commit specific paths. If a plan
   assumption turns out wrong, stop and report BLOCKED. Don't redesign on your own.
6. **Gate.** `make check` must pass (the Stop hook enforces it).
7. **Review.** Launch the `reviewer` subagent. Fix every CRITICAL finding, then review again.
   At most 2 fix loops. If CRITICAL findings remain, the verdict is BLOCKED.
8. **PR.** Push the branch, then run `bash tools/report.sh` and paste its output unchanged.
   Add:
   - **What & why**: 3–5 lines, link to the spec.
   - **Acceptance criteria → proving test** (from the reviewer's CRITERIA).
   - **Review**: critical findings and how they were fixed; open minor ones.
   - **Deploy impact & rollback**: what changes in prod; rollback = revert PR + redeploy.
   - **Verdict**: `READY` | `READY WITH RISKS: <list>` | `BLOCKED: <reason>`.
   `gh pr create --base main --title "<ticket-id>: <summary>" --body-file <report>`.
   If BLOCKED, add `--draft`. CI deploys the PR to staging and posts the smoke-test result.
9. Give me the PR link, the staging URL and the verdict line. Never merge. Merging means
   I accept the release, and it deploys to prod.
