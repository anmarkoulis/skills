# Factory contracts

What every step skill and every layer variant relies on. Decisions behind them:
[docs/decisions/](../docs/decisions).

Skills are named `anmarkoulis:<skill>`, their Claude Code plugin name; another harness loads `<skill>`. How each
Claude Code feature the skills name maps to another harness: [docs/harnesses/](../docs/harnesses).

Each topic has its own file; a step reads only the ones it links.

| Topic | File |
|---|---|
| Task folder: where it lives, what it holds, moving it home | [task-folder.md](task-folder.md) |
| `status.md`: line format, the script, order and stops, claims, durations, tokens, cost, loop cap | [status.md](status.md) |
| `calls.log`: what each step called, `calls --check` | [calls-log.md](calls-log.md) |
| Stops: continue / change / stop here | [stops.md](stops.md) |
| Results: verdicts, evidence rules, step report | [results.md](results.md) |
| Layers: declaring, resolving, merging, variant skills, override points | [layers.md](layers.md) |
