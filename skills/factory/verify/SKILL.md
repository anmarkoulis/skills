---
name: verify
description: Use as the verify step of anmarkoulis:ship, after review and after every build round, or when asked to "verify", "test this branch" or "what is covered", to prove the change works at the levels the tier requires and to write down what is not proven.
---

# verify

Prove the change works and say what is not proven. Writes `verify.md`, `gaps.md` and logs under `verify/`.
Never reports a pass without the command and its output. Never edits production code: a failure goes back to
build. Contracts and evidence rules: [status](../../../contracts/status.md), [results](../../../contracts/results.md).
`ft` means `bash <plugin root>/contracts/factory-task`; the plugin root is three directories above this skill's
base directory.

**Layers:** resolve them first ([resolving layers](../../../contracts/layers.md#resolving-layers)).

## 1. Regression map, always first

At the top of `verify.md`, record the tree under test (HEAD sha) and the base sha from `decisions.md`; every diff
and A/B uses those exact shas. Read the diff against the base and list every touched function or flow and its
callers (grep, or a code-graph tool if the repo has one). For every route, URL, request or response field,
permission or file format the diff changes, also list its **outside consumers** (other repos, clients, infra
configs) and check each; a removed or renamed one is a breaking change until each consumer is checked. Every
level below takes its scope from this map.

## 2. Levels

The tier sets the required levels: T0 L1; T1 L1–L2; T2 L1–L3 plus the base-vs-fix A/B and the outside
consumers. Run each required level; skip one only with a written reason, shown at the stop.

- **L1, always:** the **L1 commands** (default: the repo's documented test, lint and build commands) for the
  touched code and every caller in the map. Tests that need an emulator or a container run against it.
- **L2, acceptance suite:** the **L2 command** (default `anmarkoulis:qa-tests`). When it reports
  `not applicable`, copy the reason into `gaps.md` as `L2 not applicable: <reason>`.
- **L3, manual:** the **L3 procedure** (default `anmarkoulis:manual-test`); a `not applicable` goes to `gaps.md`
  as `L3 not applicable: <reason>`. Required for security, outbound-call and
  user-facing changes. For a bug, manual-test runs each case on the base and on the fix; a case the base does not
  reproduce goes to `gaps.md` as `L3 unproven: base did not reproduce <case>`, and the verdict is `manual`, never
  a pass.
- **L4, after deploy:** staging or production retests and monitoring, plus the **L4 follow-ups** a layer adds.
  List them as follow-ups; never run them unasked.
- **A/B (T2):** run the new tests on the base without the production change and show they fail, using the **A/B
  mechanism** (default: rule 4 of [../build/brief.md](../build/brief.md)).

## 3. Runs

`verify.md` holds numbered runs. Each run: level, exact command, result (pass, fail, skipped), log path under
`verify/`. After every build round, and after any production line changes, add run N+1 with the same L1 and L3
commands. Narrowing a required rerun makes the step `changed`, not `done`, and names the stale run in
`gaps.md`.

## 4. Gaps

`gaps.md`: what is covered, what is not and why, and what needs approval to check (real third-party accounts,
staging, production data). Add items found but out of scope, one line each.

## Done

- All required levels pass: `ft log <folder> verify stopped verify.md awaiting answer` when the tier has a verify stop,
  otherwise `ft log <folder> verify done verify.md <levels run, all pass>`.
- A failure: verdict `flawed`, log `ft log <folder> verify loop verify.md →build <failing command, in short>`.
- Something only a person can check: verdict `manual`, stop and ask.

Then print the [step report](../../../contracts/results.md#step-report) (a plain-words paragraph on what was done and why, the verdict, files by absolute path, what comes next).

Only when the caller passed a `report: short` line: append that report to `reports/verify.md` in the task folder instead, and
print this one line and nothing else: `verify: <verdict>, <what happened>. Report: <absolute path of reports/verify.md>`.
Without that line, print the full report: the paragraph, the verdict, absolute paths, what comes next.

## Override points

| Point | Default | Allowed |
|---|---|---|
| L1 commands | the repo's documented test, lint and build commands | `set` |
| L2 command | `anmarkoulis:qa-tests` | `set` |
| L3 procedure | `anmarkoulis:manual-test` (it falls back to a guided script with the user) | `set` |
| outside consumers | none known; grep what the map finds | `extend` |
| A/B mechanism | patch out the production diff, run, re-apply | `replace` |
| environment quirks | none | `extend` |
| L4 follow-ups | the retests and monitoring the regression map suggests | `extend` |
