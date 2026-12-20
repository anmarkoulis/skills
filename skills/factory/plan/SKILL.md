---
name: plan
description: Use as the plan step of anmarkoulis:ship, once the work is understood, to write plan.md in the task folder (tasks, tests first, verification, agent per task) and post it to the ticket. Not for writing a design or spec; that is understand.
---

# plan

Thin by design: it turns what intake and understand settled into an ordered task list. Writes `plan.md` in the
task folder. The plan is temporary and never committed; decisions live in `decisions.md` and the ticket.
Contracts: [status](../../../contracts/status.md), [stops](../../../contracts/stops.md).
`ft` means `bash <plugin root>/contracts/factory-task`; the plugin root is three directories above this skill's
base directory.

**Layers:** resolve them first ([resolving layers](../../../contracts/layers.md#resolving-layers)).

**Inputs:** `ticket.md`, `decisions.md`, `tier.md`, and `combined.md` or `spec.md` if present.

## 1. Write the plan

With `superpowers:writing-plans` when it is installed (save its output as `<task folder>/plan.md`, not where it
would save by default). Otherwise use this shape:

```markdown
# Plan: <ticket title>
Goal: <one sentence>. Base: <base sha>. Branch: <branch>.
## Task 1: <name>
Files: <paths>. Agent: <name, or generic>.
Test first: <the failing test and the command that runs it>.
Change: <what to change, smallest diff>.
Done when: <command> passes.
## Verification
<the commands verify will run, by level>
## Out of scope
<what was decided against, from decisions.md>
```

- One task per independently testable change, in order. Every task names its failing test first.
- **Agent per task:** use the agent routing from `anmarkoulis:delegate`'s overrides for the files or role;
  else `generic`.
- Recommend an execution method for `build` (inline, subagents, one background agent) from the tier and the
  plan's size, with one line of reasoning.

## 2. Check the assumptions

Every assumption about an external library or API (a function exists, a flag behaves a certain way) is checked
against its docs or the pinned source before the plan is shown. Record each as `checked: <where>` in the task, or
remove the task's dependency on it.

Two pins that load each other (a plugin and its host, a preset and the bundled writer) are checked together:
install them side by side and run the smallest command that uses both.

## 3. Post it

Ask before posting; one ask can cover both posts. Then `anmarkoulis:tracker` `post plan comment` with `plan.md` (it
updates an existing plan comment in place). No ticket id, or the **plan destination** is `none`: skip and say so.
Then `post decisions decisions.md` when it has entries, offered even when the plan destination is `none`.

## Done

Log `ft log <folder> plan stopped plan.md awaiting answer`. `ship` shows the plan stop (`plan.md` as the
[stop contract](../../../contracts/stops.md#stops) says, with the execution method and the scope table from
[../ship/stops.md](../ship/stops.md)) when the tier has it, otherwise logs `ft log <folder> plan done plan.md <what the plan covers>`. Then print the [step report](../../../contracts/results.md#step-report) (a plain-words paragraph on what was done and why, the verdict, files by absolute path, what comes next).

Only when the caller passed a `report: short` line: append that report to `reports/plan.md` in the task folder instead, and
print this one line and nothing else: `plan: <verdict>, <what happened>. Report: <absolute path of reports/plan.md>`.
Without that line, print the full report: the paragraph, the verdict, absolute paths, what comes next.

## Override points

| Point | Default | Allowed |
|---|---|---|
| plan destination | the ticket, through `anmarkoulis:tracker` | `set` (`none` allowed) |
| plan sections | the shape above | `extend` |
