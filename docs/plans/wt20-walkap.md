# wt20-walkap (cards w-walk-ap-invariant, w-soak-seeds; ?974)

Goal: combat_test's "a walk costs AP" broke at seeds 35, 36 (Siren) and 387 (Villager1) once widened past 30; raise SOAK_SEEDS to 100+.

## Root cause (each seed alone, ONLY_SEEDS debug, not committed)
- The invariant read `moved > 0 => ap_left() < full_ap()`. `full_ap()` re-derives the pools from the unit's stats *now*; refresh() hands them out at turn start. A dex change mid-turn moves the yardstick, not the payment.
- Seeds 35, 36 (Siren, turns 21 / 19): starts in water (Seaborn +2 dex), walks 1 onto grass (Oceanic -4 dex out of water/wet/moist): dex 2 -> -1, so full_ap 13 -> 10 (no move pool, -1 general). It paid 2.75 AP for the walk (`_walk_ap` [0.75, 2, 0]); left 10.25 > 10.
- Seed 387 (Villager1, turn 4): Stoneskin's slow (dex x0.5) landed mid-turn: dex 1 -> -2, full_ap 12 -> 9; walk paid 2.5; left 9.5.
- 36 only after ?970: the lure changed that battle's paths (a different battle, same cause). No free move, refund or planning leak.

## Calls
1. [T1] **The invariant was wrong, not the rules.** AP is dealt at turn start and a mid-turn stat change shows next turn (existing rule, refresh()); the check now reads what the walks took (`Unit._walk_ap`, kept by walked()), excused only when no move AP is left (pay_move(): a forced walk goes unpaid). No rules change: busy_fight DIGEST and ai_sim untouched.
2. [T0] SOAK_SEEDS 30 -> 100 (soak ~50 s on the M3 for combat_test alone). No focused test: not a new rule; the soak covers the seeds.
3. [T1] CLAUDE.md still says "`soak` runs all 30 combat seeds": host to update (builders don't edit CLAUDE.md).

## As built
- Tests/combat_test.gd: invariant 1 reads `_walk_ap`; SOAK_SEEDS 100. Tests/run.gd: soak help line.
- Mutation: walked() without pay_move() -> "a walk costs AP" fails on all 8 default seeds; reverted.
- Soak 100: 800 checks, 0 failed; Lancin 83, Nemes 17 | turns 9-30 | digest 1750445294.
- 400 seeds (temporary): 3200 checks, 0 failed; Lancin 329, Nemes 71 (matches wt19's 71/400: no decision moved) | digest 4291697485.
- Full suite: 19328 checks, 0 failed (1893 tests); check count unchanged from base (one ok per invariant). skill.py check ok; launch clean.
