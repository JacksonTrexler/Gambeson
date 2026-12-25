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
