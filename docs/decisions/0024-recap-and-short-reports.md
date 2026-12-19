# 24. One recap with links, and short step reports

Date: 2026-12-19. Status: accepted. Changes where the step report of #94 is printed.

## Context

Since #94 every step prints a full step report. In a long run they fill the main session, and the person following
cannot find what happened overall or where the spec, the plan and the code changes are (#103).

## Decision

- **Recap.** `factory-task recap <folder> [<base>]` prints the ticket, the tier, each step's last line and absolute
  links to the spec or root cause, plan, verify, gaps and the code. `ship` prints it at every active stop, at the
  loop cap stop and at the end of the run.
- **Code link.** The PR url once `finalize` logged one. Before that, the branch and a `git diff` against the merge
  base that includes the working tree: build does not commit, so `<base>..HEAD` is empty until `finalize`.
- **Short reports.** With `report: short` a step appends its full report to `reports/<step>.md` and prints one line
  with the verdict and the path. `ship`'s **report detail** point sets the form, `short` by default, `full` for the
  old behaviour. The recap prints either way.
- **Handed over, not looked up.** `ship` passes the `report:` line next to `layers:`. A step run on its own gets no
  line and prints in full, since no recap follows it.
- **T0.** The fast path prints the one line and writes no report file, to keep the saving of
  [ADR 19](0019-token-cuts.md).

## Rejected

- The recap as a template in `ship`: #94 showed that a prose rule gets skipped or drifts. A script prints the same
  shape every time and is tested.
- One `reports.md` for all steps: a step's link would not lead to its own report.
- No report file, only a link to the step's output: the plain-words summary would exist nowhere.
- Short everywhere, also outside `ship`: no recap follows there, so the person would see one line only.

## Consequences

- The main session holds one line per step, and a person at a stop sees the whole run in one block.
- It saves no tokens by itself: a report costs the same written to a file or printed.
- The recap is only as good as the `status.md` reasons, which is one more reason to write them well.
- Each step skill states the short form in its own paragraph, with its condition and the exact line. In evals on
  haiku, a form folded into the full report's sentence made both forms worse.
- A new step skill names `report: short` and its `reports/<step>.md`; `tests/layers.test.sh` lists the skills it
  checks.
