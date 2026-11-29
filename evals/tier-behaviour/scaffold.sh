#!/usr/bin/env bash
# Seeds the shop fixture plus a task folder at the point where tier runs.
set -euo pipefail
bash "$(dirname "${BASH_SOURCE[0]}")/../fixture/setup.sh"
d=.factory/1-save10-cap
mkdir -p "$d"
cat > "$d/status.md" <<'S'
intake done 2026-11-29 decisions.md ticket 1 read, scope settled
S
cat > "$d/ticket.md" <<'S'
# #1 SAVE10 is capped at $100 off the total
SAVE10 on large orders takes at most $100 off the total instead of 10% of the order. A $200 TV should cost $180.
S
cat > "$d/context.md" <<'S'
Bug in `cart/discount.py`: the cap compares the order total, not the discount. One module, no prior work.
S
cat > "$d/decisions.md" <<'S'
Decided: fix the cap check and add a regression test. Rejected: changing the discount rules. Confidence 95%.
S
