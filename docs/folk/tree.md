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

Each joint is a `Node2D` at a whole pixel; each part a `Sprite2D` (nearest filter, integer offset) on its joint. Draw order is each
sprite's `z_index`, set per pose as `UvFolk.frame` draws: back hair strands, the weapon (unless held over), the far arm (folk.json
`back`), legs, hips, skirt, belt, torso back, neck, torso front (collar), the near arm, the head's layers, then a weapon held over and
the hands gripping it. The shoulder and knee are joints (pivots) with no drawing of their own; the shoulder's roundness is the upper
arm's (body `shoulder_round`).

Shading (torso edge columns, each part's faint line on the part beneath, the chin's shadow) and material tags are overlays
(`<part>:shade`, `chin_shadow`, `materials@<joint>`) on the part they darken or change, so they move with it.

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
sheared along a steep bone, whole columns along a flat one), cached per pose. A head turn (-2..2) shifts the torso's texels, moves the
head a pixel and at 2 hides the far eye; a head tilt (0..15) nudges the head a pixel (`UvFolk._tilt_offset`); `tilt_part` moves any
joint and its parts by whole pixels.

## In-betweens at whole-pixel steps

An animation is its key poses (`UvFolk.pose_of`: species, build response, wind, modifiers). `FolkTreePose.timeline(fig, anim, n)`
samples n frames across them: a frame that lands on a key is that key exactly; between two keys, each elbow, wrist, knee and ankle walks
the whole-pixel path from its place in one key to the next (relative to the joint above), and the bone points at that pixel, so a limb
steps a pixel at a time and never wobbles back. Lean and the weapon angle ease, `x` and `air` round to pixels, and drawings that are
choices (look, eyes, turn, tilt, gaze, hair jostle, which arm is behind) hold until the next key. `frames_at(fig, anim, fps)`: an 8-key
walk at 16 fps plays 4 frames at 8 fps, 12 at 24 fps.

## Parity

`Tests/folk_tree_test.gd`: every part skinned alone and merged is `UvFolk.skin` (all styles, idle, walk, run, attack, three bodies);
the tree composited is `UvFolk.frame` pixel for pixel for 8 figures (a-wanderer, b-wince, c-dwarf, d-species, d-materials, e-robe,
f-robe-short, t0-tavern) in idle, walk, run, attack, cast, hurt and defeated: 0 pixels differ. The demo's capture checks the Godot nodes
on screen against `render()`: 0 opaque pixels differ.

## Not yet

- A material tag that clears a pixel cannot be shown by an overlay (none of the figures does).
- In-betweens are for the tree only; `UvFolk.frames` (the SpriteFrames units play) still bakes key frames.
- z_index is relative to the tree, so two trees that overlap interleave their parts; give each tree its own z_index band (or a `CanvasGroup`, untested) or keep them apart.
- Units in battle still use the baked `SpriteFrames`; swapping `Unit` onto `FolkTree` is a follow-up.
