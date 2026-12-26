# folk-swing-idiom: folk poses learned from the user's hand-drawn two-hander

## Hard requirements / facts
- The user (2026-12-25): "assist duet with composable unit animation system / expanding high quality shaded resources from dusted off imports, new assets etc. have delegates double check work to catch breaks and artifacting".
- The user (2026-12-24, sprite-components.md §16): "create composable animation idioms for common movements ... as tags".
- folk.json is owned by a cloud builder: never edit; output is an overlay `Assets/rigs/folk.d/30-hand-drawn.json` (dicts merge, lists replace).
- Pose convention (folk.json `_poses`): limb angles from straight down, + toward screen right; w counterclockwise from screen right, snapped to 22.5 steps from 67.5; al front arm, ar far (sword) arm.
- Python compose and folk_qa render style anims only (weapon sets are Godot-only), so the new anims live in `styles.steady.anims` (nimble/heavy take them via `like`).
- Imports (Util/ase.py, Assets/imports, docs/imports.md) checked out from origin/main unchanged.

## Files
- `Util/pose_from_art.py` (new): est / fit / compare.
- `Assets/rigs/folk.d/30-hand-drawn.json` (new overlay).

## Calls
- [T1] Wander2HanderSwing reads as a rising diagonal cut: f0-1 sword trailing low behind, hands at the hips; f2 the cut (slash fx); f3-4 a lunging step forward (rear leg kicked back, 1 px hop); f5-7 held extended; f8 drawn back; f9-10 a raised guard.
- [T1] Hands fitted by two-bone IK from the folk shoulders toward the drawing's grip measured from the shoulders' midpoint (the neck put them 2 px low); joint bow side from the drawing.
- [T2][taste] Base and Triumph not offered: Base's legs layer is split from its torso so the crotch is not found (its pose is Guard f0 anyway); Triumph f3 mixes an arm into the weapon layer and does not read as a pose.
- [T0] rising_cut 11 -> 8 by key poses: k0<-f0 anticipation, k1<-f1 wind-up, k2<-f2 swing, k3<-f3 strike (air 1), k4<-f5 impact, k5<-f6 follow-through, k6<-f8 recoil, k7<-f9 recover. fps 12 (the drawing's 10 fps is 1.1 s; the steady attack is 20). The step forward x times ~0.6, back to 0 on k7 so it hands back to idle in place. Small knee bends added (the fitted legs were straight).
- [T0] guard_high 2 -> 8 (raise, brace ... held, lower), fps 10, eyes half on braced/flinch as the steady guard does.
- [T1] Names: `rising_cut` "rising cut ??", `guard_high` "high guard ??"; idioms `trail_low` "sword trailing low ??", `upcut` "upward cut ??", `hold_high` "two hands held high ??" (toward + set w/over/back; any frame or routine can use them). frame_tags tag both anims.
- [T2] Not wired as the greatsword set's attack (weapons.greatsword.anims.attack is the cloud builder's): offered as steady animations; nimble/heavy get them by `like`.
- [T1] Every strip rebaked (`folk.py bake`) and the figure strips recomposed: the new frames grow every strip and folk_test indexes past a short one (crash). The 13 already-stale strips came along; folk check 13 -> 0 errors, `folk rig` tests 0 failed.

## As built / QA
- compare sheets: S/swing-idiom/compare.png (rising_cut vs Wander2HanderSwing), compare-guard.png.
- folk_qa default run: rising_cut 26 errors (HOLE 16 head px, SPECK 10 hair px) over 16 cases, guard_high 11 over 9; per spec/style/body/code none beyond what that case's attack already has (S/swing-idiom/qa_diff.py).

## Undone
- Triumph and Base not learned (see calls); pose_from_art crotch finder needs the legs in the body layer.
- Wiring rising_cut to a skill or the greatsword set is a host/Duet call.
