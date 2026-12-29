# Folk runtime composition ??

Folk units are composed at run time, not baked (Jackson, 2026-12-27: "basically no baked frames at this point in time: composition unit
animation system using tags and component parts ... manipulate sprites at runtime for now"; "we're moving away from baked frames at this
point: for arms and weapons too. if a halfling rogue wants to use a staff that needs to be possible, same with an orc using a holy symbol";
"dont toss baking system exports as png /spritesheet are a 'nice to have'"). His bar stays: whole-pixel steps, parts firmly attached.

- Code: `addons/paperdoll/folk_runtime.gd` (`FolkRuntime`: the timing track, the export, part tags, the motion tags),
  `addons/paperdoll/folk_items.gd` (`FolkItems`: the hand items), the live tree `addons/paperdoll/folk_tree.gd` / `folk_tree_pose.gd`
  (docs/folk/tree.md).
- Data: `Assets/rigs/folk.d/72-items.json` (the item catalogue, written by `python3 Util/folk_items.py build`); art by
  `python3 Util/folk_items.py art` (wand, orb) and `attach` (winged boots); the tiara is a garb circlet sample (`garb.circlets.tiara`).
- Looks only the runtime draws: `Assets/uv/folk/runtime/*.json` (the acceptance orc, the symbol-and-wand rogue, the halfling with a staff,
  the orc cleric with a holy symbol). They have no Python strip (the Python reference draws the old items as before); the Tavern lists
  them under Presets.
- Tests: `Tests/folk_runtime_test.gd`. Samples: `FOLK_CAPTURE=/tmp/cap godot --headless --path . -s Tests/run.gd -- folk_runtime`, then
  `python3 Util/folk_runtime_samples.py /tmp/cap` (8x `runtime-*.png` strips and `runtime-*.gif` in screenshots/tavern).

## How a unit is composed

1. **The figure** (a spec: textures, head, hair, garb, species, build, `weapon`, `offhand`, `part_tags` ...) is prepared once
   (`UvFolk.prepare`) and shared by every tree of that look (`FolkTree._shared`).
2. **The tree** (`FolkTree.build`): joints as `Node2D`s nested as the body is, parts as `Sprite2D`s. A pose is cut into parts
   (`FolkTreePose.cut`): every bone skinned alone, the head's layers, the hand items, attachments, shading, material and part-tag overlays,
   magic energy; each cut is made once per pose and kept.
3. **The clock.** In battle a unit's `AnimatedSprite2D` plays a *timing track* (`FolkRuntime.clock`): the animations, frame counts, rates
   and loops `UvFolk.tables` gives, every frame one shared blank texture. Nothing is composed for it, so `Unit.animate` keeps every rule of
   when and what (lead-ins, flourishes, fallbacks, `animation_finished`). The tree (`follow`) poses the track's key frame and, between it
   and the next, the in-between its `frame_progress` has reached at the animation's draw rate (below, "Draw rate"): each joint walks the whole-pixel path between
   the keys (`FolkTreePose.inbetween`). A key frame shows exactly what the baked frame would. The track's "default" frame carries the
   tree's drawing (portraits); a key frame's blank gets the tree's drawing the first time it shows (what reads the sprite's texture: a
   ghost as it falls, a stack's echo).
   Previews (Tavern, sampler) play the tree on its own timeline (`FolkTree.play`: any name a unit plays, `repeat` for one-shots).
   Bioforge's `FolkBody` draws through the tree's cut.
4. **Live effects** (`FolkFx`: a wince, an emote, a held gaze) are a pose change the tree lays over what it plays (`FolkTree.set_fx`),
   on the keys before their in-betweens, and walked between the effect's own steps; FolkFx draws nothing itself on a tree.
   The in-betweens: docs/folk/tree.md, "In-betweens at whole-pixel steps" (each joint walked a pixel at a time, no blips).
5. **Fallback.** The project setting `gambeson/folk/live_tree` is on by default; off, units bake their SpriteFrames as before
   (`UvFolk.frames`), turning it off at run time re-dresses the unit baked.

## Export (baking kept as a tool)

`FolkRuntime.sheet(fig, anims, fps, pad)`: one row per animation, its frames (in-betweens included) from the tree's `render()`;
`save_sheet` / `write_sheet` write the PNG and its layout (`<name>.json`: anims and frame counts, cell, pad, fps). Bioforge: **Export
sheet** (idle, walk, run, attack, cast at 16 fps, to `user://exports/`). `FolkRuntime.frames_of(fig, anim, fps)` gives the frames. A sheet
has one frame rate, so its frames are even in time (`FolkTree.play_frames`), not the live tree's key-priority draw rate.

## Hand items: any item in either hand

`weapon` is the main (far, right) hand's item and `offhand` the near (left) hand's, whatever slot the part was made for. The catalogue
(`items.catalogue`) gives each item its part, **tags** and grip points:

| tag | means |
|---|---|
| one_hand, two_hand, hand_half | how many hands it takes (a two-handed item can't go in the off hand; nothing beside a two-handed main) |
| light, heavy, blade, blunt, point | how it swings (presets) |
| reach | a long shaft |
| focus | it casts: a figure holding one in either hand gets the composed casts (`FolkCompose.casts`) |
| held_up | held up before the body: in the off hand the `present` hold; in the main hand carried before it in the loops (`items.carry`) |
| upright | drawn as it stands (a symbol, an orb, a tome), never swung with the hand's weapon angle |
| hang, shield | the off hand's `hang` and `cover` holds |
| bow, staff, reads | as the old classes (a bow in the near hand; a staff's set; a tome's pages) |

Grip points: the art's grip pixel (12, 12) is the hand; `tip` an offset from the hand where a focus's energy starts (the orb's glass);
`slide` a shaft the hand may slide along. A part the catalogue doesn't list takes tags from its sidecar (`items.classes`, its grip,
its hold).

- **Arms come from tags, not a set per weapon.** The main item's weapon set is the old per-weapon set chosen by its tags (`items.presets`:
  upright none, bow, two_hand+reach pole, two_hand+heavy maul, two_hand twohand, hand_half bastard, staff, heavy, one_hand standard). The
  old weapons keep their sets exactly (the test checks every one); a new item asks for its preset (`"preset": "auto"`). The off hand's
  hold comes from its sidecar's `hold`, else its tags (`items.holds`: shield cover, hang hang, held_up present, upright grip, reach grip,
  a weapon guard); a held_up main item is carried before the body. The grip solve (`FolkGrip.gripped`: both hands on a two-hander, a
  planted weapon) runs as before.
- **Drawing** (`FolkTreePose.cut`): the main item at the main hand (the near hand for a bow), turned with the hand's weapon angle unless
  upright; the off item at the near hand at its rest turn (`items.off_turn` more for one that isn't upright), the fingers round its handle,
  under everything while that arm is behind. Items keep their pixel size (pixel art doesn't scale): an item drawn for a taller body (its
  sidecar's `body`) with `slide` is slid along its shaft on a shorter one, so a halfling's staff rests on the ground instead of sinking
  through it; on its own body it draws as it always did.
- **Either hand in the Tavern**: both hand grids offer every item; one put in the other hand is the part with meta `folk_hand`
  (`UvDoll.slot_of`), saved as `path#hand=weapon`.
- New items: **wand** (a light pointed focus: stabs like a dagger, casts) and **orb** (an upright held_up focus, its energy at the glass).

## Attachments

A texture piece's sidecar `"attach": [{part, joint, at}]` hangs a small part on a joint (both sides for `ankle`, `knee`, `wrist`,
`elbow`, `hip`, `shoulder`): the near one over its limb, the far one behind the far limb; it moves with the joint. The winged boots
(`boots-winged-ai`: the tall boots' texels and a feathered `boot-wing-ai` at each heel). Only the tree draws them.

## Part tags and inheritance

A figure's `"part_tags": {part: [tag]}` puts tags on the tree's parts: a joint (`pelvis`, `torso`, `neck`, `head`, `shoulder_l`,
`elbow_l`, `wrist_l`, `hip_l`, `knee_l`, `ankle_l` and `_r`), an item (`main`, `off`), or an alias (`unit`, `body`, `arm_r`, `hand_l`,
`leg_r`, `foot_l`, `weapon`, `offhand` ...).

**The rule:** a parent part's tags apply to all its children (the joint tree, and an item is the child of the wrist that holds it: a tag on
the arm reaches the forearm, the hand and the sword), unless the tag is marked **parent_only** by a trailing `!` (`"embers!"`), which keeps
it on that part alone. A child's `-tag` takes it away from that child and its own children. `FolkRuntime.part_tags(fig)` gives every
part's tags after inheritance.

Material and effect tags (docs/folk/materials.md) among them are drawn per group of parts with the same tags (`FolkMaterials.apply` as if
the figure tagged `*` with them, over those parts' pixels: overlay layers `ptags@<joint>`); the motion tags below read them too. The older
`material_tags` (slot, part, colour keys) work as before.

## Motion tags

- **fast_motion=degree** (0..3, default from the tag's argument): while a tagged part moves fast between two drawn frames (its tip 3 px
  or more, or 30 degrees or more round its pivot), the wedge its tip swept is drawn as a smear: from its reach in to 85 %, 60 % or 35 %
  of it (degree 1, 2, 3), in its brightest colour at three whole steps of opacity, only where nothing is drawn now, whole pixels
  (`FolkRuntime.smear`; a sprite `fast_motion` on the tree). Nothing at rest or on slow frames.
- **after_image=count:fade** (default 3:50): ghost copies of the tagged parts where they were the last `count` drawings, each `fade` %
  as opaque as the one before (stepped), at the place the tree was then (`top_level` sprites: a unit dashing across the field leaves
  them behind), behind the parts; a ghost shows only while it trails (the parts' middle 2 px or more from it, or the tree moved 2 px).
- `FolkTree.render_fx()` composites the ghosts, the parts and the smear (the samples); `render()` stays the parts alone.

The orc preset tags its sword arm `["fast_motion=2", "after_image=3:45"]` (inherited by the hand and the sword).

## The acceptance look

"A small, hunchback orc with pink eyes, a tiara, purple curly hair, a sword and an orb, full plate, winged boots": in the Tavern, Kin
orc, Build small, Posture 3, hair made for the face (curly) in purple, eye colour pink, Hat grid: the tiara circlet, Weapon: the
duelist sword, Off hand: the orb, torso/arms/legs: cuirass, pauldrons, gauntlets, cuisses, greaves, Boots: winged boots. Saved as
`Assets/uv/folk/runtime/u-orc-tiara-ai.json` (a preset). `test_the_orc` builds it through the Tavern and plays the preset's idle,
walk, attack and cast on the tree, in-betweens and all, as one connected drawing every frame.

## Combat motion

Combos, flourish inserts with a glint or gleam, holds by state, knee bend and the float style: docs/folk/combat.md.

## Draw rate

Jackson, 2026-12-28: "in general, lower fps somewhat without dropping frames per animation": the default is now **8** (was 10) and the
auto bounds 5..20 (were 6..24); keys are never dropped. What that changes: animations whose keys come slower than the rate (an emote's
walk between its steps, slow casts, Bioforge previews) draw fewer in-betweens; walk (keys 16 a second), run (22), cast (16), hurt (18)
were already keys only and stay so; the orc's idle (auto) 6 a second either way (its keys). Attacks are timed by their phases now
(docs/folk/combat.md "Attack phases": 17 drawings in 0.6 s, before 8 in 0.4 s). Lowering walk or run further would mean slowing their
keys (a pace change), not the cap. A key's sub-frame may carry `dur` (its length in keys), `ease` and `draw` (its fewest drawings).

Jackson, 2026-12-28: "Keep every key". When an animation's keys come faster than its rate (walk 16 a second, attack 20), every key is still drawn, so it plays faster than the cap; the cap only thins the in-betweens. So the frames themselves are slowed by the tempo (below, "Tempo"): every key kept, each held longer.

Jackson, 2026-12-27: "throttle it to 10 per second / adjust based on how fine grained the animation data is / configurable by animation
via slider or write in within bioforge. / key poses should get frame priority". `FolkRate` (addons/paperdoll/folk_rate.gd) says how many
drawings a second the live tree makes of an animation; the unit's timing track still says when each key comes.

- **The rate.** The project setting `gambeson/folk/draw_rate` (8; `auto` also taken; 0 keys only) unless something nearer says
  otherwise, looked up in this order: the figure's own `draw_rate` (a number or `auto` for all its animations, or `{anim: rate}`), the
  rig's `draw_rate.styles[style][anim]`, the rig's `draw_rate.anims[anim]` (Assets/rigs/folk.d/80-rate.json; idle and debuffed are
  `auto`), the rig's `draw_rate.default`. A name is tried as played, then its stems (`attack!` > `attack`, `staff.cast` > `staff`),
  then the animation its keys come from. `FolkTree.inbetween_fps` set to 0 or more forces one rate on a tree (tests, the smooth probe).
- **Auto** (`FolkRate.auto`): the whole-pixel steps the busiest joint takes along its walked path between neighbouring keys
  (`FolkTreePose.walk`), summed over the animation and divided by its time, rounded and clamped to `draw_rate.auto` (5..20). Held
  stretches count nothing; the same keys in half the time get twice the rate. The tavern figure: idle 10, dazed 6, walk, run, cast and
  attack 24 (the top).
- **Key priority** (`FolkRate.steps`, `FolkTreePose.table_schedule`, `FolkTree.host_steps`). Every key is drawn, as itself, at its own
  time; the drawings between two keys split that key's time evenly; a running count keeps the whole animation at the rate (8 keys at 8
  a second drawn at 10: 1, 2, 1, 1, 1, 2, 1, 1). A key is never skipped, so keys faster than the rate are drawn keys only, at their own
  rate (a walk's 16 a second at the default 10 draws its 8 keys and nothing between). A one-shot holds its last key one drawing. The
  animation lasts exactly as long as its keys at any rate; in battle the timing track's frame and progress pick the drawing.
- **Live effects** (FolkFx emotes) walk between their steps at the project's rate (auto: the bounds' middle).
- **Bioforge**, Animate tab, under Play (`Scripts/BioforgeRate.gd`): Draw rate Default / Auto / Fixed, a slider (0..30) and a typed
  value (0..60), the resolved rate in words. Play shows the live tree playing the animation at that rate (no longer a 0.15 s timer over
  the edited poses). **Save rate** writes `draw_rate.anims[anim]` into 80-rate.json (Default takes the entry away).
- **Checks.** Tests/folk_rate_test.gd (default 8, the arithmetic, every key drawn at its time at 0..24, duration unchanged, auto
  bounds and order, overrides, a unit following at its rate, Bioforge); Tests/folk_smooth_test.gd `test_clean_at_every_rate` (no
  reversal or other flag at 6, 8, 10, 12, 16, 20, 24 and each animation's own). Samples: `Util/folk_rate_capture.gd` then
  `Util/folk_rate_gif.py` (each drawing its own time; a dot marks a key).

## Tempo

Jackson, 2026-12-28: "in general, lower fps somewhat without dropping frames per animation", and earlier the same day "Keep every key".
Lowering the draw rate (above) changed nothing you could see: walk, run, cast and hurt keys already came faster than the cap, and the
attack phases had made attacks denser (28 drawings a second). The tempo keeps every frame and holds each one longer, so animations play
somewhat slower.

- **The tempo** (`FolkRate.tempo_of`): the project setting `gambeson/folk/tempo` (**0.75**: keys three quarters as fast, every drawing held
  a third longer) unless something nearer says otherwise, looked up like the rate: the figure's own `tempo` (a number, or `{anim: tempo}`),
  the rig's `tempo.styles[style][anim]`, `tempo.anims[anim]`, `tempo.default` (Assets/rigs/folk.d/80-rate.json), by the same names
  (as played, its stems, the animation its keys come from). Clamped 0.1..4. No key and no drawing is dropped; the draw rate's cap
  still applies on top, against the slower keys (auto rates come out lower with them).
- **One timing for battle and the tree** (`FolkRate.timed(fig, name, table)`: keys a second x the tempo, each key's length): read by
  `FolkTreePose.table_keys` (so `FolkTree.play`, `table_schedule`, `FolkRate.auto` and the exports) and by `FolkRuntime.clock` (the timing
  track a unit's sprite plays: its speeds and frame durations), so `animation_finished`, the tree's in-betweens and `host_steps` agree.
  FolkFx emotes (and the dark demo's, and Bioforge's emote preview) step at their fps x the tempo.
- **Attacks: at most 16 drawings a second (14 until 2026-12-29, Jackson: "try 16?")** (`draw_rate.attack_most`, a figure's own `attack_most`; only tables timed by attack phases).
  First every key and the slow ends' own in-betweens (the wind-up's eased first steps, the settle's way back drawn by its distance) must
  fit: when they would come faster than 14 a second, every key but the strike's is drawn out until they do (`timed()`), so the strike stays
  fast against the wind-up and the settle. Then the in-betweens over 14 a second are taken (`FolkRate.steps(..., most, spare)`), the
  follow-through's first, never a key: the smeared strike drawings, the overshoot and return and the hair and cloth swing (all keys) stay.
- **Hits land on the strike drawing.** Battle works a blow out before the attacker's animation plays, and the attack now takes a while:
  a folk attacker on the live tree holds what its target shows of the blow (its wince and red flash, `Unit._winced`; its hurt animation)
  until its own strike drawing (`Unit.on_strike`; `Unit.animate` times it by `Unit.hit_time`: the scaled track up to `FolkRate.hit_key`, the
  last key of the first strike run, else a key whose stage is a contact or a release), or `STRIKE_WAIT` (0.3 s) when it plays no attack.
  The damage itself is at once, as before. `Unit.anim_length` gives an animation's scaled length. The combo window (`combo.window_ms`)
  is divided by the tempo (`FolkCombat.combo(..., tempo)`), so it is as long as the attacks are.
- **Bioforge**, under the draw rate: Tempo Default / Fixed, a slider (0.25..2) and a typed value (0.1..4), the resolved tempo and the
  animation's length in words, live in Play (the figure's own tempo for that animation); **Save tempo** writes `tempo.anims[anim]` into
  80-rate.json (Default takes the entry away).
- Before (tempo 1) and after (0.75, attacks capped), at the default draw rate 8, drawings and length:

  | | tavern (t0) before | after | orc (tiara) before | after |
  |---|---|---|---|---|
  | walk | 8 in 0.50 s (16/s) | 8 in 0.67 s (12/s) | 8 in 0.50 s (16/s) | 8 in 0.67 s (12/s) |
  | run | 8 in 0.36 s (22/s) | 8 in 0.48 s (16.5/s) | 8 in 0.36 s (22/s) | 8 in 0.48 s (16.5/s) |
  | idle (auto) | 9 in 1.33 s (6.8/s) | 9 in 1.78 s (5.1/s) | 8 in 1.33 s (6/s) | 9 in 1.78 s (5.1/s) |
  | attacking | 16 in 0.60 s (26.7/s) | 15 in 1.07 s (14/s) | 16 in 0.60 s (26.7/s) | 15 in 1.07 s (14/s) |
  | attacking.combo | 16 in 0.60 s (26.7/s) | 15 in 1.07 s (14/s) | 16 in 0.60 s (26.7/s) | 15 in 1.07 s (14/s) |
  | hurt | 8 in 0.44 s (18/s) | 8 in 0.59 s (13.5/s) | 8 in 0.44 s (18/s) | 8 in 0.59 s (13.5/s) |
  | cast | 8 in 0.50 s (16/s) | 8 in 0.67 s (12/s) | 8 in 0.50 s (16/s) | 8 in 0.67 s (12/s) |

  The attack lost one follow-through in-between (16 at 1.07 s would be 15 a second); a two-hander's attack (its settle drawn by a longer
  way back) comes to 17 in 1.21 s, a flourished heavy 18 to 22 in 1.3 to 1.6 s. Lower `attack_most` (or the tempo) for slower attacks,
  raise it for snappier ones.
- **The walk's float edge.** With more in-betweens at the slower keys a seam showed (the sun cleric's run at 24 a second: an ankle at
  27.999999 read as row 27, then a two-row jump back to the first key): between the keys a walked path now reads a float within 1e-6 of a
  pixel's edge as on it (`FolkTreePose._deblip`, `EDGE`); the keys floor as before.
- **Checks.** Tests/folk_rate_test.gd: the tempo scales the length (1 / tempo) and keeps every key at tempos 0.5..1.5 and rates 0..16, the
  overrides, the timing track and the tree agreeing (frame lengths and drawings), the attack density cap (14 a second, every key, a
  strike key under half a slow one), the combo window, a blow's reaction held for the strike drawing (smeared, on the scaled track),
  Bioforge's Tempo. Sample: `r13-tempo.gif` (walk, attack and combo, hurt, cast; the curly fighter and the orc, before and after side
  by side, each drawing its real length; a bar for the attack phase, a red mark on smeared drawings): `Util/folk_attack_capture.gd`
  before and after, then `python3 Util/folk_tempo_gif.py before/ after/ out.gif 8`.

## Faces, emotes, injuries

Eyes as parameters, emotes on the tree (intimidate, doze, sleep, the reels by hit direction), dirt and blood, and the circlet wrapped
round the head: docs/folk/faces.md.

## Facing, ears, the head on the neck

Facings from left profile to right profile with a face layout each, ears by kin or choice, the head soft-clamped on the neck, hair that
dangles down its chain, look-around emotes: docs/folk/facing.md.

## The dark demo

Lighting part tags (light, glow, aura, radius, power, flicker), the death knight with the imported shadow greatsword, starmen, the
energetic idle and swaying curls, the randomized party, a dark scene and its GIF: docs/folk/demo.md.

## Not yet

- The Python reference doesn't draw items in the other hand, attachments, part tags or the motion tags (runtime only); the baked
  fallback (`UvFolk.frame`) draws upright items upright but not attachments or part tags.
- Items don't scale with the body (pixel art): long ones slide; a short body's dagger is the same dagger.
- The off hand turns an item that isn't upright by a fixed step; it doesn't swing it (no off-hand attacks yet).
- Exported sheets are even in time; per-frame durations (key priority in a sheet) aren't written yet.
- Bioforge's Animate tab edits poses and exports sheets; building a look (slots, colours) is the Tavern's.
