---
name: ship
description: 'Use when taking a ticket or a described piece of work from start to an open PR and a retro ("ship #42", "fix this bug end to end", "build X the full way"), or when resuming a half-done factory task folder. Not for one-line tweaks the user wants done directly.'
---

# ship

The factory's orchestrator. It owns the order of the steps, the stops, the loops and `status.md`, and nothing
else: every step's procedure lives in that step's skill, except the T0 [fast path](fast-path.md). The shared rules
are in [contracts/](../../../contracts/README.md), one file per topic; read a topic when a line here links it. `ft` below means `bash <plugin root>/contracts/factory-task`, by its absolute path; the plugin root
is three directories above this skill's base directory.

## Start

1. **New run or resume?** If the user names a task folder, or `.factory/*/status.md` (or the layer's task
   folder location) holds one whose slug matches the request, resume it (below). Otherwise start at intake.
   Claim the folder before anything else is read or written in it, on a new run as soon as intake has created it:
   `ft claim <folder>` ([claims](../../../contracts/status.md#claims)). Refused: show the holder it names and end
   the run, writing nothing; never delete the claim yourself.
2. **Layers.** Read the layer lines as [layers](../../../contracts/layers.md#layers) says. Once the task
   folder exists, log
   `ft log <folder> ship done status.md "layers: <prefix> (<level>) < … or none (from <file>; …)"`, for example
   `layers: am (user) < sk (repo) (from ~/.claude/CLAUDE.md; AGENTS.md)`.
   Then resolve ship's own points ([resolving layers](../../../contracts/layers.md#resolving-layers)).
3. **Resolution table.** For every skill of this plugin whose Override points table has a point, list which
   skills were found: the core skill plus each declared layer's `<prefix>-<skill>` that exists, for example
   `verify: anmarkoulis:verify + shop-verify` or `tracker: anmarkoulis:tracker (no layer variant)`. A missing variant means the core default applies. Print the
   table, and once the task folder exists log `ft log <folder> ship done status.md "resolution: <step>: <skills>; …"`.
4. **Accelerators.** Check the available skills for the soft dependencies each step names. Log
   `ft log <folder> ship done status.md accelerators: <present ones, or none>`, so a shallower run is visible.

## Running a step

1. **Run the core step:** log its [call line](../../../contracts/calls-log.md#callslog)
   (`ft call <folder> <step> skill anmarkoulis:<step> -`), then invoke `anmarkoulis:<step>` with the Skill tool
   and give it the task folder's absolute path, the tier, the `layers:` line and
   `report: <short or full>` (the **report detail** point). The step resolves and applies its own variants, and hands both lines to
   any skill it calls ([resolving layers](../../../contracts/layers.md#resolving-layers)).
   If `anmarkoulis:<step>` is not in the session's skills but `<plugin root>/skills/factory/<step>/SKILL.md`
   exists, follow that file as the step and log
   `ft log <folder> ship done status.md "fallback: factory skills read from disk (plugin not loaded)"`.
2. **Check the step report:** after the step returns, check that it gave its
   [step report](../../../contracts/results.md#step-report) in the form `report:` asks for: with `short`, the new
   section in `reports/<step>.md` and the one line (on the T0 fast path, the line alone). Give what is missing yourself, starting from
   the step's last `status.md` line (`ft last <folder>`), before the next ask or step. Never give it twice.
   Write one for `simplify` too.

The step writes its own files and its own `status.md` line; `ship` logs the lines for the stops and for the
steps it owns (`simplify`). A step that moves the task folder (`finalize`'s cleanup) returns its new path; use
that path from then on.

## Pipeline

| # | Step | Call | Writes |
|---|---|---|---|
| 1 | intake | `anmarkoulis:intake` | task folder, `context.md`, `ticket.md`, `run.md`, `decisions.md` |
| 2 | tier | `anmarkoulis:tier` | `tier.md` |
| 3 | understand | `anmarkoulis:understand` (bug → root cause, feature → spec); may re-tier | `combined.md` or `spec.md` |
| 4 | plan | `anmarkoulis:plan` | `plan.md` |
| 5 | build | `anmarkoulis:build` | `impl/` |
| 6 | simplify | `simplify` plus the case inventory (below); from T1 | `simplify/` |
| 7 | review | `anmarkoulis:review` | review output |
| 8 | verify | `anmarkoulis:verify` | `verify.md`, `gaps.md`, `verify/` |
| 9 | finalize | `anmarkoulis:finalize` | `pr-body.md`, PR url |
| 10 | retro | `anmarkoulis:retro` | `retro.md`, `skill-fixes.md` |

- A step whose skill is not installed is logged `ft log <folder> <step> skipped - <skill> not available` and
  `ft call <folder> <step> skill <skill> - skipped: not available`, and the run
  continues; the next step works from what exists. Never improvise a missing step's procedure.
- **T0 fast path.** At T0, once `tier` is done, follow [fast-path.md](fast-path.md) for understand, plan, build,
  review, verify and retro instead of invoking their skills; finalize still runs `anmarkoulis:finalize`. A re-tier
  to T1 or T2 leaves it: the next step runs its full skill.
- **Dark run.** At T0, read [dark.md](dark.md) when `finalize`'s **unattended** point is `on` (offer it), or when
  `ft dark <folder>` prints `dark:` (follow it).
- **Re-tier** after understand when the root cause or the spec changes the size or risk: run `anmarkoulis:tier`
  again before plan.
- **Simplify**: before touching anything, list the test cases that cover the changed code
  (`simplify/inventory-before.md`); after, list them again (`inventory-after.md`) and diff them
  (`inventory-diff.md`). A case dropped or weakened is a regression, not a simplification. `simplify` is the
  built-in Claude Code skill; without it, do the same pass inline. Log
  `ft log <folder> simplify done simplify/inventory-diff.md <what changed>`.
- **Review comes before verify.** A failed review or verify loops to build, and the whole review → verify path
  runs again. **Verify after every build round**, and again if any production line changed after a run.
- **Loop cap.** After each tier line, log `ft log <folder> ship done status.md loop cap: <N>` with the resolved
  **max build rounds** for the tier. Before any loop goes to build, check the cap and the repeated finding, and
  stop when either trips ([loop cap](../../../contracts/status.md#loop-cap)). `ft` refuses a build call or
  `build done` at the cap. A raise the user allows is logged with `user: <their words>`. The stop runs at every tier.
- **Retro runs even when the work stopped early.** After it, run `ft recap` again and copy
  its output line for line, as the [recap](#stops) says: it is the run's last output.

## Stops

The tier decides which stops are active ([stops.md](stops.md)). At an active stop, follow the [stop contract](../../../contracts/stops.md#stops):
show the file, ask **continue / change / stop here**. At an inactive stop, log
`ft log <folder> <step> done <file> <reason>`, give the step report and continue. Asks inside a step are never skipped.

**Recap.** At every active stop and at the loop cap stop, once the `stopped` line is logged and before the file and
the question, run `ft recap <folder> <base>` (the base from `run.md`) and copy its output into the reply
line for line, with either **report detail**: from `## Recap:` to the `Code:` line, every absolute path included. The links
are what the recap is for; never retype, shorten or summarise it, and never leave it only in the tool output.

When a layer or the user adds or removes a stop, log the full list of active stops after the tier line:
`ft log <folder> ship done status.md stops: <steps, or none>`. A layer that removes a
[locked stop](../../../contracts/layers.md#locked-stops) is refused: keep the stop, name the layer to the user, log
`ft log <folder> ship done status.md "refused: <prefix> cannot remove the <stop> stop at T2"` and continue. When
the user drops one for this run, end the `stops:` line with `user: <their words>`. `ft log` refuses a step out of order or an
unanswered stop ([order and stops](../../../contracts/status.md#order-and-stops)). When the user asks to leave out a
step, log `ft log <folder> <step> skipped - user: <their words>`.

The tier is not known when intake ends, so run `tier` first and then apply the intake stop for that tier,
showing `decisions.md`, `run.md` and `tier.md` together.

## Resume

Claim the folder first (Start, step 1). Then read `ft last <folder>`, key on its step and state (the first matching row wins), and say which line you
resumed from. In a run that [cannot ask](../../../contracts/stops.md#nobody-to-answer), a row that asks ends the run
instead: log its line again and print the question. Run `ft dark <folder>`: `dark:` means [dark.md](dark.md) applies: its "Run it" in a
`claude -p` session, its "After a stop" in any other. At T0, a step the table names is re-entered in [fast-path.md](fast-path.md). If the file the line names is missing, re-run that step instead of showing it.
In an older folder without `run.md`, every step takes the path, branch and base sha from `decisions.md`.

| Last line | Continue at |
|---|---|
| none | intake |
| `ship stopped … loop cap <N> reached` or `… repeat finding …` | the loop cap stop: show the rounds, log the line again, ask again |
| `ship stopped … loop cap <N>: stopped by user` | retro |
| `ship stopped … budget: …` | [dark.md](dark.md#after-a-stop), "After a stop" |
| `ship …` | apply this table to the last non-`ship` line (none: intake) |
| `debugging …` or `spec …` | re-run understand (it reuses the files that exist) |
| `qa-tests …` or `manual-test …` | re-run verify (it reuses the files that exist) |
| `<step> stopped … question.md awaiting answer` | show the question, ask it, record the answer with `ft decide <folder> <step> decided user <answer> <why>`, log `ft log <folder> <step> changed question.md <the answer>`, re-run that step |
| `<step> stopped … awaiting answer` | that stop: show the file, log the line again (it releases the claim, so any session can answer), ask again |
| `<step> stopped` with any other reason | show the reason, log the line again, ask, then re-run that step |
| `<step> changed` | re-run that step, then its stop |
| `<review\|verify\|finalize> loop` | the loop cap check, then build, round N+1 |
| `build done` | simplify (first round, from T1) or review (T0, or later rounds) |
| `build skipped` with a commit sha | review |
| `retro done` | finished; nothing to resume |
| `intake done` after a `tier done` | understand |
| `<step> done` or `<step> skipped` | the next step in the pipeline that runs at this tier |

Work already committed before intake: after intake, log understand, plan and build as `ft log <folder> <step> skipped - <commit sha>`,
then continue at review.

## Context budget

After each stop, if context use is over 40%, say so in one line and suggest the user start a new session that
resumes this task folder at the next step. Repeat after each further 10%.

## Do not

- Put a step's procedure here. Call the step.
- Continue past a "change". Log it, re-run, stop again.
- Restart at intake on resume, or infer progress from which files exist.
- Reuse an earlier ticket's answer as approval for this one.
- Commit `plan.md` or anything in the task folder.

## Override points

| Point | Default | Allowed |
|---|---|---|
| stops per tier | the table in [stops.md](stops.md) | `set`: add or remove stops per tier; a removal carries a reason, logged as `ship … loosened:`; a [locked stop](../../../contracts/layers.md#locked-stops) cannot be removed |
| max build rounds | T0 2, T1 3, T2 3 | `set`: a number per tier |
| dark token cap | `5m` tokens per ticket ([dark.md](dark.md)) | `set` |
| report detail | `short`: one line per step, the full report in `reports/<step>.md` | `set`: `short` or `full` |
| task folder search | `.factory/*/status.md` | follows `intake`'s task folder location; not set here |
