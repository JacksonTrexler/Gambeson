# w82-cast-b: cast rework Stage B, part 1 (queue w-cast-b; review-cast-composition.md Stage B point 1, findings 1, 2, 6; F282)

Goal: the one-off `_cast` branches and legacy plan steps become behaviours that emit plan steps; each matching one-skill `Skill.gd`
field goes as its skill moves (F282). Seeded results unchanged; one commit per fold with its rule's test.

## Mechanism
- `Behaviour.moments(p) -> Array[StringName]` and `act(p, moment)`: a behaviour's part at a moment of the landing becomes a
  `CastPlan.Act` step (`Battle._moments()`), run by `_apply()`. Moments, in plan order: `opens` (before effects), `effects` (after
  them), `landed` (after the behaviours' apply()), `settled` (last). `CastPlan.battle` added.
- `Behaviour.reaches_others(u)`: a self_only skill reaching a unit in range (Pray to Drael): `Skill.on_self()` and the spec line.
- Readers of a folded field go to the behaviour's existing hooks: `terms()` (SkillTerms channels, impact), `gist_parts()` (Gist
  phrase, verb, target), `describe_as()` (tooltip), `foresee()` (`worth`: the AI).
- `python3 Util/skill.py fold <id> <behaviour> [--set k=v] [--drop field]`: re-points a .tres (data only), then check.
- Fold check: `S/w82/snap.gd` dumps every skill's price, AP, energy, terms, gist and (sorted) description lines at ranks 1-3;
  diffed before/after each fold (must be identical, bar listed calls).

## Baseline (base 06ed996e)
- `_cast` 260 lines, `plan_landing` 60, `_apply_legacy` 69; Skill.gd `@export var` fields 107 (FLAG_CEILING 107).
- Suite 15840 checks / 0 failed (1524 tests). combat digest 1964445086. busy_fight 15v15 n=2 rounds=8 DIGEST 3158950425,
  mean unit turn 34.2 ms.

## Folds
1. Pray: `prays` -> `Behaviours/pray.gd` (act at `landed`: Battle.pray(); reaches_others: Drael; foresee worth: AI._radiate's
   pray branch gone; terms/gist/describe). Test: gods_test (mutation: act does nothing -> test_drael, test_vetruvis fail);
   ai_tactics_test prayer path. Digests unchanged; busy_fight mean 30.7 ms. Snapshot identical.

## Calls
- [T1] Moments named by where today's legacy steps sit (opens/effects/landed/settled), so each fold keeps its exact place in the
  order (rng and listener order unchanged).
- [T2][taste] A folded field's tooltip lines now come where the skill's behaviours speak (after its effects), not at the field's
  old place: same lines, other order. Gist phrases likewise come last (no folded skill so far has other phrases after it).
- [T0] `moments`, `act`, `reaches_others`, `CastPlan.Act`: code names, no ` ??`.
