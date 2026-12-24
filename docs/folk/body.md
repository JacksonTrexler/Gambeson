# Folk bodies and motion

What a folk figure is built as, apart from how it moves, and the building blocks animations are made of. Python reference:
`Util/folk_body.py`; Godot: `addons/paperdoll/folk_build.gd` (FolkBuild) and `addons/paperdoll/folk_idiom.gd` (FolkIdiom). The two
agree pixel for pixel (`Tests/folk_test.gd` composes `Assets/uv/folk/figures/d-species-ai.json`, a dwarf with a build).

## Style vs species vs build

- **style** (folk.json `styles`: steady, nimble, heavy) shapes the motion: which frames each animation has.
- **species** (folk.json `species`: human, dwarf, elf, halfling, orc) is the body type, over any style:
  - `body`: the `bodies` entry it takes when the figure names none; `build`: default build overrides;
  - body-type transforms on every frame: `posture` (degrees added to lean), `stance` (degrees the legs spread past the pose's),
    `stride` / `swing` (legs' / arms' difference from the style's stand pose times this), `bob` (air times this), `head` [dx, dy];
  - `weight` {torso, head, arms, hair, mass}: how much each part answers a frame's push, and the effort to start and stop.
- **build** (fig `"build"`, UvDoll.build, FolkBody's Build group) overrides the body's numbers: `arm_w`, `leg_w`, `torso_w` (pixels
  added to widths, at least 1), `arm_len`, `leg_len`, `torso_len` (bone lengths times this, rounded). The hips stay as wide as the legs.
  Species build first, the figure's keys over it.

A figure is `style` + `species` (+ `build`). A figure with no species, build or weight draws exactly as before (the bakes are per
style x body and never change). Presets (`Assets/uv/folk/presets/*.json`) name a species.

## Idioms and frame tags

folk.json `idioms`: start_walk, mid_walk, mid_run, stop, footfall, push_off, airborne, crouch, jump, fall, land, recover, lunge,
recoil, stagger, reach, turn, tumble. Each:

- transforms the previous frame's pose at a strength s: `toward` (targets as offsets from the stand pose; s = 1 reaches them),
  `add` (deltas x s), `scale` (difference from the stand x (1 + (f - 1) s)), `set` (replace). Numbers: lean, air, x, turn, head,
  limbs al/ar/ll/lr [upper, lower].
- `motion`: `dir` [dx, dy], `velocity` 0..1, `gravity` (grounded, rising, falling, landing), `inertia` [x, y] (the push loose parts
  feel: down on a landing, forward on a stop, back on a start), `hair` [dir, degree], `flags` (landing, recovering, injured, dirty).

A frame's tags are its own `"tags"` (`"land"` or `["land", 0.5]`), else folk.json `frame_tags[anim][index]` (walk, run, their lead-ins
and -outs, dodge, hurt, defeated are tagged; nothing they draw changed). `FolkIdiom.motion_of(pose, anim, k)` / `folk_body.motion_of`
combine them: dir last, velocity max, gravity last non-grounded, inertia summed (each axis -2..2), hair last, flags all; a frame's own
`"motion"` sets fields outright.

New animations: `FolkIdiom.build(start_pose, steps, stand)`; a step is `"land"`, `"land:0.5"`, `"recoil+footfall"` (two in one frame),
`"mid_walk~"` (left/right swapped), `["land", 0.5]` or `{"idioms": [...], "strength", "mirror"}`. Each built frame carries its tags and
`stage`. folk.json `routines` (hop, stumble, step_back, lunge_step) are built at run time and play as animations (UvFolk.tables,
pose_of; Godot only, not in the bakes). CLI: `python3 Util/folk.py idioms --style steady --from idle crouch jump fall land recover`.

## Secondary response (weight)

On a figure with a species (or a fig `"weight"`), `posed()` runs after the species' transforms on every frame, from its motion:
lean += inertia.x x torso x 2 degrees; head += round(inertia x head x 0.75) px (a run's footfall and a landing dip the head a pixel, a
walk's footfall does not); arms swing 6 / 10 degrees per unit of sideways push x arms; a frame with no hair of its own jostles as its
idioms say, else trailing a sideways push (x hair). Godot only: lead-in/-out animations play at fps / mass (`FolkBuild.paced`).

## API

- Python: `folk_body.body_of(fig)`, `build_of`, `species_of`, `weights_of`, `shaped`, `motion_of`, `responded`, `posed(fig, pose,
  stand, anim, k)`, `apply`, `build`, `parse_step`, `check`. `folk.bones/skin` take a body name or dict.
- Godot: `FolkBuild.body_of/build_of/species_of/weights_of/shaped/responded/posed/paced/built`; `FolkIdiom.motion_of/tags_of/apply/
  build/parse_step/with_routines`. `UvFolk.bones/skin(body: Variant, ...)`.
- UvDoll: `species`, `build` (in spec(), signature() only when set, to_dict/from_dict, wearing()). FolkBody: `arm_width`, `leg_width`,
  `torso_width`, `arm_length`, `leg_length`, `torso_length`, `build()`, `tags`.
- Bioforge: left "Body" (species, six build boxes); right "Tags (idioms)": the frame's tags, + tag, Clear, Default, its motion, Build from
  idioms (steps, name), Save animation. Tavern: "Kin" row (species, arms, legs).

Shared functions touched: `folk.py` bones, skin, frame, compose, check, main; `uv_folk.gd` bones, skin, frame, compose, tables, pose_of;
`uv_doll.gd` spec, signature, wearing, to_dict, from_dict; `folk_body.gd` pose, set_pose, shown_pose, _fig, joints; `Bioforge._build`
and `_sync_fields` (one hook each); `Tavern._build`, `_fill_pickers`, `use_preset`.

Tests: `Tests/folk_body_test.gd` (thickness, save and load, species vs style, idiom builder and motion, landing head dip, routines and
effort, existing figures unchanged, Bioforge panel, Tavern kin row).
