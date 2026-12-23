# w89-cast-fill: the fill as cast time (card 2 of docs/plans/cast-fill-feedback.md)

Goal: casting takes a stat-driven fill charged to the turn clock; clicks stick targets; commits wait for the fill; the turn's end half-bakes.

## Files
- `Scripts/CastFill.gd` (new): per-turn progress per unit + target, the formula (R1-R3), the half-bake curve (R4), the stuck/auto/held state.
- `Scripts/CastFillTuning.gd` + `Tuning/cast_fill.tres` (new): every number.
- `Scripts/HUD.gd`: input (R8), tick, half-bake at end_turn (R6), reticles, `fill_event`, ConfirmRing hidden under reticles.
- `Scripts/Battle.gd`: `cast()` / `cast_paced()` / `cast_at()` take `charge` ({target: impact}); `_apply()` scales the landing by it.
- `Scripts/CastPlan.gd`: `impact` on a plan.
- `Scripts/Overlay.gd`: empty stubs of the shared interface only (w89-reticle owns the drawing).
- `Scripts/Effect.gd`: stat `half_bake` (mechanic.py). Passive skill via skill.py.
- `Tests/run.gd`: `CastFillTuning.instant` on for the suite (the seam). `Tests/cast_fill_test.gd`.

## Calls
(see bottom; filled as built)

## Done / next
- [ ] CastFill + tuning
- [ ] Battle charge seam
- [ ] HUD input + tick + half-bake
- [ ] ability
- [ ] tests, mutation, ui-check, launch
