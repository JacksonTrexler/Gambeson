# w42-self-foresight (S2: F200, F104, F179)
Goal: the AI spends move guesses from the shared Prediction budget; Power Siphon priced by the Con-fail chance; hit brackets blur by Prediction's spread; Battle.foresee reports reserves a hit takes.

## Calls (all guesses unless the user gave them)
1. F200: `Battle._route` with a `price` (only the AI plans with one; the player's walk passes none) spends one MOVE guess keyed `[u.cell, dest]` (the HUD's `_walk_key`), extra = foresight stat, hard cap (not soft), and only when the line has hazards (danger > 0): "only hazard walks count". None left: the walk is planned as if safe (dread 0, line kept, price.cost plain movement). Same key again is free. No new AI-only path or number; breadth cap (Anticipation) unchanged.
2. F104: `Battle.siphon_fail(u, c)` = 1 - `Battle.odds` of the very check `end_turn` rolls (`_weather(c)`: medium Con, penalty = highest feeding rank). `hazard()` scales the circuit_ends wound (HP less Power gain) by it via `_owe_wound(..., chance)`. Fixes the HUD forecast too (shares `hazard`).
3. F179 brackets: `Prediction.blur(u, p, key, over)` = p x (1 +- spread), die from `Battle.luck(key)` (stable per look: [unit, skill, target]); `HUD.odds()` bands the blurred p. Self-awareness stays wis-mod (no tag).
4. F179 reserves: `Battle.foresee` adds `taken {lo, hi}` for siphon/energy-tagged skills (damage_range x (1 - mitigation) x 1.5 on a powered siphon target, capped at `Unit.siphonable()`: Overcharge + Energy + spent reserves) and a note "Takes N Energy"; `HUD._hurt` drops the (wrong) HP span for them.

## Tests
- path_test.test_the_ai_spends_move_guesses_on_hazard_walks (new); stars_test.test_siphon_priced (+chance lines); prediction_test.test_brackets_blur_and_siphon_taken (new).
- Updated to the new rule (AI judging hazards spends guesses): ai_tactics_test.test_retreat_weighs_shoves_and_price (wisdom 40: guesses for every path crossing the trap), starbuilding_test.test_ai_avoids_lapsing_bridge (`rounds += 1`: a new turn between looks), stars_test hp `>= 1.0` -> `> 0.0`.
- Mutations (guess cap off, siphon_fail = 1, blur = identity): all caught (4 failed), reverted.

## Undone
- No bracket flip in screenshots (hit chance in the sample fight is ~certain; test covers blur). Target reserves are in `foresee` and the tooltip note only; the target's Energy bar shows no loss band. AI strike scoring ignores `taken`.
