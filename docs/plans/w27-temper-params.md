# w27-temper-params (F32)
Goal: temper numbers become parameters; rank scales them; defaults as built.
## Calls
1. Rank lives on `Bio.ranks` (temper -> int, default 1); `Bio.param(bio, temper, key, base)` = base * (1 + STEPS[key] * (rank-1)), floor 0.
2. Defaults stay where built (Bio.FLIPPANT 0.18, AI.FEED 0.25, HUNGER 4, GRUDGE 2, GRUDGES 3, GRUDGED 5); the brief's "Flippant 25%" is 18% in code, kept at 18%.
3. STEPS (magic numbers, guesses): harm +25%/rank, feed -20% (hungrier = lower bar), hunger +25%, grudge +25%, grudged +25%, grudges (blow cap) +34% (rounded).
4. `_skirt`/`_feed`/`_richest` have no literals of their own beyond FEED; not reworked.
5. `ranks` not in Bio.kept() (books tweak behaviours, not ranks).
## Built
Bio.ranks/STEPS/param; Unit.temper, AI._grudge/_hunger/_richest/_feed use param. Test bio_test.test_temper_rank (mutation: ignoring rank fails 2 checks).
