# w82-cast-b1b: cast rework Stage B, part 1b (review-cast-composition.md Stage B points 1-2; follows w82-cast-b.md)

Goal: the rest of the one-off `_cast` branches and legacy plan steps become behaviours (moments/act, w82-cast-b.md's mechanism);
each one-skill `Skill.gd` field goes as its skill moves. Seeded digests unchanged; one commit per fold with its rule's test.

## Check per fold
`S/w82b/dg.sh <n>`: combat digest (combat_test), busy_fight 15v15 n=2 rounds=8 DIGEST + mean unit turn, `S/w82/snap.gd` skill
snapshot diffed against base. Then the rule's test, a mutation, `skill.py check`, `mechanic.py check`.

## Baseline (base 6188fe22)
- `_cast` 256 lines, `plan_landing` 54, `_apply_legacy` 54; Skill.gd `@export var` 99 (FLAG_CEILING 99).
- Suite 15882 checks / 0 failed (1524 tests). combat digest 1964445086; busy_fight DIGEST 3158950425, mean unit turn 30.3 ms.

## Folds
1. Smite: `god_tag`, `carry` -> `Behaviours/god_rider.gd` (`carry` export). New hooks: `blow_tags(caster)` (Battle.hit_tags() adds
   them: the god's tag), `carries(ri)` (`Skill.carry_of(ri)`: blow_of, the drain line, Urlo's describe), `aids(u)` (a hostile skill
   usable on u's allies: Eros's `mends`; _cast's target gate). The Eros heal is `whole()` on an ally + apply() (god heal, then
   Lovely Caster, as the old inline path); the god's hit is an act at the new moment `struck` (after the Blow and Starblade's refill,
   before `dealt`: the old `smite` step's place). `Battle._smite()` gone (smite_test calls the god's Smite directly). impact() &""
   (riding its damage: derived impact unchanged). Digests unchanged; mean 29.2 ms; snapshot identical. Mutations: act off ->
   test_sol, test_urlo, test_drael fail; apply off -> test_eros fails.

## Calls
- [T0] `god_rider`, `blow_tags`, `carries`, `aids`, `carry_of`, moment `struck`: code names, no ` ??`.
- [T1] `carry` stays a generic drain rule (Skill.carry_of() sums behaviours' carries()), not Smite-only code: any later rider can
  add carry to an energy drain.
- [T1] The Eros heal reads the caster's own rank (`caster.rank(skill)`), not Cast.rank (which adds a friend's boon), as before.
