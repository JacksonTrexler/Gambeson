# Paperdoll

Composed humanoid sprites for Godot 4: small PNG parts in named slots, layered in a fixed order, animated by a pose rig. No dependencies; nothing in it knows of any game.

## Pieces

| Class | Is |
|---|---|
| `SpritePart` | one layer: `slot`, `texture` (its neutral pose, trimmed), `anchor` (where its top-left lands on the cell), `behind` (an accessory under everything), `title`, `ai`, optional hand-drawn `poses` |
| `ArmorSet` | defaults for `armor`, `legs`, `boots`, `gloves` and an optional `helmet` |
| `Paperdoll` | the figure: a `cell` size, an `armor_set`, a `head`, extra `parts` (a part for a slot beats the set's; accessories stack), `bare` slots left empty; `slots` and `rig` replace the humanoid z-order and pose offsets (a quadruped: tail, legs, body, head); `wearing(parts)` is a copy dressed in more parts |
| `PaperdollSprite` | an `AnimatedSprite2D` with a `doll`: composes the frames and plays `waiting` |

## Z-order, bottom to top

`behind` accessories, legs, boots, armor, gloves, head, helmet (or hair), accessories. Robes cover boots' tops, gloves lie over sleeves, a hood over the face, a staff over all.

## Poses

`Paperdoll.POSES` (neutral, left, right, idle1, idle2) and `STATES` (default, waiting, attacking, hit, investigating) match Gambeson's `Util/anim.py`. A part draws only its neutral pose: `Paperdoll.RIG` moves each slot by a few pixels per pose (the upper body leans, the feet stay, a cape trails). A part may give its own `poses` frame for any pose instead.

`doll.compose(pose)` is one pose as an `Image`; `doll.frames()` a `SpriteFrames` of every state. `Util/paperdoll.py bake` writes the poses as PNGs for a game that loads sprites by file.

## Use

1. Copy `addons/paperdoll/` into your project's `addons/` (enabling the plugin is optional: the classes are global).
2. Save `SpritePart`s (a texture, a slot, an anchor) and `ArmorSet`s as `.tres`; make a `Paperdoll` that wears one.
3. Add a `PaperdollSprite`, set its `doll`.

## Component figures (PrefabDoll)

`PrefabDoll` (a `Paperdoll`) is a figure of component parts on a body type's attach points (docs/sprite-components.md in Gambeson): `body`, `head`, `hair`, `helmet`, `torso`, `arm_l`, `arm_r`, `leg_l`, `leg_r`, `back`, `boots`, `gloves`, `weapon`, `offhand`, an `anim_set` (default: its weapon's class), and a `ramp_<material>` field per material in `ramps.json` (skin, cloth, metal, ...). Parts are placed from `PartData` tables (JSON, `res://Assets/parts/`: bodies, anims, weapons, ramps), posed frame by frame (arm poses, leg lifts, held weapon orientations by flip and transpose about the grip, all in `PartOps`), and recolored by swapping ramps tone for tone. A `SpritePart`'s facts (materials, hand points, seams, covers, class) are its `<texture>.json` sidecar. Enable the plugin and a PrefabDoll in the Inspector shows its frames live; `PaperdollSprite` runs in the editor. `wearing(parts)` dresses it with what a unit equips: a part for a slot it has replaces its own, and a part with no sidecar (the older kind) is ignored.
