# Folk lower armour: fauld, tassets, mail and gambeson skirts, war-belt, tabard tail, sword frog ??

Jackson, 2026-12-25: "more detail / components on pelvis / lower armor components", "robe and detail shading for pelvis components",
and the part tree: "torso is connected to pelvis (lower torso, belt if present, continuation of armor *or* continuation of legs)".

Python `Util/folk_armor.py` (the pieces drawn from hand-written pixel grids, composition, figures, samples, check), Godot
`addons/paperdoll/folk_armor.gd` (class `FolkArmor`: the same composition), `Tests/folk_armor_test.gd`, catalogue
`Assets/rigs/folk.d/70-armor.json`. Renderer hook: `HOOKS.md` (skirt_of reads a sidecar's `skirt_cut`).

## Why skirt cloths
The hips are 2 texel rows drawn over 2 or 3 pixel rows, and which row doubles changes from frame to frame, so a lame line on the hips
texels would flicker between 1 and 2 pixels thick. Everything that hangs below the belt is therefore drawn on a **skirt cloth**
(16 x 12; `skin` reads it by whole rows up from the hem and columns out from the middle, so nothing slides or doubles). A cloth's
transparent bottom texels are its **cut** (sidecar `skirt_cut`: per column, rows left out from the hem up): a fauld stops above the
knee, so the knee cop of the cuisses or leg plate still shows; a tabard tail is a panel down the middle with the legs showing either
side. The belt row and the hips texels are drawn too: the belt row carries buckles and rivets; the hips texels are what shows through a
cut (the dark gap between the tassets) and what an overlay shows when it is worn without a skirt.

Rows by body (short skirt, idle): small, stout and medium show cloth rows 7-11 (11 is the hem), tall and large 6-11; a run may drop the
top row. So the rows under the belt are drawn the same for a row or two up.

## Pieces (Assets/uv/pieces/folk/<name>-ai.png, cloth Assets/uv/parts/folk/armor-<name>-cloth-ai.png)
| piece | kind | materials, tags | what |
|---|---|---|---|
| fauld | base (slot accessory) | armor, armor3; metallic | the waist lame on the belt row, lit, two gilt rivets (texels 7 and 10, which every body shows); a dark line; the second lame's lit top row and its body; cut 2 rows (above the knee) |
| tasset-plates | overlay (legs) | armor; metallic | two plates over the thighs, lit along their tops, a dark gap between (cloth column 7), the back plate's edge by the gap in shadow |
| mail-skirt | base (legs) | armor; metallic | a fine checker of the two middle tones (as the mail shirt), the hem row a tone darker; to the knee |
| gambeson-skirt | base (legs) | armor2; fabric | quilted: stitch lines at columns 5 and 10 and every fourth row (the row under the belt is one: its shadow), each quilt's top-left lit, a darker hem; cut 1 row |
| tabard-tail | base (over) | tabard, armor3; fabric | a panel four wide between the legs: back edge lit, front edge shadowed, a gilt band over a dark foot; the sides cut away |
| war-belt | overlay (accessory) | accessory, armor3 | a broad belt with a brass buckle at texel 8 (every body shows it); a pouch on the front hip (lit side, shadowed side, a brass stud, a dark bottom) |
| sword-frog | overlay (accessory) | accessory, armor3 | a frog strap on the back hip, the scabbard down the skirt's back edge to a brass chape at the hem |

`tabard` is a cloth material of its own (red by default; a figure's `ramps: {"tabard": "#rrggbb"}` dyes it), so a tabard and a gambeson
(armor2) colour apart. Light comes from the upper left; the renderer darkens the trunk's and skirt's edge columns and casts the faint
line under the skirt onto the legs, so the pieces leave those out. Each base cloth is whole above its cut (`holes()`).

## Composition
A base is a skirt of its own (`"skirt": "short"`, `skirt_tex`, `skirt_cut`); an overlay has a cloth but no skirt, so wearing a war-belt
over a robe never takes the robe's skirt away (the renderer dresses only the last skirt piece). `compose(layers)` (both runtimes, the same
pixels) stacks pieces, bottom first in the catalogue's `order`: texels and cloths laid over each other, the cut from the stacked cloth,
materials joined, each layer's `material_tags` on the colour materials it declares (`component_tags`: the mail glints, the tabard
trails). `FolkArmor.held(layers)` keeps the result in memory as a `garb://` part (FolkGarb's store) for a runtime builder; Python saves
it as `gen-lower-<name>-ai` (`save_composite`).

## Figures (Assets/uv/folk/figures/m-armor-*-ai.json)
- `m-armor-knight-ai`: cuirass, arm and leg plate, gauntlets, great helm, sword; fauld + tasset plates (`gen-lower-knight`).
- `m-armor-sergeant-ai`: mail shirt, leather gloves, kettle helm, axe, heavy style; mail skirt + war-belt + sword frog.
- `m-armor-footman-ai`: gambeson and belt, warhammer, nimble style; gambeson skirt + tabard tail.
Each names its layers in `armor.lower`; `python3 Util/folk_armor.py figures` composes them and writes the strip.

## Samples
`python3 Util/folk_armor.py shots`: `/mnt/project-files/screenshots/tavern/armor-pieces.png` (rows: fauld, tasset plates alone and over a
mail skirt, mail skirt, gambeson skirt, tabard tail, war-belt alone and over mail, sword frog alone and over mail; columns idle, walk
contact, passing, contact, run, flight), `armor-<figure>.png` (idle, walk, run, attack at 8x) and `armor-<figure>.gif`.

## Tests
`Tests/folk_armor_test.gd`: each piece's cloth, cut, tones and tags; composites the same as Python's; a held composite dresses as the
saved one; nothing goes see-through (every body pixel a bare figure shows is still opaque); the figures dressed as `Util/folk.py` does;
the catalogue. `python3 Util/folk_armor.py check` (pieces are their grids, composites up to date, no see-through skirt pixel on any
body or steady frame).

## Not yet
- Tassets hang with the skirt, not with each thigh: they splay as the skirt widens in a stride but don't swing apart per leg.
- An overlay worn with a robe but not composed hides its cloth under the robe (only its belt row and hips texels show).
- Only short skirts: a long mail hauberk skirt would take `skirt: long` and a 12-row cloth the same way.
