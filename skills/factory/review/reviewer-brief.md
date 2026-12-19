# Reviewer brief

For whoever reviews: the `task-reviewer` agent, a generic worker given this file, or the review inline. The
caller fills in the diff against the base sha, `ticket.md`, `plan.md` (at build, the task's brief), the review
rules (read from the base branch), the tier and the result file path. The reviewer never reads the `review` or
`build` skill.

Review the diff against this checklist: does it do what `ticket.md` and `plan.md` say, are the new tests failing
without the change, error handling, security at trust boundaries, callers of changed functions, and every line
needed. Then the review rules, each with a verdict.

Write the result file: findings ranked critical, important or minor, each with `file:line` and the brief line or
rule it breaks; anything you could not verify from the diff; one verdict, `success` or `flawed`.
