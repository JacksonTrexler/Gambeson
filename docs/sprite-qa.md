# Folk sprite QA: the artifact gate (`Util/folk_qa.py`)

Hard requirements for anyone editing folk figures (`Assets/rigs/folk.json`, `Util/folk*.py`, `addons/paperdoll/`, pieces, heads, hair).
The user, 2026-12-25: "have delegates double check work to catch breaks and artifacting". Spec: `docs/sprite-components.md` §2, §5-6, §11, §14-16.

## Run it

- `python3 Util/folk_qa.py check` before every commit that touches folk art or poses (~15 s). Exit 1 on errors; warnings print. `--only <word>` narrows to a spec, style or body; `--full` renders every spec on every style x body, routines included (~4 min).
- `python3 Util/folk_qa.py sheet <out.png>`: 4x contact sheet of the most flagged animations (the cell plus the game's 8 px pad each side, pad greyed). Flagged frames boxed: red = error, yellow = warning; codes under the frame; flagged pixels tinted.
- `python3 Util/folk_qa.py report`: every finding, grouped by code, then spec/style/body/anim with frame numbers.
- `python3 Util/folk_qa.py refs`: the label-free checks over the user's hand-made sprites (`sprite_metrics.refs()`); must say 56 of 56 pass. If a knob change makes a ref fail, the knob is wrong, not the ref.
- `python3 Util/folk_qa.py selftest`: 16 frame mutations and 3 rig mutations; each must be caught. Run it after editing the tool.
- What renders by default: every `Assets/uv/folk/presets/*.json` and `figures/*.json` in its own style/body/species; the first figure (the wanderer) on every style x body and every species; every rig routine on it.
- Part labels come from the composer: `folk_materials.owners` records which part drew each pixel (body texels by rest-layout letter: `n t b s` trunk, `u a h` / `U A H` arms upper/fore/hand, `i k f` / `I K F` legs thigh/shin/foot; lower case = screen left = `al`/`ll`, the near arm). Pixels a material tag added (drips) may float; pixels it recoloured skip OFF_RAMP.
- Knobs are named constants at the top of `Util/folk_qa.py`. Change a knob only with a reason logged in your plan; recalibrate with `refs`.

## Errors (must be 0 to ship new art)

| code | means | threshold | fix in folk terms |
|---|---|---|---|
| OVERFLOW | pixels past the 32 px cell plus the game's 8 px pad (`RUNTIME_PAD`, `UvDoll.PAD`); lost at run time | any pixel | shorten the reach: the pose's arm angles (`al`/`ar`), `x`, `lean`, or the weapon's grip turn (`grip`) in that frame; on large bodies check `arm` lengths |
| ALPHA | alpha other than 0 or 255 | any | a piece or head PNG has soft alpha; redraw it hard-edged |
| ISLAND | a component (8-connected) of more than `SPECK_MAX` px off the main body | any | usually a whole arm off the torso: on stout/large the far arm (`U A H`) at the shoulder. Check the body's `shoulder_slope`, `shoulder_drop`, torso width vs `arm` root; or the pose's `ar` angle swinging the arm wide of a narrow trunk |
| SPECK | a detached component of 1-`SPECK_MAX` (2) px | any | hair: the jostle (`_hair` stages, material `bouncy`) tore a strand off; head: a head pixel left behind by the turn/tilt nudge; weapon: a tip poking out past an occluder. Trim the source texel or keep the strand on the core (`hair_parts`) |
| JOINT_GAP | two consecutive segments of a limb chain (`t-u-a-h`, `t-U-A-H`, `s-i-k-f`, `s-I-K-F`) both visible but apart, with no opaque path between them within distance + `JOINT_DETOUR` (2) | gap of 1 px or more | the joint bones don't meet: `CAPPED` letters, the body's `arm`/`leg` lengths, or a pose angle the cap can't cover. A `t-U` gap is the shoulder (see ISLAND) |
| HEAD_OFF | the head group (head, hair, helmet, eyes) touches no body pixel (8-neighbour; the weapon doesn't count) | any | neck `tuck` (third number of a body's `neck`), the pose's `head` offset, or a head sidecar's `joint` |
| HOLE | an enclosed transparent region of at most `HOLE_MAX` (4) px ringed (4-neighbours) by one part group only (weapon-only rings exempt: a bow) | any | head holes: the hair jostle moves hair pixels off a head drawing that is transparent under them (`hair_mask`, `head_still`, `held_still`), or a turned head shows where the hidden eye was. Fill the head drawing under its hair; torso/limb holes: a texel missing in every piece (`body-bare` must cover every letter texel) |
| OFF_RAMP | a colour no recoloured piece draws and folk's house shading doesn't derive (dim x192/256, chin dim twice, face 224 or 188 /256, up to 3 deep; the gleam) | any pixel | new runtime colour maths: route it through `folk.shade`/`darker` (the next ramp tone) instead of a blend; a piece colour off its ramp is `uv.py check`'s job |
| TONES | a ramp in `Assets/parts/ramps.json` with more than `TONES_MAX` (4) tones | any | split it into two ramps or drop a tone |
| DRIFT | in a calm animation (`CALM`: idle, ready, guard, debuffed) a foot's lowest row moves more than `FEET_DRIFT_PX` (0) or its column more than `FOOT_SLIDE_PX` (1) from frame 0 | as stated | the frame's `air` (bob) lifts the feet: put the bob in `lean`, the knees (`ll`/`lr` second angle) or the head instead; keep `x` at 0 in place |
| EYES_DOUBLE | more pixels in the eye layer's colours outside the eye layer than idle k0 has (eyes baked into a head PNG showing beside the moved eye layer) | > idle k0's count | `prepare()` should paint the head's baked eye texels with its skin; or erase them in the head PNG (harvested faces) |
| GLEAM_OFF | a gleam pixel (`folk.GLEAM`) drawn on a part other than the weapon (the face, the torso) | any | the gleam sits on the blade tip even when the tip is behind the head: `gleam()` should skip a tip the weapon doesn't own |
| JITTER_HEAD | the head's rigid shift between consecutive frames (both bbox edges moving the same way; one edge alone is jostle; an edge an arm or the weapon touches is covered, not read) differs from where the pose puts the head (neck anchor + `look` + `tilt` + `turn`) by more than `JITTER_PX` (2) | > 2 px | the head layer is placed off its joint: a head/hair/helmet sidecar `joint`, `seat_helm`, or squash (`squashed`) misbehaving; loops are checked across the seam |

## Warnings (report; fix when touching that art)

| code | means | threshold | fix |
|---|---|---|---|
| CLIP | a weapon on the edge of the runtime pad, the body on the 32 px cell's side, or anything on the top row (the frame can't grow upward, so it is probably cut) | any | as OVERFLOW; a raised sword in `triumph`/`attack` k1 reaches row 0: lower `ar` or the grip |
| ORPHAN | an attached pixel whose only opaque 8-neighbour belongs to another part (hair, eyes and a pommel past the fist are exempt) | any | a foot pixel touching only the other foot (run k3/k7), a blade tip peeking past a forearm; nudge the angle 1 step or trim the texel |
| COLOURS | distinct colours after merging tones within `MERGE_TOL` (14) exceed `FIG_COLOURS_MAX` (25; §2 says 24, the refs reach 25) | > 25 | fewer stacked material tags; reuse ramps across pieces |
| PART_COLOURS | one overlay part (head, hair, helmet, weapon) shows more than `PART_COLOURS_MAX` (12) declared colours | > 12 | merge tones in that drawing |
| JERK_HEAD | in a calm animation the pose itself moves the head more than `JERK_PX` (1) in one frame (neck, look, turn, tilt together) | > 1 px | spread the look/turn change over two frames |
| HEAD_SLIDE | the head's chin row vs the torso's top row differs from idle k0 by more than `HEAD_SLIDE_PX` (2), or its centre vs the visible neck by more than `HEAD_SLIDE_X` (3) | as stated | debuffed/defeated sinking the head 4 rows, hurt sliding it 3-4 px off the neck: the pose's `head` offset or neck `tuck` |
| FLOAT | in a walk (`WALKS`) or calm frame no body pixel on the ground row (origin row - 1 = 29) | any | the frame's `air`: keep 0 in walk passing frames (k3, k7); straighten the stance shin instead |
| NO_CROSS | in a walk cycle the shins (`k`, `K`) never swap sides | whole cycle | the body's leg gap, the hips' offset in `bones`, stride (`species.stride`) |
| STIFF | a looping animation changes fewer than `STIFF_PX` (15) pixels a frame on average | < 15 | add a 1 px breath bob or a hand drift (`ready`, `guard`, `debuffed`) |
| BELOW_GROUND | weapon pixels below the ground row | any | a staff butt or a dropped/slammed blade in the ground: shorten the reach or grip |
| BLACK | pure `#000000` pixels (§2 allows them only in eyes and slits; the refs' darkest is `#1f1012`); on eyes reported once a case | any | eye ramp `black` -> a near-black tone (`#1a1418`) |
| DERIVED | idle k0: more than `DERIVED_MAX` (5%) of the pixels in derived shading tones (dim x192/256 makes colours on no ramp; §2: every pixel a ramp tone); once a case | > 5% | `shaded`'s `dim` -> `shade` (the next ramp tone down) |
| COVER | a torso-slot piece paints less than `COVER_MIN` (85%) of the torso (`t`) texels | < 85% | re-harvest the chest box (it caught a strap or a sword) |
| JITTER_TORSO | in a calm animation the trunk shifts rigidly more than `TORSO_JUMP_PX` (2) between frames | > 2 px | smaller `air`/`lean` steps |
| LIMB_PARITY | idle k0: the near arm's median row width vs the thicker leg's differ by more than `PARITY_PX` (2); also each body/species' `arm` width vs `leg` width. The user: "legs and arms need to be roughly same thickness" | > 2 px | the body's `arm[3]` / `leg[2]`, or a build's `arm_w`/`leg_w` |
| FUSED | idle: no transparent column between the legs in any row where both show (robes with a long skirt exempt) | every row | the body's leg gap (`leg[3]`) or the stand pose's `ll`/`lr` spread |
| LIGHT_SIDE | idle k0 torso: mean over rows of V(left edge) - V(right edge) beyond `LIGHT_SIDE_MAX` (0.30). §2: light from the front and top, shadow on both outer edges | > 0.30 V | shade both outer columns alike (`shaded` darkens both edges; a piece drawn lit from one side breaks it) |

## Calibration facts (2026-12-25)

- The refs pass 56/56 at these knobs. Ref versions are label-free: alpha binarised at 128 (sheet-cut soft edges); HOLE only above the neck (a pinhole below may sit between a blade and a chest of one colour family: olent knight (11,12)); ORPHAN only below the neck (messy hair tips hang off one pixel); parity skipped when sprite_metrics' arm is 1 px (a shaft or string it counted).
- The refs' torsos are lit from one side up to 0.29 V (barbarian, elf, purple-shield knight), so §2's "not one side" is held loosely: the gate only catches a gross one-sided light.
- Not checkable on one-frame refs: OFF_RAMP (no declared ramps), jitter, drift, fused legs (a robe looks the same).
