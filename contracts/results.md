# Results

Every step and every worker ends with one verdict plus the evidence it rests on:

| Verdict | Means | Next |
|---|---|---|
| `success` | done, with evidence | next step |
| `flawed` | the work is wrong | back to `build` |
| `blocked` | needs a person to decide or unblock | stop and ask |
| `manual` | needs a person to check what the factory cannot | stop and ask |

**Evidence rules** (no layer can loosen them): a pass needs the command and its output; a command cut off by a
timeout has not passed; a failure is not "pre-existing" until the same command on the base shows it; a source
you could not reach is "not checked", never "0" or "none".

## Step report

Every step ends with a step report, before its next ask or the next step:

1. A short paragraph in plain words: what the step did and why it matters, so a person following the run
   understands it without opening files.
2. The verdict and the evidence it rests on.
3. The files the step wrote, by absolute path.
4. What comes next.

The caller's `report:` line picks the form. Like `layers:`, a step hands it on to any skill it calls:

- **`report: short`**: append the report to `reports/<step>.md` in the task folder, under a `## <UTC time>` heading,
  then print one line: `<step>: <verdict>, <what happened>. Report: <absolute path>`.
- **`report: full`, or no line handed over** (a step run on its own): print the report and write no report file.

`ship` sets it with its **report detail** point and prints a recap with links at each stop and at the end
([ADR 24](../docs/decisions/0024-recap-and-short-reports.md)).

An ask inside a step opens with one line on where the step is. At an active stop, the stop's file and summary
are the report. Workers write result files; the step that called them reports.
