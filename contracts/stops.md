# Stops

At a stop, put the file in front of the user, then ask one question: **continue / change / stop here**. Before
asking, log `<step> stopped <time> <file> awaiting answer`.

- **Show the content:** print the file in full when it is short, else the sections the question is about. A
  path alone is not showing it.
- **Full paths:** name every file by its absolute path (`/Users/me/repo/.factory/42-fix-login/plan.md`, not
  `plan.md` or `.factory/…`), in the text and in the question, so it is clickable in the terminal.
- **Summary in the question:** put the 3–5 line summary in the question text itself; the question dialog can
  hide what was printed before it.

- **continue**: log `<step> done <time> <file> user: <the answer, and what happened>`, go on. Without the
  `awaiting answer` line and the `user: ` the script refuses it ([order and stops](status.md#order-and-stops)).
- **change**: apply the correction, log `<step> changed … <reason>`, re-run the step, stop again. A change at
  verify or review that needs code is a loop to `build` ([status.md](status.md#statusmd)).
- **stop here**: log `<step> stopped <time> <file>` and end.

Which stops are active is decided by the tier (`ship`'s stop table). Asks inside a step (which ticket, worktree
or inline, execution method unless this round's plan stop already got it, every tracker write, commit and push)
are not stops and are never skipped.
