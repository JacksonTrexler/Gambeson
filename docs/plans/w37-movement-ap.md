# w37-movement-ap: walking is paid in AP only

The user, 2026-12-08: "would it be possible / difficult to phase out base movement as a concept? instead dex AP should be more efficient for movement than base AP". Host answered yes (Card A, wave37-cards.md).

## Rule as built
- No tile cap. `Unit.move_left()` = movement points its AP buys: `tiles_for(ap)` = sum of each pool's AP / price. The one count the walk (`Battle.walk()`), the HUD (reach, MV row, AP-bar drain) and the AI (reach, `can_afford_after()`, `can_stretch()`) read.
- Price of a movement point from a pool = `MoveTuning.efficiency[pool.only] / move_rate()`. Tuning/move.tres (`MoveTuning`): `{&"move": 1.0 (dex AP), &"": 1.5 (base AP)}`; a pool with no entry (wis AP, `&"skill"`) can't walk. Card C adds Con AP as a key. Cheapest pool pays first (dex, then base) in `move_draw()` / `pay_move()`.
- `movement` stat stays, as the unit's pace: `move_rate()` = movement / `pace_norm` (5). Haste, Soaked, Floaty (divide), Move +1, Sing, Following Closely, `PACED` moods all keep working untouched: +1 pace is 20% less AP a point; 0 can't walk (immobile monsters keep `movement = 0`). Scenes' movement 2/3/4 stay slow walkers.
- `Unit.stride(n)` (Move) = the dex AP that walks n plain tiles. Following Closely keeps its pace effect AND its rank dex AP.
- `walk_range()` = tiles a fresh turn's pools buy: the planners' reading of another unit's reach (AI threat/reach used `stat(movement)`). `pace_range(pace)` converts a *read* movement stat (Read.stats) to tiles for `Battle.sighted()`.
- Evade: cost in movement points paid in AP (`walked()` no longer has `compelled`: `pay_move` pays what it has). `move_owed`/`owe_overage` removed: nothing is owed, no cap to overshoot. Drag spot: caster's `move_left()`.
- HUD: MV row = tiles still affordable / a fresh turn's (`maxf(walk_range, move_left)`); planned walk drains it in tiles (`spend.move` stays movement points); the AP bar drains AP by pool through `move_draw()`. Screenshots: scratchpad `shots-w37-movement-ap/` (2-move: MV 11/11 with the planned drain; 4-spent: 2/11 after a 9-point walk).

## Calls (guesses, for the ?-questions)
1. Base AP 1.5 a movement point, dex AP 1.0 (the brief's numbers; `MoveTuning.efficiency`).
2. `pace_norm` 5: the existing `movement` stat survives as an efficiency (pace) not a cap; the user's "phase out base movement as a concept" read as "no per-turn allowance", not "delete the stat". Alternative: delete `movement` and hand slows to a flat `move_cost` multiplier; costs 2 scenes + 5 effect files of churn.
3. Haste/Move +1 etc. become an efficiency, not dex AP (one conversion, composes with Floaty's divide).
4. A lucky unit squeezes the last fraction of a tile (`walk()`'s Luck.settle): with 1.5 AP/tile fractions are common, so luck now often buys one extra tile on the leftover AP (paid at what it had).
5. AI threat reach = `ceili(walk_range()) + 1` (a whole turn's pools, as `movement` was): inflates AI wariness vs the old 5; AIs also now spend all AP walking when far from foes (no cap), leaving none for utility skills.
6. `Unit.can_stretch()` added so the AI's Move-casting check prices pools exactly (the old formula treated 1 AP = 1 tile).

## Tests retuned (why)
- movement_test: terrain costs/squeeze/trap/ap_limits: the cap of 5 is gone, so "stops before the rough" walks on (7 points, AP 1 left); `moved = 4.0` stand-ins became `tiles_left(u, n)` (new helper in test.gd); a lucky unit squeezes the last fraction. New `test_tiles_affordable` (the one rule: price, pace, share with the blow, plan = spend, `walk_range()`).
- move_test: Move gains measured on dex tiles (`dex_tiles()` in test.gd; the cast's own AP comes off the base now shows in move_left); `test_ai_stretches` rebuilt on explicit pools (8 tiles, base 8, wis 5: the old numbers assumed 1 AP = 1 tile and a cap).
- param_test.test_move, field_training (+2 AP and pace 7 x1.4), forced_test (fear: 2 tiles = 2.5 AP), skills_bar (base drain 1.5x), passive_signs (`tiles_left`), hud_test.command_glow (leader walks 4: `tiles_left`).
- evasive_technique_test: no overage owed; `movement = 1` staging dropped.
- ai_tactics (Enmity unit `movement = 3` so its reach stays 6; `walk_range()`; ally "has moved" = `walked()`; groups' rats pace 9 so a walk of 6 leaves AP for the blow; crowd shortcut `tiles_left(5)`; Stunner pace 3), opportunist_test (pace 3 foes, reach 6 on the 10x8 map), stars_test (starman starts at (9, 5): a Floaty starman's tile costs 3 AP; Floaty no-stall stops once every villager has fallen), ai_support energize (only the Energize pair spare: the walk would take the rest).
- combat_test invariant "moved within its movement" -> "a walk costs AP" (moved > 0 means AP left < a full turn's).
- astral_test: the envoy sim's hp check allowed Downed units below 0 (a Downed Olent Knight died: hp -8 is its Downed floor), newly reachable because fights now go differently.
- Mutation spot-checks: base efficiency 1.5 -> 1.0 fails terrain_costs, ap_limits, tiles_affordable; halving `pay_move`'s take fails 6 checks.

## Numbers
- Suite: 13985 checks, 0 failed (1234 tests) vs 13984 before; ~106 s wall (CPU shared with sims), unchanged otherwise.
- busy_fight `15 n=6 lead` (base 0fb3d29 -> now): unit turn mean 25.7 -> 29.5 ms (p95 68 -> 82), side turn mean 253 -> 359 ms (target frame-per-unit acts 148 -> 173 ms), rounds played 9.7 -> 7.7, fallen 27.7 -> 22.8 a fight, alive at end 1.0 v 1.3 -> 6.2 v 1.0: fights are shorter and stompier (units close faster, less attrition). Both OUTCOME ok. The slower turn is AI work (bigger reach radii: cells_near(move_left())), not the new functions (tiles_for unsorted changed nothing).

## Undone
- Con AP / Endurance Runner (card B/C): add a key to `MoveTuning.efficiency` and the pool's `only`; `move_pools()` already admits it.
- Glossary/skill text still says "movement" for the pace stat; no wording change.
- `walk_range()` threat reach is a whole fresh turn (upper bound); a share for reserving AP for a blow is not modelled.
