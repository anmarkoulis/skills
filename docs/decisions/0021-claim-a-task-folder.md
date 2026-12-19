# 21. Claim a task folder for one run at a time

Date: 2026-12-19. Status: accepted.

## Context

Two sessions could resume the same task folder: both read the last `status.md` line, both continued, and their
lines interleaved (#101). That is rare with one person driving and certain once a dispatcher starts runs (#105).

## Decision

- A file `claim` in the task folder names the run that holds it: run id, host, start time. `factory-task claim`
  and `release` manage it. The file's modification time is its last renewal.
- The run id is the Claude Code session id, which every shell call of a session already has. Another harness
  passes its own.
- `log`, `call` and `move` refuse while another run's claim is live, so a run that skipped `claim` still cannot
  interleave.
- `log` and `call` renew the claim, which keeps a long build alive as long as it logs something every 120 minutes.
  After that the claim is stale, and a takeover is logged as a `ship` line.
- `log` releases the claim on a `stopped` line and on `retro done`. A stopped run waits for a person, who may
  answer in another session.
- Creation uses the shell's noclobber. A takeover happens under a lock file (`claim.lock`), created the
  same way, which is then renamed onto the claim, so of several runs one wins. Not `mkdir`: with uutils coreutils
  (Ubuntu 26.04) several runs can create the same directory (#119).

## Rejected

- Checking only in `claim`: protection would rest on the model running it first.
- Moving the stale file aside and putting a wrong one back: the claim is briefly missing, so a third run can win too
  (33 of 40 races with ten runs had more than one winner).
- A live process check: the shell that runs the script ends at once, and a process id means nothing on another host.
- A 30 minute limit: a long build round that logs nothing could lose its claim.
- `ship` releasing around every stop: a forgotten release blocks others until the claim goes stale.
- A `--force` flag and a configurable limit: nobody needs them yet, and a person can delete the file.

## Consequences

- A crashed run blocks its folder for up to 120 minutes. One killed during the takeover itself leaves `claim.lock`,
  which a person removes; the refusal names it.
- A holder that logs nothing for 120 minutes can be taken over. Its next `log` is then refused.
- Without a session id, `log`, `call` and `move` check nothing.
- The claim moves with the folder, so `move` needs no extra step.
