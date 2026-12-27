# folk-qa: an automatic artifact gate for folk figures

Branch `folk-qa` from `origin/bioforge-2` (6f5e786a). The user, 2026-12-25: "have delegates double check work to catch breaks and
artifacting, breaking these into tagged components for reactive visual sprites is going to be difficult".

## Hard requirements and facts
- The gate renders through `folk.compose` itself (wrapping `folk.frame`, `FM.owners`, `FM.apply` in-process), never a copy: what it checks is what the composer draws.
- Part labels: `FM.owners` returns a dict for every figure under the gate, so each pixel names its owner; body texels map to rest letters (`folk.letter_at`).
- The game keeps 8 px either side of the cell (`UvDoll.PAD`); OVERFLOW is past that, not past the 32 px cell.
- Material tags recolour on purpose (dirt, soak, glow) and add drips: recoloured pixels skip OFF_RAMP; added pixels skip connectivity.
- Harvested heads/hair keep their raw unit-art tones: the palette is every colour a recoloured piece draws plus folk's house shading (dim 192, face 224/188, up to 3 deep, gleam). Piece tones vs ramps stay `uv.py check`'s job.
- The refs (56, `sprite_metrics.refs()`) must pass the label-free checks: 56/56 at the committed knobs.
- Base commit already fails `folk_test` (skin 13, dressed 7: Python vs GDScript parity) and `uv.py check` (13 stale bakes); not this branch's doing.

## Calls
- [T1] New file `Util/folk_qa.py`, not a `folk.py` subcommand: the Duet edits folk.py; the gate only imports it.
- [T1] Default `check` = each preset/figure in its own style/body/species + the wanderer on every style x body and species + routines (~4.4k frames, 15 s); `--full` = every spec x style x body (~32k frames). A per-commit gate must be quick.
- [T1] OVERFLOW counts from the runtime pad (8), CLIP flags a weapon on the pad's edge, the body on the cell's side, anything on row 0.
- [T1] OFF_RAMP palette includes raw recoloured-piece colours (harvested art is the user's), so it flags only colours folk's runtime invents. First pass flagged 3036 frames of journeyer-head raw tones: the heuristic, not the art.
- [T1] JITTER_HEAD measures the head against where the pose puts it (neck anchor + look + tilt + turn); a rigid shift needs both bbox edges to move (one edge = hair jostle or occlusion). First pass flagged c-dwarf idle k6 +5 px: pose-asked (look w->e, turn -1->+1), now JERK_HEAD (warn).
- [T1] Joints include the trunk roots (`t-u`, `t-U`, `s-i`, `s-I`): the main break found is the shoulder.
- [T0] Knobs: HEAD_SLIDE_PX 2, HEAD_SLIDE_X 3, STIFF_PX 15, DERIVED_MAX .05, COVER_MIN .85, SPECK_MAX 2, HOLE_MAX 4, JOINT_DETOUR 2, JITTER_PX 2, JERK_PX 1 (the reviewer's calm rule: <= 1 px/frame), TORSO_JUMP_PX 2, FEET_DRIFT_PX 0, FOOT_SLIDE_PX 1, PARITY_PX 2, LIGHT_SIDE_MAX 0.30, FIG_COLOURS_MAX 25, MERGE_TOL 14, TONES_MAX 4, PART_COLOURS_MAX 12.
- [T1] Calibration on the refs: PARITY_PX 1 -> 2 (dwarf refs: arm 2, leg 4); FIG_COLOURS_MAX 24 -> 25 (unit-mage-green 25 merged); LIGHT_SIDE moved from half-means to an edge metric, torso only, max .30 (refs reach .29: barbarian; heads' hair sweeps .51); ref HOLE head-only, ref ORPHAN below the neck only, ref parity skipped for a 1 px sprite_metrics "arm" (a shaft); ref alpha binarised at 128.
- [T1] ORPHAN exempts hair (messy tips are the user's style), eyes, a pommel past the fist.
- [T2][taste] Errors: OVERFLOW ALPHA ISLAND SPECK JOINT_GAP HEAD_OFF HOLE OFF_RAMP TONES DRIFT JITTER_HEAD. Warnings: CLIP ORPHAN COLOURS PART_COLOURS JERK_HEAD JITTER_TORSO LIMB_PARITY FUSED LIGHT_SIDE.
- [T1] No GDScript seam, so no Godot test: `folk_qa.py selftest` is the proof.
- [T1] Did not touch folk.json or any art (the Duet owns it).

## Mutation proofs (`folk_qa.py selftest`; clean wanderer idle: no findings)
| mutation | fires |
|---|---|
| 1 px speck in the sky | SPECK |
| one torso pixel #ff00ff | OFF_RAMP |
| forearm+hand moved (-3,+2) | JOINT_GAP (+ISLAND) |
| forearm+hand moved 5 px left | ISLAND |
| head group 2 px up | HEAD_OFF |
| one interior torso pixel cleared | HOLE |
| head 3 px sideways on idle k3 | JITTER_HEAD (alone) |
| left foot 1 px up on idle k4 | DRIFT |
| a pixel past the runtime pad | OVERFLOW |
| torso left half +110 | LIGHT_SIDE |
| gap between legs filled | FUSED |
| near arm 3 px thicker | LIMB_PARITY |
| boot pixel hanging off the fist | ORPHAN |
| rig: idle k3 pose head [0,-4] | JERK_HEAD (the neck follows, no break) |
| rig: large's torso/arm/shoulders on medium | JOINT_GAP 284, ISLAND 202 |
| rig: medium neck tuck -3 | HEAD_OFF, ISLAND |
Added after the reviewer's data: pure black torso pixel -> BLACK; blade pixel under the ground -> BELOW_GROUND; whole figure 1 px up -> FLOAT. 19 of 19 caught.

## Findings on bioforge-2 @ 6f5e786a (default check, first codes: 993 errors, 521 warnings; with the reviewer codes 1216 errors, 2056 warnings; --full first codes 5944 errors, 3937 warnings)
- JOINT_GAP 112 / ISLAND 104: stout and large bodies only; the far arm (`t-U`) leaves the shoulder in triumph, flourish, ready, cast, thrust (orc-brute, d-species, dwarf-warrior, wanderer on large/stout). Both bodies have `shoulder_slope` 1 (medium 0): likely cause (the rig mutation reproduces it on medium).
- HOLE 418: 416 in the head, mostly the wanderer (journeyer split hair): the hair jostle leaves transparent pixels beside the eyes (verified: steady medium run k2, (14,12) and (18,12)).
- SPECK 254: hair 219 (jostled strands torn off: orc-brute run, mage walk/dodge, e-robe dodge), head 27 (sellsword hurt), weapon 8.
- DRIFT 31: stout/large feet lift 1 px in ready/guard/idle (b-wince idle k4,6).
- OVERFLOW 74: large bodies' blades past the pad in ready (1 px) and thrust (5 px).
- Warnings: CLIP 438 (triumph/attack raised blades reach row 0), ORPHAN 78 (weapon tips past a forearm, run k3/k7 foot pixels), COLOURS 4 (d-materials 26-27), JERK_HEAD 1 (c-dwarf idle k6).
- Contact sheet: `S/folk-qa-sheet.png` (80 most flagged rows).

## Done
- `Util/folk_qa.py` (check, report, sheet, refs, selftest); `docs/sprite-qa.md`; `docs/sprite-components.md` §8 item 10.

## Next
- Duet: fix the shoulder on stout/large, the hair-jostle holes and specks; then make `folk_qa.py check` part of `uv.py check` once it is at 0 errors (not wired now: it would fail every commit today).

## Against the independent reviewer (`S/folk-review/report.md`, same commit)
- [T1] Codes added from its "Rule YES" list: EYES_DOUBLE (err), GLEAM_OFF (err), FLOAT, NO_CROSS, STIFF, HEAD_SLIDE, BELOW_GROUND, BLACK, DERIVED, COVER (warn). DERIVED and BLACK-on-eyes report once a case (house-wide, else they flood every frame). EYES_DOUBLE counts against idle k0 (eye colours are shared with other tones).
- Caught: #1 eyes double (EYES_DOUBLE: wanderer idle k5-7, attack k0-1, thrust k0-1, slam k1, exactly the reviewer's frames); #3 legs never cross (NO_CROSS, every walk); #4 hair specks (SPECK 219 hair); #6 idle head swing (JERK_HEAD idle k6-7); #7 walk k3/k7 feet float (FLOAT); #8 stout/large arms detach (ISLAND/JOINT_GAP t-U); #9 gleam on face (GLEAM_OFF, flourish k3); #10 torso coverage (COVER: dwarf-mail 47/56, olent-plate); #13 ready stiff (STIFF: ready on every case, 3.5-9.8 px/frame); #15 hurt head slide (HEAD_SLIDE hurt k0-1 -4); #16 debuffed sinks (HEAD_SLIDE +4); #18 blade below ground (BELOW_GROUND 408); #19 blade on row 0 (CLIP); #20 dim() off-ramp (DERIVED 8-11%); #21 pure black eyes (BLACK).
- Not caught: #2 legs too short (a proportion: sprite_metrics' score territory); #5, #11 arms merging/hidden by same-hue torso (needs a contrast rule over the ownership map: next); #17 sword-arm layer pop in walk (pose `back` flips; next); #12, #14, #22-27 (reviewer: rule NO or taste).
