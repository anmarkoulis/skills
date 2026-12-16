# 16. Time and optional cost per status.md line

Date: 2026-12-13. Status: accepted. Amends [ADR 7](0007-task-folder.md): the date becomes a UTC time.

## Context

`status.md` lines carried a date only ([ADR 7](0007-task-folder.md)), so nobody could see how long a factory step
took or what it cost, or which step burned the tokens. The date sat in the line's third field, and every reader
(`last`, `rounds`, `move`) treated the fields around it as positions.

## Decision

- The date is replaced in place by a UTC time written by the script, `date -u +%FT%TZ` (for example
  `2026-12-13T05:49:12Z`). Seconds, not minutes: a quick step would otherwise round to 0. The caller never types
  it. The file stays the fourth field, so the readers keep their positions.
- `log` takes optional `--cost <usd>` (digits, up to four decimals) and `--tokens <n>` (digits with an optional `k`
  or `m`) before the folder, and writes `cost=$<usd>` then `tokens=<n>` between the file and the reason, each only
  when its flag was given. A bad flag exits 2 and writes no line.
- `factory-task durations` and `factory-task cost` sum the lines per step, and every column header names its unit:
  `seconds`, `untimed_lines`, `cost_usd`, `tokens`. A cost or token count no line carried is **not checked**, never
  `0`. A line that cannot be timed (the first line, a line after a date-only one, a date-only line, a time earlier
  than the line before) adds no seconds and is counted in `untimed_lines`. Old date-only lines keep working with
  `last`, `rounds` and `move`.
- The summaries parse the time and do their arithmetic in awk, so they run on bash 3.2 and BSD userland, with no
  `date -d`.
- Reading an interactive session's token usage is left to #99. Claude Code sets `CLAUDE_CODE_SESSION_ID`, and its
  transcript at `~/.claude/projects/<cwd with / replaced by ->/<id>.jsonl` has `message.usage` and `timestamp` per
  message but no dollar cost, and its format is undocumented.

## Rejected

- **Free-text cost in the reason** (e.g. `cost 0.42`): rejected, because a summary cannot parse it reliably and
  the reason stays human text.
- **Keep the date and add a time field**: rejected, because it shifts the file from the fourth field and every
  reader that keys on positions.
- **Read the transcript now**: rejected. The location, session id and per-message shape are undocumented, and a
  price table to turn tokens into dollars is still missing; #99 owns that source.

## Consequences

- A new line shows when it was written and, when a step chooses to pass them, what it cost.
- `retro` prints `factory-task durations <folder>` and `factory-task cost <folder>`, so a run's time and spend are
  part of the record.
- Old folders keep their date-only history, which the summaries report as not checked rather than guessing.
