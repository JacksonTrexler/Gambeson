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
3. Flamecharmed: Effect stat `flamecharmed` -> generic `heal_from` (a switch, tagged: the blows it reads). Unit.hit(): a friend's
   blow matching it heals the holder by raw x (its mitigation against that blow - 1), read before the cut as the old heal was.
   Flamecharmed = its mitigate [fire] 0.25/rank + heal_from [fire]: rank V -> 1.25 - 1 = 0.25 = old 0.25 x (5 - 4), same float
   ops (exact). Effect stats 156 -> 156 (one-skill stat out, generic in). Digests unchanged, mean 30.9 ms. Snapshot: Flamecharmed's
   line "Healed by allies: an ally's {x:fire} blow heals it by the share it resists past 100%" (was "allies' fire heals it, from
   rank V"), gist "...heals from allies' blows". Test: sol_test.test_flamecharmed; mutation: no heal -> fails.
4. Shields Up: Effect stat `guard` -> `mitigate` tagged [guard] (new tag `guard`, "Guard ??", kind check). Unit.hit() tags a blow
   `guard` for its mitigation when guarding(by.cell) (as `ally` for friendly fire), in place of the separate add; guarding() asks
   for a timed mitigate [guard] instead of stat(guard) > 0. Exact: min(m + g, 1) == min(min(m, 1) + g, 1) for g >= 0, except under
   a mitigate scale (now cuts the guard too, as Conspire's). AI._guard reads mitigate [guard]; Gist/WordsTuning guard entries gone.
   Effect stats 156 -> 155. Digests unchanged, mean 30.3 ms. Snapshot: Shields Up lines "Damage taken: -20% (guard) for 1 turn"
   (were "Shields Up: blocks 20% of damage from sources in the 90 degree cone it faces"), gist "somewhat improving {x:guard} damage
   resistance" (was "greatly improving shielding": mitigate's baseline 0.2), lines now before the behaviour's. Tests: fighter
   (stat(&"guard") -> stat(&"mitigate", [guard])), helpless (effect mitigate [guard]); mutation: no guard tag -> fighter
   test_shields_up fails.

## Calls
- [T1] `chain` as a behaviour hook (`chains()`), not a tag: the brief's form, and the field's text/pricing move with it. A later
  item or skill can chain by carrying Behaviours/chain.gd.
- [T1] Strike now has behaviours, so `_cast` builds its Cast (`acts`): each chain hit now asks hit reactions (Interject) as a plain
  attack's single roll already did, and its Cast reaches aim()/apply()/dealt() (no-ops for chain.gd). Digests unchanged; this is
  the plain path's rule now covering Strike too (the old gap was an accident of `acts` being null).
- [T0] `chain`, `chains`: code names, no ??.
- [T1] Humble's cut is a plain negative `max_hp` (untagged, so refit's one read takes it). A later max_hp mul/scale would scale the
  cut too: one rule for max HP. The status reads "Humbled" with max_hp's line (not "N max HP cut").
- [T1] heal_from heals by the overflow of the holder's whole mitigation against the blow (tags + ally), not a fixed 25% a rank
  past IV: same numbers for Flamecharmed alone; other fire (or ally) resistance on a Flamecharmed unit now feeds it too, and any
  unit given heal_from + resistance past 100% joins in (an item, Conspire past rank III). A mitigate scale cuts it (one rule).
- [T0] `heal_from` (code name, the review's word), title "Healed by allies", WordsTuning phrase "healing from allies' blows".
- [T2][taste] Flamecharmed's line says the rule ("the share it resists past 100%") instead of "from rank V".
- [T1] Shields Up's cut as mitigate [guard], the blow tagged guard only while its shield is raised (guard flag, reacts, front
  cone, its timed effect on): any later "+N% guard" item or status is plain data and stacks with it.
- [T2][taste] tag `guard` shown "Guard ??" (AI-made shown name; the id reuses the old stat's word). Shields Up gist degree
  "somewhat" (mitigate's baseline).
