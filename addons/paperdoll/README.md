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
