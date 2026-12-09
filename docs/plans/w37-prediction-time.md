# w37-prediction-time (Card E; F148)
The user, 2026-12-08c: "instead of a hard cap, predictions take longer the more of them are made (no consume for standard tiles). no delay to cap but afterwards starts taking longer and longer. a player who has planned out multiple move paths before moving may need to waste 2 precious seconds of their turn timer ... ai units should feel similar pressure ... Movement plan cost is not spent when evaluating old tiles. skill plan cost is not spent when evaluating the same skills on the same target. short hover confirm before spending ... the confirm takes longer the more predictions made but for the most part only meaningfully so after soft cap ... Ranger, scoute etc. passive Trailblazer: Make rank additional movement predictions".
Reading: w35 already made the player's guesses soft (no refusal, blurrier past the budget). This adds the time cost.

## As built
- `Prediction.known(u, kind, key)` (pure: guessed this turn) and `Prediction.confirm(u, kind, extra)`: seconds = confirm_base + confirm_ramp x guesses of the kind made + confirm_over x over^confirm_curve (over = 1 - left, so 0 inside the budget), at most confirm_max. Knobs in `Tuning/prediction.tres` (PredictionTuning): 0.12, 0.01, 0.3, 1.3, 3.0, ring from 0.2.
- HUD: `_confirmed(u, kind, key, extra, spend)`: a known key is free (re-checking an old tile or the same skill on the same target); a new one, only under a hover (`_replan()` sets `_gate`), waits in `_waits` until `tick_confirm(delta)` (from `_process`) has held it `need` seconds, then is spent (soft). Hover off drops the wait (waits unseen by a replan are erased). Reads for an action (`drain()` from `_run`, tests) never wait.
  - Attack hover: `_replan` calls `_guessed()` (when `_predicts()`); `odds()` is now a read that says `unknown` while its key is waiting (the overlay asks every frame, it must not spend).
  - Walk hover: only a walk with hazards is a prediction (standard tiles cost nothing). Until confirmed, `drain()` gives `unsure = [pools]` ("?" on the bar and card) and leaves the hazard amount out; the walk's own cost stays sure. `estimated` only once confirmed.
- `Scripts/ConfirmRing.gd`: ring by the pointer filling over the longest wait, shown for waits >= confirm_ring_from.
- **Trailblazer** (`Skills/trailblazer.tres`, passive, user's name, `--human`): Effect `foresight` +1 a rank ("Plots paths ??" the effect name is mine). On `Trees/scout.tres` tier 2 after Eyes Forward (so Ranger's Scout general tab, and Rogue/Paladin flex). `foresight` is already "hazard estimates more a turn" (move guesses' `extra`, and the int gate), so it is exactly "rank additional movement predictions": no new stat.
- AI: unchanged. It has no clock; its pressure is the hard cap (w33 pool of wis mod + stat overage, scoped per kind), which Trailblazer's foresight does not feed (the AI spends no move guesses today).

## Calls (guesses, ?-questions)
1. Confirm numbers (0.12 s base, +0.01 per guess, +0.3 x over^1.3 past the budget, max 3 s): 5 past a budget of 1 comes to about 2 s ("two precious seconds").
2. "Soft cap" = the existing budget (Prediction.pool + scoped).
3. Only hazard walks are move predictions; plain walks are free ("no consume for standard tiles").
4. A pending walk reads "?" (reusing `unsure`), the walk's cost still shows.
5. Trailblazer on the Scout tree tier 2 behind Eyes Forward; +1 foresight a rank (also lifts the int gate, as foresight does).
6. The confirm ring is a gold arc, my look.
7. AI path cap left as w33's; no AI move guesses are spent today (undone).

## Tests
- prediction_test: `test_hover_confirm_and_free_rechecks` (new target waits, shows after confirm_base, same skill+target again is free), `test_confirm_grows_past_the_soft_cap` (each guess past the budget takes longer, ~2 s at 5 over, capped); test_no_hard_cap_for_players reordered (`_hurt` before `odds`, which now only reads).
- hud_test: `tick_confirm(1.0)` after a hover in test_keys_and_targets, test_attack_feedback, the Sola foe check; test_will_consume gains the pending "?" check for a hazard walk.
- Mutations: dropping the known-key free pass fails 2 checks; flattening the past-cap term fails the growth test; reverted.
