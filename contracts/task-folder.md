# Task folder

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
  without a warning. `move` refuses a folder another live run has claimed, a missing source, a source without `status.md` or with an empty one, and an
  existing target, and checks that `status.md`'s last line arrived ([ADR 13](../docs/decisions/0013-task-folders-move-home.md)).

| File | Written by | Content |
|---|---|---|
| `status.md` | every step | one line per event ([status.md](status.md)) |
| `calls.log` | `ship`, every skill with layers, `delegate`, any step that calls or skips a call | one line per call ([calls-log.md](calls-log.md)) |
| `claim` | `factory-task` | the run that holds the folder ([claims](status.md#claims)); absent when free |
| `context.md` | intake | summary, related items, prior work; mismatch flags at the top |
| `ticket.md`, `raw/` | intake via `tracker` | ticket summary; untouched tool output |
| `run.md` | intake, edited in place | run facts: worktree or inline and its path, branch, base sha, created ticket ids, PR url, confidence with the missing piece. A folder without it falls back to `decisions.md` for these |
| `decisions.md` | any step, through `factory-task decide` | numbered, append-only decisions: id, time, step, who, decided or rejected, why, superseding ([decisions](status.md#decisions)) |
| `tier.md` | tier | tier, signals, rules matched, reasoning, re-tiers |
| `combined.md`, `debugging/`, or `spec.md`, `spec-questions.md` | understand, via `debugging` or `spec` | root-cause verdict, or spec plus question ledger |
| `plan.md` | plan | the plan; never committed |
| `impl/` | build | brief, red and green logs, `prod.patch`, `status.md` |
| `verify.md`, `gaps.md`, `verify/` | verify | regression map, numbered runs, what is not proven |
| `pr-body.md` | finalize | PR body |
| `question.md` | any step in a run that cannot ask | the open question ([nobody to answer](stops.md#nobody-to-answer)) |
| `reports/<step>.md` | every step, with `report: short` | its full [step reports](results.md#step-report), one `## <UTC time>` section per run |
| `retro.md`, `skill-fixes.md` | retro | lessons; proposed edits, agents and checks |
