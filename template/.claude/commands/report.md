---
description: Regenerate the release report for the current branch and update the PR body
---
1. Run `bash tools/report.sh` and keep its output unchanged.
2. Rebuild the model-written sections (what & why, criteria → tests, review, deploy
   impact & rollback, verdict) from `specs/<ticket>/` and `git diff main...HEAD`.
   Launch the `reviewer` subagent again if the code changed since the last review.
3. `gh pr edit --body-file <report>`. Print the verdict line.
