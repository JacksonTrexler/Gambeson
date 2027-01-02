# Folk material tags

What a part is made of changes how its pixels look and move, subtly. Python reference `Util/folk_materials.py`, Godot
`addons/paperdoll/folk_materials.gd` (class `FolkMaterials`): the same pixels (`Tests/folk_test.gd` checks the tagged figure
`Assets/uv/folk/figures/d-materials-ai.json` against its Python strip). Untagged figures draw exactly as before.

## Where tags come from
- A sidecar (piece, head, hair, helmet, weapon): `"material_tags": ["metallic"]` applies to the pixels that part draws.
- A figure spec: `"material_tags": {key: [tag]}`. A key is a slot (`boots`, `shirt`, `over`, ...: the piece's `slot`), a part
  (`head`, `hair`, `helmet`, `eyes`, `weapon`), a colour material (`armor`, `hair`, `boots`, ...: matched by the pixel's recoloured
  tone) or `*` (everything). Order: sidecar, `*`, slot/part, material; a tag `-x` takes `x` away; `dripping=#rrggbb` drips that colour.
- `UvDoll.material_tags` (exported, saved by `to_dict`/`from_dict`, part of `spec()` and `signature()`) adds to the spec's, key by key.
  `UvDoll.tagged(more)` is a copy with more tags (live wounds).
- Settings: `folk.json` `materials`: `tags` (name -> title, kind), `fabric` {stretch, max}, `speed` (animation -> pixels a frame,
  + toward screen right; a pose's `vel` overrides), `drip` {dripping, bleeding colours, drops}.

## Tags
| tag | what it does |
|---|---|
| fabric | each row's back edge trails behind the motion (walking right it trails left), lower rows further: `stretch x speed x depth`, up to `max`, but never more than a pixel past the row above (a clean stair: no one-row sliver under a torn hem or a flare); over empty pixels and the trunk/legs behind (never arms, head, weapon), in its darker tone |
| rigid | hair jostles a degree less; fabric trails half |
| bouncy | hair a degree more, and jostles on landing (gravity low: up) and lifting (high: down) frames that have none; fabric x1.5 |
| flowing | hair lifts and trails a degree more, sags (down) a degree less; fabric x1.5 and max +1 |
| metallic | one glint (half toward white) on the part's upper edge, slid along it by lean, turn and tilt, a softer one below-behind |
| dirty | about one texel in six grimier (darker, browner), fixed to the part's texels |
| clean | a speck 24+ luma darker than its 3-4 clean neighbours eased halfway to them |
| drained | colour 60% toward its grey |
| soaked | wet 2x2-texel splotches darker (x3/4), the rest slightly (x7/8) |
| damp | half the splotches slightly darker (drying) |
| dripping / bleeding | `drops` beads run down one of the part's own texel columns frame by frame (half-blended); half the drops then fall off the bottom (2 px a frame). Water / blood colours from `drip` |

## Magic effects ??

Eight tags for magic types (Jackson, 2026-12-25: "new tags for sparking, crackling ember effects, cackling lightning etc. for
different magic types"), drawn last by `fx()` (both runtimes) on and beside the tagged part, a few whole pixels at a time, seeded by the
part and moved by the frame (a pose's `tick`, else the frame index). Titles, tones and strengths: `Assets/rigs/folk.d/55-effects.json`
(`materials.tags`, kind `magic`; `materials.effects`). Each takes a colour (`embers=#40a0ff`: bright, main and dim tones made from it).
Specks only spawn where they land on empty pixels, so they leave the silhouette rather than speckle the body.

| tag | what it does |
|---|---|
| sparking | 1-2 sparks a frame pop off the edge for one frame (a pixel out, one in four a 2-px streak); the edge pixel flickers |
| embers | specks rise off its top over three frames (yellow, orange, red), drifting at the last; a warm light beside it that flickers |
| lightning | every other frame or so a jagged 2-4 px bolt crackles out of one edge point and along it (white core, pale blue), with a flash on what's beside it; between bolts a crackle on the edge |
| frost | a rime creeping round its edge and back over 8 frames, a pale glint every other pair of frames, a faint cold light |
| radiant | a soft gold light on it and beside it (as radiating), two motes rising slowly above it |
| shadow | it and what's beside it darkened a little, dark wisps drifting down off its bottom |
| arcane | runes of 2-3 pixels blink violet on it (bright a frame, fading the next), a faint violet light |
| venom | a green bead runs down one of its columns and drips off, a mote rising now and then, a faint green light |

Two keys pick pixels rather than parts: `hands` (the body's hand texels, whoever drew them; each hand is its own group) and
`weapon_head` (the held weapon's pixels within `materials.weapon_head` px of its far end from the gripping hand: a staff's head).
`{"weapon_head": ["embers"], "hands": ["lightning"]}`. Any other key works too (`robe_pattern`, `eyes`, `weapon`, a slot...).

A cast turns them on by itself: `compose.fx` (50-magic.json, docs/folk/magic.md) maps each element to its tags for the casting hand or
staff head while it gathers, charges and peaks.

Noise comes from `h3(a, b, c)` of the owning part, its texel (body) or neck-relative place (head layers) and, for drips, the frame
index (`sub.k`, or a pose's `tick`). Never random.

## How it hooks in
`frame()` (both runtimes) records the owner of every pixel only when the figure has tags (`owners()` returns null otherwise):
body pixels `(texture index, u, v)`, head 100, hair 101, helmet 102, eyes 103, weapon 104. Hair jostles go through `hair_of()`.
`apply()` runs before the gleam. `compose()` and `FolkBody.image()` pass `{"a": anim, "k": frame}` as the sub-frame so fabric
knows the speed and drips the frame.

## Run time (Godot)
- `Unit.wound(part = &"skin", seconds = 8.0)`: that key bleeds for a while.
- `Unit.wet(slot = &"boots", seconds = 20.0)`: soaked for 60% of the time, then damp, then dry.
- `Unit.live_tags()`, `Unit.material_fx` (key -> {tag: seconds left}), `Unit.age_materials(dt)` (a `MaterialClock` Timer calls it
  each second). `DollLook.dressed()` lays the live tags on a copy of the doll; frames are re-dressed (`_dress`) when tags come or go.
- A blow of a quarter of the unit's max HP or more (`_winced`) wounds its skin for 6 s. Re-dressing costs about 0.2 s the first time a
  tag set is seen (cached by signature after).

## Bioforge
Animate tab, left column: **Materials** picker (a key: `*`, slots, parts, colour materials) and a box per tag; ticking tags the
previewed body (`Bioforge.tag_material(key, tag, on)`).

## Tests
`Tests/folk_materials_test.gd` (`-- folk_materials`): each effect tag stays on and beside the staff's head, shows a few pixels at a
time, moves and repeats; a colour and the hands key; untagged unchanged; each look tag changes only the boots' pixels, subtly; `-x`
removes; the glint moves with tilt; drips move and fall off; rigid/bouncy/flowing degrees; fabric trails opposite motion (and
further/less with flowing/rigid, not when still); doll tags save, sign and show; unit wound and wet dry out; Bioforge boxes.

## Round 24 ??

Ground items and support, the stab, pole swing, throw and chant, worn robes and witch hats, the reactive trim, the ponytail and the
Lancin, Wearg, Coven and witch units: docs/folk/support.md.
