# wt15-aiturn (card wt-ai-turn-p95, ?947): 20v20 AI unit turn p95

Goal: 20v20 unit turn p95 <= 200 ms at x4 (<= 50 ms on M3) without changing decisions. Proof: busy_fight DIGEST, ai_sim diff, soak.
Driver: `Tests/sims/busy_fight.gd -- 20 phases` (p50 added; `phases` turns on `AI.phasing`: per-phase ms over all turns and the slowest 5%).
Instrument: `AI._phase(name)` marks in `_act`/`_full` (permanent, one bool check when off).

## Baseline (3da40828, M3, 20v20 n=2, 431 turns)
unit turn mean 34.8 p50 28.0 p95 76.9 max 133.8 (x4: 139 / 112 / 307 / 535). DIGEST 12167374.
Slowest 5% turns, ms a turn: strike2 41.3, line_up 17.0, strike1 11.3, reads 5.6, prowl 4.3, foresee 3.8, travel 3.7, approach 2.8.

## Calls

## Done

## Next
