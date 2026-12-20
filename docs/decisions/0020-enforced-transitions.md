# 20. Enforce step order and stops in factory-task

Date: 2026-12-19. Status: accepted; amended by [ADR 22](0022-locked-stops.md) and [ADR 26](0026-enforced-loop-cap.md).

## Context

The factory is described as a state machine, but `factory-task log` checked only the format of a line. The order
of the steps and the stops lived in `ship`'s prose, so nothing refused `finalize` straight after `build`, or a T2
plan that passed its stop without an answer (#100). A person watching catches that; an unattended run (#104) has
nobody watching.

## Decision

- `contracts/transitions` lists the steps in pipeline order, with the tiers that require each and the tiers where
  its stop is active. `tests/layers.test.sh` fails when it differs from `ship`'s pipeline table or `stops.md`.
- The rule is "everything earlier that the tier requires is finished", and any line clears the steps after it. So
  going back needs no entry, and a new plan or a loop makes build, review and verify run again.
- `log` works out where the run stands from `status.md` itself. There is no second state file.
- The tier comes from the last `tier done` line. One that cannot be read counts as T2, the strictest.
- A `done` at an active stop needs the `awaiting answer` line before it and a reason starting `user: `. A run whose
  stops differ from the tier's logs them on a `ship … stops:` line, because the script cannot resolve layers.
- A deliberate jump is the existing `skipped` state with one of four known reasons, so it is legal and visible.
- Only the new line is checked, so folders from older runs still resume.

## Rejected

- A list of allowed next steps per step: every backward move and every tier would need its own entry.
- A `--force` flag: one escape for everything, stops included.
- Free-text skip reasons: an unattended run could excuse itself with any text.
- Accepting `stopped` then `done` as an answer: a run that never waited would pass.

## Consequences

- A skipped or forgotten log line stops the run at the next step, with a message naming the missing one.
- The script cannot tell whether a person really answered. `user: ` makes the claim explicit and easy to find.
- The loop cap ([ADR 10](0010-loop-cap.md)) and the `loosened:` line stay `ship`'s job. A layer can still remove a
  T2 stop (#106).
- A new pipeline step needs a row in `contracts/transitions`; a new inner step goes on its `free` line.
