# calls.log

What each step called: the variants it applied, the skills it ran, the methods it picked and the workers it
dispatched ([ADR 17](../docs/decisions/0017-calls-log.md)). A separate file, so resume never keys on it.

```
<step> variant|skill|method|agent <YYYY-MM-DDTHH:MM:SSZ> <name> <file> [model=<m>] [<reason>]
```

```
bash <this folder>/factory-task call [--model <m>] <folder> <step> <kind> <name> <file> [<reason>]
bash <this folder>/factory-task calls --check <folder>
```

- The script writes the UTC time, as `log` does, and checks the step, the kind, a one-word name, the file as for
  `log`, and a one-line reason. `<file>` is `-` when the call left none. An `agent` line needs `--model`.
- `key=value` fields sit between the file and the reason and come only from flags; `model=` is the one written
  today, and `source=` is kept for a later hook writer.
- A call that would have run but did not is logged with a reason starting `skipped: `
  (`verify skill <time> anmarkoulis:manual-test - skipped: no running app`).
- **Who logs.** `ship`: `<step> skill anmarkoulis:<step>` before each step it runs (`simplify skill simplify`), and
  a step it skips. Every skill with layers: one `variant` line per variant it applied, `<step>` being its own name
  ([resolving layers](layers.md#resolving-layers)). `delegate`: one `agent` line per worker, with its result file and its model (the one passed, else the
  agent's own, else the session's), or `method inline`. Any other step: each skill it calls, each method it picks (a debugging method, a build
  method), and each call it skips, with the reason.
- Only inside a task folder. A run without `calls.log` (older runs) still resumes and reports.
- `calls --check` compares what status.md says ran with what calls.log holds, and prints one line per gap, then
  exits 1; with none it prints `calls: all logged` and exits 0:
  - `not logged: variant <name> (<skill> ran)`: a variant on the last `ship … resolution:` line whose skill ran
    (a status.md step, or a call line's step or name) has no `variant` line. No `resolution:` line prints
    `not checked: variants (no resolution: line in status.md)`.
  - `not logged: step <step>`: a status.md step other than `ship` that no call line has as its step or its name
    (`<step>` or `anmarkoulis:<step>`).
  - `not logged: agent result <file> (<name>)`: an `agent` line, not skipped, whose file is `-` or missing.
