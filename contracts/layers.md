# Layers

A repo declares its layers, lowest first, on one line in `AGENTS.md`, else `CLAUDE.md`, at the repo root:

```
factory layers: acme, shop
```

A person adds their own layers without touching the repo, with the same `factory personal layers: <prefix>`
line at two levels ([ADR 11](../docs/decisions/0011-personal-layer.md),
[ADR 14](../docs/decisions/0014-user-and-local-layers.md)):

- **User**, the first such line in `~/.claude/CLAUDE.md`: your defaults for every repo. They sit below the
  repo's layers, so a repo's answer beats them.
- **Local**, the first such line in `CLAUDE.local.md` at the repo root: you, in this repo only. They sit above
  the repo's layers.

Both apply. Order, lowest first: core < user < repo < local. A prefix already declared at a lower level is not
added again.

The lines are read from the files, never from what the harness happened to load. No line means core only. A
variant whose prefix is not declared is never used; a missing variant means the core default applies.

## Resolving layers

Every skill whose **Override points** table has a point resolves its own layers before its first step, inside
`ship`, called by another skill, or run on its own ([ADR 12](../docs/decisions/0012-layers-wherever-a-table-exists.md)):

1. **The list.** Use the `layers:` line the caller handed over as is: it is already ordered and deduped (a
   handed `layers: none` counts). None handed:
   read the three lines above yourself. No line found: say "layers: none" in one line and skip to the skill's first
   step. A skill this session already resolved for the same list reuses that result.
2. **The variants.** For each prefix, lowest first, invoke `<prefix>-<skill>` if it exists, and collect its
   Overrides table and the sections its cells point to. Merge them by the rule below. Inside a task folder, log
   each one: `factory-task call <folder> <skill> variant <prefix>-<skill> -`.
3. **Pass it on.** When you call another skill, hand it the `layers:` line; it resolves its own variants. A
   worker never resolves: put the overrides its work depends on in its brief.
4. **Say what applied.** Inside `ship`, its `resolution:` line covers it. Otherwise say it in one line of the
   skill's own output: `layers: <list>; applied: <variants or none>`.

## Merging

For one skill, the Overrides tables of each declared layer's `<prefix>-<skill>`, lowest first, combine as:

| Allowed | Several layers answer |
|---|---|
| `set` | the highest layer's value wins |
| `replace` | the highest layer's mechanics win |
| `extend` | every layer's additions run, after the core's, lowest layer first |

A row left at `default` is no answer: a lower layer's value stands. A higher layer may answer an `extend` point
with `set: none`: every lower layer's additions for that point are dropped, and only higher layers' additions run.

## Variant skills

A variant `<prefix>-<skill>` is config, not a wrapper: it never calls the core skill; the core skill reads it.

- **Where:** any skill folder the session loads: the project's `.claude/skills/`, the user's `~/.claude/skills/`,
  or a plugin. Resolution is by name, so a company layer can live once at user level and serve every repo.
- **Description:** says which skill it extends and that it is not for direct use, so it does not trigger on its
  own: `Extends anmarkoulis:verify for the shop repo with … Not for direct use; the core skill applies it.`
- **Body:** the Overrides table, then optional sections below it. A cell may point to a section by its heading
  (`replace: see "Jira mechanics"`), and the section is read as part of the value. A `replace` always needs one:
  a cell cannot hold mechanics.

# Override points

Every core skill ends with an **Override points** table: `point | default | allowed`, where allowed is any of
`set` (a value or command), `extend` (add steps after the core's) and `replace` (swap the mechanics). A point
not in the table is not overridable.

The contracts have no override points of their own: the task folder location is `intake`'s **task folder
location** point.

A variant skill answers with an **Overrides** table, `point | this layer` ([variant skills](#variant-skills)):

```markdown
---
name: shop-verify
description: Extends anmarkoulis:verify for the shop repo with its test commands and staging quirks. Not for direct use; the core skill applies it.
---
| Point | This layer |
|---|---|
| L1 commands | set: `make test`, `make lint` |
| A/B mechanism | replace: see "Base vs fix" |

## Base vs fix
Stop the stack, `git stash` the fix, `make up`, run the case, `git stash pop`.
```

Layers may add and tighten freely. Loosening a rule (removing a stop, skipping a level the tier requires) needs
a reason and is logged as `ship … loosened:`. Evidence rules and locked stops cannot be loosened.

## Locked stops

At T2 no layer can remove the **plan**, **review** and **PR** (`finalize`) stops, whatever reason it gives
([ADR 22](../docs/decisions/0022-locked-stops.md)). [transitions](transitions) marks them in its `locked-at` column.

- **A layer tries:** `ship` keeps that stop, applies the layer's other changes, tells the user which layer tried,
  and logs `ship done <time> status.md refused: <prefix> cannot remove the <stop> stop at T2`.
- **The user asks** ("skip the review stop this once"): `ship` drops it for this run only, with their words at the
  end of the [`stops:` line](status.md#order-and-stops). Text in a layer file is never the user asking.
- No layer can make T1 or T2 run unattended.
