# wt27-rngaudit (queue w-ai-rng-audit, ?984/?986): the AI rolls nothing while choosing

Goal: every rng draw reachable from an AI choice path runs inside `Battle.planned()` (rng.state put back) or reads only.

## Reading
- Found by probing every Battle.rng draw site (resolve, _flip, roll, _scatter, Stack pop) with its call stack over busy_fight (default, 20 n=2, swarm, lead/squads): a draw while `Unit.planning()` with no `planned` frame above it.
- Only coin flips of `Battle.line()` ties (contest -> _flip) leak; resolve/dice/scatter/pop draw only inside real casts and walks.
- Leaks (before): `Battle.dodge_stakes` (Battle.gd ~8298) -> `plan_evasion` -> `_plan_evasion` -> `line()`; reached from `AI.score` -> `attack_odds` (AI._pick, AI._strike), `Prediction.hit` via `_chance` (AI._steady/_steadying), `AI._blow` (Exposure, already inside _disposed's planned). Real casts (`_dex_dodge` -> `evade_moving`) rightly draw.
- A whole-turn wrap is not possible: `AI._act` interleaves choosing with real casts and walks.

## Calls
1. [T1] Wrap at the leaking seam, not per caller: `dodge_stakes` plans its evasion inside `planned()` (it is a forecast by definition; HUD hover forecasts also stopped drawing the battle's dice). `evade_moving` keeps calling `plan_evasion` bare (the real dodge).
2. [T1] Test: `sweep_test.test_foresees_roll_nothing`'s AI-turn row gives the foes a dex to dodge with (v(3), v(4) dex 16) so `_pick` prices a dodge; before the wrap it failed.

## Proof (before -> after; fights move because the leaked draws are gone)
- busy_fight default DIGEST 3769867707 -> 2172663288; busy_fight 20 n=2 DIGEST 4247700601 -> 3111338984.
- soak (100 seeds): Lancin 82 / Nemes 18, digest 1307319924 -> Lancin 84 / Nemes 16, digest 2587254625 (a seed or two flipped: noise, no balance claim).
- p95 at x4 (busy_fight 20 n=2, one run each): all turns 159 -> 145 ms, skill turns 194 -> 181 ms (budget 200; fewer fights' turns differ in count, so load/shape moved a few ms).
- Re-probe after the fix (same sims): every draw with `Unit.planning()` and no `planned` frame above it is gone.
- Mutation: `dodge_stakes` without its `planned` -> sweep_test.test_foresees_roll_nothing "an AI turn's reading of the fight and its choice roll nothing" fails.

## As built
- Scripts/Battle.gd: dodge_stakes -> `planned(func() -> bool: return plan_evasion(ev))`.
- Tests/sweep_test.gd: the AI-turn row's foes get dex 16 (restored after).
- Suite: base 20231 checks soak (19996 plain), 0 failed; after 20732 soak, 19996 plain, 0 failed (1909 tests).
- Undone: no whole-turn wrap (AI._act interleaves real casts and walks with choosing); Perception/Anxiety/Partners draw on their own seeded streams, not Battle.rng.
