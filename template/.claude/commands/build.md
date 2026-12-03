---
description: Headless build of an approved ticket (started by tools/run.sh, not typed by hand)
argument-hint: <ticket-id>
---
Ticket: $ARGUMENTS

You run headless: nobody will answer questions. Never ask; decide from the spec and plan, and
if they don't cover something that changes the design, stop with BLOCKED.
Your input is `specs/$ARGUMENTS/spec.md` and `specs/$ARGUMENTS/plan.md` on this branch
(`factory/$ARGUMENTS`). Read both first.

The draft PR is the owner's live view. Keep its checklist current with
`gh pr edit factory/$ARGUMENTS --body-file <file>` after every stage.

1. **Open the draft PR.** `git push -u origin factory/$ARGUMENTS`, then
   `gh pr create --draft --base main --head factory/$ARGUMENTS --title "$ARGUMENTS: <summary>" --body-file <file>`
   with this body:
   ```
   **Status:** 🏗️ running
   - [ ] build  - [ ] make check  - [ ] review  - [ ] report
   Spec: specs/$ARGUMENTS/spec.md
   ```
2. **Build.** Implement only the approved plan. Write the test for each acceptance criterion
   first. Commit specific paths with clear messages and push after each meaningful step.
   If a plan assumption turns out wrong or a manual prerequisite is missing, go to step 5 with
   BLOCKED. Don't redesign on your own.
3. **Gate.** `make check` must pass (the Stop hook enforces it, and gives up after 3 tries;
   that means BLOCKED).
4. **Review.** Launch the `reviewer` subagent. Fix every CRITICAL finding, then review again.
   At most 2 fix loops. If CRITICAL findings remain, the verdict is BLOCKED.
5. **Report.** Push, then run `bash tools/report.sh` and paste its output unchanged into the PR body
   under the status line. Add:
   - **What & why**: 3–5 lines, link to the spec.
   - **Acceptance criteria → proving test** (from the reviewer's CRITERIA).
   - **Review**: critical findings and how they were fixed; open minor ones.
   - **Deploy impact & rollback**: what changes in prod and its cost; rollback = revert PR + redeploy.
   - **Verdict**: `READY` | `READY WITH RISKS: <list>` | `BLOCKED: <reason>`.
   Set the status line to `✅ done` or `⛔ blocked`.
6. **Hand over.** If the verdict is not BLOCKED, run `gh pr ready factory/$ARGUMENTS`; GitHub
   notifies the owner. CI then deploys it to staging and posts the smoke test. Never merge.
   End with one line: the PR URL and the verdict.
