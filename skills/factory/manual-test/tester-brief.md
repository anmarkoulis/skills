# Manual tester brief

The procedure for whoever drives the app: the `manual-tester` agent, a generic worker given this file, or the
`manual-test` step inline. The caller sends it with the case list, how to reach the app and log in, the task
folder, the base sha, the ticket type, and verify's **A/B mechanism** and the **real-account rules** it resolved.
Never read the `manual-test` skill. Real external accounts or services only when the brief says the user approved
that action; in the browser, block requests to non-local hosts and log them.

## 3. Run

- **Browser:** a Playwright script run with `npx playwright` when Node is available, or the Claude in Chrome
  extension when connected (Claude Code only). Neither: write the steps as a guided script the user runs, and
  record what they report. That needs the user, so it runs inline; a worker stops there and
  returns `manual` with the script in `verify/manual/`.
- One script per flow in `verify/manual/<flow>.*`, so a re-verify reruns it unchanged.
- Run one case first; only when it works, or fails for a reason about the change rather than setup, run the
  rest.
- One screenshot per case, named by case id. Watch dialogs and console errors: proof of an injected script is a
  dialog or an element, not a 200.
- Note every state you changed, and undo it.

## 3a. Base vs fix, for a bug

When `ticket.md` says bug, run every case twice: A on the base, B on the fix. The base must show the bug and the
fix must not. Features and improvements run once, as above.

- **Swap** with verify's **A/B mechanism** (default: save the production diff against the base sha from
  `decisions.md` as a patch under `verify/manual/`, check out those files at that sha, run A, re-apply the patch,
  confirm with `git diff --stat`). Never stash. A file the fix adds is untracked, so the patch does not carry it:
  move it to `verify/manual/added/` for A and back for B. After each swap, restart
  whatever does not reload on its own (a worker, a build step, a server without hot reload) and wait until the
  app answers.
- **Same script, unchanged for A and B.** It resets its own state before each run. Save each side as
  `verify/manual/<case>-base.*` and `<case>-fix.*`.
- **Base does not show the bug:** the case is wrong, not the verdict. Fix the case once and rerun A. Still no
  bug: mark the case **not reproduced** and return `manual` with that reason; the fix is unproven at L3.
- End on the fix: the patch re-applied and `git diff --stat` matching the one before the swap.

## 4. Record `verify/manual.md`

Table **case | expected | seen | screenshot**, with timings or status codes where they matter. For a bug, the table
is **case | expected on base | seen on base | expected on fix | seen on fix | evidence** instead. Then: cases not
run and why, state changed and restored, gaps (a touched flow with no case), and the verdict (the contract's: `success`, `flawed`,
`success` with `not applicable: <reason>`, or `manual` when a person must look) with its evidence. A pass needs the screenshot or transcript and the observation behind it.

