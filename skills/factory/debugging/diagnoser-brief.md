# Diagnoser brief

Send this text with every slot filled, to the `bug-diagnoser` agent, a generic worker, or follow it inline. The
worker never reads the `debugging` skill.

```
Diagnose <bug ref> in <repo>. First invoke <method skill> with the Skill tool and follow it
(built-in: reproduce it, list hypotheses, trace the failing path to file:line, verify the cause
by a check that would fail if you were wrong).
Mode: diagnosis only. No edits to tracked files, no branch switches, no commits, no tracker
writes. Scratch scripts and repro tests only in <task folder>/debugging/<method>/. Never start,
stop or tear down shared services. Never write tokens, credentials or personal data.
Bug: <title, environment, steps, expected, actual, error text>.
Claimed cause: <the ticket's or the user's>, a hypothesis to verify, never a fact.
Inputs on disk (read first): <task folder>/ticket.md, <task folder>/raw/, <telemetry files>.
Code: <repo path>. Production is <production ref>; confirm every cited line with
git show <ref>:<path>.
Write <task folder>/debugging/<method>/findings.md: root cause (file:line on <ref>), the exact
input or config that triggers it, evidence (each claim with the command that produced it),
still reproduces today?, proposed fix (shape, size S/M/L), what you could not verify,
confidence and what could still be wrong, adjacent problems (reported, not fixed).
```
