# 26. Enforce the loop cap in factory-task

Date: 2026-12-20. Status: accepted. Amends [ADR 10](0010-loop-cap.md) and [ADR 20](0020-enforced-transitions.md).

## Context

[ADR 10](0010-loop-cap.md) left the loop cap to `ship`, which reads `factory-task rounds` and stops. Nothing
checked it. One T0 run accepted six build rounds with a cap of 2 (#126). The script already refuses a step out of
order ([ADR 20](0020-enforced-transitions.md)), but it did not know the cap.

## Decision

- `factory-task` refuses a build round past the cap, in two places: the `build call` line that `ship` logs before
  every build, so no work is paid for, and `build done`. A call whose reason starts with `skipped: ` is not refused.
- The cap is the last `loop cap raised to <N>` since the last `plan done`, else the `loop cap: <N>` line that `ship`
  logs after each tier line, else the tier default (T0 2, T1 3, T2 3). A new tier line resets the logged cap. So a
  folder with no logged cap, from an older run, still has one.
- A new raise needs `user: <their words>` and an N above the cap, like a stop answer or a dark run. A
  `loop cap: <N>` line is refused before a tier line and once a build follows the last tier line, so a run
  at the cap cannot lift it with that line alone.
- A refusal exits 2, writes nothing, and names the lines to log next.
- `tests/layers.test.sh` fails when the script's defaults differ from `ship`'s **max build rounds** row.

## Rejected

- Checking only at `build done`: the round has been paid for by then.
- No default in the script: a folder without a logged cap would have no cap.
- A raise without the user's words: a run could raise its own cap.
- Finding repeated findings in the script: loop reasons are free text, so this stays `ship`'s job.

## Consequences

- A run cannot go past its cap without a raise that carries the user's words.
- The script cannot prove that a person wrote the words. That limit is the same as in ADR 20.
- A run can still log a new tier line and then a higher `loop cap: <N>`. The script cannot tell whether that re-tier
  was needed, but both lines stay visible in `status.md`.
- A layer that changes **max build rounds** changes the number `ship` logs, so the script follows it.
  The defaults in the script and in `ship`'s table must match; the layers test checks it.
- Raises already in a folder count with or without words, so older runs still resume.
