---
name: spec
description: Use as the feature branch of anmarkoulis:understand, or when a feature, improvement or a bug's missing behaviour must become a written spec with every open question answered before planning, to check the premise, grill, keep a question ledger, write spec.md, get approval and post it.
---

# spec

Turns a request into `spec.md` with every open question answered. Interactive: it runs inline in this session.
Writes `spec.md` and `spec-questions.md` in the task folder. Contracts: [status](../../../contracts/status.md), [stops](../../../contracts/stops.md).
`ft` means `bash <plugin root>/contracts/factory-task`; the plugin root is three directories above this skill's
base directory.

**Inputs:** `ticket.md`, `context.md`, `decisions.md`, the tier; for a bug's missing behaviour also
`combined.md`. Without a ticket, the user's request stands in for `ticket.md`.

## 1. Depth by tier

| Tier | Runs |
|---|---|
| T0 | premise check, then `spec.md` from the request as stated (no grill, no ledger) |
| T1 | premise check; grill and ledger only when no spec exists on the ticket |
| T2 | premise check, full grill and question ledger |

An existing spec (on the ticket or linked from it) is the input: check it against the code and the ledger
rather than starting over.

## 2. Premise check

Read the code the request touches. If it already does what is asked, write that as the first row of
`spec-questions.md` and ask the user before going on.

## 3. Grill

With `mattpocock-skills:grilling` when installed, grounded in the ticket and the code. Otherwise, built in: ask
one question at a time, each with your recommended answer and why, until every decision the spec needs is made.
Facts come from the code and the ticket; only decisions go to the user.

Every question asked or still open is a row in `spec-questions.md`:

| question | answer | who answered |
|---|---|---|

`who answered` is the user, a person named on the ticket, or `code` when the code settled it. An open row has
an empty answer.

## 4. Write

With `superpowers:brainstorming` when installed, fed the grill's result; skip its commit step and save to
`<task folder>/spec.md`, not its default location. Otherwise use this shape:

```markdown
# Spec: <title>
Problem: <who hits what, today>.
Goal: <one sentence>.
Behaviour: <numbered rules, each testable; a command or report that prints values names each value's unit and shows its exact output>.
Out of scope: <what was decided against>.
Acceptance: <the checks that prove it, one per rule>.
Open questions: none (see spec-questions.md).
```

The spec stays in the task folder, uncommitted.

## 5. Ledger check

Re-read `spec-questions.md`. While a row has no answer, the spec is not done: list the open rows, get answers,
or an owner with `deferred` as the answer (the user approves each), then update the ledger and the spec. Record each
answer that settles scope with `ft decide <folder> spec decided|rejected user <answer> <why>`.

## 6. Approve and post

Once every row is answered, show `spec.md` and ask for approval, as a
[stop](../../../contracts/stops.md#stops) shows a file. On a change, update the spec, log
`ft log <folder> spec changed spec.md <reason>` and go back to step 5. Once approved, `anmarkoulis:tracker`
`post spec spec.md` and note where it went in `run.md`. Log `ft log <folder> spec done spec.md <what the spec decides>`. Then print the [step report](../../../contracts/results.md#step-report) (a plain-words paragraph on what was done and why, the verdict, files by absolute path, what comes next).

Only when the caller passed a `report: short` line: append that report to `reports/spec.md` in the task folder instead, and
print this one line and nothing else: `spec: <verdict>, <what happened>. Report: <absolute path of reports/spec.md>`.
Without that line, print the full report: the paragraph, the verdict, absolute paths, what comes next.

The user abandons it or cannot answer a blocking row: log `ft log <folder> spec stopped spec-questions.md <reason>`; the
open rows stay in the file.

## Override points

None beyond `anmarkoulis:tracker`'s: where the spec is posted is the tracker's **mechanics of every operation**.

| Point | Default | Allowed |
|---|---|---|
| none | — | — |
