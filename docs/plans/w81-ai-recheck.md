# w81-ai-recheck: six skills the w80 zone/guard/pray paths crowded out; Long Night in the AI's threat reckoning

Goal: Haluca, Judgement, Nadira, Send Off, Smite, Sting went 1-3 casts -> 0 in the skill-use sim after w80-ai-zones. Find why, fix generically, keep the gains (Snare, Flamewall, Darkstone, Fogbank, Well Up, Beastshape, Clairvoyance). Long Night (w79-luun) priced in the AI's incoming-damage reckoning if cheap.

## Method
- `S/w81/skill_use_w.gd`: skill_use.gd with a per-unit-turn probe for the six (held, affordable, nearest foe distance vs skill range, what the turn did). Same seeds on base (5dc4e221, before w80-ai-zones) and tip (a393b1d1), n=8, all scenarios.

## Readings
- Probe (skill_use_w.gd, n=8 x 6 scenarios, base 5dc4e221 vs tip a393b1d1): the six cast 30 times per 366 "near" turns (afford, a foe within range + walk) on base, 10 per 313 on tip. Cast rate when already in reach was about the same; the loss was the turns before reach.
- Cause 1 (main): `_strike()`'s first call weighed `_lay()`; a lay returns true, so `_full` took `struck` and skipped the approach: a Snare/Darkstone/Flamewall/Fogbank laid at a distance (mostly `least` = 0: nothing in reach yet) stood in for the walk, and its AP shrank the strike that followed. About 20% of near turns on tip were lays; Sting/Smite/Send Off (reach 1.2) and the casters Haluca/Judgement/Nadira never got in range.
- Cause 2: `_radiate`'s first pass (Beastshape 10 near turns, Pray) priced a form only against its own AP, never against the blow that its AP then left unpayable.
- Not causes: `_guard` (turn end, after the blows), `_role` (Hex counts unchanged 54 -> 56), scry.
- Haluca stays 0 (base 1 of 151): Death/Hex beat it in every in-reach turn (score 1.78 alone). Balance, not a gap.

## Calls
- [T1] reading: lay value scale (trap hit x foes x area_odds vs score()) is not the culprit once a lay no longer replaces the walk; unchanged, no new knob.
- [T2][taste] ground is laid after the walk, with what the turn leaves (blows first, then the walk, then ground), not before it.
- [T2][taste] a form/prayer goes before the blows only unless a blow worth more (same score() scale) would be priced out of the AP it takes; then it waits for the turn-end spare pass (`spare_radiate`). Ties and AP for both: as before.
- [T1] Long Night in the AI: `Behaviour.softens(b, holder, rank, d: float) -> float` (default d; the pure form of `hurt`; Long Night's `hurt` calls it) read by `AI._taken()` inside `_blow()` (retreat horizon `_onslaught`, `_guard`, cc/debuff `_turn`) and `_struck()` (tile danger). One call per foe blow, on the average damage (a multi-hit skill is softened once: a slight undercut). Molothrus/Interject `hurt` read the cast under way or move damage: they stay un-forecast (20/80).
- [T3] ASK: none.

## As built
- `AI._strike(.., lays := true)`: `_full`'s first strike passes false; later `while _strike` loops lay.
- `AI._radiate`: first pass defers (meta `spare_radiate`) to a blow (`_pick`, lazily, only when a form has a positive net) with higher score the form's AP would leave unpayable.
- `AI._taken` reads w81-previews' `Behaviour.spared` for the guessed blow only (`damage_range()` already reads it for a blow it makes out); my own `softens` hook was dropped at the merge.
- Tests (mutation-checked: broke the rule, saw it fail, reverted): ai_tactics_test.test_a_trap_does_not_stand_in_for_the_walk (first strike weighs lays -> fails), test_a_blow_before_a_prayer_it_would_price_out (gate off -> fails), long_night_test.test_the_ai_reads_the_softened_blow (_taken identity -> fails). No existing test changed.

## Results (skill-use sim, 6 scenarios, n=8 seeds; held/cast; base = 5dc4e221, tip = a393b1d1)
| Skill | base | tip | fixed |
|---|---|---|---|
| Haluca | 151/1 | 158/0 | 150/0 |
| Judgement | 73/6 | 97/2 | 98/3 |
| Nadira | 94/13 | 99/3 | 94/9 |
| Send Off | 124/6 | 131/1 | 124/3 |
| Smite | 60/1 | 78/0 | 81/2 |
| Sting | 303/8 | 291/7 | 273/9 |
| Snare | 479/0 | 504/144 | 416/47 |
| Flamewall | 420/0 | 412/50 | 431/11 |
| Darkstone | 231/0 | 296/77 | 242/13 |
| Fogbank | 313/0 | 310/10 | 300/7 |
| Well Up | 135/0 | 152/12 | 116/2 |
| Beastshape | 128/0 | 127/34 | 110/30 |
| Clairvoyance | 192/0 | 202/15 | 176/14 |
Never cast overall: base 30, tip 26, fixed 22. The gains' counts drop (many were lays standing in for the walk) but all stay above 0.
Timing (busy_fight 10 n=3, 3 interleaved pairs, tip vs fix): unit turn mean 28.6/29.0/28.5 vs 28.9/28.7/28.6 ms; p95 65-66 both. Noise.
DIGEST (busy_fight 10 n=3): 3766902015 -> 3766902015 (unchanged: no zone/form in that fight).
Suite: 15825 checks, 0 failed (1521 tests). skill.py check ok; launch: only the known resources line.
