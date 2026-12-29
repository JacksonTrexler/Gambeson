# Folk live part tree ??

A folk unit as a tree of separate parts on nested joints, posed live, instead of one baked image a frame (Jackson, 2026-12-25:
"godot/engine composition tree: helm/hair sandwich (dangly front) over head over neck over torso sandwich ... arms attached at
shoulders ... torso is connected to pelvis ... connected to legs (upper leg, knee anchor connected to lower leg) connected to
feet/boots. each part can tilt"; and frame count "uncoupled from quality and effort").

- `addons/paperdoll/folk_tree.gd` (`FolkTree`, a `Node2D`): the nodes. `addons/paperdoll/folk_tree_pose.gd` (`FolkTreePose`): the
  maths (cutting a pose into parts, shading, in-betweens), no nodes. `Scenes/folk_tree_demo.tscn` (`FolkTreeDemo`): a 6 x 2 grid.
  `Tests/folk_tree_test.gd`.

## The tree

```
FolkTree
└ pelvis            hips, belt, robe skirt
  ├ hip_l > knee_l > ankle_l      thigh, shin, foot (and _r)
  └ torso           torso_back, torso_front (the collar row, over the neck)
    ├ neck          neck
    │ └ head        hair_back, face, face_shade, hair_core, eyes, hair_front (or hair), helm, chin_shadow
    └ shoulder_l > elbow_l > wrist_l   upper_arm, forearm, hand, the weapon on the holding hand (and _r)
```

Each joint is a `Node2D` at a whole pixel; each part a `Sprite2D` (nearest filter, integer offset) on its joint (or, isolated, on the
tree in draw order: below). The arms and what they hold are then ordered by depth ("Draw order by depth", below). Draw order is each
sprite's `z_index`, set per pose as `UvFolk.frame` draws: back hair strands, the weapon (unless held over), the far arm (folk.json
`back`), legs, hips, skirt, belt, torso back, neck, torso front (collar), the near arm, the head's layers, then a weapon held over and
the hands gripping it. The shoulder and knee are joints (pivots) with no drawing of their own; the shoulder's roundness is the upper
arm's (body `shoulder_round`).

Shading (torso edge columns, each part's faint line on the part beneath, the chin's shadow) and material tags are overlays
(`<part>:shade`, `chin_shadow`, `materials@<joint>`) on the part they darken or change, so they move with it.

## Draw order by depth

Jackson, 2026-12-29: "offhand should be in front of facial hair in certain positions / is obscured by beard when holding energy". The
fixed order (above) drew the head's layers over both arms and the far arm over the near one whenever neither was behind the body, so a
near hand raised before the chest went under the beard while its energy floated over it. `addons/paperdoll/folk_depth.gd` (`FolkDepth`)
orders the arms by depth instead (the live tree's facing model only: `FolkFacing.enabled`, and `FolkDepth.enabled`; off, the parity tests'
old head keeps the fixed order):

- **Each arm's depth** (`FolkDepth.score`): its wrist's columns forward of its shoulder (the way the unit faces, `FolkFacing.of`) plus half
  its rows above the belt, +2 for a palm held up; an arm behind the body (pose `back`) is behind. In front at `ENTER` (3).
- **The near arm over the far one** (`_over`) wherever they overlap, unless only the far arm is in front.
- **An arm in front over the head** (`order`): its forearm, hand, fingers and small held item (`FolkTreePose.small_item`: an orb, a symbol,
  a wand, a dagger; never a staff, a polearm, a two-hander, a shield or a bow, which keep their place) are drawn again over the head's
  last layer (`<name>:front`) where they overlap the face, the beard, the hair's front or the hat, less the face's anchors (the eyes, the
  nose and mouth: `FolkDepth.anchors`), so the hand covers the beard and the fringe and the face still reads. What the fixed order
  already drew over the head (the off item and the fingers round its handle) gives the anchors' pixels to a copy under the head
  (`<name>:under`): a symbol held before the face no longer hides the eyes.
- **No flicker.** Depth is a choice of the key pose (`depth_l`, `depth_r`), held through the in-betweens as `back` and the look are, and
  settled along an animation's keys with hysteresis (`FolkDepth.settle`, in `FolkTreePose.table_keys`, `keys` and the follow path's
  `FolkTree._key_pose`): forward at `ENTER` (3), back only at `LEAVE` (1), so keys hovering on the line keep the order they had (a loop is
  settled twice round so its seam agrees). A pose without a choice (one pose, an emote's step) is decided alone at `MID` (2).
- Held energy stays off the face (`FolkHold.clear_of_face`, `FolkCompose.clear_of`; docs/folk/magic.md "Palm-up holds"), a staff stood
  through the body during a cast stands beside it (`FolkHold.beside_body`; docs/folk/weapons.md "Grounded staffs"), and a braid can hang
  over the far shoulder behind the body (`hair_spec.braid_side`; docs/folk/garb.md).

Measured by the layering audit (docs/folk/audit.md). Sample: `screenshots/tavern/r16-depth.gif` (`Util/folk_depth_capture.gd` then
`Util/folk_depth_gif.py`: the bearded wizards' off-hand energy, a staff cast, before and after; the braid on each shoulder).

## API

| | |
|---|---|
| `build(fig)` | the figure's tree (the dictionaries `UvFolk.prepare` takes) |
| `pose(p, sub = {})` | show a folk pose (folk.json frame keys: al, ar, ll, lr, lean, air, x, head, look, tilt, gaze, turn, hair, w, over, back ...) |
| `play(anim, fps)` / `play_frames(anim, n, fps)` | key poses with in-betweens, as many frames as the rate fits in the keys' time, or exactly n |
| `advance(dt)` | step by hand (the demo's capture) |
| `tilt_part(joint, Vector2i)` | a whole-pixel nudge on a joint, carried by what it holds, kept over every pose |
| `hold({turn, tilt, gaze ...})` | pose keys kept over every pose (a look) |
| `render()` | the tree as one cell image, exactly as the nodes show it |

Cell: 32 x 32 with its top-left at the node's origin, ground row y 30.

## Tilts without smooth rotation

Nothing rotates smoothly. A limb angle or a lean is a new drawing of that part, skinned the way the baked renderer skins it (whole rows
sheared along a steep bone, whole columns along a flat one), cached per pose. A head turn (-2..2) shifts the torso's texels and turns the face round the head
(docs/folk/facing.md: facing 2 + turn; the old head, with `FolkFacing.enabled` off, moved a pixel and at 2 hid the far eye); a head tilt (0..15) nudges the head a pixel (`UvFolk._tilt_offset`); `tilt_part` moves any
joint and its parts by whole pixels.

## In-betweens at whole-pixel steps

An animation is its key poses (`UvFolk.pose_of`: species, build response, wind, modifiers). `FolkTreePose.timeline(fig, anim, n)`
samples n frames across them: a frame that lands on a key is that key exactly. Between two keys (`FolkTreePose.inbetween`, rewritten
2026-12-27 after Jackson's "animations are somewhat jittery / moving briefly in directions they probably aren't meant to?"):

1. **Ease the numbers** (`eased`): limb angles the short way round (a forearm from -157 to 155 degrees turns 48 degrees; it used to
   turn 312 the other way, a limb flung briefly backwards), limb lengths, lean, hunch, the weapon's angle, x, air. This gives each joint
   its natural path (a swing's arc).
2. **Walk every joint** (`walk`): each joint's path (hips, belt, chest, neck, shoulders, elbows, wrists, the hands' middles, hips,
   knees, ankles, and the head with its look, tilt and turn offsets) sampled 48 times as pixels, each axis on its own, with the blips
   taken out (`_deblip`): a pixel left and come back to while the float never went half a pixel past that pixel's edge stays the pixel it
   was (a hip at rest that grazed the row above as its legs' angles eased; the old solve aimed each limb in angle space and the body's
   ground contact came out of those angles, so the hips and everything on them bobbed a pixel and back between keys that held them).
   An arc that truly rises and falls keeps its peak. The drawing at time t takes, on each axis, the pixel the path holds then.
3. **Draw the bones between the walked pixels** (`bones`: the pose's `at`, `at_neck`): every bone between its joints' pixels (each
   point kept as near its eased place as that pixel allows), the hips and skirt with the pelvis, the feet with the ankles, the hands
   from the wrists through their walked middles, the anchors (neck, hands, feet) to match. Nothing rounds on its own.

Drawings that are choices (look, eyes, turn, tilt, gaze, hair jostle, which arm is behind) hold a's until the next key; a key only b
has waits for b. A live effect (FolkFx) is laid on both keys before the in-between, so it walks with the rest, and its own steps walk
too: `set_fx(change, next, f)` (a doze at 4 steps a second draws 6 drawings a step, the head sinking a pixel at a time). A held look
(`hold`) over an in-between keeps the walked head where it walked.

`frames_at(fig, anim, fps)`: an 8-key walk at 16 fps plays 4 frames at 8 fps, 12 at 24 fps.

**Smoothness check** (`Util/folk_smooth.gd`, `FolkSmooth`; `Tests/folk_smooth_test.gd`; `godot --headless --path . -s
Util/folk_smooth_probe.gd [-- figure ... | anims=walk,cast | emotes]`): plays figures as units do (the timing track, 24 fps) and checks
every joint against its natural path, worked out on `UvFolk.bones` alone: reversals (an A -> B -> A blip), excess travel, leaps
bigger than the path moves, drift (a joint both keys hold moving), a joint against its parent, the head's layers apart from the head,
held stretches that change, loop seams. Over 14 figures' every animation and 13 emotes on three (13692 drawings): before 7407
reversals, 7345 drifts, 2398 excess, 235 head, 52 still, 84 leaps, 18 against, 7 seams; after 0 of each. Samples:
`Util/folk_smooth_capture.gd <dir>` then `python3 Util/folk_smooth_samples.py <before dir> <after dir>` (smooth-*.gif, smooth-onion.png).

## Parity

`Tests/folk_tree_test.gd`: every part skinned alone and merged is `UvFolk.skin` (all styles, idle, walk, run, attack, three bodies);
the tree composited is `UvFolk.frame` pixel for pixel for 8 figures (a-wanderer, b-wince, c-dwarf, d-species, d-materials, e-robe,
f-robe-short, t0-tavern) in idle, walk, run, attack, cast, hurt and defeated: 0 pixels differ. The demo's capture checks the Godot nodes
on screen against `render()`: 0 opaque pixels differ.

## In battle (now the default: docs/folk/runtime.md)

Every folk unit draws on the tree now (the project setting `gambeson/folk/live_tree` is on by default; its export `live_folk` forces it).
Its sprite plays a timing track (`FolkRuntime.clock`: nothing baked), and the tree draws in-betweens between the track's key frames by its
progress, at each animation's draw rate (docs/folk/runtime.md, "Draw rate": 8 by default, keys always drawn); live effects are pose changes on the tree (`set_fx`). What follows is how the tree follows the sprite; the
old wording "the baked SpriteFrames" now reads "the timing track" (off, the fallback, it is the baked frames again). `Unit._live_tree()` builds a `FolkTree` (a child of the unit's sprite, under its banner) from the dressed doll (what it wears,
its live wounds and wetness; rebuilt as the doll's signature changes) and calls `follow(sprite, UvFolk.tables(fig, held), PAD)`:

- The sprite stays the clock. It plays the baked SpriteFrames as before (every rule of `Unit.animate`, lead-ins, flourishes, fallbacks,
  `animation_finished`), with its own pixels hidden (`self_modulate.a = 0`). On `frame_changed` / `animation_changed` the tree poses the
  sub-frame that frame was baked from (`UvFolk.pose_of`), flips with the sprite and sits on its cell, so it shows the same pixels, not
  a frame late. While a live effect (`FolkFx`) draws over the sprite, the tree hides.
- **Isolated:** every part is a child of the tree itself, in the pose's draw order, z_index 0 (the joints still move and nudge; each part
  sits at its joint's whole-pixel nudge). The tree draws as one block where the unit sits, so overlapping units never interleave
  (y-sorted units stay y-sorted). Parts use the parent material (the unit's saturation shader and hit flash).
- `Tests/folk_wire_test.gd`: six figures (t0-tavern, both wizards, the sun cleric, both warlocks), idle and walk, both facings, composited
  through the nodes' transforms: 0 px differ from the baked frames, bar the baked frame's see-through holes under a tattered hem
  (HOOKS.md: the tree draws the shin there). The capture (`Util/folk_wire_capture.gd`) checks it on screen: 0 of 1024 pixels differ.

The tree also draws garb robes' skirt cloth now (`skirt_tex`, `skirt_len`, `skirt_w`), so the parity test covers the garb figures.

## Looks: the Tavern and the save

A doll (`UvDoll`) also holds `garb` (hat, robe, circlet configs over its figure's; `{}` takes one off), `hair_spec` and `beard_spec`
(made for its face), and a `beard` piece (slot beard rides the head like an anchored part). `to_dict` names every piece (its .tres, its
image, or a garb:// path held in memory) and keeps those fields, so a saved look comes back whole. A doll file or a scene's sub-resource
is its scene's (`UvDoll.own_look`): `Unit.to_dict` keeps only a look of the unit's own, so a roster entry never replaces the scene's doll.
The Tavern offers a Beard slot (generated beards and four made for the face), hair made for the face (five styles), and Hat and Robe
slots (every garb sample) with the garment's choices (kind, pattern, sleeves, length, hood, stole, symbol, belt, hem) and colours (cloth,
trim, pattern, belt; a wheel and a hex field), and the garb figures as presets. `Tests/tavern_test.gd`.

## Also on the tree now (docs/folk/runtime.md)

The off-hand item (its own layer on the near wrist, the fingers round its handle), magic energy (`energy@<joint>` overlays), any item in
either hand, attachments (`attach:<part>@<joint>`), part tags (`ptags@<joint>`), and the motion tags' smear and ghosts (sprites
`fast_motion`, `after_image_<n>`). `play()` takes any name a unit plays; `finished` fires at a one-shot's end (`repeat` loops it);
`render_fx()` adds the motion tags to `render()`.

## Not yet

- A material tag that clears a pixel cannot be shown by an overlay (none of the figures does).
