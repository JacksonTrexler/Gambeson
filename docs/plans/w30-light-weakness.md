# w30-light-weakness: Dark Form easier to affect with light

Goal: user (2026-12-04) "easier for unit to be affected by light effects". Dark Form had only mitigate -0.25/rank on light.

## Calls
- New Effect stat `frail` ("Frail ??", harmful): amount rungs a rank harder on the holder's defensive checks and saves against effects carrying its tags (Unit.check_bonus, reads the check's tags; any stat).
- A rung = CheckTuning.rung_dc DC (Tuning/check.tres, Scripts/CheckTuning.gd), guess 3 (about a ladder step at low ranks). Not Difficulty.shifted: the holder's side is a bonus, not a DC.
- Dark Form: + frail 1/rank, tags light. Mitigate -0.25/rank kept.
- Glossary: Dark Form has no Glossary entry; skill text is built from effects (Frail ?? line). w30-glossary should say: Dark Form makes light damage hit harder and its checks and saves against light one rung harder a rank.

## Done
- stat, tuning, Unit.check_bonus, Skills/dark_form.tres, Tests/bellows_test.gd test_dark_form_is_frail_to_light (one rule test).
- Mutation: flipped the sign, test failed; reverted.
