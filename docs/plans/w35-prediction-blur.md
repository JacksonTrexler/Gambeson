# w35-prediction-blur (card D)
Goal (user 2026-12-08): "remove hard prediction cap for players for estimates, but increase blur for estimate accuracy"; self-aware units show a confirmed and a possible range (damage, reserves spent/taken); two variances (chance of success, accuracy of own estimate) estimated by wise units to an extent; HP and reserve bars flash a translucent band over the predicted loss, slower / more muted / wider the less sure.

## Calls (each a ?-question for the host)
1. Soft guesses: `Prediction.guess(..., soft)`; the HUD passes `soft = true` (hover `_guessed`, `_run`); the AI is unchanged, so it keeps the w33 budget. Shared code: one ledger, one `soft` flag; no simpler single rule (the AI's cheap-estimate fallback has no analogue for the HUD).
2. Ledger stores, per guess, how many guesses past the budget it was made (`over_for`): stable on re-hover, no flicker.
3. Spread (share an estimate may be off, either way) = max(0.3 - 0.05 x wis mod, 0.05) + 0.15 per guess past the budget, max 1.0. All guesses; knobs in `Tuning/prediction.tres` (`base_spread`, `wis_sharpen`, `spread_floor`, `over_spread`, `spread_max`).
4. Self-awareness = wis mod >= `aware_wis` (1): a wis-based read, no new property or tag (the card says "find or define"). A tag/property could join later.
5. `Prediction.read(u, lo, hi, chance, over)` folds both variances: confirmed {lo, hi}; possible {plo = lo x (1 - spread) x (chance, only if aware), phi = hi x (1 + spread)}. A unit that is not aware reads its chance as 1 and is shown only the blurred possible range, flashing as if sure (it can't judge its own unsureness).
6. Flash: `Prediction.flash(sure)`: rate 6 -> 2 rad/s, strength 1 -> 0.4, colour white -> grey-blue (`flash_*` knobs). sure = 1 - spread / spread_max. Overlay `_loss_layers`: nested translucent layers (aware: plo, lo, hi, phi; else plo, phi): the surer the part, the more layers on it.
7. What is a range: the target's HP loss (`hud.hurt`), a walk's hazard estimate (`spend.read`, a point average widened), and a reserve cost that a hit gives back (`on_hit`: lo = cost - back, hi = cost; phi capped at cost). A plain price stays exact (a unit knows its own price).
8. The hazard "?" is gone for the player: past foresight the same numbers show, blurrier (no hard cap). `foresight` still sets how many guesses are sharp. `d.unsure` is now never set by `drain` (kept in the dict for card/overlay readers).
9. HUD `odds()` brackets unchanged (no blur on likely/even/unlikely); the chance's variance rides on `hurt.plo`.

## Tests
- `prediction_test`: `test_no_hard_cap_for_players` (replaces `test_hud_forecast_past_the_budget`, which encoded the cap), `test_range_widens_with_uncertainty`.
- `hud_test`: `test_will_consume`, `test_forecast_fire_and_wounds` updated: "?" past foresight -> same numbers, wider spread.
