---
name: qa-tests
description: Use as level L2 of anmarkoulis:verify, or when a change needs the repo's acceptance, end-to-end or QA suite run, or verify needs to know whether such a suite exists and which scenarios cover the touched area. Writes verify/qa.md.
---

# qa-tests

Runs the repo's acceptance or end-to-end suite for the touched area and records what happened. Writes
`verify/qa.md` and raw logs in `verify/qa/` in the task folder; never edits repo files. Contracts and evidence
rules: [status](../../../contracts/status.md), [results](../../../contracts/results.md). `ft` means
`bash <plugin root>/contracts/factory-task`; the plugin root is three directories above this skill's base
directory.

**Layers:** resolve them first ([resolving layers](../../../contracts/layers.md#resolving-layers)).

**Inputs:** the task folder, the touched area (from the regression map in `verify.md`), the suite location if
known. The run is one worker, picked with `anmarkoulis:delegate`, role `qa-runner`; the brief is [runner-brief.md](runner-brief.md) with these inputs and the overrides it resolved. Inline, follow
runner-brief.md yourself.

A pass needs the command and its output. Log `ft log <folder> qa-tests done verify/qa.md <scenarios run, verdict>`; not applicable:
`ft log <folder> qa-tests skipped verify/qa.md <reason>`. Then print the [step report](../../../contracts/results.md#step-report) (a plain-words paragraph on what was done and why, the verdict, files by absolute path, what comes next).

Only when the caller passed a `report: short` line: append that report to `reports/qa-tests.md` in the task folder instead, and
print this one line and nothing else: `qa-tests: <verdict>, <what happened>. Report: <absolute path of reports/qa-tests.md>`.
Without that line, print the full report: the paragraph, the verdict, absolute paths, what comes next.

## Override points

| Point | Default | Allowed |
|---|---|---|
| suite location | the search order in [runner-brief.md](runner-brief.md) step 1 | `set` |
| prerequisites | none beyond what the suite's docs name | `extend` |
| required flags | none | `set` |
