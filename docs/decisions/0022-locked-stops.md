# 22. Stops no layer can remove

Date: 2026-12-19. Status: accepted.

## Context

[ADR 3](0003-override-points.md) and [ADR 4](0004-tiers-and-tier-policy.md) let a layer remove any stop if it logs a
reason. A reason does not prevent anything: one line in a user, repo or local layer could remove every approval from
a T2 run, and `factory-task` accepted `stops: none` at T2 without a word (#106).

## Decision

- T2's plan, review and PR (`finalize`) stops are locked: no layer can remove them, with or without a reason. Like
  the evidence rules, they cannot be loosened.
- The lock is the `locked-at` column of `contracts/transitions`. `stops.md` marks the same stops, and
  `tests/layers.test.sh` fails when the two differ.
- `factory-task log` refuses a T2 `stops:` line that lacks a locked stop, unless it ends with `user: <their words>`.
- The user can drop a locked stop for the current run. Only layers are blocked, not the person running it.
- `ship` ignores a layer's removal of a locked stop, names the layer in a `refused:` line, and continues with the
  stop active.
- A layer can never make T1 or T2 run unattended. No unattended mode exists yet; #104 builds it and enforces this.

## Rejected

- Locking all six T2 stops, or T1's plan stop: plan, review and PR are where a person approves the approach, the
  change and the publishing. A layer can still remove the others, with a logged reason.
- Halting the run on a refused removal: the stop runs anyway, and one bad layer line would block every T2 run.
- Letting nobody drop a locked stop: the user could still skip the step itself, with less said about why.
- A rule in `ship`'s prose only: an instruction is not a check.

## Consequences

- A repo or user layer that removes one of the three stops at T2 gets a `refused:` line, and the stop runs.
- The script cannot tell whether a person wrote the `user:` words, the limit [ADR 20](0020-enforced-transitions.md)
  already has. They make the claim explicit and easy to find.
- Only new lines are checked: an older run that already logged `stops: none` keeps it until its next tier line.
- Locking another stop is one cell in `contracts/transitions` and one in `stops.md`.
