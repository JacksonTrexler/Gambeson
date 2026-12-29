# wt19-siren (card w-siren-balance, ?970): Nemes 10% in the 30-seed soak

Goal: after ?970 the museum soak read Lancin 27 / Nemes 3 (digest 243843137) against 24 / 6; bring Nemes back toward ~20% by a number-only pass.

## Reading: the drop is sampling noise, not the fix
- The soak is combat_test (museum: Lancin 2 villagers + Alabaster vs Nemes 2 villagers + Icor + Siren). 30 battles at p=0.2 has sd about 2.2 wins: 6 -> 3 is 1.4 sd.
- Measured wide (combat_test with SOAK_SEEDS temporarily 400, nothing committed), same museum, one run each:

| build | Nemes wins | rate |
|---|---|---|
| before ?970 (7cb29cdc^) | 74 / 400 | 18.5% |
| after ?970 (this base) | 71 / 400 | 17.8% |
| after + Sing check edge 1 | 68 / 400 | 17.0% |

  (150 seeds: pre 30, post 28, edge 1 25.) sd of one 400-run is about 1.9 points: the three are one rate, about 18%, near the ~20% target.
- Why the fix cannot move it much: the Siren sings 3-4 times a battle (106 sings in the 30 seeds), each one a single contest vs the foe's wisdom, won about 70% (60 of 85). Old free foresee checks took suspicion down fast, but a song only works on foes at zero suspicion and the Siren's Rake/Drown, not the draw, do most of its damage.
- Levers tried (30 seeds, Nemes wins; all within noise, none a clear gain): Sing check edge +1 (4), cheaper Sing (low ap / low cost: 1-2), Sing rank 2 (3: 142 sings) and rank 3 (1: 157 sings). More or surer singing did not raise Nemes' wins.

## Calls
1. [T0] **No number changed.** The one 30-seed soak line is noise around ~18%; every knob I could find (Sing check edge, Sing cost bands, Siren's Sing rank) gave a change smaller than the sampling error, so tuning to 3 vs 6 would overfit one seed set and risk other matchups. Nothing to update in tests; ai_sim has no Sing scenario (its lines unchanged; busy_fight has no Sing: DIGEST unchanged).
2. [T1] If a firmer ~20% is wanted: widen the soak (SOAK_SEEDS 30 -> 100+ costs about 80 s) so a split means something, rather than moving a number.
3. [T1] Side find, not touched: with 150-400 seeds `combat_test` invariant "a walk costs AP" breaks at seed 35 (Siren, turn 17-21), 36 (Siren, post only) and 387 (Villager1, turn 4), before and after ?970; the default 8 and soak 30 seeds are clean. Worth a card.
