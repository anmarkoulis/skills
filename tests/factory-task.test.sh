#!/usr/bin/env bash
# Self-check for contracts/factory-task. Run: bash tests/factory-task.test.sh
# SC1010: 'done' here is a status.md state passed as an argument, not the loop keyword.
# shellcheck disable=SC1010
set -euo pipefail
ft="$(cd "$(dirname "$0")/.." && pwd)/contracts/factory-task"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
git -C "$tmp" init -q
fail() { echo "FAIL: $*" >&2; exit 1; }
# The line's time in UTC seconds, replaced by T, so a check never races the clock.
nt() { sed -E 's/^([^ ]+ [^ ]+) [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z /\1 T /'; }
ok() { "$@" >/dev/null 2>&1 || fail "expected success: $*"; }
no() { ! "$@" >/dev/null 2>&1 || fail "expected failure: $*"; }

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
[ "$(grep -c '[^[:space:]]' "$d/status.md")" -eq 3 ] || fail "rejected lines were written"
grep -Eq '^intake stopped [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z decisions\.md' "$d/status.md" || fail "log line time format: $(cat "$d/status.md")"
c=$(bash "$ft" -C "$tmp" path costflags)
ok bash "$ft" log --cost 0.42 --tokens 81k "$c" build done impl/status.md round 1
[ "$(bash "$ft" last "$c" | nt)" = "build done T impl/status.md cost=\$0.42 tokens=81k round 1" ] || fail "cost/tokens line: $(bash "$ft" last "$c")"
before=$(cat "$c/status.md")
no bash "$ft" log --cost abc "$c" build done impl/status.md bad
no bash "$ft" log --tokens -3 "$c" build done impl/status.md bad
no bash "$ft" log --bogus 1 "$c" build done impl/status.md bad
no bash "$ft" log "$c" build done 2026-12-12T10:00Z bad
no bash "$ft" log "$c" build done 2026-12-12T10:00:00Z bad
no bash "$ft" log --cost "" "$c" build done impl/status.md bad
no bash "$ft" log --tokens "" "$c" build done impl/status.md bad
no bash "$ft" log "$c" build done impl/status.md "tokens=9 posing as a field"
no bash "$ft" log "$c" build done impl/status.md "cost=\$1 posing as a field"
[ "$(cat "$c/status.md")" = "$before" ] || fail "invalid flag wrote a line"
mx=$(bash "$ft" -C "$tmp" path mixed)
printf 'plan done 2026-12-01 plan.md approved\n' > "$mx/status.md"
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
ok bash "$ft" log "$r" build done impl/status.md approved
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
ok bash "$ft" log "$m" plan done plan.md approved
ok bash "$ft" move s "$a" "$b"
[ -f "$b/.factory/s/raw/f" ] || fail "move: nested file not carried"
[ ! -e "$a/.factory/s" ] || fail "move: source left behind"
[ "$(bash "$ft" last "$b/.factory/s" | nt)" = "plan done T plan.md approved" ] || fail "move: last line"
[ "$(cat "$b/.factory/.gitignore")" = "*" ] || fail "move: new base not self-ignoring"
[ ! -e "$b/.factory/status.md" ] || fail "move: flattened into the base"
tm=$(bash "$ft" -C "$a" path t); ok bash "$ft" log "$tm" plan done plan.md approved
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
um=$(bash "$ft" -C "$a" path u work/tasks); ok bash "$ft" log "$um" plan done plan.md approved
ok bash "$ft" move u "$a" "$b" work/tasks
[ -f "$b/work/tasks/u/status.md" ] || fail "move: custom base"
no bash "$ft" move "Bad" "$a" "$b"
# x/../out resolves inside both roots, so only the '..' check refuses it.
v=$(bash "$ft" -C "$a" path v out); ok bash "$ft" log "$v" plan done plan.md approved; mkdir "$a/x"
no bash "$ft" move v "$a" "$b" x/../out
[ -f "$a/out/v/status.md" ] && [ ! -e "$b/out" ] || fail "move: '..' base not refused"
no bash "$ft" move s "$a" "$tmp/nowhere"
echo "factory-task: all checks passed"
