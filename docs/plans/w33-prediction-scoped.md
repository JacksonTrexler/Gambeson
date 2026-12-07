# w33-prediction-scoped (reworks w32-prediction; F148)
Goal (user F148): "at +6 str +4 wis, unit can evaluate first 6 attack actions OR 2 attack actions and 4 move actions at +0 dex: the specific stat mod overage grants bonus estimates to scoped activities". Supersedes "lower of the two mods per type".

## Built (only Prediction.gd, PredictionTuning.gd, Tuning/prediction.tres untouched values, Tests/prediction_test.gd)
- `Prediction.pool(u)` = max(least, ceil(max(0,wis mod) x wis_weight)): shared by every kind.
- `Prediction.scoped(u, kind)` = ceil(max(0, kind stat mod - max(0,wis mod)) x stat_weight): only that kind, spent first.
- `budget(u,kind)` = scoped + pool. `left()` = scoped unspent (+ foresight extra) + pool - every kind's spill into the pool. Ledger row also remembers each kind's `extra` so a foresight-padded move guess does not eat the pool.
- Weights default 1.0 (was 0.5/0.5); `least` 1 kept.

## Calls (questions)
1. Reading as the host's: shared pool = wis mod, scoped = stat overage; scoped first.
2. Negative wis mod clamped to 0 for both pool and overage (else a -2 wis would grant +2 scoped to a +0 stat).
3. Weights default 1.0 each (the user's example is 1:1), knobs.
4. Floor `least` = 1 applies to the shared pool (so a unit always has >=1 guess in all).
5. Foresight stat stays a move-scoped extra (as w32).
6. Roundings: ceil on both parts.

## Tests
`prediction_test` test_budget rewritten to the user's example (+6 str +4 wis +0 dex: 6 attacks, or 2 attacks + 4 moves; floor and both weights as knobs); test_guess_is_spent: shared pool across kinds. Others unchanged and pass (prediction, hud_test, dex_dodge, ai_tactics: 952 checks, 0 failed).

## Undone
No HUD guesses-left readout (no cheap place in HUD.gd; `Prediction.left()` is the hook).
