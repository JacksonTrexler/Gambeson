# w36-evaluation (Card A1; the user, 2026-12-08b: evaluation by stat, Trained Eye)

User: "units with middling wis but otherwise a good stat can still evaluate other units on that stat: fighters can size up other fighters etc: stats themselves make up for poor wis at a 2:1 ratio for evaluation abilities"; "specialist general trained eye: 1:1 ratio when using stat instead of wis for evaluation purposes, for mod up to rank before back to 2:1".

## Calls (all guesses)
1. `Scripts/Insight.gd` (new, RefCounted statics) = the one reading of "stat overage over wis": `over(u, stat)` = max(0, stat mod - max(0, wis mod)) mods. Prediction.scoped() now calls it (w33 behaviour unchanged: same expression, x stat_weight, 1:1). Judgement uses `bonus()`.
2. Wis mod under 0 counts as 0 in the overage (as Prediction already did), so an AVERAGE stat (mod 0) lends nothing to a poor wis; only a good one does. The card's literal wis mod + max(0, X mod - wis mod)/2 would lift every wis-6 unit with stat 10 to wis 8 (judged tier SOME); this keeps "a good stat". Existing ladder test unchanged.
3. `bonus(u, stat)` in SCORE points added to `Unit.information(wisdom)`: over + min(over, trained_eye rank) (2:1 is one score point a mod over; Trained Eye's first `rank` mods count 1:1 = two score points a mod, then 2:1 again). rank = effect stat `trained_eye` (mechanic.py stat), 1 per skill rank.
4. Per-stat tier: `Judgement.ability(o, stat)`, `tier_for(o, score)`. `Judgement.judges()`: the stat is read if its tier by ability is FULL, or SOME and the stat is one of the viewer's `near_best` (own best stat and neighbours; same "own best" as before), read short by `Perception.judge(..., ability)` (new optional param). A TRIAD-or-lower reader that judges any stat reads the hexagon at SOME (those stats, rest "?"). FULL/WORDS/GENERAL otherwise unchanged. AI reads r.stats untouched.
5. Trained Eye (`--human`, no ??): passive, tags specialist, effect `trained_eye` 1 per rank, flat-rank cost, general_specialist tree after Evaluator (prereq), tier 3.
6. Glossary `judgement` gains the 2:1 / Trained Eye sentence.

## Test
`judgement_test.test_evaluation_by_stat`: fighter wis 8 str 16 reads foe's str as at wis 11; Trained Eye 2 gives wis 13 (exact); average stat lends 0; wis 6 + str 16 lifts triad to a SOME hexagon with str. Mutations failing it: Trained Eye ignored (2 checks); overage without the wis clamp (5 checks).

## Undone
No Trained Eye icon art (placeholder). Prediction does not use Trained Eye (evaluation only).
