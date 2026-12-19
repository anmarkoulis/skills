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

Every step ends by printing a step report, before its next ask or the next step:

1. A short paragraph in plain words: what the step did and why it matters, so a person following the run
   understands it without opening files.
2. The verdict and the evidence it rests on.
3. The files the step wrote, by absolute path.
4. What comes next.

An ask inside a step opens with one line on where the step is. At an active stop, the stop's file and summary
are the report. Workers write result files; the step that called them reports.
