# status.md

```
<step> done|stopped|changed|loop|skipped <YYYY-MM-DDTHH:MM:SSZ> <file> [cost=$<usd>] [tokens=<n>] [<reason>]
```

Write lines only through the script. It writes the UTC time (`date -u +%FT%TZ`), so the time is never typed by the
caller, and checks the step name, the state, a file without whitespace, a one-line reason, the reason a `done` or
`skipped` needs, the file a `done` needs, the `→build` a `loop` starts with, a reason that does not start with
`cost=` or `tokens=`, and the
[order and stops](#order-and-stops); the rest of the rules below are conventions. `--cost` (digits, up to 4 decimals) and `--tokens` (digits with an
optional `k` or `m`) sit between the file and the reason, each only when given and never empty:

```
bash <this folder>/factory-task log [--cost <usd>] [--tokens <n>] <folder> <step> <state> <file> [<reason>]
bash <this folder>/factory-task decide [--supersedes D<n>] <folder> <step> decided|rejected <by> <text> <why>
bash <this folder>/factory-task last <folder>
bash <this folder>/factory-task recap <folder> [<base>]
bash <this folder>/factory-task rounds <folder>
bash <this folder>/factory-task durations <folder>
bash <this folder>/factory-task cost <folder>
bash <this folder>/factory-task dark <folder>
bash <this folder>/factory-task claim <folder> [<run-id>]
bash <this folder>/factory-task release <folder> [<run-id>]
```

- The **last line** decides where a run resumes. Never infer progress from which files exist.
- `<file>` is relative to the task folder, or absolute when it lives elsewhere (a review output).
- `recap` prints where the run stands: the ticket, the tier, each pipeline step's last line, absolute links to the
  spec or root cause, plan, verify and gaps files that exist, and the code: the PR url from `finalize`'s lines, else
  the branch and the `git diff` against its merge base with `<base>` (default `origin/HEAD`), uncommitted work
  included. It writes nothing. `Code: not checked` means git could not answer
  ([ADR 24](../docs/decisions/0024-recap-and-short-reports.md)).
- `durations` prints one row per step name, in first-seen order: `seconds`, the summed time between its lines
  (a line's duration is its time minus the previous line's), and `untimed_lines`, how many of its lines could not
  be timed: the first line, a line after a date-only one, a date-only line itself, or a time earlier than the line
  before. A total row follows.
- Without `--tokens`, `log` writes `tokens=` itself from the Claude Code session transcript: every usage field
  (input, output, cache write, cache read) of the session and its subagents since the previous line's time, each
  message once. No session id, transcript, `jq`, timed previous line or usage: no `tokens=`, never `0`. Only the
  current session is read ([ADR 18](../docs/decisions/0018-tokens-from-transcript.md)).
- `cost` prints one row per step name: `cost_usd`, its summed `cost=` in US dollars, and `tokens`, its summed
  `tokens=` as a plain count (`81k` → `81000`). A total row follows. A value no line of that step carried shows `not checked`, never `0`.
- Old date-only lines still work with `last`, `rounds` and `move`, and `durations` counts them in `untimed_lines`
  ([ADR 16](../docs/decisions/0016-time-and-cost-per-line.md)).
- `done` and `skipped` need a reason. The reason of a `done` is its one-line what-happened.
  A loop is `<review|verify> loop <time> <file> →build <reason>`, followed by
  `build done <time> impl/status.md round <N> ← <review|verify>: <reason>`, where N is the number of earlier
  `build done` lines plus 1. A change the user asks for after build and before review is a loop too:
  `review loop <time> <file> →build user: <change>`; it counts toward the cap like any other round.
- `done` needs its `<file>` to exist, `ship` lines included: write the file, then log. An empty file passes (an empty
  `inventory-diff.md` means no test case changed), a directory does not. This proves that the file is there, not
  that its content is true.
- Facts that are not step events use step `ship`: `ship done <time> status.md layers: me (user) < acme, shop (repo) (from ~/.claude/CLAUDE.md; AGENTS.md)`,
  `ship done <time> status.md fallback: <what> → <what>`, `ship done <time> status.md loosened: <rule> because <reason>`.

## Order and stops

`log` refuses a line the run is not ready for: it exits 2, writes nothing and says what is missing
([ADR 20](../docs/decisions/0020-enforced-transitions.md)). [transitions](transitions) lists the steps in order, the
tiers that require each and the tiers where its stop is active. Never work around a refusal by editing
`status.md`: do or log what it names.

- **Order.** A step needs every earlier step its tier requires `done` or `skipped`. Going back is always legal and
  clears the steps after it; a `tier` line clears none. `intake done` needs the tier. `retro` needs no earlier step.
- **Build** runs once per plan, then again only after a `loop`, which needs a finished build. After a loop, or a
  `build skipped`, simplify is not required.
- **Tier.** The reason of `tier done` starts with `T0`, `T1` or `T2`. A last tier line without one counts as T2.
  After a re-tier from T0, review needs simplify too, even when build is already done.
- **Active stops.** `done` needs `<step> stopped … awaiting answer` as that step's last line and a reason that
  starts with `user: ` and gives the answer (`plan done plan.md "user: continue, 5 tasks kept"`). Write `user: `
  only for an answer the user gave in this run.
- **Changed stops.** When a layer or the user changes the tier's stops, `ship` logs the full list of active ones,
  `ship done status.md stops: plan verify` or `stops: none`. It holds until the next tier line, so log it again after a re-tier.
  At T2 a list without a [locked stop](layers.md#locked-stops) is refused, unless the line ends with the user's own
  words: `stops: intake understand plan verify finalize user: skip the review stop this once`.
- **Jumps.** Leaving out a required step takes one `skipped` line per step, with one of these reasons:
  `user: <their words>`, `<skill> not available`, `<commit sha>`, or at T0 `T0 fast path`.
- `ship`, `spec`, `debugging`, `qa-tests` and `manual-test` lines are not order-checked. Any other step name is refused.
- Only the new line is checked, never the lines already there, so an older run's folder still resumes.

## Dark runs

`ship done <time> status.md dark: cap=<tokens> user: <their words>` is a person's yes to finish a T0 ticket
unattended, up to an open PR ([ADR 23](../docs/decisions/0023-dark-runs.md)).

- `log` refuses it unless the last tier is T0, the cap is a number (`k` or `m` allowed), the user's words follow, and
  some line in the folder has a token count: a cap nothing counts toward would never trip. Write it only for an
  answer the user gave.
- `dark` prints `not dark`, or `dark: 812345 of 5000000 tokens`: every `tokens=` in the folder, over all runs, against
  the cap. It exits 1 once the run must stop: the cap is reached, or steps were logged since the yes and none of them
  has a token count (`dark: tokens not counted since the yes, cap 5000000`).
- From then on `log` still takes `stopped`, `ship`, `tier` and `retro` lines and refuses the rest. The step that
  crosses the cap is logged; the next one is not.
- While the run is dark, a new cap is a new `dark:` line, accepted only right after
  `ship stopped <time> status.md budget: <why>`. Like any `user:` line, the script cannot check that a person wrote it,
  nor a `dark: off` or `tier` line that ends the run first.
- `ship done <time> status.md dark: off user: <their words>` ends the dark run and clears no step. A `tier` line, T0
  included, ends it too.

## Decisions

Every decision is an append-only entry in `decisions.md`, written by `factory-task decide` and logged in the same
call ([ADR 25](../docs/decisions/0025-decisions-as-state.md)):

```
- D7 2026-12-19T20:30:00Z review user rejected: retry on 404. Why: the caller handles it.
ship done 2026-12-19T20:30:00Z decisions.md D7 review user rejected: retry on 404
```

- `<step>` is the step that decided, `<by>` is `user` (only for an answer given in this run), `layer:<prefix>`
  (that layer's override settled it) or `model` (you picked it without asking). The id is one above the highest entry; the script writes the time and the full stops.
- The status line is a `ship` line, so resume, the order check and `last` look past it. Tokens and time since the
  previous line count under `ship`, not under the deciding step.
- A changed decision is a new entry with `--supersedes D<n>`; the old line stays. A step never edits `decisions.md`
  by hand, and old hand-written content stays as it is.
- `decide` exits 2 and writes nothing for an unknown step, a verdict other than `decided` or `rejected`, an empty or
  multi-line text or reason, control characters in either, a reason ending in `Supersedes D<n>` (use the flag), an
  unknown or already superseded entry, or another run's live claim.
- A worker never calls it: it reports, and the step that called it records. The list is posted to the ticket with
  `tracker`'s `post decisions`.
- Run facts (path, branch, base sha, PR url, created ticket ids, confidence) are not decisions; they are in `run.md`
  ([task-folder.md](task-folder.md)).

## Claims

One live run per task folder ([ADR 21](../docs/decisions/0021-claim-a-task-folder.md)). The file `claim` in the
folder names the holder: `<run-id> <host> <UTC start time>`. The run id is the Claude Code session id
(`CLAUDE_CODE_SESSION_ID`) unless one is passed.

- **Live** means renewed in the last 120 minutes. Each `log`, `decide` and `call` by the holder renews it,
  and so does `claim` with the same id.
- While another run's claim is live, `claim`, `log`, `decide`, `call` and `move` exit 2, write nothing and name the holder.
- A stale claim is taken over by `claim`, `log` or `decide`, which logs
  `ship done <time> status.md claim taken over from <run-id> (<host>, since <time>)`.
- `log` and `decide` take a free claim. `log` releases its own after a `stopped` line or `retro done`, so any
  session can pick up the answer. `release` does it by hand; it refuses another run's claim, even a stale one.
- Without a session id (another harness), `log`, `decide`, `call` and `move` check nothing. Such a run calls `claim` with its
  own id at start and resume and again before 120 minutes pass, and `release` at a stop and at the end.
- Never delete another run's claim to get past a refusal. A person who knows that run is dead may.

## Loop cap

A loop never starts build unchecked ([ADR 10](../docs/decisions/0010-loop-cap.md)).

- **Rounds** are the `build done` lines since the last `plan done`: `factory-task rounds <folder>`. A new plan
  starts a fresh count.
- **The cap** is the N of the last `ship done <time> status.md loop cap raised to <N> user: <their words>` since
  the last `plan done`, else the N of the last `ship done <time> status.md loop cap: <N>` since the last tier line,
  else the tier default (T0 2, T1 3, T2 3; a tier that cannot be read counts as T2). `ship` logs the
  `loop cap: <N>` line after each tier line, with its **max build rounds** for the tier
  ([ADR 26](../docs/decisions/0026-enforced-loop-cap.md)).
- **At the cap.** When a `<review|verify|finalize> loop` is the last line and rounds ≥ cap, `ship` does not run
  build. It logs `ship stopped <time> status.md loop cap <N> reached`.
- **Enforced.** `factory-task call <folder> build …` is refused when a round is about to start (the last build was
  looped) and rounds ≥ cap, and so is `log <folder> build done …` at rounds ≥ cap. A call whose reason starts with
  `skipped: ` is not refused. The refusal exits 2, writes nothing and names the lines to log next.
- **Raises.** A new `loop cap raised to <N>` line needs `user: <their words>` and an N above the current cap. A
  `loop cap: <N>` line needs a whole number of 1 or more, comes after a tier line and before the first build line
  after it, so a run at the cap cannot lift it with that line alone. A new tier line resets the cap, and the script
  cannot tell whether that re-tier was needed. A raise already in a folder counts, with or without words.
- **Repeated finding.** Before acting on a loop, `ship` compares its file's findings (`file:line` and reason)
  with the previous loop's file. When a finding that a round claimed to fix is back, it logs
  `ship stopped <time> status.md repeat finding <file:line>`, whatever the count.
- **The stop** shows one line per round: what that round's `build done` reason fixed, and what the next loop
  sent back, with repeats marked. Then it asks one question:
  - **one more round**: log `ship done <time> status.md loop cap raised to <N+1> user: <their words>`, N being
    the current cap, then build. A raise logged after a loop line settles both checks for that loop;
  - **back to plan**: the plan is wrong; re-run `plan` (its `plan done` resets the count);
  - **back to understand**: the problem is misunderstood; re-run `understand`, then `plan`;
  - **stop here**: log `ship stopped <time> status.md loop cap <N>: stopped by user`, then run `retro`.
