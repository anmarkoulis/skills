---
name: finalize
description: Use before committing, pushing or opening a PR for verified work ("finalize it", "commit, push and open the PR"), and as the finalize step of anmarkoulis:ship. Load it first, before running git; it commits, pushes, opens the PR, updates the ticket, follows CI to green and applies the merge policy, each with the user's yes.
---

# finalize

Turns a verified working tree into a PR. Writes `pr-body.md` and records the PR url. Every commit, push, PR,
ticket write and merge needs the user's yes, every time. A request to finalize is not that yes. The one exception is
a dark run ([Unattended](#unattended)). Contracts:
[status](../../../contracts/status.md), [stops](../../../contracts/stops.md), [results](../../../contracts/results.md). `ft` means `bash <plugin root>/contracts/factory-task`;
the plugin root is three directories above this skill's base directory.

**Layers:** resolve them first ([resolving layers](../../../contracts/layers.md#resolving-layers)).

## 1. Check before asking

- `verify.md`'s last run passed and no production line changed after it. Otherwise go back to verify.
- `git status --short` shows only the files `impl/status.md` lists; nothing from the task folder.

## 2. Commit and push

Stop before the first git write: show the branch, the files to stage and the commit message, and end your
turn with the question. The request that started finalize is not the yes. Then, with the **git workflow**
(default: plain git and `gh`):

- Stage the changed files by name, never `git add -A`. Follow the repo's commit conventions
  (`CONTRIBUTING.md`, `AGENTS.md`, recent history); the user's own instructions win.
- Push the branch from `run.md`. Never push to the default branch.
- In a worktree, run git as `git -C <worktree>` (and gh from it); the shell may start in the main checkout.

## 3. PR

Write `pr-body.md`: what changed and why, the ticket link (GitHub: `Closes #<id>` only if the user wants the
issue closed on merge, else `Part of #<id>`), how it was verified (levels and run numbers from `verify.md`),
and the open gaps from `gaps.md`. When there is a **PR template**, `pr-body.md` follows its sections in its
order, drops its HTML comments, and answers every checklist item: ticked, or struck out with a reason. A box
left empty is not an answer; the template's sections win over a PR-body skill's own shape. With a PR-body
skill installed (for example `mattpocock-skills:pr`), use it for the text.

At T2, `pr-body.md` must also have a **Rollback** section, after the PR template's own sections when there is one:
how to undo the change, what a revert won't undo (migrations, sent messages, public API), or "nothing", and how to
tell a rollback is needed.

Show it, ask, then `gh pr create --body-file pr-body.md`. Record the url in `run.md`.

Compare the ticket with the final diff. If the scope changed, propose a ticket update through `anmarkoulis:tracker`
and post only after a yes. Then `post decisions decisions.md` (the final list, edited in place, after a yes). Move
the ticket to the **ticket state** for "in review" when a layer defines one.

## 4. CI

Watch the checks (`gh pr checks <n> --watch`). Right after `gh pr create` it can report no checks; re-run until
they are listed. A failure caused by the change goes back to build as
`ft log <folder> finalize loop pr-body.md →build <failing check>` (then review and verify run again). A failure that is
not ours needs the same evidence rule as a pre-existing test failure: the same check failing on the base.

## 5. Merge and cleanup

The **merge policy** decides: default, a person merges, at every tier; at T2 a person always merges, whatever the
policy says. Log the Done line first, then run the **cleanup commands**, only after a yes. `ft move` prints the
folder's new path; hand it back to `ship`, so later steps (retro) use it. Default, once the PR is merged, from a
worktree: `ft move <slug> <worktree> <main checkout> [<location>]` (the main checkout is the first `git worktree
list` entry), and only when it succeeds `git worktree remove <worktree>` and `git branch -D <branch>`. A failed
move stops the cleanup; report it. A PR merged after finalize ends is caught by the next `intake`'s sweep.

## Unattended

Only when the **unattended** point is `on`, the tier is T0 and `ft dark <folder>` prints `dark:` with exit 0. Anything
else: ask as above. The `dark:` line is then the user's yes for this ticket's commits, pushes and PR, so sections 2
and 3 run without asking. Everything else in them holds: the checks of section 1, files staged by name, never the
default branch.

- **PR body:** the ticket link, `Closes #<id>` unless `decisions.md` says the issue stays open, the decisions from `decisions.md` (the PR body is where a dark run's decisions go, since it never writes to the ticket), and a **Dark run** section (after the PR template's own sections, when there is one)
  that a reviewer can judge without the task folder: the `dark:` line; the tier reasoning from `tier.md`; the failing,
  then the passing test output (`impl/red<N>.log`, `impl/green<N>.log`, the lines that matter); each verify command with
  its result; every review finding and whether it was fixed or dropped, marked as a self-review; the gaps; the tokens
  used (`ft dark`). Copy no secret or private path from a log.
- **CI:** follow it as section 4 says. A failure the change caused loops to build and the fix is pushed to the same
  branch; any other failure goes to `question.md` ([nobody to answer](../../../contracts/stops.md#nobody-to-answer)).
- **Never:** merge, whatever the **merge policy** says; write to the ticket or move its state (a scope change goes in
  the PR body); run the cleanup.

## Done

Log `ft log <folder> finalize stopped pr-body.md awaiting answer` when the tier has a PR stop, otherwise
`ft log <folder> finalize done pr-body.md <PR url> <what was committed and pushed>`. Either way, before any cleanup (section 5).
Then print the [step report](../../../contracts/results.md#step-report) (a plain-words paragraph on what was done and why, the verdict, files by absolute path, what comes next).

Only when the caller passed a `report: short` line: append that report to `reports/finalize.md` in the task folder instead, and
print this one line and nothing else: `finalize: <verdict>, <what happened>. Report: <absolute path of reports/finalize.md>`.
Without that line, print the full report: the paragraph, the verdict, absolute paths, what comes next.

## Override points

| Point | Default | Allowed |
|---|---|---|
| git workflow | plain git and `gh`, branch from `run.md` | `replace` |
| merge policy | a person merges (T2 always, and every dark run) | `set` (T0 and T1 only) |
| unattended | `off`: every commit, push and PR is asked | `set` (`on`, T0 only): `ship` may offer a [dark run](../ship/dark.md) |
| ticket states | none | `set` |
| cleanup commands | after the merge: `ft move` the task folder home, then remove the worktree and branch | `set` |
| PR template | the repo's `.github/PULL_REQUEST_TEMPLATE.md`, else none (the shape above) | `set` |
