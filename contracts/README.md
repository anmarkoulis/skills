# Factory contracts

What every step skill and every layer variant relies on. Decisions behind them:
[docs/decisions/](../docs/decisions).

Skills are named `anmarkoulis:<skill>`, their Claude Code plugin name; another harness loads `<skill>`. How each
Claude Code feature the skills name maps to another harness: [docs/harnesses/](../docs/harnesses).

## Task folder

One folder per piece of work. Only `intake` creates it, with the resolver script in this folder:

```
bash <this folder>/factory-task path <slug> [<base>]     # prints the absolute path
bash <this folder>/factory-task move <slug> <from root> <to root> [<base>]
```

- Default `<repo root>/.factory/<slug>/`. `<base>` is `intake`'s **task folder location** override point.
- When the script creates the base, it writes a `.gitignore` containing `*` there, so the folder never shows in
  `git status`. An existing base is left as it is.
- `<slug>`: lowercase, `[a-z0-9._-]`, from the ticket id and title (`42-fix-login`), else from the request.
- Every other step receives the folder's absolute path from `ship` and never computes it.
- With a worktree, `intake` creates the worktree first and resolves the slug with `-C <worktree>`, so the folder
  is born there and never moves in.
- A task folder leaves a worktree only through `factory-task move`, to the main checkout (the first
  `git worktree list` entry), before the worktree is removed: `git worktree remove` deletes the ignored folder
  without a warning. `move` refuses a missing source, a source without `status.md` or with an empty one, and an
  existing target, and checks that `status.md`'s last line arrived ([ADR 13](../docs/decisions/0013-task-folders-move-home.md)).

| File | Written by | Content |
|---|---|---|
| `status.md` | every step | one line per event (below) |
| `calls.log` | `ship`, every skill with layers, `delegate`, any step that calls or skips a call | one line per call (below) |
| `context.md` | intake | summary, related items, prior work; mismatch flags at the top |
| `ticket.md`, `raw/` | intake via `tracker` | ticket summary; untouched tool output |
| `decisions.md` | intake, later steps | decided / rejected / confidence with the named missing piece |
| `tier.md` | tier | tier, signals, rules matched, reasoning, re-tiers |
| `combined.md`, `debugging/`, or `spec.md`, `spec-questions.md` | understand, via `debugging` or `spec` | root-cause verdict, or spec plus question ledger |
| `plan.md` | plan | the plan; never committed |
| `impl/` | build | brief, red and green logs, `prod.patch`, `status.md` |
| `verify.md`, `gaps.md`, `verify/` | verify | regression map, numbered runs, what is not proven |
| `pr-body.md` | finalize | PR body |
| `retro.md`, `skill-fixes.md` | retro | lessons; proposed edits, agents and checks |

## status.md

```
<step> done|stopped|changed|loop|skipped <YYYY-MM-DDTHH:MM:SSZ> <file> [cost=$<usd>] [tokens=<n>] [<reason>]
```

Write lines only through the script. It writes the UTC time (`date -u +%FT%TZ`), so the time is never typed by the
caller, and checks the step name, the state, a file without whitespace, a one-line reason, the reason a `done` or
`skipped` needs, the `→build` a `loop` starts with and a reason that does not start with `cost=` or `tokens=`; the
rest of the rules below are conventions. `--cost` (digits, up to 4 decimals) and `--tokens` (digits with an
optional `k` or `m`) sit between the file and the reason, each only when given and never empty:

```
bash <this folder>/factory-task log [--cost <usd>] [--tokens <n>] <folder> <step> <state> <file> [<reason>]
bash <this folder>/factory-task last <folder>
bash <this folder>/factory-task rounds <folder>
bash <this folder>/factory-task durations <folder>
bash <this folder>/factory-task cost <folder>
```

- The **last line** decides where a run resumes. Never infer progress from which files exist.
- `<file>` is relative to the task folder, or absolute when it lives elsewhere (a review output).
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
- Facts that are not step events use step `ship`: `ship done <time> status.md layers: me (user) < acme, shop (repo) (from ~/.claude/CLAUDE.md; AGENTS.md)`,
  `ship done <time> status.md fallback: <what> → <what>`, `ship done <time> status.md loosened: <rule> because <reason>`.

### Loop cap

A loop never starts build unchecked ([ADR 10](../docs/decisions/0010-loop-cap.md)).

- **Rounds** are the `build done` lines since the last `plan done`: `factory-task rounds <folder>`. A new plan
  starts a fresh count.
- **The cap** is the N of the last `ship done <time> status.md loop cap raised to <N>` since the last
  `plan done`, else `ship`'s **max build rounds**.
- **At the cap.** When a `<review|verify|finalize> loop` is the last line and rounds ≥ cap, `ship` does not run
  build. It logs `ship stopped <time> status.md loop cap <N> reached`.
- **Repeated finding.** Before acting on a loop, `ship` compares its file's findings (`file:line` and reason)
  with the previous loop's file. When a finding that a round claimed to fix is back, it logs
  `ship stopped <time> status.md repeat finding <file:line>`, whatever the count.
- **The stop** shows one line per round: what that round's `build done` reason fixed, and what the next loop
  sent back, with repeats marked. Then it asks one question:
  - **one more round**: log `ship done <time> status.md loop cap raised to <N+1>`, N being the current cap,
    then build. A raise logged after a loop line settles both checks for that loop;
  - **back to plan**: the plan is wrong; re-run `plan` (its `plan done` resets the count);
  - **back to understand**: the problem is misunderstood; re-run `understand`, then `plan`;
  - **stop here**: log `ship stopped <time> status.md loop cap <N>: stopped by user`, then run `retro`.

## calls.log

What each step called: the variants it applied, the skills it ran, the methods it picked and the workers it
dispatched ([ADR 17](../docs/decisions/0017-calls-log.md)). A separate file, so resume never keys on it.

```
<step> variant|skill|method|agent <YYYY-MM-DDTHH:MM:SSZ> <name> <file> [model=<m>] [<reason>]
```

```
bash <this folder>/factory-task call [--model <m>] <folder> <step> <kind> <name> <file> [<reason>]
bash <this folder>/factory-task calls --check <folder>
```

- The script writes the UTC time, as `log` does, and checks the step, the kind, a one-word name, the file as for
  `log`, and a one-line reason. `<file>` is `-` when the call left none. An `agent` line needs `--model`.
- `key=value` fields sit between the file and the reason and come only from flags; `model=` is the one written
  today, and `source=` is kept for a later hook writer.
- A call that would have run but did not is logged with a reason starting `skipped: `
  (`verify skill <time> anmarkoulis:manual-test - skipped: no running app`).
- **Who logs.** `ship`: `<step> skill anmarkoulis:<step>` before each step it runs (`simplify skill simplify`), and
  a step it skips. Every skill with layers: one `variant` line per variant it applied, `<step>` being its own name
  ([resolving layers](#resolving-layers)). `delegate`: one `agent` line per worker, with its result file and its model (the one passed, else the
  agent's own, else the session's), or `method inline`. Any other step: each skill it calls, each method it picks (a debugging method, a build
  method), and each call it skips, with the reason.
- Only inside a task folder. A run without `calls.log` (older runs) still resumes and reports.
- `calls --check` compares what status.md says ran with what calls.log holds, and prints one line per gap, then
  exits 1; with none it prints `calls: all logged` and exits 0:
  - `not logged: variant <name> (<skill> ran)`: a variant on the last `ship … resolution:` line whose skill ran
    (a status.md step, or a call line's step or name) has no `variant` line. No `resolution:` line prints
    `not checked: variants (no resolution: line in status.md)`.
  - `not logged: step <step>`: a status.md step other than `ship` that no call line has as its step or its name
    (`<step>` or `anmarkoulis:<step>`).
  - `not logged: agent result <file> (<name>)`: an `agent` line, not skipped, whose file is `-` or missing.

## Stops

At a stop, put the file in front of the user, then ask one question: **continue / change / stop here**. Before
asking, log `<step> stopped <time> <file> awaiting answer`.

- **Show the content:** print the file in full when it is short, else the sections the question is about. A
  path alone is not showing it.
- **Full paths:** name every file by its absolute path (`/Users/me/repo/.factory/42-fix-login/plan.md`, not
  `plan.md` or `.factory/…`), in the text and in the question, so it is clickable in the terminal.
- **Summary in the question:** put the 3–5 line summary in the question text itself; the question dialog can
  hide what was printed before it.

- **continue**: log `<step> done <time> <file> <what happened>`, go on.
- **change**: apply the correction, log `<step> changed … <reason>`, re-run the step, stop again. A change at
  verify or review that needs code is a loop to `build` (above).
- **stop here**: log `<step> stopped <time> <file>` and end.

Which stops are active is decided by the tier (`ship`'s stop table). Asks inside a step (which ticket, worktree
or inline, execution method unless this round's plan stop already got it, every tracker write, commit and push)
are not stops and are never skipped.

## Results

Every step and every worker ends with one verdict plus the evidence it rests on:

| Verdict | Means | Next |
|---|---|---|
| `success` | done, with evidence | next step |
| `flawed` | the work is wrong | back to `build` |
| `blocked` | needs a person to decide or unblock | stop and ask |
| `manual` | needs a person to check what the factory cannot | stop and ask |

**Evidence rules** (no layer can loosen them): a pass needs the command and its output; a command cut off by a
timeout has not passed; a failure is not "pre-existing" until the same command on the base shows it; a source
you could not reach is "not checked", never "0" or "none".

### Step report

Every step ends by printing a step report, before its next ask or the next step:

1. A short paragraph in plain words: what the step did and why it matters, so a person following the run
   understands it without opening files.
2. The verdict and the evidence it rests on.
3. The files the step wrote, by absolute path.
4. What comes next.

An ask inside a step opens with one line on where the step is. At an active stop, the stop's file and summary
are the report. Workers write result files; the step that called them reports.

## Layers

A repo declares its layers, lowest first, on one line in `AGENTS.md`, else `CLAUDE.md`, at the repo root:

```
factory layers: acme, shop
```

A person adds their own layers without touching the repo, with the same `factory personal layers: <prefix>`
line at two levels ([ADR 11](../docs/decisions/0011-personal-layer.md),
[ADR 14](../docs/decisions/0014-user-and-local-layers.md)):

- **User**, the first such line in `~/.claude/CLAUDE.md`: your defaults for every repo. They sit below the
  repo's layers, so a repo's answer beats them.
- **Local**, the first such line in `CLAUDE.local.md` at the repo root: you, in this repo only. They sit above
  the repo's layers.

Both apply. Order, lowest first: core < user < repo < local. A prefix already declared at a lower level is not
added again.

The lines are read from the files, never from what the harness happened to load. No line means core only. A
variant whose prefix is not declared is never used; a missing variant means the core default applies.

### Resolving layers

Every skill whose **Override points** table has a point resolves its own layers before its first step, inside
`ship`, called by another skill, or run on its own ([ADR 12](../docs/decisions/0012-layers-wherever-a-table-exists.md)):

1. **The list.** Use the `layers:` line the caller handed over as is: it is already ordered and deduped (a
   handed `layers: none` counts). None handed:
   read the three lines above yourself. No line found: say "layers: none" in one line and skip to the skill's first
   step. A skill this session already resolved for the same list reuses that result.
2. **The variants.** For each prefix, lowest first, invoke `<prefix>-<skill>` if it exists, and collect its
   Overrides table and the sections its cells point to. Merge them by the rule below. Inside a task folder, log
   each one: `factory-task call <folder> <skill> variant <prefix>-<skill> -`.
3. **Pass it on.** When you call another skill, hand it the `layers:` line; it resolves its own variants. A
   worker never resolves: put the overrides its work depends on in its brief.
4. **Say what applied.** Inside `ship`, its `resolution:` line covers it. Otherwise say it in one line of the
   skill's own output: `layers: <list>; applied: <variants or none>`.

### Merging

For one skill, the Overrides tables of each declared layer's `<prefix>-<skill>`, lowest first, combine as:

| Allowed | Several layers answer |
|---|---|
| `set` | the highest layer's value wins |
| `replace` | the highest layer's mechanics win |
| `extend` | every layer's additions run, after the core's, lowest layer first |

A row left at `default` is no answer: a lower layer's value stands. A higher layer may answer an `extend` point
with `set: none`: every lower layer's additions for that point are dropped, and only higher layers' additions run.

### Variant skills

A variant `<prefix>-<skill>` is config, not a wrapper: it never calls the core skill; the core skill reads it.

- **Where:** any skill folder the session loads: the project's `.claude/skills/`, the user's `~/.claude/skills/`,
  or a plugin. Resolution is by name, so a company layer can live once at user level and serve every repo.
- **Description:** says which skill it extends and that it is not for direct use, so it does not trigger on its
  own: `Extends anmarkoulis:verify for the shop repo with … Not for direct use; the core skill applies it.`
- **Body:** the Overrides table, then optional sections below it. A cell may point to a section by its heading
  (`replace: see "Jira mechanics"`), and the section is read as part of the value. A `replace` always needs one:
  a cell cannot hold mechanics.

## Override points

Every core skill ends with an **Override points** table: `point | default | allowed`, where allowed is any of
`set` (a value or command), `extend` (add steps after the core's) and `replace` (swap the mechanics). A point
not in the table is not overridable.

The contracts have no override points of their own: the task folder location is `intake`'s **task folder
location** point.

A variant skill answers with an **Overrides** table, `point | this layer` ([variant skills](#variant-skills)):

```markdown
---
name: shop-verify
description: Extends anmarkoulis:verify for the shop repo with its test commands and staging quirks. Not for direct use; the core skill applies it.
---
| Point | This layer |
|---|---|
| L1 commands | set: `make test`, `make lint` |
| A/B mechanism | replace: see "Base vs fix" |

## Base vs fix
Stop the stack, `git stash` the fix, `make up`, run the case, `git stash pop`.
```

Layers may add and tighten freely. Loosening a rule (removing a stop, skipping a level the tier requires) needs
a reason and is logged as `ship … loosened:`. Evidence rules cannot be loosened.
