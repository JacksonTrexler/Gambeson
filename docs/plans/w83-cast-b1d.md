# w83-cast-b1d: cast rework Stage B, part 1d (review-cast-composition.md Stage B points 3-4; follows w83-cast-b1c.md)

Goal: Skill.gd `chain` -> a Strike behaviour; then point 3's rest (`humble`, `asphyxia`, `guard`, `flamecharmed`) -> tagged
generic stats or behaviours; then, if time, one family of point 4. Digests unchanged, one commit per fold.

## Check per fold
`S/w83d/dg.sh <n>`: combat digest, busy_fight 15v15 n=2 rounds=8 DIGEST + mean unit turn, `S/w82/snap.gd` skill snapshot diffed
against base. Then the rule's test, a mutation, `skill.py check`, `mechanic.py check`.

## Baseline (base e119ff50)
- `_cast` 240 lines (awk: to the next func, trailing comments in); Skill.gd `@export var` 93 (FLAG_CEILING 93); Effect stats 157.
- Suite 15968 checks / 0 failed (1527 tests). combat digest 1964445086; busy_fight DIGEST 2238026440, mean unit turn 33.4 ms.

## Folds
1. Skill.gd `chain` -> `Behaviours/chain.gd` (hook `Behaviour.chains()`, read through `Skill.chains()`: any behaviour may say it
   chains). Strike carries it (`skill.py fold strike chain --drop chain`); its describe line moved into the behaviour (snapshot
   identical); `impact() == &""`, `foresees()` false. Readers re-pointed: Battle._cast/_discipline, AI forecast rolls, SkillTerms,
   Unit.shaped_allows/skill_name, beastshape. Tests that set `.chain = false` on Strike copies now drop its behaviours (`= []`,
   exactly the old no-behaviour copy); chaser's `chain = true` restores `strike.behaviours`. skill.py HOOKS + chains.
   Skill.gd fields 93 -> 92 (FLAG_CEILING 92). Digests unchanged, mean 31.0 ms. Mutation: chains() false -> chaser
   test_forecast_counts_friction, test_chain_friction_and_heavy_strike fail.
2. Humble: Effect stat `humble` -> a `max_hp` effect of minus the cut (Behaviours/humble.gd), summed in refit() with the other
   max_hp adds. Exact: every max_hp add in content is whole (amount x an int mod), the cut is whole, no max_hp mul/scale exists, so
   roundi(A - H) == roundi(A) - H. Effect stats 157 -> 156 (enum, HARMFUL, describe line, WordsTuning phrase). Digests unchanged,
   mean 31.9 ms; snapshot identical. Test: sol_test.test_humble (finds the effect by its name "Humbled"); mutation: amount 0 -> fails.

## Calls
- [T1] `chain` as a behaviour hook (`chains()`), not a tag: the brief's form, and the field's text/pricing move with it. A later
  item or skill can chain by carrying Behaviours/chain.gd.
- [T1] Strike now has behaviours, so `_cast` builds its Cast (`acts`): each chain hit now asks hit reactions (Interject) as a plain
  attack's single roll already did, and its Cast reaches aim()/apply()/dealt() (no-ops for chain.gd). Digests unchanged; this is
  the plain path's rule now covering Strike too (the old gap was an accident of `acts` being null).
- [T0] `chain`, `chains`: code names, no ??.
- [T1] Humble's cut is a plain negative `max_hp` (untagged, so refit's one read takes it). A later max_hp mul/scale would scale the
  cut too: one rule for max HP. The status reads "Humbled" with max_hp's line (not "N max HP cut").
