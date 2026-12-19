# Stops

At a stop, put the file in front of the user, then ask one question: **continue / change / stop here**. Before
asking, log `<step> stopped <time> <file> awaiting answer`.

- **Recap first:** inside `ship`, the recap (`factory-task recap`) is printed before the file.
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

## Nobody to answer

A run that cannot ask (a dark run, or Claude Code started with `-p`) never picks an answer and never reads silence as a
yes. At an active stop, log `<step> stopped <file> awaiting answer` as usual and end. For any other question:

1. Write `question.md` in the task folder: the question, the options with your recommendation, and what the answer
   changes.
2. Log `<step> stopped question.md awaiting answer`, print the question, and end the run.

Before the task folder exists, print the question and end. The next run that can ask shows it, and `ship` re-runs
the step with the answer.
