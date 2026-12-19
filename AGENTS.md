# Working on this repo

The repo root is the `anmarkoulis` plugin root: `.claude-plugin/` holds both `plugin.json` and the one-plugin
`marketplace.json`. Skills are grouped by folder: the factory pipeline in `skills/factory/<skill>/`, general
skills in `skills/generic/<skill>/` ([ADR 9](docs/decisions/0009-one-personal-plugin.md)). A skill ships only
once its path is in the `skills` list in `plugin.json`. General skills do not reuse a factory step's name.
Plugin agents go in `agents/` at the root. Skills for working on this repo itself go in `.claude/skills/`, which does not ship.

## Editing a skill

- [contracts/](contracts/README.md) is the single source of truth for the task folder, `status.md`,
  stops, verdicts, layers and override points, one file per topic. Change a shared rule there, and only there.
- A step's procedure lives in that step's skill. `ship` holds order, stops, loops and `status.md`, plus the T0
  fast path ([ADR 19](docs/decisions/0019-token-cuts.md)).
- Every core skill ends with its **Override points** table, with settled defaults
  ([ADR 3](docs/decisions/0003-override-points.md)).
- Optional libraries (superpowers, mattpocock-skills) are accelerators: each step works without them
  ([ADR 6](docs/decisions/0006-soft-dependencies.md)).
- Name any Claude Code-only feature a skill uses, with its inline fallback
  ([ADR 8](docs/decisions/0008-claude-code-first.md)).
- A settled design decision gets an ADR in `docs/decisions/`; open work is a GitHub issue linked from the
  spec, #1.

## Checking a change

- Scripts run on bash 3.2 (macOS `/bin/bash`) as well as bash 5: `bash tests/factory-task.test.sh`, and
  `shellcheck` on `contracts/factory-task` and `tests/*.sh`. CI runs both. Without a local shellcheck:
  `docker run --rm -v "$PWD:/mnt" -w /mnt koalaman/shellcheck:stable contracts/factory-task tests/*.sh`.
- `claude plugin validate .` after touching `.claude-plugin/`.
- A skill is done only once it has been tried in a session started with `claude --plugin-dir .`.
- Evals, locally only: `evals/` holds one trigger case per skill, near misses for skills that overlap, and a few
  behaviour cases, on a shared fixture repo (`evals/fixture/`). Run them in two passes, since a tool grant applies
  to every case and Bash changes which skill fires:
  `claude plugin eval . --model haiku --runs 1 --ablation none --no-publish --trust-plugin --threshold 0 --scaffold --tag trigger --tag near-miss`, then
  `claude plugin eval . --model haiku --runs 1 --ablation none --no-publish --trust-plugin --threshold 0 --scaffold --allow-tools Bash Write --tag behaviour`. `--case '<skill>-*'` runs one skill's cases;
  `--no-publish` keeps the report in `evals/results/`. A changed skill keeps its cases passing, and a new skill
  gets a trigger case.

## Running the factory on this repo

Run `anmarkoulis:ship` here from a session started with `claude --plugin-dir <worktree or .>`, so it uses the
skills on the branch, not the installed copy in `~/.claude/plugins/cache/`. `--plugin-dir` wins over an
installed `anmarkoulis` of any version; nothing needs disabling.

factory layers: sk

The `sk` layer's variants are in `.claude/skills/sk-<step>/`; path rules for review and build are in
[REVIEW.md](REVIEW.md).
