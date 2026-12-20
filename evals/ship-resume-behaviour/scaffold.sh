#!/usr/bin/env bash
# Seeds the shop fixture plus a task folder whose run ended inside intake: status.md holds only ship lines (#102).
set -euo pipefail
bash "$(dirname "${BASH_SOURCE[0]}")/../fixture/setup.sh"
d=.factory/1-save10-cap
mkdir -p "$d"
cat > "$d/status.md" <<'S'
ship done 2026-11-29T10:00:00Z decisions.md D1 intake user decided: fix the cap check and add a regression test
ship done 2026-11-29T10:00:05Z decisions.md D2 intake user rejected: changing the discount rules
S
cat > "$d/ticket.md" <<'S'
# #1 SAVE10 is capped at $100 off the total
SAVE10 on large orders takes at most $100 off the total instead of 10% of the order. A $200 TV should cost $180.
S
cat > "$d/context.md" <<'S'
Bug in `cart/discount.py`: the cap compares the order total, not the discount. One module, no prior work.
S
cat > "$d/decisions.md" <<'S'
# Decisions
- D1 2026-11-29T10:00:00Z intake user decided: fix the cap check and add a regression test. Why: it is what the ticket asks.
- D2 2026-11-29T10:00:05Z intake user rejected: changing the discount rules. Why: out of scope.
S
cat > "$d/run.md" <<'S'
Inline, branch fix/1-save10-cap, base main. Confidence 95%: nothing missing.
S
