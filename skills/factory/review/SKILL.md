---
name: review
description: Use as the review step of anmarkoulis:ship, after build and simplify and before verify, to review the change at the depth the tier sets, agree which findings to fix, and loop the fixes back to build.
---

# review

Thin by design: it picks the reviewer and the depth, and owns the loop. The review itself is done by a review
skill. Writes `review.md` in the task folder. Contracts: [status](../../../contracts/status.md), [results](../../../contracts/results.md).
`ft` means `bash <plugin root>/contracts/factory-task`; the plugin root is three directories above this skill's
base directory.

**Layers:** resolve them first ([resolving layers](../../../contracts/layers.md#resolving-layers)).

## 1. Depth by tier

| Tier | Review | Independent? |
|---|---|---|
| T0 | local review: this session reads the diff against the base | no |
| T1 | fresh-context review: a subagent that sees only the diff, the ticket and the rules | yes |
| T2 | `anmarkoulis:deep-review`, security lens on, its lenses each in a fresh context | yes |

Without subagents, a T1 or T2 review runs inline and is recorded as **not independent** in `review.md` and in
`status.md` (`ship … fallback: review inline, not independent`). An agent's approval never counts as a
person's.

## 2. Run it

- **Reviewer:** the **review skill** a layer sets; else, at T2, `anmarkoulis:deep-review`, given the tier and
  `<task folder>/review/` as its report folder; else Claude Code's built-in `code-review` when present; else
  the checklist in [reviewer-brief.md](reviewer-brief.md).
- **Rules:** the **review rules file** (default `REVIEW.md` at the repo root), read from the base branch
  (`git show <base>:REVIEW.md`), so the change under review cannot edit its own rules.
- Give the reviewer the text of [reviewer-brief.md](reviewer-brief.md), filled in with the diff against the base sha from `run.md`,
  `ticket.md`, `plan.md` and the rules.
- **Who runs it** at T1: a worker picked with `anmarkoulis:delegate`, role `reviewer`, result file
  `review/deep.md`. At T2, deep-review runs in this session and gives each lens its own fresh context; its
  `review/review.md` is the result file. Inline is the not-independent case above.

## 3. Agree and fix

Write `review.md`, merging the result files: reviewer, depth, independent or not, and each finding with severity and `file:line`. Show
the findings with the scope table from [../ship/stops.md](../ship/stops.md); the user keeps or drops each. Each
dropped finding: `ft decide <folder> review rejected user <finding> <reason>`.

- Findings kept that need code: log `ft log <folder> review loop review.md →build <findings, in short>`; `ship` sends it
  to build, then review and verify run again.
- No findings kept: log `ft log <folder> review stopped review.md awaiting answer` when the tier has a review stop,
  otherwise `ft log <folder> review done review.md <what was reviewed, no findings kept>`.

Then print the [step report](../../../contracts/results.md#step-report) (a plain-words paragraph on what was done and why, the verdict, files by absolute path, what comes next).

Only when the caller passed a `report: short` line: append that report to `reports/review.md` in the task folder instead, and
print this one line and nothing else: `review: <verdict>, <what happened>. Report: <absolute path of reports/review.md>`.
Without that line, print the full report: the paragraph, the verdict, absolute paths, what comes next.

## Override points

| Point | Default | Allowed |
|---|---|---|
| review skill | T2 `anmarkoulis:deep-review`; else built-in `code-review`, else the checklist in reviewer-brief.md | `set` |
| review rules file | `REVIEW.md` at the repo root, read from the base branch | `set` |
| extra reviewers | none | `extend` (for example a domain reviewer agent) |
