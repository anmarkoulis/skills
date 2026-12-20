#!/usr/bin/env bash
# Self-check for contracts/factory-task. Run: bash tests/factory-task.test.sh
# SC1010: 'done' here is a status.md state passed as an argument, not the loop keyword.
# shellcheck disable=SC1010
set -euo pipefail
# Run inside Claude Code, `log` would read this session's real transcript (#99).
unset CLAUDE_CODE_SESSION_ID CLAUDE_CONFIG_DIR
ft="$(cd "$(dirname "$0")/.." && pwd)/contracts/factory-task"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
git -C "$tmp" init -q
fail() { echo "FAIL: $*" >&2; exit 1; }
# The line's time in UTC seconds, replaced by T, so a check never races the clock.
nt() { sed -E 's/^([^ ]+ [^ ]+) [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z /\1 T /'; }
ok() { "$@" >/dev/null 2>&1 || fail "expected success: $*"; }
no() { ! "$@" >/dev/null 2>&1 || fail "expected failure: $*"; }
# Legal status.md lines up to an approved T0 plan, for tests that start at build (#100).
planned() {
  local t=2026-12-01T10:00:00Z
  printf '%s\n' "intake done $t decisions.md ok" "tier done $t tier.md T0: small" \
    "understand skipped $t ticket.md T0 fast path" "plan done $t plan.md approved"
}
# The files the steps name, all empty: a `done` line needs its file (#121).
files() {
  mkdir -p "$1/impl" "$1/simplify" "$1/verify"
  (cd "$1" && touch decisions.md tier.md spec.md plan.md impl/status.md simplify/inventory-diff.md review.md \
    verify.md verify/manual.md pr-body.md retro.md)
}

d=$(bash "$ft" -C "$tmp" path fix-login)
[ "$d" = "$(cd "$tmp" && pwd -P)/.factory/fix-login" ] || [ "$d" = "$tmp/.factory/fix-login" ] || fail "path: $d"
[ -f "$d/status.md" ] || fail "status.md not created"
[ "$(cat "$tmp/.factory/.gitignore")" = "*" ] || fail ".gitignore content"
[ -z "$(git -C "$tmp" status --porcelain)" ] || fail "folder shows in git status"
echo keep > "$tmp/.factory/.gitignore"; bash "$ft" -C "$tmp" path fix-login >/dev/null
[ "$(cat "$tmp/.factory/.gitignore")" = "keep" ] || fail ".gitignore overwritten"
ok bash "$ft" -C "$tmp" path other work/tasks
[ -f "$tmp/work/tasks/other/status.md" ] || fail "custom base"
no bash "$ft" -C "$tmp" path "Bad Slug"
no bash "$ft" -C "$tmp" path x ../out
no bash "$ft" -C / path x
no bash "$ft" -C "$tmp" path x /abs
no bash "$ft" -C "$tmp" path x y/..
no bash "$ft" -C "$tmp" path x y/../z
ok bash "$ft" -C "$tmp" path x a..b
mkdir "$tmp/src"; ok bash "$ft" -C "$tmp" path t src
[ ! -e "$tmp/src/.gitignore" ] || fail ".gitignore written into an existing base"

[ -z "$(bash "$ft" last "$d")" ] || fail "last on empty"
ok bash "$ft" log "$d" intake stopped decisions.md awaiting answer
planned >> "$d/status.md"; files "$d"
ok bash "$ft" log "$d" build done impl/status.md round 1
ok bash "$ft" log "$d" review loop /abs/review.md "→build missing null check"
ok bash "$ft" log "$d" build done impl/status.md round 2 ← review: missing null check
no bash "$ft" log "$d" plan skipped plan.md
no bash "$ft" log "$d" plan finished plan.md
no bash "$ft" log "$d" verify loop verify.md flaky
no bash "$ft" log "$d" Plan done plan.md
no bash "$ft" log "$d" plan done plan.md
no bash "$ft" log "$d" plan done plan.md "  "
no bash "$ft" log "$d" plan skipped plan.md "  "
no bash "$ft" log "$d" plan done plan.md "$(printf 'x\nbuild done 2020-01-01 y')"
no bash "$ft" log "$d" plan done plan.md "$(printf 'x\ry')"
no bash "$ft" log "$d" plan done "$(printf 'a\nb')"
no bash "$ft" log "$d" plan done ""
no bash "$ft" log "$d" plan done "$(printf 'a\tb')"
no bash "$ft" log "$d" plan done 2026-11-22
printf '\n  \n' >> "$d/status.md"
[ "$(bash "$ft" last "$d" | nt)" = "build done T impl/status.md round 2 ← review: missing null check" ] || fail "last: $(bash "$ft" last "$d")"
[ "$(grep -c '[^[:space:]]' "$d/status.md")" -eq 8 ] || fail "rejected lines were written"
grep -Eq '^intake stopped [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z decisions\.md' "$d/status.md" || fail "log line time format: $(cat "$d/status.md")"
c=$(bash "$ft" -C "$tmp" path costflags); planned > "$c/status.md"; files "$c"
ok bash "$ft" log --cost 0.42 --tokens 81k "$c" build done impl/status.md round 1
[ "$(bash "$ft" last "$c" | nt)" = "build done T impl/status.md cost=\$0.42 tokens=81k round 1" ] || fail "cost/tokens line: $(bash "$ft" last "$c")"
before=$(cat "$c/status.md")
no bash "$ft" log --cost abc "$c" ship done status.md bad
no bash "$ft" log --tokens -3 "$c" ship done status.md bad
no bash "$ft" log --bogus 1 "$c" ship done status.md bad
no bash "$ft" log "$c" ship done 2026-12-12T10:00Z bad
no bash "$ft" log "$c" ship done 2026-12-12T10:00:00Z bad
no bash "$ft" log --cost "" "$c" ship done status.md bad
no bash "$ft" log --tokens "" "$c" ship done status.md bad
no bash "$ft" log "$c" ship done impl/status.md "tokens=9 posing as a field"
no bash "$ft" log "$c" ship done impl/status.md "cost=\$1 posing as a field"
[ "$(cat "$c/status.md")" = "$before" ] || fail "invalid flag wrote a line"
mx=$(bash "$ft" -C "$tmp" path mixed); files "$mx"
{ planned; echo 'plan done 2026-12-01 plan.md approved'; } > "$mx/status.md"
ok bash "$ft" log "$mx" build done impl/status.md round 1
printf 'build done 2026-12-02 impl/status.md round 2 ← review: x\n' >> "$mx/status.md"
[ "$(bash "$ft" last "$mx")" = "build done 2026-12-02 impl/status.md round 2 ← review: x" ] || fail "last mixed"
[ "$(bash "$ft" rounds "$mx")" = 2 ] || fail "rounds mixed"
printf 'build done 2026-12-03 impl/status.md round 3\n' >> "$mx/status.md"
[ "$(bash "$ft" last "$mx")" = "build done 2026-12-03 impl/status.md round 3" ] || fail "last date-only"
[ "$(bash "$ft" rounds "$mx")" = 3 ] || fail "rounds date-only"
fx=$(bash "$ft" -C "$tmp" path summary)
cat > "$fx/status.md" <<'EOF'
plan done 2026-12-12 plan.md approved
build done 2026-12-12T23:50:00Z impl/status.md cost=$0.10 tokens=2k round 1
review loop 2026-12-13T00:05Z review.md →build fix a
build done 2026-12-13T00:20:30Z impl/status.md cost=$0.20 tokens=3k round 2
verify loop 2026-12-13T00:24:00Z verify.md cost=$0.50 →build b
build done 2026-12-13T00:30:15Z impl/status.md cost=$0.05 round 3
EOF
printf '\n  \n' >> "$fx/status.md"
want_dur='step seconds untimed_lines
plan 0 1
build 1305 1
review 900 0
verify 210 0
total 2415 2'
[ "$(bash "$ft" durations "$fx")" = "$want_dur" ] || { echo "durations:"; bash "$ft" durations "$fx"; fail "durations"; }
want_cost='step cost_usd tokens
plan not checked not checked
build 0.35 5000
review not checked not checked
verify 0.5 not checked
total 0.85 5000'
[ "$(bash "$ft" cost "$fx")" = "$want_cost" ] || { echo "cost:"; bash "$ft" cost "$fx"; fail "cost"; }
bk=$(bash "$ft" -C "$tmp" path backwards)
printf 'plan done 2026-12-13T10:00:00Z plan.md a\nbuild done 2026-12-13T09:00:00Z impl/status.md b\nreview done 2026-12-13T09:00:30Z review.md c\n' > "$bk/status.md"
[ "$(bash "$ft" durations "$bk")" = "$(printf 'step seconds untimed_lines\nplan 0 1\nbuild 0 1\nreview 30 0\ntotal 30 2')" ] || { bash "$ft" durations "$bk"; fail "durations: backwards clock"; }
no bash "$ft" durations "$tmp/nowhere"
no bash "$ft" cost "$tmp/nowhere"
r=$(bash "$ft" -C "$tmp" path rounds)
[ "$(bash "$ft" rounds "$r")" = 0 ] || fail "rounds on empty"
planned > "$r/status.md"; files "$r"
ok bash "$ft" log "$r" build done impl/status.md approved
ok bash "$ft" log "$r" review loop review.md "→build x"
ok bash "$ft" log "$r" build done impl/status.md round 2 ← review: x
[ "$(bash "$ft" rounds "$r")" = 2 ] || fail "rounds: $(bash "$ft" rounds "$r")"
ok bash "$ft" log "$r" plan done plan.md approved
[ "$(bash "$ft" rounds "$r")" = 0 ] || fail "rounds not reset by plan done"
ok bash "$ft" log "$r" build done impl/status.md round 3 ← verify: y
ok bash "$ft" log "$r" verify loop verify.md "→build y"
ok bash "$ft" log "$r" ship stopped status.md loop cap 1 reached
ok bash "$ft" log "$r" ship stopped status.md repeat finding a.sh:3
[ "$(bash "$ft" rounds "$r")" = 1 ] || fail "rounds after reset: $(bash "$ft" rounds "$r")"
no bash "$ft" rounds "$tmp/nowhere"
# move: the only way a task folder leaves a worktree (#67)
a="$tmp/ma"; b="$tmp/mb"; mkdir -p "$a" "$b"; git -C "$a" init -q; git -C "$b" init -q
m=$(bash "$ft" -C "$a" path s); mkdir "$m/raw"; echo x > "$m/raw/f"
echo "plan done 2026-12-13T10:00:00Z plan.md approved" > "$m/status.md"
ok bash "$ft" move s "$a" "$b"
[ -f "$b/.factory/s/raw/f" ] || fail "move: nested file not carried"
[ ! -e "$a/.factory/s" ] || fail "move: source left behind"
[ "$(bash "$ft" last "$b/.factory/s" | nt)" = "plan done T plan.md approved" ] || fail "move: last line"
[ "$(cat "$b/.factory/.gitignore")" = "*" ] || fail "move: new base not self-ignoring"
[ ! -e "$b/.factory/status.md" ] || fail "move: flattened into the base"
tm=$(bash "$ft" -C "$a" path t); echo "plan done 2026-12-13T10:00:00Z plan.md approved" > "$tm/status.md"
ok bash "$ft" move t "$a/" "$b/"
[ -f "$b/.factory/t/status.md" ] && [ ! -e "$b/.factory/status.md" ] || fail "move: trailing slash flattened"
bash "$ft" -C "$a" path s >/dev/null
no bash "$ft" move s "$a" "$b"
[ -f "$a/.factory/s/status.md" ] || fail "move: source touched when target exists"
no bash "$ft" move nope "$a" "$b"
mkdir "$a/.factory/bare"; no bash "$ft" move bare "$a" "$b"
[ -d "$a/.factory/bare" ] && [ ! -e "$b/.factory/bare" ] || fail "move: folder without status.md moved"
e=$(bash "$ft" -C "$a" path empty); printf '\n \n' > "$e/status.md"; no bash "$ft" move empty "$a" "$b"
[ -f "$a/.factory/empty/status.md" ] && [ ! -e "$b/.factory/empty" ] || fail "move: empty status.md moved"
um=$(bash "$ft" -C "$a" path u work/tasks); echo "plan done 2026-12-13T10:00:00Z plan.md approved" > "$um/status.md"
ok bash "$ft" move u "$a" "$b" work/tasks
[ -f "$b/work/tasks/u/status.md" ] || fail "move: custom base"
no bash "$ft" move "Bad" "$a" "$b"
# x/../out resolves inside both roots, so only the '..' check refuses it.
v=$(bash "$ft" -C "$a" path v out); echo "plan done 2026-12-13T10:00:00Z plan.md approved" > "$v/status.md"; mkdir "$a/x"
no bash "$ft" move v "$a" "$b" x/../out
[ -f "$a/out/v/status.md" ] && [ ! -e "$b/out" ] || fail "move: '..' base not refused"
no bash "$ft" move s "$a" "$tmp/nowhere"

# call: calls.log lines, same time column as status.md (#108)
k=$(bash "$ft" -C "$tmp" path calls)
ok bash "$ft" call "$k" intake variant am-intake -
ok bash "$ft" call --model opus "$k" review agent anmarkoulis:task-reviewer impl/review-1.md
[ "$(tail -n 1 "$k/calls.log" | nt)" = "review agent T anmarkoulis:task-reviewer impl/review-1.md model=opus" ] || fail "call line: $(tail -n 1 "$k/calls.log")"
ok bash "$ft" call "$k" verify skill anmarkoulis:manual-test - skipped: no running app
[ "$(tail -n 1 "$k/calls.log" | nt)" = "verify skill T anmarkoulis:manual-test - skipped: no running app" ] || fail "skipped call line: $(tail -n 1 "$k/calls.log")"
grep -Eq '^intake variant [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z am-intake -$' "$k/calls.log" || fail "call time format: $(cat "$k/calls.log")"
before=$(cat "$k/calls.log")
no bash "$ft" call "$tmp/nowhere" intake variant am-intake -
no bash "$ft" call "$k" intake variant am-intake
no bash "$ft" call "$k" Intake variant am-intake -
no bash "$ft" call "$k" intake called am-intake -
no bash "$ft" call "$k" intake variant "" -
no bash "$ft" call "$k" intake variant "am intake" -
no bash "$ft" call "$k" intake variant am-intake ""
no bash "$ft" call "$k" intake variant am-intake "a b"
no bash "$ft" call "$k" intake variant am-intake 2026-12-16
no bash "$ft" call "$k" intake variant am-intake - "$(printf 'x\nintake skill 2020-01-01 y -')"
no bash "$ft" call "$k" intake variant am-intake - "$(printf 'x\ry')"
no bash "$ft" call "$k" intake variant am-intake - "model=opus posing as a field"
no bash "$ft" call "$k" intake variant am-intake - "source=hook posing as a field"
no bash "$ft" call "$k" review agent anmarkoulis:task-reviewer impl/r.md
no bash "$ft" call --model "" "$k" review agent anmarkoulis:task-reviewer impl/r.md
no bash "$ft" call --model "a b" "$k" review agent anmarkoulis:task-reviewer impl/r.md
no bash "$ft" call --bogus x "$k" review agent anmarkoulis:task-reviewer impl/r.md
[ "$(cat "$k/calls.log")" = "$before" ] || fail "rejected calls were written: $(cat "$k/calls.log")"

# calls --check: expected vs logged
ck=$(bash "$ft" -C "$tmp" path check)
cat > "$ck/status.md" <<'EOF'
ship done 2026-12-16T10:00:00Z status.md layers: am (user) < sk (repo) (from ~/.claude/CLAUDE.md; AGENTS.md)
ship done 2026-12-16T10:00:01Z status.md resolution: intake: anmarkoulis:intake + am-intake + sk-intake; delegate: anmarkoulis:delegate + am-delegate; finalize: anmarkoulis:finalize + am-finalize; tracker: anmarkoulis:tracker (no layer variant)
intake done 2026-12-16T10:01:00Z decisions.md ok
tier done 2026-12-16T10:02:00Z tier.md T1
spec done 2026-12-16T10:03:00Z spec.md ok
build done 2026-12-16T10:04:00Z impl/status.md ok
review done 2026-12-16T10:05:00Z review.md ok
EOF
cat > "$ck/calls.log" <<'EOF'
intake skill 2026-12-16T10:00:30Z anmarkoulis:intake -
intake variant 2026-12-16T10:00:31Z am-intake -
tier skill 2026-12-16T10:01:30Z anmarkoulis:tier -
understand skill 2026-12-16T10:02:30Z anmarkoulis:spec -
build skill 2026-12-16T10:03:30Z anmarkoulis:build -
build skill 2026-12-16T10:03:31Z anmarkoulis:delegate -
delegate variant 2026-12-16T10:03:32Z am-delegate -
delegate agent 2026-12-16T10:03:33Z generic impl/ok.md model=sonnet
delegate agent 2026-12-16T10:03:34Z anmarkoulis:task-reviewer impl/missing.md model=opus
delegate agent 2026-12-16T10:03:35Z anmarkoulis:task-reviewer - model=opus skipped: no subagents
EOF
mkdir -p "$ck/impl"; : > "$ck/impl/ok.md"
want_gaps='not logged: variant sk-intake (intake ran)
not logged: step review
not logged: agent result impl/missing.md (anmarkoulis:task-reviewer)'
got=$(bash "$ft" calls --check "$ck") && fail "calls --check: exit 0 with gaps"
[ "$got" = "$want_gaps" ] || { echo "calls --check:"; echo "$got"; fail "calls --check gaps"; }
printf '%s\n' "intake variant 2026-12-16T10:00:32Z sk-intake -" "review skill 2026-12-16T10:04:30Z anmarkoulis:review -" >> "$ck/calls.log"
: > "$ck/impl/missing.md"
[ "$(bash "$ft" calls --check "$ck")" = "calls: all logged" ] || { bash "$ft" calls --check "$ck"; fail "calls --check: all logged"; }
nr=$(bash "$ft" -C "$tmp" path noresolution)
ok bash "$ft" log "$nr" intake stopped decisions.md awaiting answer
ok bash "$ft" call "$nr" intake skill anmarkoulis:intake -
[ "$(bash "$ft" calls --check "$nr")" = "$(printf 'not checked: variants (no resolution: line in status.md)\ncalls: all logged')" ] || { bash "$ft" calls --check "$nr"; fail "calls --check: no resolution line"; }
nc=$(bash "$ft" -C "$tmp" path nocalls)
ok bash "$ft" log "$nc" intake stopped decisions.md awaiting answer
[ "$(bash "$ft" calls --check "$nc" || true)" = "$(printf 'not checked: variants (no resolution: line in status.md)\nnot logged: step intake')" ] || { bash "$ft" calls --check "$nc"; fail "calls --check: no calls.log"; }
# an empty status.md must not make calls.log read as status lines
es=$(bash "$ft" -C "$tmp" path emptystatus)
ok bash "$ft" call "$es" intake skill anmarkoulis:intake -
[ "$(bash "$ft" calls --check "$es")" = "$(printf 'not checked: variants (no resolution: line in status.md)\ncalls: all logged')" ] || { bash "$ft" calls --check "$es"; fail "calls --check: empty status.md"; }
no bash "$ft" calls "$ck"
no bash "$ft" calls --check
no bash "$ft" calls --check "$tmp/nowhere"
set +e; bash "$ft" calls --check >/dev/null 2>&1; [ $? -eq 2 ] || fail "calls usage exit code"; set -e

# tokens= from the session transcript (#99): main file plus subagents, deduped by message.id,
# only messages after the previous line's time; a non-JSON line is skipped. In window: m1 (10, written twice) + m2 (100) + s1 (1000).
u() { printf '{"type":"assistant","timestamp":"%s","message":{"id":"%s","usage":{"input_tokens":%s,"output_tokens":%s,"cache_creation_input_tokens":%s,"cache_read_input_tokens":%s}}}\n' "$@"; }
cfg="$tmp/cfg"; mkdir -p "$cfg/projects/-x/sid/subagents"
{ u 2019-12-31T23:59:59.000Z o1 1000 1000 1000 1000
  u 2020-01-01T00:00:01.500Z m1 1 2 3 4
  u 2020-01-01T00:00:01.600Z m1 1 2 3 4
  echo '{"type":"user","timestamp":"2020-01-01T00:00:01.700Z","message":{"role":"user","content":"hi"}}'
  echo 'garbage{'
  u 2020-01-01T00:00:02.000Z m2 10 20 30 40; } > "$cfg/projects/-x/sid.jsonl"
u 2020-01-01T00:00:03.000Z s1 100 200 300 400 > "$cfg/projects/-x/sid/subagents/agent-a.jsonl"
tk=$(bash "$ft" -C "$tmp" path tokens); files "$tk"
seed() { rm -f "$tk/claim"; echo "intake done 2020-01-01T00:00:00Z decisions.md seeded" > "$tk/status.md"; }
if command -v jq >/dev/null; then
  seed; CLAUDE_CONFIG_DIR=$cfg CLAUDE_CODE_SESSION_ID=sid bash "$ft" log "$tk" tier done tier.md T1 >/dev/null
  [ "$(bash "$ft" last "$tk" | nt)" = "tier done T tier.md tokens=1110 T1" ] || fail "transcript tokens: $(bash "$ft" last "$tk")"
  # not grep -q: it closes the pipe early, and pipefail then fails the check at random
  bash "$ft" cost "$tk" | grep -E '^tier +not checked +1110$' >/dev/null || { bash "$ft" cost "$tk"; fail "cost sums transcript tokens"; }
elif [ -n "${CI:-}" ]; then fail "jq missing in CI: transcript tokens not tested"
else echo "skipped: transcript tokens (no jq)"; fi
seed; CLAUDE_CONFIG_DIR=$cfg CLAUDE_CODE_SESSION_ID=sid bash "$ft" log --tokens 5k "$tk" tier done tier.md T1 >/dev/null
[ "$(bash "$ft" last "$tk" | nt)" = "tier done T tier.md tokens=5k T1" ] || fail "--tokens wins: $(bash "$ft" last "$tk")"
# A miss writes the line, exit 0, and no tokens= (not checked, never 0).
miss() { ok "$@"; [ "$(bash "$ft" last "$tk" | nt)" = "tier done T tier.md T1: miss" ] || fail "miss wrote tokens= or no line: $(bash "$ft" last "$tk")"; }
seed; CLAUDE_CONFIG_DIR=$cfg miss bash "$ft" log "$tk" tier done tier.md T1: miss
seed; CLAUDE_CONFIG_DIR=$cfg CLAUDE_CODE_SESSION_ID=nofile miss bash "$ft" log "$tk" tier done tier.md T1: miss
seed; CLAUDE_CONFIG_DIR=$cfg CLAUDE_CODE_SESSION_ID='*' miss bash "$ft" log "$tk" tier done tier.md T1: miss
rm -f "$tk/claim"; echo "intake done 2026-11-22 decisions.md date-only" > "$tk/status.md"
CLAUDE_CONFIG_DIR=$cfg CLAUDE_CODE_SESSION_ID=sid miss bash "$ft" log "$tk" tier done tier.md T1: miss
echo "intake done 2021-01-01T00:00:00Z decisions.md after-all" > "$tk/status.md"
CLAUDE_CONFIG_DIR=$cfg CLAUDE_CODE_SESSION_ID=sid miss bash "$ft" log "$tk" tier done tier.md T1: miss
: > "$tk/status.md"; CLAUDE_CONFIG_DIR=$cfg CLAUDE_CODE_SESSION_ID=sid ok bash "$ft" log "$tk" intake stopped decisions.md x
[ "$(bash "$ft" last "$tk" | nt)" = "intake stopped T decisions.md x" ] || fail "tokens on a first line: $(bash "$ft" last "$tk")"
nojq="$tmp/nojq"; mkdir "$nojq"
for b in /bin/* /usr/bin/*; do n=${b##*/}; [ "$n" = jq ] || [ -L "$nojq/$n" ] || ln -s "$b" "$nojq/$n"; done
ln -sf "$BASH" "$nojq/bash"
seed; PATH=$nojq CLAUDE_CONFIG_DIR=$cfg CLAUDE_CODE_SESSION_ID=sid miss bash "$ft" log "$tk" tier done tier.md T1: miss

# Order and stops (#100). Each `want` line is legal; each `deny` is refused, names the cause and writes nothing.
fresh() { o=$(bash "$ft" -C "$tmp" path "$1"); : > "$o/status.md"; files "$o"; }
# shellcheck disable=SC2086 # opts: flags for log, split on purpose
want() { local out; out=$(bash "$ft" log ${opts:-} "$o" "$@" 2>&1) || fail "refused in ${o##*/}: $* ($out)"; }
# shellcheck disable=SC2086
deny() {
  local why=$1 out was; shift; was=$(cat "$o/status.md")
  out=$(bash "$ft" log ${opts:-} "$o" "$@" 2>&1) && fail "accepted in ${o##*/}: $*"
  case "$out" in "factory-task: "*"$why"*) ;; *) fail "wrong message for '$*': $out" ;; esac
  [ "$(cat "$o/status.md")" = "$was" ] || fail "refused line was written: $*"
}
begin() { # NAME TIER: intake and tier done, at T2 with the intake stop answered
  fresh "$1"
  want intake stopped decisions.md awaiting answer
  want tier done tier.md "$2: because"
  want intake done decisions.md "user: continue"
}

# A `done` line needs its file (#121), in the task folder or absolute; empty passes, a directory does not.
begin evidence T0
want understand skipped gone.md T0 fast path
want plan stopped gone.md x
want plan changed gone.md x
want plan done plan.md "an empty file passes"
rm "$o/impl/status.md"; mkdir -p "$tmp/cwd/impl"; : > "$tmp/cwd/impl/status.md"
(cd "$tmp/cwd" && deny "done needs its file, and there is none at $o/impl/status.md" build done impl/status.md x)
deny "there is none at $tmp/abs.md" build done "$tmp/abs.md" x
rc=0; bash "$ft" log "$o" build done impl/status.md x 2>/dev/null || rc=$?; [ "$rc" = 2 ] || fail "missing file: exit $rc"
: > "$tmp/abs.md"; want build done "$tmp/abs.md" x
deny "there is none at $o/impl" review done impl x
deny "there is none at $o/gone.md" ship done gone.md x
want review loop gone.md "→build x"

# T0: no stops, no simplify
fresh t0
deny "tier needs an intake line" tier done tier.md T0: x
deny "understand needs intake" understand done spec.md x
deny "intake done needs tier" intake done decisions.md x
want intake stopped decisions.md awaiting answer
deny "T0, T1 or T2" tier done tier.md small
deny "T0, T1 or T2" tier done tier.md T10: x
want tier done tier.md T0: x
deny "understand needs intake" understand skipped ticket.md T0 fast path
want intake done decisions.md inactive stop at T0
deny "build needs understand" build done impl/status.md x
want understand skipped ticket.md T0 fast path
want plan done plan.md x
deny "review needs build" review done review.md x
want build done impl/status.md x
deny "finalize needs review" finalize done pr-body.md x
want review done review.md x
deny "finalize needs verify" finalize stopped pr-body.md awaiting answer
want verify done verify.md x
want verify done verify.md "corrects the line before"
want finalize done pr-body.md x
want retro done status.md no friction

# T1: simplify in round 1 only, loops, going back
begin t1 T1
want spec stopped spec.md awaiting answer
want spec done spec.md x
want understand done spec.md x
want plan stopped plan.md awaiting answer
want plan done plan.md "user: continue"
deny "loop needs a finished build" review loop review.md "→build x"
want build stopped impl/status.md worker blocked
want build done impl/status.md x
deny "review needs simplify" review done review.md x
deny "after the last build" build done impl/status.md again
want simplify done simplify/inventory-diff.md x
want review loop review.md "→build x"
deny "review needs build" review done review.md x
deny "loop needs a finished build" review loop review.md "→build again"
want ship stopped status.md loop cap 3 reached
want ship done status.md loop cap raised to 4 user: one more
want build done impl/status.md round 2 ← review: x
deny "verify needs review" verify done verify.md x
want review done review.md x
want qa-tests skipped verify/qa.md no suite
want verify loop verify.md "→build x"
deny "verify needs build" verify done verify.md x
want build done impl/status.md round 3 ← verify: x
want review done review.md x
want verify done verify.md x
want finalize loop pr-body.md "→build CI"
want plan stopped plan.md awaiting answer
want plan done plan.md "user: continue"
want build done impl/status.md x
deny "verify needs simplify" verify done verify.md x
want simplify done simplify/inventory-diff.md x
want review done review.md x
want understand changed spec.md user: other goal
deny "plan needs understand" plan stopped plan.md awaiting answer
want understand done spec.md x
want tier done tier.md T2: riskier
deny "verify needs plan" verify done verify.md x
want plan stopped plan.md awaiting answer
want retro done retro.md stopped early
deny "only review, verify or finalize" plan loop plan.md "→build x"
deny "unknown step" verfy done verify.md x

# skipped: known reasons only
begin skips T1
deny "skipped needs one of" understand skipped spec.md not needed
deny "skipped needs one of" understand skipped ticket.md T0 fast path
deny "skipped needs one of" understand skipped - "user: "
deny "skipped needs one of" understand skipped - abc12
want understand skipped - 6e84972
want plan skipped - 6e849724674851f05a2d824c051b011bc67ecc1e
want build skipped - 6e84972 committed before intake
want review skipped - user: skip review
want verify skipped - anmarkoulis:verify not available
want finalize done pr-body.md x

# Active stops
begin t2 T2
deny "understand is an active stop" understand done spec.md "user: continue"
want understand stopped spec.md awaiting answer
deny "understand is an active stop" understand done spec.md approved
deny "understand is an active stop" understand done spec.md "user: "
want understand changed spec.md user: x
deny "understand is an active stop" understand done spec.md "user: continue"
want understand stopped spec.md type unknown
deny "understand is an active stop" understand done spec.md "user: continue"
want understand stopped spec.md awaiting answer
want understand done spec.md "user: continue"
want plan stopped plan.md awaiting answer
want understand stopped spec.md awaiting answer
want understand done spec.md "user: continue"
deny "plan is an active stop" plan done plan.md "user: continue"
fresh t2intake
want intake stopped decisions.md awaiting answer
want tier done tier.md T2: x
deny "intake is an active stop" intake done decisions.md x
want intake done decisions.md "user: continue"

# stops: line
fresh stopsline
deny "after the tier line" ship done status.md stops: plan
begin stopsline T1
deny "no stop named" ship done status.md stops: build
deny "no stop named" ship done status.md stops: plan none
deny "stops: needs" ship done status.md stops:
want ship done status.md stops: understand verify
deny "understand is an active stop" understand done spec.md x
want understand stopped spec.md awaiting answer
want understand done spec.md "user: continue"
want plan done plan.md x
want ship done status.md stops: none
want understand done spec.md x
want tier done tier.md T1: again
deny "plan is an active stop" plan done plan.md x

# Locked stops (#106): at T2 only the user drops the plan, review or finalize stop.
begin locked T2
deny "plan is a locked stop at T2: no layer can remove it; only the user can, for this run: end the line with user: <their words>" ship done status.md stops: review finalize
deny "review is a locked stop" ship done status.md stops: intake understand plan verify finalize
deny "finalize is a locked stop" ship done status.md stops: plan review
deny "plan is a locked stop" ship done status.md stops: none
deny "user: needs" ship done status.md "stops: plan finalize user: "
deny "no stop named" ship done status.md "stops: plan build user: x"
want ship done status.md stops: plan review finalize
want understand done spec.md x
want ship done status.md "stops: plan finalize user: skip the review and verify stop this once"
deny "plan is an active stop" plan done plan.md x
want plan stopped plan.md awaiting answer
want plan done plan.md "user: continue"
want build done impl/status.md x
want simplify done simplify/inventory-diff.md x
want review done review.md x
want verify done verify.md x
deny "finalize is an active stop" finalize done pr-body.md x
want ship done status.md "stops: none user: no stops"
want finalize done pr-body.md x
begin lockedlow T0
want ship done status.md stops: none
want tier done tier.md T2: riskier
deny "plan is a locked stop" ship done status.md stops: none

# Loop cap (#126): a build round past the cap is refused at the call line and at `build done`.
# A refused call leaves calls.log and status.md as they were.
deny_call() {
  local why=$1 out was seen; shift; was=$(cat "$o/status.md"); seen=$(cat "$o/calls.log" 2>/dev/null || true)
  out=$(bash "$ft" call "$o" "$@" 2>&1) && fail "accepted call in ${o##*/}: $*"
  case "$out" in "factory-task: "*"$why"*) ;; *) fail "wrong message for call '$*': $out" ;; esac
  [ "$(cat "$o/status.md")" = "$was" ] || fail "refused call wrote status.md: $*"
  [ "$(cat "$o/calls.log" 2>/dev/null || true)" = "$seen" ] || fail "refused call wrote calls.log: $*"
}
want_call() { bash "$ft" call "$o" "$@" >/dev/null 2>&1 || fail "refused call in ${o##*/}: $*"; }
loop() { want build done impl/status.md x; want review loop review.md "→build x"; }
# T0 default 2, a raise needs the user's words and a higher number, plan done resets the rounds and the raise
fresh cap0; planned > "$o/status.md"
want_call build skill anmarkoulis:build -
loop
want_call build skill anmarkoulis:build -
want_call build skill sk-build - second call while the round runs
loop
deny_call "the loop cap is reached (2 of 2 build rounds): log \"ship stopped status.md loop cap 2 reached\", ask, then \"ship done status.md loop cap raised to 3 user: <their words>\", or go back to plan" build skill anmarkoulis:build -
want_call build skill anmarkoulis:build - "skipped: not needed"
deny "the loop cap is reached (2 of 2 build rounds)" build done impl/status.md x
deny "user: needs the words" ship done status.md loop cap raised to 3
deny "above the cap 2" ship done status.md loop cap raised to 2 user: ok
deny "above the cap 2" ship done status.md loop cap raised to x user: ok
want ship stopped status.md loop cap 2 reached
want ship done status.md loop cap raised to 3 user: one more
want_call build skill anmarkoulis:build -
want build done impl/status.md round 3
want_call build skill anmarkoulis:build - finished with no loop
want review loop review.md "→build x"
deny_call "(3 of 3 build rounds)" build skill anmarkoulis:build -
deny "above the cap 3" ship done status.md loop cap raised to 3 user: ok
want plan done plan.md replanned
want_call build skill anmarkoulis:build -
loop; loop
deny_call "(2 of 2 build rounds)" build skill anmarkoulis:build -
# T1 default 3
fresh cap1; planned | sed 's/T0: small/T1: small/' > "$o/status.md"
loop; loop; want_call build skill anmarkoulis:build -
loop
deny_call "(3 of 3 build rounds)" build skill anmarkoulis:build -
deny "(3 of 3 build rounds)" build done impl/status.md x
# the logged cap: refused before a tier line, without a number, after a build; a tier line resets it
fresh cap2; deny "after the tier line" ship done status.md loop cap: 3
planned >> "$o/status.md"
deny "whole number" ship done status.md loop cap: 0
deny "whole number" ship done status.md loop cap: x
deny "whole number" ship done status.md loop cap:
want ship done status.md loop cap: 1
want_call build skill anmarkoulis:build -
loop
deny "before the first build" ship done status.md loop cap: 5
deny_call "(1 of 1 build rounds)" build skill anmarkoulis:build -
want tier done tier.md "T0: again"
want_call build skill anmarkoulis:build -
fresh cap3; planned >> "$o/status.md"
want ship done status.md loop cap: 4
loop; loop; loop; want_call build skill anmarkoulis:build -
loop
deny_call "(4 of 4 build rounds)" build skill anmarkoulis:build -
# a raise already in the folder counts without the user's words
fresh cap4; planned > "$o/status.md"
printf '%s\n' "build done 2026-12-02 impl/status.md a" "review loop 2026-12-02 review.md →build x" \
  "build done 2026-12-02 impl/status.md b" "review loop 2026-12-02 review.md →build y" \
  "ship done 2026-12-02 status.md loop cap raised to 3" >> "$o/status.md"
want_call build skill anmarkoulis:build -
want build done impl/status.md c
# An older run's lines are folded, never refused; a tier that can't be read counts as T2.
fresh old
printf '%s\n' "intake done 2026-11-22 decisions.md" "tier done 2026-11-22 tier.md" "finalize done 2026-11-22 pr-body.md x" > "$o/status.md"
deny "understand is an active stop" understand done spec.md x
want tier done tier.md T1: x
want understand done spec.md x
# cost= and tokens= sit before the reason and never hide it; -C does not lose the table.
printf '%s\n' "plan stopped 2026-12-19T10:00:00Z plan.md cost=\$1 tokens=5k awaiting answer" >> "$o/status.md"
ok bash "$ft" log --cost 0.1 --tokens 5k "$o" plan done plan.md "user: continue"
begin relative T0
(cd "$(dirname "$ft")" && ok bash factory-task -C "$tmp" log "$o" understand skipped ticket.md T0 fast path)

# Dark runs (#104): the approval line, the token cap, and what the cap refuses.
darkis() { # EXIT TEXT
  local out rc=0; out=$(bash "$ft" dark "$o") || rc=$?
  [ "$rc $out" = "$1 $2" ] || fail "dark in ${o##*/}: expected '$1 $2', got '$rc $out'"
}
fresh dark
darkis 0 "not dark"
deny "dark: needs a T0 tier" ship done status.md dark: cap=5m user: yes
for t in 1 2; do
  begin "dark-t$t" "T$t"
  opts="--tokens 5" deny "dark: needs a T0 tier" ship done status.md dark: cap=5m user: yes
done
begin dark T0
deny "could never trip" ship done status.md dark: cap=5m user: yes
for r in "dark:" "dark: off" "dark: user: yes" "dark: cap=5m" "dark: cap=5m user: " "dark: cap=0 user: yes" "dark: cap=lots user: yes"; do
  opts="--tokens 5" deny "dark: needs" ship done status.md "$r"
done
opts="--tokens 400" want ship done status.md dark: cap=2k user: yes, go dark
darkis 0 "dark: 400 of 2000 tokens"
deny "only after a budget stop" ship done status.md dark: cap=9m user: more
opts="--cost 0.1 --tokens 1k" want understand skipped ticket.md T0 fast path
darkis 0 "dark: 1400 of 2000 tokens"
opts="--tokens 600" want plan done plan.md "the step that reaches the cap is still logged"
darkis 1 "dark: 2000 of 2000 tokens"
deny "only after a budget stop" ship done status.md dark: cap=9m user: more
deny "must stop (2000 of 2000 tokens)" build done impl/status.md x
deny "must stop" manual-test done verify/manual.md x
want build stopped impl/status.md x
want ship stopped status.md budget: 2000 of 2000 tokens
# a higher cap goes on, but not when no step since the yes carries tokens
want ship done status.md dark: cap=1m user: one more million
darkis 0 "dark: 2000 of 1000000 tokens"
want build done impl/status.md x
darkis 1 "dark: tokens not counted since the yes, cap 1000000"
deny "tokens not counted" review done review.md x
want ship stopped status.md budget: tokens not counted
want retro done status.md no token counts
# dark: off ends it and clears no step; so does a tier line, T0 included
want ship done status.md dark: off user: I watch from here
darkis 0 "not dark"
opts="--tokens 3m" want review done review.md x
want ship done status.md dark: cap=9m user: dark again
darkis 0 "dark: 3002000 of 9000000 tokens"
want tier done tier.md T0: same
darkis 0 "not dark"
no bash "$ft" dark
no bash "$ft" dark "$tmp/nowhere"

# Claims (#101): one live run per folder. `as ID CMD...` runs the script as that session.
as() { local id=$1; shift; CLAUDE_CODE_SESSION_ID=$id bash "$ft" "$@"; }
age() { touch -t 202001010000 "$cl/claim"; }
holds() { [ "$(awk '{ print $1 }' "$cl/claim" 2>/dev/null)" = "$1" ] || fail "claim not held by '$1': $(cat "$cl/claim" 2>&1)"; }
refused() { # CMD...: exit 2, names the holder, writes nothing
  local out rc=0 was; was=$(cat "$cl/status.md" "$cl/calls.log" "$cl/claim")
  out=$("$@" 2>&1) || rc=$?
  [ "$rc" -eq 2 ] || fail "expected exit 2, got $rc: $*"
  case "$out" in *"claimed by another run: one "*) ;; *) fail "refusal does not name the holder: $out" ;; esac
  [ "$(cat "$cl/status.md" "$cl/calls.log" "$cl/claim")" = "$was" ] || fail "a refused command wrote something: $*"
}
cl=$(bash "$ft" -C "$tmp" path claims); files "$cl"
no bash "$ft" claim "$cl"
no bash "$ft" claim "$cl" "two words"
no bash "$ft" claim "$tmp/nowhere" one
line=$(as one claim "$cl")
[[ $line =~ ^one\ [^\ ]+\ [0-9-]{10}T[0-9:]{8}Z$ ]] && [ "$line" = "$(cat "$cl/claim")" ] || fail "claim line: $line"
[ ! -s "$cl/status.md" ] || fail "a plain claim wrote status.md"
echo "one host 2020-01-01T00:00:00Z" > "$cl/claim"; age
[ "$(bash "$ft" claim "$cl" one)" = "one host 2020-01-01T00:00:00Z" ] || fail "renewing changed the claim"
[ -z "$(find "$cl/claim" -mmin +120)" ] || fail "claim by the holder did not renew"
ok as one log "$cl" intake stopped decisions.md awaiting answer
[ ! -e "$cl/claim" ] || fail "stopped did not release"
ok as one call "$cl" intake skill anmarkoulis:intake -
[ ! -e "$cl/claim" ] || fail "call took a free claim"
ok as one log "$cl" tier done tier.md T0: x
holds one
refused as two claim "$cl"
refused bash "$ft" claim "$cl" two
refused as two log "$cl" intake done decisions.md x
refused as two log "$cl" build done impl/status.md out of order too
refused as two call "$cl" intake skill anmarkoulis:intake -
mkdir "$tmp/to"; refused as two move claims "$tmp" "$tmp/to"
no as two release "$cl"; holds one
ok bash "$ft" log "$cl" intake done decisions.md no session id
age; ok bash "$ft" call "$cl" tier skill anmarkoulis:tier -
[ -n "$(find "$cl/claim" -mmin +120)" ] || fail "a call without a session id renewed the claim"
ok as one call "$cl" tier skill anmarkoulis:tier -
[ -z "$(find "$cl/claim" -mmin +120)" ] || fail "call by the holder did not renew"
ok as one move claims "$tmp" "$tmp/to"; cl="$tmp/to/.factory/claims"; holds one
ok as one release "$cl"; [ ! -e "$cl/claim" ] || fail "release kept the claim"
ok as one release "$cl"
# stale: release still refuses a foreign one; claim and log take it over and say so
echo "one host 2020-01-01T00:00:00Z" > "$cl/claim"; age
no as two release "$cl"
was=$(cat "$cl/status.md"); no as two log "$cl" build done impl/status.md out of order; holds one
[ "$(cat "$cl/status.md")" = "$was" ] || fail "a line refused for order wrote a takeover"
ok as two claim "$cl"; holds two
[ "$(bash "$ft" last "$cl" | nt)" = "ship done T status.md claim taken over from one (host, since 2020-01-01T00:00:00Z)" ] || fail "takeover line: $(bash "$ft" last "$cl")"
age; ok as three log "$cl" understand skipped ticket.md T0 fast path; holds three
[ "$(tail -n 2 "$cl/status.md" | awk '{ print $1, $5, $9 }')" = "$(printf 'ship claim two\nunderstand T0 ')" ] || fail "log takeover: $(tail -n 2 "$cl/status.md")"
ok as three log "$cl" retro done status.md no friction
[ ! -e "$cl/claim" ] || fail "retro done did not release"
# ten runs at once, on a free and on a stale claim: one winner, and the file names it
race() {
  local i; rm -f "$tmp"/won.*
  for i in 1 2 3 4 5 6 7 8 9 10; do { as "r$i" claim "$cl" >/dev/null 2>&1 && : > "$tmp/won.r$i" || true; } & done; wait
  set -- "$tmp"/won.*; [ $# -eq 1 ] && [ -e "$1" ] || fail "race winners: $*"
  holds "${1##*.}"
}
race
for _ in 1 2 3 4 5; do age; sed -i.bak 's/^[^ ]*/gone/' "$cl/claim"; age; race; done
[ ! -e "$cl/claim.lock" ] || fail "takeover left files behind"
# a held lock refuses a takeover even when `mkdir` lets everyone in, as uutils coreutils' does in a race (#119)
mkdir "$tmp/bin"; printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/mkdir"; chmod +x "$tmp/bin/mkdir"
age; was=$(cat "$cl/claim")
for make in mkdir touch; do
  "$make" "$cl/claim.lock"; PATH="$tmp/bin:$PATH" no as five claim "$cl"
  [ "$(cat "$cl/claim")" = "$was" ] && [ -e "$cl/claim.lock" ] || fail "takeover ignored a held lock ($make)"
  rm -r "$cl/claim.lock"
done

# recap (#103): ticket, tier, one line per step, links, code; read-only.
r=$(mktemp -d); trap 'rm -rf "$tmp" "$r"' EXIT
r=$(cd "$r" && pwd -P); mkdir "$r/repo"
g() { git -C "$r/repo" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false "$@"; }
g init -q; g checkout -q -b main; echo a > "$r/repo/a"; g add a; g commit -q -m base
sha=$(g rev-parse --short HEAD); g checkout -q -b fix/42-login; echo b > "$r/repo/b"; g add b; g commit -q -m work
p=$(bash "$ft" -C "$r/repo" path 42-login)
[ "$(bash "$ft" recap "$p" main)" = "## Recap: 42-login
Tier: not set

Code: fix/42-login, \`git -C $r/repo diff $sha\`" ] || fail "recap of an empty run: $(bash "$ft" recap "$p" main)"
printf '# #42 Login times out\n# not this one\n' > "$p/ticket.md"; touch "$p/spec.md" "$p/plan.md"
t=2026-12-01T10:00:00Z
printf '%s\n' "ship done $t status.md layers: none" "intake stopped $t decisions.md awaiting answer" \
  "tier done $t tier.md cost=\$0.1 tokens=5k T1: retry path has no test" "intake done $t decisions.md tokens=9 ticket read, scope settled" \
  "spec done $t spec.md approved" "plan stopped $t plan.md awaiting answer" "ship stopped $t status.md x" > "$p/status.md"
touch "$r/repo/new1" "$r/repo/new2"
before=$(ls -R "$p"; cat "$p/status.md")
want="## Recap: #42 Login times out
Tier: T1: retry path has no test
- intake: done, ticket read, scope settled
- tier: done, T1: retry path has no test
- plan: stopped, awaiting answer

Spec: $p/spec.md
Plan: $p/plan.md
Code: fix/42-login, \`git -C $r/repo diff $sha\` (2 untracked files not shown)"
[ "$(bash "$ft" recap "$p" main)" = "$want" ] || fail "recap: $(bash "$ft" recap "$p" main)"
[ "$(cd "$r/repo/.factory" && bash "$ft" recap 42-login main)" = "$want" ] || fail "recap of a relative folder"
[ "$(ls -R "$p"; cat "$p/status.md")" = "$before" ] || fail "recap wrote to the folder"
rm "$r/repo/new2"
bash "$ft" recap "$p" main | grep -q '(1 untracked file not shown)$' || fail "recap: one untracked file"
# No origin/HEAD and no base, or an unknown base: the code line is not checked, the rest still prints.
bash "$ft" recap "$p" | grep -qx 'Code: not checked' || fail "recap without a base"
bash "$ft" recap "$p" nope | grep -qx 'Code: not checked' || fail "recap with an unknown base"
g update-ref refs/remotes/origin/main main; g symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
bash "$ft" recap "$p" | grep -q "diff $sha\`" || fail "recap does not default to origin/HEAD"
g checkout -q --detach; bash "$ft" recap "$p" | grep -q '^Code: detached HEAD, ' || fail "recap on a detached HEAD"
# A looped step shows its last line once; the last finalize url wins over the diff, also after a later finalize line.
touch "$p/combined.md" "$p/verify.md" "$p/gaps.md"
printf '%s\n' "build done $t impl/status.md first" "review loop $t review.md →build fix a:1" \
  "build done $t impl/status.md round 2 ← review: fixed" "finalize done $t pr-body.md https://example.com/pull/1 pushed" \
  "finalize done $t pr-body.md https://example.com/pull/7, pushed" "finalize loop $t pr-body.md →build CI red" >> "$p/status.md"
out=$(bash "$ft" recap "$p")
[ "$(printf '%s\n' "$out" | grep '^- build')" = "- build: done, round 2 ← review: fixed" ] || fail "recap of a loop: $out"
[ "$(printf '%s\n' "$out" | sed -n '/^$/,$p')" = "
Spec: $p/spec.md
Root cause: $p/combined.md
Plan: $p/plan.md
Verify: $p/verify.md
Gaps: $p/gaps.md
Code: https://example.com/pull/7" ] || fail "recap links: $out"
# A repo path with a space can be pasted; the run's own folder, not ignored here, is not counted as untracked.
mkdir "$r/my repo"; g2() { git -C "$r/my repo" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false "$@"; }
g2 init -q; g2 checkout -q -b main; g2 commit -q --allow-empty -m base; mkdir -p "$r/my repo/work/tasks"
p2=$(bash "$ft" -C "$r/my repo" path 43-x work/tasks); touch "$p2/plan.md" "$r/my repo/new"
[ "$(bash "$ft" recap "$p2" main | tail -n 1)" = "Code: main, \`git -C $r/my\\ repo diff $(g2 rev-parse --short HEAD)\` (1 untracked file not shown)" ] \
  || fail "recap with a space in the path: $(bash "$ft" recap "$p2" main)"
# Outside git, and the argument checks.
mkdir "$r/nogit"; echo "plan stopped $t plan.md" > "$r/nogit/status.md"
[ "$(bash "$ft" recap "$r/nogit")" = "## Recap: nogit
Tier: not set
- plan: stopped

Code: not checked" ] || fail "recap outside git: $(bash "$ft" recap "$r/nogit")"
no bash "$ft" recap
no bash "$ft" recap "$p" main extra
no bash "$ft" recap "$r"

# Decisions (#102): `decide` appends a numbered entry to decisions.md and logs a ship line.
dc=$(bash "$ft" -C "$tmp" path decide)
dec() { bash "$ft" decide "$@"; }
refused_decide() { # a refusal exits 2 and writes to neither file
  local was rc=0; was=$(cat "$dc/status.md" "$dc/decisions.md" 2>/dev/null; ls "$dc")
  dec "$@" >/dev/null 2>&1 || rc=$?
  [ "$rc" = 2 ] || fail "decide expected exit 2, got $rc: $*"
  [ "$(cat "$dc/status.md" "$dc/decisions.md" 2>/dev/null; ls "$dc")" = "$was" ] || fail "a refused decide wrote: $*"
}
refused_decide "$dc" nostep decided user x y # with no decisions.md yet, none is created
ok dec "$dc" intake decided user "use a worktree" "the user asked"
e=$(dec "$dc" review rejected user "retry on 404." "the caller handles it.")
[ "$(head -n 1 "$dc/decisions.md")" = "# Decisions" ] || fail "decide: heading"
[[ $e =~ ^-\ D2\ [0-9-]{10}T[0-9:]{8}Z\ review\ user\ rejected:\ retry\ on\ 404\.\ Why:\ the\ caller\ handles\ it\.$ ]] \
  || fail "decide: entry line: $e"
[ "$(tail -n 1 "$dc/decisions.md")" = "$e" ] || fail "decide: entry not appended"
sed -n 2,3p "$dc/decisions.md" | grep -q '^- D1 [^ ]* intake user decided: use a worktree\. Why: the user asked\.$' || fail "decide: D1 line"
[ "$(tail -n 1 "$dc/status.md" | nt)" = "ship done T decisions.md D2 review user rejected: retry on 404" ] \
  || fail "decide: status line: $(tail -n 1 "$dc/status.md")"
# Supersedes: the old line stays, the new one says so; a missing, repeated or superseded target is refused.
ok dec --supersedes D2 "$dc" review decided layer:am "retry once" "reviewed again"
[ "$(tail -n 1 "$dc/decisions.md" | sed 's/^- D3 [^ ]* //')" = "review layer:am decided: retry once. Why: reviewed again. Supersedes D2." ] || fail "decide: supersedes line"
grep -q '^- D2 .*the caller handles it\.$' "$dc/decisions.md" || fail "decide: the superseded entry changed"
refused_decide --supersedes D2 "$dc" review decided user x y
refused_decide --supersedes D9 "$dc" review decided user x y
refused_decide --supersedes D1x "$dc" review decided user x y
# The refusals of rule 4.
refused_decide "$dc" nostep decided user x y
refused_decide "$dc" review chosen user x y
refused_decide "$dc" review decided worker x y
refused_decide "$dc" review decided layer: x y
refused_decide "$dc" review decided user "" y
refused_decide "$dc" review decided user x ""
refused_decide "$dc" review decided user "   " y
refused_decide "$dc" review decided user x "  "
refused_decide "$dc" review decided user "$(printf 'a\nb')" y
refused_decide "$dc" review decided user x "$(printf 'a\rb')"
refused_decide "$dc" review decided user x
refused_decide "$dc" review decided user "$(printf 'a\tb')" y # control characters
refused_decide "$dc" review decided user x "$(printf 'a\033[2Jb')"
refused_decide "$dc" review decided user x "replaces it. Supersedes D3." # only the flag writes that
ok dec "$dc" review decided user "ναι, an em dash — and D3" "it supersedes D3 in spirit only"
refused_decide "$tmp/nowhere" review decided user x y
# Old hand-written content is kept byte for byte, also without a final newline; ids come only from entry lines.
dh=$(bash "$ft" -C "$tmp" path decide-old)
printf '# Decisions\nWorktree: /x. D7 was talked about; D30 too.\n- see D3 of the old notes' > "$dh/decisions.md"
old=$(cat "$dh/decisions.md")
ok dec "$dh" intake decided user a b
[ "$(head -c "${#old}" "$dh/decisions.md")" = "$old" ] || fail "decide: old content changed"
[ "$(sed -n '3p' "$dh/decisions.md")" = "- see D3 of the old notes" ] && [ "$(sed -n '4p' "$dh/decisions.md" | cut -d' ' -f1-2)" = "- D1" ] \
  || fail "decide: entry glued to the old last line or wrong id: $(cat "$dh/decisions.md")"
# D2 must not match D20: only D2 is superseded here.
printf '%s\n' '- D2 2026-01-01T00:00:00Z review user decided: a. Why: b.' '- D3 2026-01-01T00:00:00Z review user decided: a. Why: b. Supersedes D2.' \
  '- D20 2026-01-01T00:00:00Z review user decided: a. Why: b.' > "$dh/decisions.md"
refused_decide --supersedes D2 "$dh" review decided user a b
ok dec --supersedes D20 "$dh" review decided user a b
[ "$(tail -n 1 "$dh/decisions.md" | cut -d' ' -f2)" = D21 ] || fail "decide: next id after D20"
# A long file: the id check must not depend on a pipe that grep closes early (pipefail).
{ echo '- D1 2026-01-01T00:00:00Z review user decided: a. Why: b.'; echo '- D2 2026-01-01T00:00:00Z review user decided: a. Why: b. Supersedes D1.'
  awk 'BEGIN { for (i = 3; i <= 4000; i++) print "- D" i " 2026-01-01T00:00:00Z review user decided: a. Why: b." }'; } > "$dh/decisions.md"
refused_old() { no dec --supersedes D1 "$dh" review decided user a b; }
refused_old; refused_old; refused_old
ok dec --supersedes D2 "$dh" review decided user a b
# A stop's answer is accepted after a decision in between (resume does not change).
ds=$(bash "$ft" -C "$tmp" path decide-stop); files "$ds"; t=2026-12-01T10:00:00Z
printf '%s\n' "intake done $t decisions.md ok" "tier done $t tier.md T2: big" "understand done $t spec.md ok" > "$ds/status.md"
ok bash "$ft" log "$ds" plan stopped plan.md awaiting answer
ok dec "$ds" plan decided user "keep three tasks" "asked"
ok bash "$ft" log "$ds" plan done plan.md "user: approved"
# Parallel calls get one id each; a held lock refuses, and nothing is left behind.
dp=$(bash "$ft" -C "$tmp" path decide-parallel)
for i in 1 2 3 4 5 6 7 8; do { bash "$ft" decide "$dp" review decided model "choice $i" why >/dev/null 2>&1 || true; } & done; wait
[ "$(sed -n 's/^- \(D[0-9]*\) .*/\1/p' "$dp/decisions.md" | sort -u | wc -l | tr -d ' ')" = 8 ] && [ "$(grep -c '^ship ' "$dp/status.md")" = 8 ] \
  || fail "parallel decides share an id or are lost: $(cat "$dp/decisions.md")"
[ ! -e "$dp/decide.lock" ] || fail "decide left its lock"
: > "$dp/decide.lock"; was=$(cat "$dp/decisions.md" "$dp/status.md"); no bash "$ft" decide "$dp" review decided model a b
[ "$(cat "$dp/decisions.md" "$dp/status.md")" = "$was" ] && [ -e "$dp/decide.lock" ] || fail "decide ignored a held lock"
# Another live run's claim refuses; the own run's does not.
dk=$(bash "$ft" -C "$tmp" path decide-claim)
echo "one host $(date -u +%FT%TZ)" > "$dk/claim"; was=$(cat "$dk/claim")
CLAUDE_CODE_SESSION_ID=two no bash "$ft" decide "$dk" review decided user a b
[ ! -e "$dk/decisions.md" ] && [ ! -s "$dk/status.md" ] && [ "$(cat "$dk/claim")" = "$was" ] || fail "a claim-refused decide wrote"
CLAUDE_CODE_SESSION_ID=one ok bash "$ft" decide "$dk" review decided user a b

echo "factory-task: all checks passed"
