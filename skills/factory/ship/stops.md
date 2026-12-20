# Stops per tier

Core defaults; [transitions](../../../contracts/transitions) holds the same table for the script. A layer may add or remove stops per tier (`ship`'s **stops per tier** override point); a removal
carries a reason, logged as `ship … loosened:`. No layer can remove a stop marked locked
([locked stops](../../../contracts/layers.md#locked-stops)). The user can also ask for one in the current run ("also stop at
verify"); `ship` applies it at once, logs the `stops:` line, and `tier.md` records it.

| Stop | After | File shown | T0 | T1 | T2 | "change" means |
|---|---|---|---|---|---|---|
| intake | intake | `decisions.md`, `run.md` | – | – | on | edit the files, a decision with `ft decide --supersedes`, `ft log <folder> intake changed decisions.md <what>`, re-run intake |
| understand | understand | `combined.md` or `spec.md` | – | – | on | `ft log <folder> understand changed <combined.md\|spec.md> <what>`, re-run understand |
| plan | plan | `plan.md` (with the execution method) | – | on | on (locked) | revise, `ft log <folder> plan changed plan.md <what>`, stop again |
| review | review | the review output | – | – | on (locked) | loop to build, then review and verify again |
| verify | verify | `verify.md` and `gaps.md` | – | – | on | loop to build, then review and verify again |
| PR | finalize | `pr-body.md` and the PR url | – | – | on (locked) | edit body or commits, `ft log <folder> finalize changed pr-body.md <what>`, stop again |

Retro always asks before applying anything, at every tier. Tier confirmation itself belongs to `tier`.

## Scope table (plan and review stops)

Before asking, show one row per proposed change; the user keeps or drops each row.

| Change | Required by | Smallest diff that closes it | User-visible effect | Optional hardening (priced in lines) | Keep/drop |
|---|---|---|---|---|---|

Lead with the smallest change that closes the finding. Hardening is listed and priced, never included by
default. Each dropped row: `ft decide <folder> <step> rejected user <row> <reason>`.
