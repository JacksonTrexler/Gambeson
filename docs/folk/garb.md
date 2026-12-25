# Folk garb: wizard hats, robes, hoods

Jackson, 2026-12-25: "wizard hat with components/config: (brim width, trim coloring, pattern type/tags, tip length, tip flop) samples:
classic blue with yellow stars / yellow trim, same but slightly glowing pattern." "same pattern option for robes, robes have optional hood
component, sleeve length config, bottom length config, width config". "child components apply tags from parent".

Python reference `Util/folk_garb.py`, Godot `addons/paperdoll/folk_garb.gd` (class `FolkGarb`): the same config gives the same pixels
(`Tests/folk_garb_test.gd`). Integer maths only (a 17-entry sine table for the hat's bend, `h3` hashes for pattern places), seeded.
Renderer hooks: `HOOKS.md` (skirt cloth, hat sway, garb:// parts, expand in prepare).

## Building a unit from garb
A figure spec says `"garb": {"hat": {..}, "robe": {..}}` (either may be left out). `expand(fig)` (in `prepare`) sets `helmet` to the hat
(or the raised hood), puts the robe last in `textures`, and each component's own tags into `material_tags` under its colour material.
A config with an `id` whose sample's sidecar holds the same config uses the sample file; any other config is made at run time: a cache
file in Python, a `garb://` part held in memory in Godot. Unset keys take the defaults below. Samples and the builder's choices:
`Assets/rigs/folk.d/30-garb.json` (`garb.hats`, `garb.robes`, `patterns`, `sleeves`, `lengths`, `hoods`, `flop_dirs`; `FolkGarb.samples(kind)`).

## Hat (`FolkGarb.HAT`)
| key | default | what |
|---|---|---|
| brim | 11 | brim width in pixels: its bottom row, always the widest lowest row, so `seat_helm` puts it 1 above the eyes and cuts the head above it |
| droop | 1 | the brim's ends hang a row lower |
| crown | 7 | the cone's base width |
| tip | 8 | the cone's height (keep it 9 or less on a medium body: the frame is 32 px) |
| flop, flop_dir | 2, back | the tip bends flop x 22.5 degrees toward screen left (back) or right over its upper three fifths: a round bend to a one-pixel tip (0 to 4 read best) |
| color, trim, pattern_color | blue, gold, yellow | "#rrggbb" (a dye ramp) or a ramps.json ramp ("crimson", "trim:bronze") |
| trim_rows | 1 | the band over the brim |
| pattern, density, seed | stars, 3, 1 | none, stars (one plus star, single stars), sigils (3x3 marks), stripes (every 3rd row), moons (crescents) |
| tags, trim_tags, pattern_tags | [] | the hat's tags (its sidecar), each component's own on top (inherit) |

Shading: lit from the upper left (left edge light, right edge and undersides shadow), trim band the same, brim top lit, its front edge in
shadow. Materials `hat`, `hat_trim`, `hat_pattern` (a hat's tones are 2 off in red from a robe's of the same colour, because
folk_materials tells a pixel's material by its colour figure-wide). covers: none (hair below the brim shows). With the sway hook the tip
swings a step against the motion; the pattern holds still.

## Robe (`FolkGarb.ROBE`)
| key | default | what |
|---|---|---|
| sleeves | long | none (the shirt shows), short (upper arms, trimmed hem), long (to the wrists, trimmed cuffs) |
| length | ankle | knee (skirt "short"), shin (hook: halfway down the shins), ankle ("long"); the legs' texels it covers follow it |
| width | 1 | the skirt's flare: pixels wider at the hem (hook) |
| hood, hood_color | none | down: a cowl over the shoulders; up: a part over the head that frames the face (helmet slot, with a joint, covers hair; fitted to the figure's head; used when there is no hat) |
| belt | "" | a sash colour on the belt row |
| color, trim, pattern, ... | as the hat | the front opening and collar in trim, a fold down the back, a hem band; stars/moons scattered on the skirt and a few on the body; sigils a band above the hem; stripes vertical |
| tags, trim_tags, pattern_tags, hood_tags, belt_tags | ["fabric"], [] ... | inherited as the hat's |

The skirt cloth (16x12, `gen-hat-robe-<name>-skirt-ai.png` for samples, `skirt_tex` in the robe's sidecar) is read by whole pixels from
the hem up and from the skirt's middle out (hook), so the hem stays at the bottom and marks don't slide as the legs move.

## Tag inheritance
`inherit(parent, own)`: the garment's tags, then the component's ("-x" takes x away, "x=arg" replaces x). The sidecar keeps the
garment's tags (`material_tags`, on all its pixels) and each component's resolved list (`components`). `expand` puts the component's own
tags on its colour material in the figure's `material_tags` (e.g. `hat_pattern: ["radiating=#ffe680"]`), so folk_materials gives each
pixel the garment's and the component's. A raised hood's sidecar carries the robe's tags plus its own.

## Samples
- Hats: `gen-hat-classic-blue` (blue, yellow stars, yellow trim), `gen-hat-classic-blue-glow` (the same, stars radiating), `gen-hat-fire`
  (red, glowing orange sigils), `gen-hat-gray-tall` (gray, moons, a big flop).
- Robes: `gen-robe-classic-blue` (long sleeves, ankle, stars, cowl, belt), `gen-robe-hooded` (raised hood `gen-hat-hood-hooded`, short
  sleeves, shin, stripes), `gen-robe-short` (no sleeves, knee, moons), `gen-robe-fire` (sigil band glowing), `gen-robe-gray`.
- Figures: `g-wizard-gray-ai` (classic blue hat and robe, gray hair and beard), `h-wizard-fire-ai` (fire hat and robe, brunette). Their
  `_want` names the generated hair/beard heads (gen-hair-wizard-gray, gen-beard-wizard-gray, gen-hair-brunette-wild) they switch to when
  those exist (`python3 Util/folk_garb.py figures`); for now they wear the dwarf-beard head dyed gray and the brown-hair head.

`python3 Util/folk_garb.py samples | figures | shots` (review images: /mnt/project-files/screenshots/tavern/garb-*.png).
