# w32-prediction (card 9; F140 note, F147)
Goal (user): forecasts include dodge/dex armor "to the best of a predicting unit's ability"; threats judged like own odds; "units can only guess results of a given action (Move, attack, skill use etc) ceil(Wis mod, associated stat) times per turn", players and AI, through shared systems.

## Built
- `Scripts/Prediction.gd` (Battle.prediction): ledger per viewer, reset when its `rounds` moves on (no turn hook). `budget(u, kind)`, `guess(u, kind, key, extra)` (true if known or one to spare, spends), `can()` (pure), `left()`, `eyes(viewer, a, s, t, at)` (viewer or null), `hit(viewer, a, s, t, b, guess_defense, at)`. Kind = skill's `stat()`, `Prediction.MOVE` (dex) for a walk.
- `Scripts/PredictionTuning.gd` + `Tuning/prediction.tres`: `least` 1, `wis_weight` 0.5, `stat_weight` 0.5.
- `Battle.hit_chance/attack_odds` last arg `seen: bool` -> `eyes: Unit` (who judges the dodge); `dodge_stakes(u, s, t, eyes)` reads through `Perception.judge(eyes, 1, own = eyes == t)`: a defender reads its own dodge whole.
- AI: `_chance`, glance share, `_blocks`, `_blow` (threat), `_struck` (reaction blows on a walk), `_stunners`, `final_act.reprisal` all via `b.prediction.hit`. Threats now carry the dodge (own odds already did). Past the budget: `hit_chance` with no eyes (no dodge) = the cheap estimate.
- HUD: `odds(it)` is &"unknown" and `_hurt(it)` {} once no guess is left (`_guessed()`: one per skill x target x its cell, hovering again free; tooltip % and glance read with `it.unit` as eyes). `foresight(u)` = Prediction.left(MOVE) with the foresight stat; `foresight_used` is gone (acting on an estimated walk spends the key [from, dest]; the same walk again is free).

## Calls (each an F-item / question for the keeper)
1. Formula `max(least, ceil(0.5 x wis mod + 0.5 x stat mod))`, host's guess, all three numbers knobs. Default stats (mods 0) give 1 guess a kind a turn.
2. Kind = the skill's stat (`Skill.stat()`), one pool per stat, not per skill; move runs on dex.
3. Key = (user, skill, target, target's cell): the attacker's tile is not in it (the same blow from another tile is one guess); `AI._struck` passes the walker's home cell so pricing 20 candidate tiles is one guess, not 20 (first run spent the budget on the first tile and the judged tile looked safest: retreat chose it).
4. Spent on consultation (hover shows the forecast), not on acting; except walks: hazard estimates keep their rule, spent on acting (hud_test). Mouse sweeps across foes burn guesses (flag).
5. Past budget the HUD shows `unknown` (existing wavering brackets) and no damage span, not a rough number.
6. Cache = the right to look again; values are recomputed fresh (HP and tiles move within a turn).
7. Blind gate kept: `Battle.foresight_allowance` (int mod + foresight stat) still decides whether a unit plans hazards at all (route(), HUD "?"); only the count of estimates moved to Prediction (wis/dex + foresight stat). Dumb units still walk into traps.
8. Order bias: the first `budget` (skill, target) options an AI weighs are judged (dodge counted, odds usually higher for a dodger who can't move, lower otherwise), the rest cheap. Accepted (spec); the fix, judging the final pick only, is not built.

## Tests
- New `Tests/prediction_test.gd` (5 tests: budget, spent once a turn, cheap past budget, threat reads own dodge, HUD unknown). Mutations caught: no refusal (6 fail), ledger never resets (5), eyes always granted (4).
- Retuned: `dex_dodge_test`, `hud_test` (`true` -> `v(1)` eyes at 3 calls); `hud_test.test_forecast_fire_and_wounds` and `test_foresight_stat` (foresight_used -> prediction ledger; allowance 0 -> 1 guess, effect +2 -> 3); `ai_tactics_test.test_approach_weighs_opportunist` (dex_dodges off: the siren's blow now averages under 0.5 on a dodger and `_retreat`'s `roundi(_struck)` prices it 0; the rule tested is the walk's price); `combat_test` seed 4 (a shove charged compelled movement past `peak`; the invariant now counts forced movement via `driven`, a pre-existing latent gap the changed fights hit).
- `astral_test` runs 659 checks, was 884: its battle loop ends sooner (a check per unit per turn).

## Timing (busy_fight 15 30 lead n=2, M3, unit turn mean/p95/max ms, before -> after)
15v15 24.1/69.4/84.9 -> 23.3/66.0/108.1; 30v30 33.1/91.7/159.3 -> 29.9/87.2/149.4 (a first run before the `_struck` key fix: 25.1/70.0/117.6 and 33.0/94.4/162.1). No cost, a few % faster at 30v30: rationed judged reads skip dodge_stakes. Outcome ok both (15v15 rounds 8 -> 9). Suite 13043 checks/1190 tests before -> 12834/1195, 0 failed.

## Undone
- No HUD sign for the budget (no "guesses left" counter; a card row would need a `??` name). No dwell delay on hover.
- The AI does not choose which options deserve its guesses.
