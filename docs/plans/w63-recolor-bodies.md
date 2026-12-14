# w63-recolor-bodies
Goal: reusable recolor (Util/recolor.py + skill), duelist/Journeyer style try-outs, 5 body types at compose time, variant=derivation check.

## Calls
- recolor.py is its own file: a whole sprite has no sidecar, parts.py is 700 lines. Modes: sprite, part, doll (Godot, Util/recolor_doll.gd), styles.
- Whole-sprite families: role from parts.guess_material, then a 35 degree hue gap splits a role; first tried 30 degree hue bins, which split skin tones across families.
- Styles = Assets/parts/styles.json (material -> ramp). 16 new ramps (metal bronze/voidsteel/bone/crimson/verdigris, cloth violet/bone/crimson, leather forest/bone/crimson/violet, trim bronze/violet/bone/forest), all ids without ?, shown labels (sheet) with " ??".
- Output default Assets/recolored/ (nothing scans it); tool refuses to write over its source. Eye pixels (max channel <= 8) and --keep colours stay; hair and eye ramps are not in any style (Journeyer's hair stays pink).
- Body types: PartOps.fit refits torso, legs, arms from the medium drawing by seams in bodies.json `seams` (canvas coords), applied in PrefabDoll._px; hands and arm pivots go through fit_point; knee seam shifts by +leg_h growth (fit_knee). Heads/weapons/boots/gloves follow the rig only; small wears the standard head (no small head part exists).
- PrefabDoll.body enum export already existed (from bodies.json, all five); the preview follows via emit_changed. Unchanged.
- Variant files stay optional: runtime derives; `parts.py derive` writes a starting point; check compares variant to derivation unless sidecar `retouched`. GD fit and Python derive cross-checked pixel-equal on 4 bodies x 5 slots (one-off script).
- parts.py check also fails a style naming a missing ramp.

## Done
recolor.py, styles.json, ramps, recolor skill, Tests/recolor_test.gd (mutation: reversed lightness sort fails 2 checks), PartOps.fit, parts.py derive/bodies/check, prefab_test.test_every_body_stands_on_the_ground (mutation: leg y shift removed fails 4 bodies), docs/sprite-ref/recolor-styles.png, bodies.png, spec s4/s5, backlog [x].
