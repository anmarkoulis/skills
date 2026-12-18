# 18. Tokens per step from the session transcript

Date: 2026-12-18. Status: accepted. Extends [ADR 16](0016-time-and-cost-per-line.md), which left the token source
to #99.

## Context

[ADR 16](0016-time-and-cost-per-line.md) gave `factory-task log` a `--tokens` flag and `factory-task cost` a sum,
but no step passed the flag, so every run's `cost` showed `not checked` and nobody could tell which step burned
the tokens #99 wants to cut. A step cannot see its own usage, but Claude Code writes it down: it sets
`CLAUDE_CODE_SESSION_ID`, and the session transcript `<config dir>/projects/<launch cwd>/<id>.jsonl`, with
`<id>/subagents/agent-*.jsonl` beside it, holds a `timestamp` and `message.usage` for every assistant message.
One message is written once per content block, each copy repeating its usage. The folder is named after the
directory the session started in, not the worktree a step runs in. The format is undocumented (checked on Claude
Code 2.1.348).

## Decision

- `log` without `--tokens` reads the transcript itself, so no skill passes a number and none can forget to.
- It finds the file by session id under `${CLAUDE_CONFIG_DIR:-~/.claude}/projects/*/`, never from the current
  directory.
- A line's `tokens=` is the sum of `input_tokens`, `output_tokens`, `cache_creation_input_tokens` and
  `cache_read_input_tokens` over the messages after the previous status.md line's time (to the second) and up to
  this line's, main transcript and subagents, each `message.id` once. Cache reads are counted: they are what the
  factory reads, the thing #99 measures.
- Any miss (no session id, no transcript, no `jq`, a previous line without a time, no usage in the window) writes
  the line without `tokens=`: not checked, never `0`. The line is always written.
- An explicit `--tokens` wins.
- `jq` parses the JSON, one line at a time: a line that is not JSON is skipped, never the rest of the file. It ships with macOS and the GitHub runners; the test skips the transcript case without it,
  except in CI, where it fails.

## Rejected

- **Each step passes `--tokens`**: every step skill changes, and a step has no way to know its own usage.
- **Headless runs only** (`claude -p --output-format json` reports `total_cost_usd`): interactive runs, the usual
  case, would stay not checked.
- **A price table to write `cost=`**: one more thing to keep current; tokens are enough to compare steps.
- **Reading earlier sessions on resume**: nothing in a task folder records which sessions ran it, so it would be a
  guess. A run resumed in a new session loses the old session's tokens after its last line.
- **Parsing JSON in awk**: fragile against escaped text in message content.

## Consequences

- Every line written in a Claude Code session with `jq` carries `tokens=`, so `factory-task cost` shows which step
  used what, and #99's cuts can be measured before and after.
- The numbers are large: cache reads dominate, a step's total is often in the millions.
- A change in Claude Code's transcript format can turn tokens back into not checked, or undercount when a usage
  field is renamed; the test pins the shape this ADR describes, so a change shows up as a lower count to explain.
