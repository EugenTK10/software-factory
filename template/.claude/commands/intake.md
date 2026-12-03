---
description: Interactive intake for a ticket. Interview → spec + plan → your OK → starts the headless build run
argument-hint: <ticket-id> <rough description>
---
Ticket: $ARGUMENTS

This is the only interactive part of the factory. After my OK the build runs headless.

1. **Research.** Launch the `researcher` subagent on the ticket. Keep its notes.
2. **Interview.** Ask me questions with AskUserQuestion until nothing that would change
   the design is still open. Ask in rounds of up to 4 questions, offer concrete options, and
   put your recommended option first. Cover, where relevant:
   - goal and who it is for; what "done" looks like (acceptance criteria)
   - inputs/outputs, edge cases, error behaviour
   - UI/UX or API shape; data and persistence; auth/permissions
   - non-functional needs: performance, cost (new Azure resources and their monthly price), security
   - anything I must set up by hand (accounts, secrets, portal steps): collect it **now**,
     because the headless run cannot ask
   - out of scope; constraints from CLAUDE.md or the researcher's risks
   Don't ask what the code or CLAUDE.md already answers.
3. **Worktree.** `git fetch origin && git worktree add .worktrees/<ticket-id> -b factory/<ticket-id> origin/main`.
4. **Spec + plan**, written inside the worktree:
   - `.worktrees/<ticket-id>/specs/<ticket-id>/spec.md`: goal, testable acceptance criteria,
     out of scope, the decisions from the interview.
   - `.worktrees/<ticket-id>/specs/<ticket-id>/plan.md`: files, steps, which test proves each
     criterion, risks, deploy impact, manual prerequisites and whether they are done.
   The headless run gets nothing but these two files and the repo, so make them complete.
5. **One OK.** Show me a 10-line summary and wait for my OK. If I change either file in the
   diff view, re-read it.
6. **Launch.** Commit the two files in the worktree
   (`git -C .worktrees/<ticket-id> add -- specs/<ticket-id> && git -C .worktrees/<ticket-id> commit -m "<ticket-id>: spec and plan"`),
   then run `bash tools/run.sh <ticket-id>`. Tell me that `bash tools/status.sh` shows progress
   and that the draft PR on GitHub is the live view.
