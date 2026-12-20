# 25. Decisions as state, run facts in their own file

Date: 2026-12-19. Status: accepted. Changes how `decisions.md` is written (#102).

## Context

`decisions.md` held run facts (worktree path, branch, base sha, confidence) and decisions together, and steps
edited it in place. Nobody could see when, in which step or by whom something was decided, `status.md` did not show
it, and the ticket never saw it.

## Decision

- **One command.** `factory-task decide [--supersedes D<n>] <folder> <step> decided|rejected <by> <text> <why>`
  appends a numbered, timed entry to `decisions.md` and logs a `ship` line in `status.md` in one call. It refuses
  and writes nothing for bad input or another run's live claim.
- **Append-only.** A changed decision is a new entry that supersedes the old one. No step edits the file by hand.
- **Any step, `by` checked.** `user`, `layer:<prefix>` or `model`; `user` only for an answer given in this run.
  Workers report; the step that called them records.
- **`run.md`.** Intake writes the run facts there and edits them in place. Steps read the branch, path and base sha
  from it; a folder without `run.md` falls back to `decisions.md`.
- **Posted.** `tracker`'s `post decisions` puts one comment on the ticket at `plan` and updates it at `finalize`,
  each after a yes, with its own `decisions destination` switch. A dark run puts them in the PR body.

## Rejected

- A new `decided` state: resume, the order check and `last` would all have to skip it. A `ship` line needs no change.
- Run facts as `ship` lines or inside `context.md`: they change in place, and a log line cannot.
- A command that lists only the current decisions: out of scope; the file reads top to bottom.
- Migrating old folders: an old file just gets entries after its text.

## Consequences

- `status.md` shows each decision with its step and time; the ticket gets the same list.
- Tokens and time spent before a decision count under `ship`, not under the step that decided.
- Skills that recorded a decision call `ft decide`; `tests/layers.test.sh` fails when one reads run facts only from
  `decisions.md` or names no `decide`.
