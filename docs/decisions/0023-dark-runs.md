# 23. Dark runs at T0

Date: 2026-12-19. Status: accepted.

## Context

Every commit, push, PR and ticket write needs the user's yes, at every tier. That is right for T1 and T2, but it
keeps even a trivial T0 from running while nobody watches (#104). `factory-task` already enforces the order of the
steps ([ADR 20](0020-enforced-transitions.md)) and allows one run per folder ([ADR 21](0021-claim-a-task-folder.md)).
A `claude -p` run cannot ask: with `--permission-prompts none`, prompting calls are denied and `AskUserQuestion` is
removed.

## Decision

- Going dark takes two things: a layer sets `finalize`'s **unattended** point to `on` (default `off`, T0 only), and a
  person says yes for that ticket after intake and tier. The yes covers commit, push and PR.
- The yes is a `ship … dark: cap=<tokens> user: <words>` line in `status.md`. A run is dark because the folder says
  so, whichever session resumes it. `dark: off` or a later tier line ends it.
- A dark run never merges, whatever a layer's merge policy says, never writes to the ticket and never cleans up.
- It fixes review findings the ticket requires, drops optional hardening and lists both in the PR body, with the rest
  of its evidence. It follows CI to green.
- The budget is a token cap per ticket, 5M by default, counted from `status.md` over all runs. `ship` checks it before
  each step, and `log` refuses further steps past it, or when no step since the yes has a token count. `--max-budget-usd` limits a single run as well.
- A question only a person can answer is written to `question.md` and the run stops. This holds for every run that
  cannot ask, dark or not.

## Rejected

- `tier`'s own T0 verdict starts a dark run: a wrong T0 would reach a pushed PR unseen.
- The yes alone, without the override point: nothing would mark which repos are trusted to run headless.
- Detecting a headless session: the docs name no signal for it, and the `dark:` line makes it unnecessary.
- A dollar cap per ticket: `cost=` is never filled in by itself ([ADR 18](0018-tokens-from-transcript.md)), so it needs
  a price table to maintain.
- Only `--max-budget-usd`: it counts one run, not the ticket, and leaves no line in `status.md`.
- Stopping on every review finding: most runs would end there.

## Consequences

- The script cannot tell whether a person really wrote the `user:` words, nor stop a merge. It refuses a new cap that
  does not follow a logged budget stop, but a run that logs `dark: off` or a `tier` line first gets around that. Every
  such line is easy to find in `status.md`; a protected default branch covers the merge.
- A step can overshoot the cap, since tokens are counted when its line is logged. `--max-budget-usd` can end a run
  inside a step, which then keeps its claim for up to 120 minutes.
- Without `jq` or a session transcript no tokens are counted, so a folder cannot go dark, and a dark run
  without them stops after its first step.
- Starting dark runs without a person at the keyboard is left to a dispatcher (#105).
