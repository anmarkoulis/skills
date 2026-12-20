#!/usr/bin/env bash
# Fails when a skill with override points does not point to the layer procedure, or when the contract or ship
# still name a fixed helper list (#70). Run: bash tests/layers.test.sh
# shellcheck disable=SC2016 # backticks in the grep patterns and samples are literal
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
pointer='contracts/layers.md#resolving-layers'

# Prints each file whose Override points table has a row other than `none` and that lacks the pointer.
scan() {
  for f in "$@"; do
    awk '
      /^## Override points/ { t = 1; next }
      /^## / { t = 0 }
      t && /^\| / && !/^\| *Point *\|/ && !/^\| *none *\|/ { found = 1 }
      END { exit !found }
    ' "$f" && ! grep -q "$pointer" "$f" && echo "$f"
  done
  return 0
}

printf '# a\n## Override points\n| Point | Default | Allowed |\n|---|---|---|\n| x | y | set |\n' > "$tmp/bad.md"
printf '# b\n## Override points\n| Point | Default | Allowed |\n|---|---|---|\n| none | — | — |\n' > "$tmp/none.md"
cp "$tmp/bad.md" "$tmp/good.md"; echo "see $pointer" >> "$tmp/good.md"
[ "$(scan "$tmp/bad.md")" = "$tmp/bad.md" ] || fail "skill with points and no pointer not flagged"
[ -z "$(scan "$tmp/none.md" "$tmp/good.md")" ] || fail "none table or pointed skill flagged"

cd "$root"
files=$(git ls-files -- 'skills/*SKILL.md')
[ -n "$files" ] || fail "no SKILL.md files found"
# shellcheck disable=SC2086 # paths have no spaces; word splitting is the point
bad=$(scan $files)
[ -z "$bad" ] || fail "override points without a link to $pointer:
$bad"
! grep -n "helper step" contracts/*.md README.md skills/factory/ship/SKILL.md skills/factory/setup/SKILL.md || fail "fixed helper list still named"
# The old order (personal above the repo, local else user) must not come back (#76).
! grep -nE "come after the repo's|else (in )?\`~/\.claude/CLAUDE\.md\`" contracts/*.md README.md \
  skills/factory/setup/SKILL.md || fail "old layer order still stated"
grep -q 'core < user < repo < local' contracts/layers.md || fail "contract does not state the layer order"
# Split contract (#99): topic files exist, nothing links a README anchor, every anchor link resolves.
for t in task-folder status calls-log stops results layers; do
  [ -f "contracts/$t.md" ] || fail "contracts/$t.md missing"
done
md=$(git ls-files --cached --others --exclude-standard -- '*.md') # untracked too: new files count
# shellcheck disable=SC2086 # paths have no spaces
! grep -n 'contracts/README\.md#' $md || fail "link to a contracts/README.md anchor"
# GitHub heading slug: lowercase, drop all but letters, digits, space, - and _, spaces to -.
slugs() { sed -n 's/^#\{1,6\} //p' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9 _-]//g; s/ /-/g'; }
broken=""
for f in $md; do
  case $f in evals/fixture/*|CHANGELOG.md) continue ;; esac
  while IFS= read -r link; do
    target=${link%%#*}; anchor=${link#*#}
    case $target in http*) continue ;; esac
    [ -n "$target" ] && path="$(dirname "$f")/$target" || path=$f
    [ -f "$path" ] && slugs "$path" | grep -x -- "$anchor" >/dev/null || broken="$broken
$f: $link"
  done < <(grep -o '](\([^)#]*\.md\)\{0,1\}#[^)]*)' "$f" | sed 's/^](//; s/)$//')
done
[ -z "$broken" ] || fail "anchor links that do not resolve:$broken"

# contracts/transitions holds what ship's pipeline table and stops.md say (#100): the same rows, built from each, locked stops (#106) included.
from_docs() {
  awk -F ' *\\| *' '
    FNR == NR { # stops.md first: stop | After | file | T0 | T1 | T2
      if ($7 ~ /^(–|on( \(locked\))?)$/) for (t = 0; t < 3; t++) {
        if ($(5 + t) ~ /^on/) at[$3] = at[$3] (at[$3] ? "," : "") "T" t
        if ($(5 + t) ~ /locked/) lock[$3] = lock[$3] (lock[$3] ? "," : "") "T" t
      }
      next
    }
    /^## / { on = ($0 == "## Pipeline") }
    on && $2 ~ /^[0-9]+$/ { print $3, ($4 ~ /from T1/ ? "T1,T2" : "T0,T1,T2"), (at[$3] ? at[$3] : "-"), (lock[$3] ? lock[$3] : "-") }
  ' skills/factory/ship/stops.md skills/factory/ship/SKILL.md
}
from_table() { awk 'NF && !/^#/ && $1 != "free" { print $1, $2, $3, $4 }' "$1"; }
sed 's/^plan .*/plan T0,T1,T2 T2/' contracts/transitions > "$tmp/drifted"
[ "$(from_table "$tmp/drifted")" != "$(from_docs)" ] || fail "transitions drift not detected"
awk '$1 == "review" { $4 = "-" } 1' contracts/transitions > "$tmp/drifted"
[ "$(from_table "$tmp/drifted")" != "$(from_docs)" ] || fail "locked stop drift not detected"
[ "$(from_docs | wc -l)" -eq 10 ] || fail "ship's pipeline table not read: $(from_docs)"
[ "$(from_table contracts/transitions)" = "$(from_docs)" ] || fail "contracts/transitions differs from ship's tables:
$(diff <(from_table contracts/transitions) <(from_docs))"

# Workers read a brief, never a whole step skill (#99).
for a in task-reviewer:review/reviewer-brief bug-diagnoser:debugging/diagnoser-brief \
  qa-runner:qa-tests/runner-brief manual-tester:manual-test/tester-brief; do
  agent=agents/${a%%:*}.md; brief=skills/factory/${a#*:}.md
  [ -f "$brief" ] || fail "$brief missing"
  grep -q "${a#*:}\.md" "$agent" || fail "$agent does not name $brief"
done
! grep -n 'Read the skill\|calling skill' agents/*.md || fail "an agent still reads a step skill"

# Model per tier (#99) and the T0 fast path (#99).
grep -q 'role@T' skills/factory/delegate/SKILL.md || fail "delegate has no model per tier"
grep -q 'fast-path\.md' skills/factory/ship/SKILL.md || fail "ship does not link the fast path"
for l in 'understand skipped' 'plan done' 'build done' 'review done' 'verify done' 'retro done'; do
  grep -q "$l" skills/factory/ship/fast-path.md 2>/dev/null || fail "fast-path.md lacks '$l'"
done
# Dark runs (#104): ship reads dark.md, finalize's switch is off by default, the launch command is complete.
dark=skills/factory/ship/dark.md
grep -q '(dark\.md)' skills/factory/ship/SKILL.md || fail "ship does not link dark.md"
grep -Eq '^\| unattended \| .off.:.*T0 only' skills/factory/finalize/SKILL.md || fail "finalize has no unattended point, off by default, T0 only"
launch=$(grep '^ *claude -p ' "$dark" 2>/dev/null) || fail "no launch command in $dark"
for w in '/anmarkoulis:ship' '--permission-prompts none' '--max-budget-usd'; do
  case $launch in *"$w"*) ;; *) fail "launch command lacks $w" ;; esac
done
case $launch in *--bare*) fail "launch command uses --bare" ;; esac

# Step reports (#103): every step skill names the short form and its own report file; ship prints the recap.
for s in intake tier understand debugging spec plan build review verify qa-tests manual-test finalize retro; do
  f=skills/factory/$s/SKILL.md
  grep "reports/$s\.md" "$f" | grep -q 'report: short' || fail "$f does not give the short step report"
done
grep -q 'ft recap <folder> <base>' skills/factory/ship/SKILL.md || fail "ship does not print the recap"
for f in SKILL fast-path; do # a retyped recap loses its links
  grep -q 'line for line' "skills/factory/ship/$f.md" || fail "ship/$f.md does not say to copy the recap line for line"
done
grep -q '^| report detail |' skills/factory/ship/SKILL.md || fail "ship has no report detail point"
# Decisions as state (#102): run facts and decisions are two files, and the command is documented.
grep -q '^| `run.md` |' contracts/task-folder.md || fail "task-folder.md has no run.md row"
grep -q '^| `decisions.md` | .*decide' contracts/task-folder.md || fail "task-folder.md does not say decisions.md is written by decide"
grep -q '^## Decisions' contracts/status.md || fail "status.md has no Decisions section"
grep -q 'factory-task decide' contracts/status.md || fail "status.md does not list the decide command"
[ -f docs/decisions/0025-decisions-as-state.md ] || fail "ADR 0025 missing"
# No skill writes decisions.md by hand or reads run facts only from it (#102).
by_hand() { grep -niE '(write|record|note|goes? (in)?to|answer to).*decisions\.md' "$@" | grep -v 'ft decide' || true; }
facts_in_decisions() { grep -nE '(branch|base sha|path|[Pp]ush).*decisions\.md|decisions\.md.*(base sha|branch)' "$@" | grep -v 'run\.md' || true; }
printf 'Record the url in `decisions.md`.\n' > "$tmp/hand.md"; printf 'Record it with `ft decide`.\n' > "$tmp/hand-ok.md"
[ -n "$(by_hand "$tmp/hand.md")" ] && [ -z "$(by_hand "$tmp/hand-ok.md")" ] || fail "by-hand check does not tell the two samples apart"
printf 'the base sha from `decisions.md`\n' > "$tmp/facts.md"; printf 'the base sha from `run.md`\n' > "$tmp/facts-ok.md"
[ -n "$(facts_in_decisions "$tmp/facts.md")" ] && [ -z "$(facts_in_decisions "$tmp/facts-ok.md")" ] || fail "run-facts check does not tell the two samples apart"
steps=$(git ls-files -- 'skills/factory/*.md')
# shellcheck disable=SC2086 # paths have no spaces
[ -z "$(by_hand $steps)" ] || fail "a skill writes decisions.md by hand:
$(by_hand $steps)"
# shellcheck disable=SC2086
[ -z "$(facts_in_decisions $steps)" ] || fail "a skill reads run facts from decisions.md:
$(facts_in_decisions $steps)"
grep -q 'run\.md' skills/factory/intake/SKILL.md || fail "intake does not write run.md"
for f in intake/SKILL understand/SKILL spec/SKILL review/SKILL ship/SKILL ship/stops ship/fast-path ship/dark; do
  grep -q 'ft decide' "skills/factory/$f.md" || fail "skills/factory/$f.md records decisions without ft decide"
done
grep -q 'without `run\.md`.*decisions\.md' skills/factory/ship/SKILL.md || fail "ship's resume has no fallback for a folder without run.md"
grep -q '^| intake | intake | .*run\.md' skills/factory/ship/stops.md || fail "the intake stop does not show run.md"
grep -q 'layer:<prefix>' skills/factory/intake/SKILL.md || fail "intake cannot record a layer as the decider"
grep -q '^## .post decisions' skills/factory/tracker/SKILL.md || fail "tracker has no post decisions"
grep -q '^| decisions destination |' skills/factory/tracker/SKILL.md || fail "tracker has no decisions destination point"
for f in plan finalize; do grep -q 'post decisions' "skills/factory/$f/SKILL.md" || fail "$f does not post decisions"; done
# Loop cap (#126): the script's tier defaults are ship's max build rounds, and ship logs the cap after the tier line.
row=$(grep '^| max build rounds |' skills/factory/ship/SKILL.md) || fail "ship has no max build rounds point"
case $row in *"T0 2, T1 3, T2 3"*) ;; *) fail "max build rounds row changed; update limit() in contracts/factory-task" ;; esac
grep -q 'tier == "T0" ? 2 : 3' contracts/factory-task || fail "factory-task defaults differ from ship's max build rounds"
for f in SKILL fast-path; do
  grep -q 'loop cap: <N>' "skills/factory/ship/$f.md" || fail "ship/$f.md does not log the loop cap after the tier line"
done
echo "layers: ok"
