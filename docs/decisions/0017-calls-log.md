# 17. calls.log: what each step called

Date: 2026-12-16. Status: accepted.

## Context

`status.md` records each step's result, not the calls the step made. The one record of applied variants was
`ship`'s `resolution:` line. That line lists what was found, not what ran, and a run that does intake by hand
writes no such line. Nothing recorded sub-skills (`understand` → `spec`), debugging or build methods, worker
agents or their models (#108). A retro or a viewer reading only the task folder could not tell what ran.

## Decision

- A separate, append-only `calls.log` in the task folder, one line per call:
  `<step> <kind> <YYYY-MM-DDTHH:MM:SSZ> <name> <file> [model=<m>] [<reason>]`. The layout mirrors `status.md`: the
  time is the third field and is written by the script in UTC ([ADR 16](0016-time-and-cost-per-line.md)), so the
  same readers work on both.
- Kinds: `variant`, `skill`, `method`, `agent`. `<file>` is `-` when there is none. An `agent` line needs
  `--model`. A skipped call is a reason starting `skipped: `.
- `key=value` fields come only from flags. `model=` is the only one today. A reason may not start with `model=` or
  `source=`, so a later hook writer can add `source=hook` without breaking readers.
- The logging happens at three choke points: `ship` (each step it runs or skips), the resolving-layers procedure
  (each applied variant) and `delegate` (each worker with its model, or `method inline`). One generic rule in the
  contract covers the rest. The individual step skills are not edited.
- `factory-task calls --check` compares what status.md says ran with what calls.log holds. It expects a variant
  line only when the variant's skill ran, and at least one call line per status.md step other than `ship`. An
  agent line that was not skipped needs a result file that exists. Each gap prints as `not logged: …` and the
  command exits 1. A missing `resolution:` line is reported as `not checked`.

## Rejected

- **New `status.md` states (`called`)**: resume keys on the last status.md line, so a call line could become the
  last line and fall through the resume table.
- **Harness hooks, transcript parsing, OpenTelemetry**: they would record calls without relying on the model to
  log them, but each is specific to one harness. They stay out of scope for now; the reserved `source=` field
  leaves room.
- **Expect every variant on `resolution:`**: an inline build never runs `delegate`, so `am-delegate` would always
  show as a gap.

## Consequences

- A run leaves a record of what it called, and `calls --check` shows where that record has gaps.
- The record is only as complete as the model's compliance. `calls --check` makes the gaps visible but does not
  prevent them.
- Old task folders have no `calls.log`. They still resume, and `calls --check` reports every step in them as a
  gap.
