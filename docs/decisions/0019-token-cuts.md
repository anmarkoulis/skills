# 19. Load less per run: T0 fast path, split contract, model per tier, briefs

Date: 2026-12-18. Status: accepted. Builds on [ADR 18](0018-tokens-from-transcript.md), whose baselines (#99)
this cuts against.

## Context

The #99 baselines on the eval fixture: a T0 run used 1,665,393 tokens over 56 turns, a T1 run 2,825,625 over 68.
Cache reads dominate (2.18M of the T0 run's usage): every turn re-reads the context, so what costs is the number
of turns and what each turn carries, not how terse a skill is. At T0, `ship` loaded nine step skills; most steps
pointed at one 2,772-word contract; four agents began by reading a whole step skill; and models were set per
role only.

## Decision

- **T0 fast path.** After `intake` and `tier`, a T0 run follows `skills/factory/ship/fast-path.md` for
  understand, plan, build, review, verify and retro, and still runs `finalize`'s own skill. It writes the same
  files and the same `status.md` step names, so the resume table and `factory-task` are unchanged; a resumed T0
  run re-enters the fast path at the step the table names. A re-tier above T0 leaves it. This is the one place
  `ship` holds procedure: one file instead of six skills is the saving, and the step names are what resume keys
  on. Layer variants still apply: the fast path resolves the
  variants of every step it stands in for.
- **Split contract.** `contracts/README.md` is an index; the rules live in `task-folder.md`, `status.md`,
  `calls-log.md`, `stops.md`, `results.md` and `layers.md`, moved without rewording. Each skill links only the
  topics it uses; `ship` no longer asks to read the whole contract first. `tests/layers.test.sh` fails on a link
  to a README anchor and on any anchor link that does not resolve.
- **Model per tier.** `delegate`'s **model per role** point also takes `role@T0|T1|T2 → model`; the tier's entry
  wins. The core default is unchanged.
- **Briefs, not skills.** `task-reviewer`, `bug-diagnoser`, `qa-runner` and `manual-tester` get a brief file
  beside the skill that calls them (`review/reviewer-brief.md`, `debugging/diagnoser-brief.md`,
  `qa-tests/runner-brief.md`, `manual-test/tester-brief.md`) and read no step skill or contract file. The
  procedure moved there; the skill points to it, and an inline run follows the same file. delegate's level-2
  fallback sends the same file.

## Rejected

- A merged `fast` step name: the resume table and `factory-task`'s checks would change for no token gain.
- A T0 section in each skill: the Skill tool loads the whole file, so the saving is small.
- Procedure inside the agent files: the generic-worker fallback would need the same text a second time.
- Seven contract files: the README's "Base vs fix" heading sits inside an example, so there are six topics.

## Consequences

- A T0 run loads intake, tier, the fast path and finalize; the re-run baselines on #99 show the change.
- A fast-path change must keep its `status.md` lines in step with the step skills it stands in for;
  `tests/layers.test.sh` checks that each line is still named.
- A new contract rule goes in its topic file; a new link to a README anchor fails the test.
