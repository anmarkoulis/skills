---
name: manual-test
description: Use as level L3 of anmarkoulis:verify, or when a user-facing, security or outbound-call change needs hands-on proof in the running app, or verify needs to know whether a manual pass is possible and which cases it covers. Drives the app one script per flow and writes verify/manual.md.
---

# manual-test

Drives the running app through the cases the change must satisfy and records what was seen. Writes
`verify/manual.md`, plus one script per flow and one screenshot per case in `verify/manual/`, in the task folder;
never edits repo files, except a bug's base vs fix swap ([tester-brief.md](tester-brief.md)), which it restores. Contracts and evidence
rules: [status](../../../contracts/status.md), [results](../../../contracts/results.md). `ft` means
`bash <plugin root>/contracts/factory-task`; the plugin root is three directories above this skill's base
directory.

**Layers:** resolve them first ([resolving layers](../../../contracts/layers.md#resolving-layers)).

**Inputs:** the task folder (`ticket.md` for the type, `plan.md`, `spec.md` if present, the regression map in
`verify.md`, the base sha in `decisions.md`). The run is one worker, picked with `anmarkoulis:delegate`, role
`manual-tester`; the brief is [tester-brief.md](tester-brief.md) with the case list (step 1), how to reach the app (step 2), the
task folder and the overrides it resolved. Inline, follow tester-brief.md yourself.

## 1. Cases

From the plan, the spec and the regression map, one row per case: id | what to do | expected. Include the
failing path the change fixes, the happy path, and one neighbouring flow from the map that shares code. A case is
a browser flow or a replayed request (a saved `curl` command or a captured HTTP request, such as a pentest
finding's). Show the list to the user unless it was given.

## 2. Reach the app

- **How:** the **how to reach the app** a layer sets; else start it as the README, Makefile or compose file
  says; else ask for a URL.
- **Login:** the **login** a layer sets; else a local or test account; else ask.
- **API only** (no UI): the evidence is request and response transcripts (`curl`) saved in `verify/manual/`, not
  screenshots.
- **Real accounts:** real external accounts or services (third-party providers, mail, production-like tenants)
  only with the user's yes for that action, after naming the account and the undo. In the browser, block
  requests to non-local hosts and log them.

No runnable app, no UI or API for the touched code, or no way to log in: write `not applicable: <reason>` as the
whole of `manual.md` (for example "library with no service"). Never leave it empty and never report a pass.

## 3. Run and record

The worker, or this session inline, follows [tester-brief.md](tester-brief.md): run, base vs fix for a bug, and
`verify/manual.md`.

Log `ft log <folder> manual-test done verify/manual.md <cases run, verdict>`; not applicable:
`ft log <folder> manual-test skipped verify/manual.md <reason>`. Then print the [step report](../../../contracts/results.md#step-report) (a plain-words paragraph on what was done and why, the verdict, files by absolute path, what comes next).

Only when the caller passed a `report: short` line: append that report to `reports/manual-test.md` in the task folder instead, and
print this one line and nothing else: `manual-test: <verdict>, <what happened>. Report: <absolute path of reports/manual-test.md>`.
Without that line, print the full report: the paragraph, the verdict, absolute paths, what comes next.

## Override points

| Point | Default | Allowed |
|---|---|---|
| how to reach the app | README, Makefile or compose file, else ask for a URL | `set` |
| login | a local or test account, else ask | `set` |
| real-account rules | ask before each action on a real account | `extend` (tighten only) |
