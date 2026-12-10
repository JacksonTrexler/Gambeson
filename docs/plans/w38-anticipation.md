# w38-anticipation (card C1; F184, F200)

User, F184: Prediction "should use trained eye ... composed of the same system so improvements to one carry over"; chess-like planning: "cap int mod prediction depth, wis mod prediction breadth"; dumb units act within their nature. F200: AI path-check cap by wisdom and the stat.

## Built
- `Prediction.scoped()` counts a kind's own guesses by `Insight.bonus()` (was `Insight.over()`): the one reading Judgement judges a stat by. Trained Eye (1:1 up to rank) now lifts guesses too; at Trained Eye 0 it is identical. No parallel formula.
- `Scripts/Anticipation.gd` + `Scripts/AnticipationTuning.gd` + `Tuning/anticipation.tres` (all knobs `@export`, grouped, editor-tunable):
  - `depth(u)` = clamp(depth_base + depth_per_int x int mod, 0, depth_cap): plies of foe replies weighed.
  - `breadth(u)` = clamp(breadth_base + breadth_per_wis x wis mod + breadth_per_guess x (Prediction.scoped(MOVE) + foresight stat), 1, breadth_cap): candidate tiles priced. Dex overage, Trained Eye and Trailblazer feed it through the existing move guesses (F200: "by wisdom and the stat").
  - `shortlist()` keeps the nearest `breadth` tiles of the ring; `foes()` / `replies()` price a tile by the foes' known blows (`AI._blow`) that can walk and strike it by each ply (reach + walk x ply), discounted per ply, capped at the unit's HP, x reply_weight, in tiles of walking.
- `AI._approach()`: candidate ring -> `Anticipation.shortlist`; price adds `Anticipation.replies`. Depth 0 (int mod <= 0) adds nothing, so a dull unit goes by temper/behaviour as before; only the tile set narrows.
- Tests (`Tests/prediction_test.gd`): `test_trained_eye_lends_guesses`, `test_depth_and_breadth_follow_mods`. Mutations (failed, reverted): scoped back to `over` fails the Trained Eye test; breadth ignoring wis fails 2 checks.

## Calls (guesses)
1. depth = int mod (0 base, cap 3); breadth = 3 + 2 per wis mod + move guesses (cap 8 = whole ring). So an average unit prices its 3 nearest tiles.
2. Reply price: 0.15 tiles of walking per HP, x0.6 per ply, only foes it has located and reads as foes; the cheap blow estimate path is not used (AI._blow spends the unit's attack guesses, as _onslaught does).
3. Breadth caps `_approach` only (the AI's path pricing); route() itself is uncapped. The AI still spends no move guesses in the ledger (F200's "should the AI gain move guesses?" open).
4. D (anxiety) can lower depth/breadth through `Anticipation.depth()` / `breadth()`; nothing hooked yet.

## busy_fight 15 n=6 lead (base -> now)
unit turn mean 28.2 -> 27.9 ms (p95 79 -> 78; target mean 113 -> 112 ms, budget 200), side turn mean 344 -> 302 ms, rounds 7.7 -> 8.3, alive 6.2 v 1.0 -> 3.5 v 0.8. OUTCOME ok.

## w37 shift (6.2 v 1.0): not a bug
Lancin wins 5 of 6 regardless of who moves first (Nemes won initiative in 4). Cause is the sim's rosters: `busy_fight.gd` gives Lancin roles offset 0 and Nemes offset 3 over 12 classes for 15 units, so Lancin's 3 extras are fighter/ranger/mage (damage), Nemes's cleric/rogue/bard. Swapping the offsets on the base code gives Nemes 5.3 v 0.0. Movement AP made fights stompier (shorter), which only shows the lopsided roster. Left as is (balance via WR% stats); the sim could mirror its rosters.

## Undone
- No screenshot (no HUD change). AI move guesses not spent in the ledger. Anxiety hook (card D).
