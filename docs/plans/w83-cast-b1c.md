# w83-cast-b1c: cast rework Stage B, part 1c (review-cast-composition.md Stage B points 1-3; follows w82-cast-b1b.md)

Goal: the caster-passive legacy steps (irradiate, breathless, refill, lovely) become passive behaviours' plan moments; then the
Strike chain's stats become one Strike rider on `Volley` (point 2); then, if time, one fold of point 3. Digests unchanged.

## Check per fold
`S/w83c/dg.sh <n>`: combat digest, busy_fight 15v15 n=2 rounds=8 DIGEST + mean unit turn, `S/w82/snap.gd` skill snapshot diffed
against base. Then the rule's test, a mutation, `skill.py check`, `mechanic.py check`, `item.py check` where touched.

## Baseline (base 81876c31)
- `_cast` 234 lines, `plan_landing` 49, `_apply_legacy` 41, `_chain` 98; Skill.gd `@export var` 93 (FLAG_CEILING 93);
  Effect stats 169.
- Suite 15915 checks / 0 failed (1524 tests). combat digest 1964445086; busy_fight DIGEST 2238026440, mean unit turn 28.6 ms.

## Folds
1. Caster passives (one commit: one mechanism). `_moments()` also takes the caster's passives (`Unit.hooks()`, read once per plan
   into `CastPlan.held`) after the skill's own behaviours: new hooks `passive_moments(p, rank)` / `passive_act(p, moment, rank)`
   (`CastPlan.Act.rank` > 0: a passive's). New moments `mended` (after its heal, on an ally), `blown` (after a melee blow),
   `followed` (after its behaviours' dealt()), `closing` (before settle): each at the old legacy step's exact place.
   Three generic passive hooks for rules with callers outside a plan: `aided(b, holder, rank, skill, t)` (Battle.aided(): plan +
   the Eros heal in god_rider), `blown(b, holder, rank, t, gross)` (Battle.blown(): plan + `_chain` + `_blow`), `cursed(b, holder,
   rank, t)` (Battle.cursed(): plan + Humble).
   - Irradiate: Effect stat `irradiate` -> `Behaviours/irradiate.gd`.
   - Breathtaking: Effect stat `breathless` -> `Behaviours/breathless.gd` (`Battle._choke()` moved in as cursed()).
   - Lovely Caster: Effect stat `lovely` -> `Behaviours/lovely.gd` (`share` export 0.1; `Battle._lovely()` moved in as aided()).
   - Starblade: `Item.refills` -> a lent passive skill `Skills/starblade.tres` ("Starblade", the item's own name, `--human`) with
     `Behaviours/refill.gd` (`share` 1.0; `Battle._refill()` moved in as blown()). Item's describe line goes (its lent skill says it).
   Legacy steps `lovely`, `refill`, `irradiate`, `breathless` gone. Effect stats 169 -> 166; WordsTuning lovely baseline and two
   phrases gone; skill.py HOOKS + passive_act, aided, blown, cursed.
   Digests unchanged (1964445086 / 2238026440), mean 29.6 ms. Snapshot: Lovely Caster's gist ("Heals allies beside it.", was weak
   "Somewhat increases lovely caster."); + starblade.tres. Tests: hogel test_asphyxia / test_irradiate, paladin test_lovely_caster,
   items test_starblade (+1 check: a plain melee blow, the plan's `blown`; Strike only covered the chain path). Mutations:
   passive_moments [] -> test_asphyxia, test_irradiate, test_lovely_caster, the new starblade check fail; blown() off ->
   test_starblade's chain check fails.
   `plan_landing` 49 -> 46, `_apply_legacy` 41 -> 29.
2. Strike chain (point 2): the 8 Strike Effect stats (single, steady, featured, recording, decisive, brutal, elemental, restrike)
   -> one passive `Behaviours/strike_rider.gd` (exports per stat, a rank's amount or a switch) on 9 skills (Brutal Strike, Brutal
   Mastery, Strike Out, Striking Features, Record Striker, Decisive Mastery, Decisive Strike, Elemental Mastery, Strike!).
   New component `Behaviour.StrikeRider` (sums the caster's passives' `riding(holder, rank, sr)`; `StrikeRider.of(u)`), carried
   on the use as `Volley.strike` (set as each chain begins); `_chain` reads it instead of 8 `caster.stat()` calls; AI's single
   check reads it too. Effect stats 166 -> 158; WordsTuning's 8 "upgrading Strike" phrases go (the behaviour's gist says it).
   Digests unchanged, mean 29.2 ms. Snapshot: Striking Features' gist order only. Tests: general_test strike tests (strike_out,
   brutal, features, record, strike_bang, perfect, elemental; test_elemental re-pointed from stat(&"elemental") to the rider).
   Mutation: riding() off -> those 7 fail. Skill.gd `chain` stays (see Next).
3. Point 3, first fold: Conspire's `ally_mitigate` -> the generic `mitigate` tagged [ally]. `Unit.hit()` tags a hit from its own
   side `ally` for its mitigation read (only there: the blow's tags are unchanged), in place of the separate friendly-fire add.
   Effect stats 158 -> 157 (+ WordsTuning baseline/phrase). Digests unchanged, mean 28.6 ms. Snapshot: Conspire's line reads
   "Damage taken: -33% (ally)" (was "Friendly fire taken: +0.33", a reduction shown as +), gist "{x:ally} damage resistance",
   r3 degree "hugely" (mitigate's baseline 0.2 vs 0.3). Test: stance_test.test_conspire (mutation: no ally tag -> fails).

## Checkpoint (end of part 1c)
- `_cast` 234 (unchanged), `plan_landing` 49 -> 46, `_apply_legacy` 41 -> 29 (legacy steps left: vanish, land, dealt, settle),
  `_chain` 98 -> 102 (the rider read). Battle.gd lost `_lovely`, `_choke`, `_refill`.
- Skill.gd fields 93 -> 93 (no Skill.gd field moved this part; FLAG_CEILING stays 93). Effect stats 169 -> 157 (irradiate,
  breathless, lovely, single, steady, featured, recording, decisive, brutal, elemental, restrike, ally_mitigate). Item.refills gone.
- Digests: combat 1964445086, busy_fight 2238026440 throughout. Mean unit turn 28.6 (base) / 29.6 / 29.2 / 28.6 ms (noise).
- Suite 15943 / 0 failed (1524 tests; start 15915: +28 sweep/describe lines and the Starblade check); soak 16119 / 0; reverse 15943 / 0. Launch: only the known line.

## Next
- Skill.gd `chain` (Strike's only): the hit loop in `_chain` -> a Strike behaviour that stands in for the landing (stands_in()-like),
  reading Volley.strike; then `chain` goes (tests set `.chain = false` on copies of Strike: re-point to dropping the behaviour).
- Point 3 rest: `humble` (a flat max_hp cut: `max_hp` with a negative amount would round with the other max_hp effects and scale
  under a max_hp mul: not identical, needs a digest look), `asphyxia` (a share of grown HP), `guard` (Shields Up's cone),
  `flamecharmed` (heal_from fire of allies) in Unit.hit.
- Remaining legacy steps vanish/land/dealt/settle are core, not one-skill rules.

## Calls
- [T1] Passives get their own pair (passive_moments/passive_act, the holder-rank convention of passive hooks) rather than a rank
  parameter on moments()/act(): no change to the seven skill behaviours that use those.
- [T1] Lovely Caster, Breathtaking and Starblade also act outside a plan (the Eros heal, Humble, Strike's chain, pooled blows), so
  each is a generic passive hook (aided, cursed, blown) the plan moment calls too: one rule, every caller; later passives join.
- [T1] The three folded passives keep `impact() == &""`: priced as the Effect stat was (snapshot identical); their description
  lines keep the old "Name: ..." form, text unchanged.
- [T2][taste] Lovely Caster's gist: "Heals allies beside it." (was the weak stat echo).
- [T1] Starblade's refill as a lent passive (the Coyote Charm pattern): the one-item `Item.refills` goes, the rule joins
  Unit.hooks(). Skill name = the item's ("Starblade", not AI-made: no ??); tags [astral]; `no_density` (a lent rider).
  Its describe drops the enchant factor from the number (the item isn't known there): says "x (1 + its weapon's enchantment)".
- [T0] `passive_moments`, `passive_act`, `aided`, `blown`, `cursed`, moments `mended`/`blown`/`followed`/`closing`, `held`,
  behaviours `irradiate`, `breathless`, `lovely`, `refill`: code names, no ??.
- [T1] One parameterised strike_rider behaviour, not 8: each Strike upgrade is a number or a switch on the same component
  (finding 6's direction); a later item or status can ride Strike by implementing riding().
- [T1] The rider is built afresh at each `_chain` call (as the stats were read), not cached for the use: a passive lost mid-use
  still drops out at the restrike, as before.
- [T2][taste] Striking Features' gist reads "Somewhat increases attack stat and upgrades Strike." (behaviour phrases last).
- [T0] `StrikeRider`, `riding`, `Volley.strike`, `strike_rider`: code names, no ??.
- [T1] Friendly fire as a hit tag (`ally`) read by mitigation only: same cut as before (clamps commute: min(mit + ally, 1) + guard
  = min(mit, 1) + guard + ally, each clamped at 1) except under a `mitigate` scale (Mitigation Defeated), which now cuts Conspire's
  share too: one rule for all mitigation. Any later "resists allies' blows" effect is plain data (`mitigate` tags=[ally]).
- [T2][taste] Conspire's text now says what it does (damage taken from allies -33% a rank), not "Friendly fire taken: +0.33".
