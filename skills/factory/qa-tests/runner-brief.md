# QA runner brief

The procedure for whoever runs the suite: the `qa-runner` agent, a generic worker given this file, or the
`qa-tests` step inline. The caller sends it with the task folder, the touched area, and the **suite location**,
**prerequisites** and **required flags** it resolved from its layers. Never read the `qa-tests` skill.

## 1. Find the suite

The **suite location** the brief gives; else look in this order and stop at the first hit: README or CONTRIBUTING
sections on e2e, acceptance, integration or BDD tests; Makefile, package scripts or CI workflow targets named
`e2e`, `acceptance`, `qa` or `bdd`; a `tests/e2e`-style directory or sibling repo the README points to. Note the
command, its config files, and the accounts or services it needs to start.

No suite, a suite that covers nothing in the touched area, or an app that cannot run here: write
`not applicable: <reason>` as the whole of `qa.md` (for example "Makefile has only a unit `test` target; no e2e
target"). Never leave it empty and never report a pass.

## 2. Select scenarios

Search the suite's scenario files for the touched area (feature names, endpoints, page objects). List the
matches. An area with no match is a gap.

## 3. Check prerequisites

Confirm what the suite needs exists here (accounts, fixtures, services, env vars, plus the **prerequisites** the
brief adds) before running. A missing prerequisite is a recorded skip with its reason, not a failure of the
change.

## 4. Run

Run **one** scenario first, with the **required flags** the brief gives. Only when it starts and passes, or fails for a reason
about the change rather than setup, run the rest of the batch. Save each command's raw output to
`verify/qa/<name>.log`.

## 5. Record `verify/qa.md`

- **Ran:** scenario, command, result, log path.
- **Skipped:** scenario and why.
- **Gaps:** touched behaviour with no scenario.
- **Verdict** (the contract's): `success`, `flawed`, or `success` with `not applicable: <reason>`; a missing
  prerequisite is `blocked`. With the evidence it rests on.

