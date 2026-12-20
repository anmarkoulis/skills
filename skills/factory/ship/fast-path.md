# T0 fast path

At T0, after `tier` (intake's stop logged as inactive), `ship` follows this file instead of invoking
`understand`, `plan`, `build`, `review`, `verify` and `retro`: one file loaded instead of six skills
([ADR 19](../../../docs/decisions/0019-token-cuts.md)). It writes the same files and the same `status.md` step
names, so a run resumes through `ship`'s resume table; at T0, the step the table names is re-entered here. A
re-tier to T1 or T2 leaves the fast path: the next step runs its full skill. `finalize` still runs its own skill,
with every ask; in a [dark run](dark.md), that file says what replaces each ask. A stop that a layer or the user made active at T0 still runs after its step, as `ship`'s Stops
says. Rules: [status](../../../contracts/status.md), [results](../../../contracts/results.md).

**Loop cap:** log `ft log <folder> ship done status.md loop cap: <N>` right after the tier line. `ft` refuses a build
round past it ([loop cap](../../../contracts/status.md#loop-cap)).

**Before the first step:** for each declared layer, lowest first, invoke `<prefix>-<step>` for each step this
file stands in for (understand, plan, build, review, verify, retro) when it exists, log each `ft call <folder> <step> variant <name> -`, and
use what they set below (test, lint and L1 commands, extra brief rules, review rules file). Before each step
below, log `ft call <folder> <step> method fast-path -`. Each step logs its status line when it ends, not batched with the next, and
gives its step report: with `report: short`, the one line alone, its path being the file the step logged (the
steps below write no `reports/` file); with `full`, a few lines.

1. **understand.** Read the code the request touches. If it already does what is asked, say so and ask before
   going on. Log `ft log <folder> understand skipped ticket.md T0 fast path` and
   `ft call <folder> understand skill anmarkoulis:understand - skipped: T0 fast path`.
2. **plan.** Write `plan.md`: goal, files, the failing test and the command that runs it, the verify command.
   Not posted. Log `ft log <folder> plan done plan.md <one line>`.
3. **build.** Inline, by the rules of [../build/brief.md](../build/brief.md) plus the layers' extra brief rules:
   test first, `impl/red1.log` and `impl/green1.log`, `impl/prod.patch`, no commit. Re-run the test command and
   the lint command into `impl/lead-1.log`; write `impl/status.md`. Log
   `ft log <folder> build done impl/status.md <what was built>`. On a loop, round N uses `red<N>`, `green<N>` and
   `lead-<N>` and logs `build done impl/status.md round <N> ← <review|verify>: <reason>`.
4. **review.** Read your own diff against the base sha with the checklist in
   [../review/reviewer-brief.md](../review/reviewer-brief.md) and the review rules file read from the base
   branch. Write `review.md`, marked not independent. Show the findings with the scope table from
   [stops.md](stops.md); the user keeps or drops each, and each dropped one:
   `ft decide <folder> review rejected user <finding> <reason>`. A kept finding that
   needs code:
   `ft log <folder> review loop review.md →build <findings>`, then `ship`'s loop cap and back to step 3. None:
   `ft log <folder> review done review.md <what was reviewed>`.
5. **verify.** L1 only: the layer's L1 commands, else the test and lint commands. Write `verify.md` (each
   command, its log under `verify/`, pass or fail) and `gaps.md` (what L1 does not prove; L2 and L3 not run at
   T0). A failure: `ft log <folder> verify loop verify.md →build <reason>`. A pass:
   `ft log <folder> verify done verify.md <what passed>`.
6. **finalize.** Run `anmarkoulis:finalize` as `ship`'s "Running a step" says.
7. **retro.** One line, no `retro.md`: `ft log <folder> retro done status.md <friction in a few words, or no
   friction>`. When the friction deserves a skill edit, say so and offer the full `anmarkoulis:retro`.
   Then run `ft recap <folder> <base>` and copy its output into the reply line for line, the paths and the `Code:`
   line included, as `ship`'s Stops says.
