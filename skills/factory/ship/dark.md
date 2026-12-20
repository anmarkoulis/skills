# Dark runs

A dark run takes a T0 task folder to an open PR with nobody watching ([ADR 23](../../../docs/decisions/0023-dark-runs.md)).
The `dark:` line in `status.md` is the user's yes for it; its format, the token cap and what the script refuses are
in [status](../../../contracts/status.md#dark-runs). `ft dark <folder>` says whether a folder is dark.

## Offer it

After `tier done` and `intake done` at T0, when `finalize`'s **unattended** point (its variants resolved as
[layers](../../../contracts/layers.md#resolving-layers) says) is `on`, ask once: **go dark / continue here**. Put
in the question the ticket, the branch, the tier reasoning, the token cap (**dark token cap**) and the dollar limit
for the run (10 unless the user names another), and what the yes covers: every commit, push and PR for this ticket,
without another ask. It never covers a merge. Never offer it in a run that cannot ask.

- **Continue here:** the run goes on as usual.
- **Go dark:** log `ft log <folder> ship done status.md "dark: cap=<tokens> user: <their words>"`. Refused because no
  line has a token count: say so and continue here. Then `ft release <folder>`, show the launch command filled in,
  and end. The user runs it.

```
cd <worktree> &&
claude -p "/anmarkoulis:ship <absolute task folder>" --permission-prompts none --permission-mode auto --max-budget-usd <dollars> < /dev/null > <task folder>/dark.log 2>&1
```

- `--permission-prompts none` needs Claude Code 2.1.259 or later. A call that would prompt is denied, so the
  permission mode must let git, `gh` and the repo's test commands through. Where auto mode is not available or
  denies them, replace `--permission-mode auto` with `--allowedTools` rules for exactly those commands.
- Add `--plugin-dir <dir>` when this session was started with it. Never `--bare`: it skips the plugin's hooks, the
  skills and `CLAUDE.md`.
- `--max-budget-usd` ends one run wherever it is, without a status line; the token cap covers the ticket. A run
  ended that way keeps its claim until it is stale ([claims](../../../contracts/status.md#claims)).

## Run it

In the `claude -p` session, resume as `ship` says, then follow [fast-path.md](fast-path.md) with these changes:

- **Before each step**, run `ft dark <folder>`. Exit 1 (over the cap, or no tokens counted): log
  `ft log <folder> ship stopped status.md "budget: <what it printed after dark:>"` and end.
- **Never log a `dark:` or a `tier` line.** Both are a person's to decide.
- **Never ask.** What only a person can answer goes to `question.md`, as
  [nobody to answer](../../../contracts/stops.md#nobody-to-answer) says: the work already exists, a finding you cannot
  place, an external failure, a push or PR that is denied. The loop cap logs its `ship stopped` line and ends.
- **Review findings.** One the ticket requires, or a defect in the new code, is kept and loops to build. Optional
  hardening is dropped. Record each with `ft decide <folder> review rejected model <finding> <reason>`.
- **Finalize** follows its [unattended](../finalize/SKILL.md#unattended) section.
- **Re-tier.** Work that turns out to be more than T0 goes to `question.md` too.
- **Retro** writes its line and offers nothing.

## After a stop

A person who resumes a dark folder in a normal session is there to answer, so "never ask" does not apply. Settle what
the last line waits for, as `ship`'s resume table says; for a budget stop, show the used tokens, the cap and the last
finished step, and ask for a new cap. Then ask:

- **go dark again:** after a question, a loop-cap stop or a run that just ended (a crash, `--max-budget-usd`), the
  `dark:` line still stands; after a budget stop, log a new one with the new cap and their words. Then `ft release` and
  show the launch command again.
- **continue here:** log `ft log <folder> ship done status.md "dark: off user: <their words>"`; the run goes on as a
  usual T0 run, asking as usual.
- **stop here:** run retro.
