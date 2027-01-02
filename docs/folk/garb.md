# Folk garb: wizard, cleric and warlock hats, hoods, circlets, robes

Jackson, 2026-12-25: "wizard hat with components/config: (brim width, trim coloring, pattern type/tags, tip length, tip flop) samples:
classic blue with yellow stars / yellow trim, same but slightly glowing pattern." "same pattern option for robes, robes have optional hood
component, sleeve length config, bottom length config, width config". "child components apply tags from parent". Later: "give clerics,
warlocks similar treatments", "robe and detail shading for pelvis components".

Python reference `Util/folk_garb.py`, Godot `addons/paperdoll/folk_garb.gd` (class `FolkGarb`): the same config gives the same pixels
(`Tests/folk_garb_test.gd`). Integer maths only (a 17-entry sine table for the hat's bend, `h3` hashes for pattern places), seeded.
Renderer hooks: `HOOKS.md` (skirt cloth, hat sway, garb:// parts, expand in prepare).

## Building a unit from garb
A figure spec says `"garb": {"hat": {..}, "robe": {..}}` (either may be left out). `expand(fig)` (in `prepare`) sets `helmet` to the hat
(or the raised hood), puts the robe last in `textures`, and each component's own tags into `material_tags` under its colour material.
A config with an `id` whose sample's sidecar holds the same config uses the sample file; any other config is made at run time: a cache
file in Python, a `garb://` part held in memory in Godot. Unset keys take the defaults below. Samples and the builder's choices:
`Assets/rigs/folk.d/30-garb.json` (`garb.hats`, `garb.robes`, `garb.circlets`, `patterns`, `sleeves`, `lengths`, `hoods`, `flop_dirs`,
`kinds`, `hood_styles`, `stoles`, `symbols`, `belt_styles`, `hems`, `mantles`, `horn_curls`; `FolkGarb.samples(kind)`). The overlay's
`garb.keys` adds keys to the shared tables' hat and robe defaults (Assets/rigs/tables/folk.json) and holds the circlet's; its
`garb.glyphs` the holy symbols (sun, cross, circle; big and small), the eldritch eye and runes ("#" light, "+" base, "o" shadow, "-" deep).
Both runtimes read it directly. A figure's helmet: the hat, else a raised hood, else the circlet.

## Hat (`FolkGarb.HAT`)
| key | default | what |
|---|---|---|
| brim | 11 | brim width in pixels: its bottom row, always the widest lowest row, so `seat_helm` puts it 1 above the eyes and cuts the head above it |
| droop | 1 | the brim's ends hang a row lower |
| crown | 7 | the cone's base width |
| tip | 8 | the cone's height in rows over the brim |
| flop, flop_dir | 2, back | how far the tip bends toward screen left (back) or right: 0 straight, 1-3 bent back, 4 flopped over (a round crown, the tip dropping), 5-7 curled down behind. The cone is whole rows narrowing evenly to three pixels; the tip over them is drawn by hand per flop (`garb.glyphs.tips`), always a one-pixel point |
| room | 8 | the most rows over the brim (the 32 px cell at pad 0, with the walk's and run's bob): a taller tip curls instead of clipping, each row over adding a flop (`tip_of`) |
| color, trim, pattern_color | blue, gold, yellow | "#rrggbb" (a dye ramp) or a ramps.json ramp ("crimson", "trim:bronze") |
| trim_rows | 1 | the band over the brim |
| pattern, density, seed | stars, 3, 1 | none, stars (one plus star, single stars), sigils (3x3 marks), stripes (every 3rd row), moons (crescents) |
| tags, trim_tags, pattern_tags | [] | the hat's tags (its sidecar), each component's own on top (inherit) |
| kind | wizard | wizard (the cone), mitre, cap (below) |
| orphrey, lappets | 1, 0 | a mitre's trim stripe up its middle; its two ribbons hanging behind, rows long |

Patterns (hat and robe): none, stars, sigils, stripes, moons, and sun, cross, circle (holy symbols: one big where it fits, the rest
small), eyes (eldritch: an eye with a deep pupil), runes (3x4 marks), mail (rings: a light dot every 4th place, rows staggered).

**Mitre** (kind mitre): a band `trim_rows` high as wide as `brim`, straight sides to two fifths of `tip`, then an ogive to a point (the
half width falls as 1 - t^2: round shoulders, a pointed top), the orphrey, the pattern's holy symbol centred on its front (big if it fits,
else small), lappets under the band at the back. **Cap** (kind cap): a skullcap or coif cap, a dome `tip` rows over the band, an integer
ellipse. For both the band is the widest lowest row (seat_helm), the top row always narrower than the next (`_rounded` drops a flat top),
and the tip never swings (no sway drawings). Samples: `gen-hat-mitre-white-gold` (white, gold band and orphrey, a glowing sun),
`gen-hat-cap-steel` (mail rings, metallic), `gen-hat-cap-linen`.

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
| color, trim, pattern, ... | as the hat | the front opening and collar in trim, a fold down the back, a hem band; stars/moons scattered on the skirt and a few on the body; sigils: one big mark (`garb.glyphs.big_sigils`, one per robe, seeded, no light tone) either side of the front opening, six columns apart, on the rows a long robe always shows; runes and holy symbols a band above the hem; stripes vertical |
| tags, trim_tags, pattern_tags, hood_tags, belt_tags | ["fabric"], [] ... | inherited as the hat's |
| folds | 3 | cloth detail: 1 a crease behind the opening, 2 one in front too, 3 a third opening toward the hem with a light beside it; 1+ also shades the row over the hem band |
| hood_style, hood_depth, hood_peak | plain, 1, 0 | the raised hood: plain; coif (snug mail rings, a collar under the chin, no drape); cowl (two pixels out, a lip of hood_depth over the brow with the brow row, at 2 the cheek by the rim too, in deep shadow; a drape that wraps the neck); hood_peak rows of point at the back of the crown |
| horns, horn_color, horn_curl, horn_tags | 0, bone, back | horns through a raised hood (`horn` material, its own component) |
| stole, stole_color, stole_tags | none | stole (two bands from the collar down the front and the skirt, a fringe at their foot) or tabard (a panel over chest, hips and skirt, back edge lit, front shadowed, a dark foot) |
| symbol, symbol_color, symbol_tags | none | sun, cross, circle, eye: the small glyph on the chest (`symbol` material) |
| belt_style | sash | cord: a twisted cord (strands lit every other texel), a knot in front, its end down the skirt to a tassel |
| hem | plain | tattered: the hem torn in stepped notches (`tatters`: runs of two or three columns, each a row deeper or shallower, 0 to 2), the torn edge in shadow, no hem band. The torn texels stay in the cloth in its deepest tone, so nothing shows through; with HOOKS.md's skirt hook the skirt leaves them out (`skirt_cut`) and a hem-row pixel left with nothing above it goes too, so the notches cut the outline and the legs behind (the robe's deep tone) or the ground show: no holes, no lone pixels |
| mantle, mantle_color, mantle_tags | none | near or far: a drape over that shoulder (the upper arm and a diagonal across the chest), torn along its lower edge |

Cloth detail on every robe: the hip row under the belt in shadow (the cloth gathered), the folds above, a shadow over the hem band and the
band's last row a tone darker, so a robe reads as cloth at 1x. The skirt's marks go round the stole, tabard and cord.

The skirt cloth (16x12, `gen-hat-robe-<name>-skirt-ai.png` for samples, `skirt_tex` in the robe's sidecar) is read by whole pixels from
the hem up and from the skirt's middle out (hook), so the hem stays at the bottom and marks don't slide as the legs move.

## Circlet (`FolkGarb.CIRCLET`, garb `"circlet"`)
A band round the brow fitted to the figure's head (a helmet-slot part with a joint, covers none: the hair shows): the row two over the
eyes across the head and a pixel out either side, lit at its back end, shadowed at its front, a glint two in; a gem a pixel in from the
front with its setting a row up; horns (two: the near one a column in front of the eye, the far one three back and a tone darker, drawn
first; 2 wide for their lower half, curling back or up, every row joined). Keys: color (gold), gem ("" none), horns (length), horn_color,
horn_curl, tags (["metallic"]), gem_tags, horn_tags (["-metallic"]). Samples: `gen-hat-circlet-gold-ruby`, `gen-hat-circlet-iron-horned`.

## Tag inheritance
`inherit(parent, own)`: the garment's tags, then the component's ("-x" takes x away, "x=arg" replaces x). The sidecar keeps the
garment's tags (`material_tags`, on all its pixels) and each component's resolved list (`components`). `expand` puts the component's own
tags on its colour material in the figure's `material_tags` (e.g. `hat_pattern: ["radiating=#ffe680"]`), so folk_materials gives each
pixel the garment's and the component's. A raised hood's sidecar carries the robe's tags plus its own.

## Samples
- Hats: `gen-hat-classic-blue` (blue, yellow stars, yellow trim), `gen-hat-classic-blue-glow` (the same, stars radiating), `gen-hat-fire`
  (red, glowing orange sigils; tip 9 curls one flop more), `gen-hat-gray-tall` (gray, moons, tip 11: curled down behind).
- Robes: `gen-robe-classic-blue` (long sleeves, ankle, stars, cowl, belt), `gen-robe-hooded` (raised hood `gen-hat-hood-hooded`, short
  sleeves, shin, stripes), `gen-robe-short` (no sleeves, knee, moons), `gen-robe-fire` (two big flame sigils, a soft glow: `radiating=#b8482a`), `gen-robe-gray`.
- Cleric and warlock robes: `gen-robe-cleric-white` (alb: white, narrow, long; a gold stole, a glowing sun on the chest, a cord belt),
  `gen-robe-cleric-battle` (slate, short sleeves, shin; a tabard with a red cross; a mail coif `gen-hat-hood-cleric-battle`),
  `gen-robe-cleric-hooded` (cream, a plain raised hood, cord belt, circles), `gen-robe-warlock-violet` (deep violet, glowing eyes, a
  cowl with a peak `gen-hat-hood-warlock-violet`, a tattered hem, a near mantle), `gen-robe-warlock-horned` (black, crimson runes, a
  cowl down, a far mantle, tattered). The sample hoods and circlets are fitted to the heads `garb.sample_heads` names.
- Effect tags: the clerics' holy parts carry `radiant`, the warlocks' `shadow` / `arcane` (magic effect tags from another branch: they
  draw once it is merged; `radiating` draws now).
- Figures: `j-cleric-sun-ai` (mitre, alb and stole, white hair and short beard made on the spot by hair_spec/beard_spec, staff, element
  holy), `j-cleric-battle-ai` (coif, tabard, short beard, warhammer as a mace), `k-warlock-violet-ai` (pale, deep cowl, staff, shadow),
  `k-warlock-horned-ai` (pale, long black hair, iron circlet with horns and a glowing gem, curse). Built only from components and tags.
- Figures: `g-wizard-gray-ai` (classic blue hat and robe, gray hair and beard, element arcane, tag wizard), `h-wizard-fire-ai` (fire hat and robe, brunette, element fire, tag wizard: its casts burn). Their
  `_want` names the generated hair/beard heads (gen-hair-wizard-gray, gen-beard-wizard-gray, gen-hair-brunette-wild) they switch to when
  those exist (`python3 Util/folk_garb.py figures`); for now they wear the dwarf-beard head dyed gray and the brown-hair head.

`python3 Util/folk_garb.py samples | figures | shots | shots2` (review images: /mnt/project-files/screenshots/tavern/garb-*.png; the
clerics' and warlocks' garb2-*.png at 8x through idle, walk, staff_attack and a cast, and a GIF per figure).

## Hat and hair ??

Jackson, 2026-12-29: "for fire wizard lets experiment with hat + hairstyle". Under a seated hat the head, hair and eyes stop at the brim
(as before); now, on the live tree with its own head (FolkFacing on; the old head keeps the baked frames' pixels) (`FolkHair.under_hat`, the cut's hook in `FolkTreePose.cut`):

- The hair behind the body (`hair_back`) is cut at the brim too, so a curtain never shows over the hat.
- The crown's hair the hat presses down folds under the brim at the back of the head: a pixel within `push` rows over the brim is
  mirrored under it, behind the eyes' back column (never on the face), where there is no hair yet. `push` (`hair_spec.under_hat`, else
  by style: wild, curly, coily 3; others 2); full hair (3) also bulges a pixel out at the back on the two rows under the brim's drooping
  ends. Nothing is ever drawn over the brim or past its ends on the brim's row (`Tests/folk_staff_test.gd`).
- `hair_spec.braid` (rows; 1 for 7): a two-pixel plait, its strands crossing every row, tied off with a dark band and a tuft
  (`FolkHair.braid_px`). `hair_spec.braid_side` (2026-12-29): `near` (the default) from the hair's back edge over the near shoulder and
  down the chest, over the body and under the head; `far` from behind the far ear, hugging the body's far outline a column at a time,
  drawn behind the body (under the hips, torso, neck and robe, over the back hair and the arm behind), so it shows beside the neck and past
  the far shoulder. Square on (facing 0) a far braid drapes over the body like a near one. Tavern/SoulOps: not yet a picker (a figure key).
- The fire wizard experiments (`python3 Util/folk_staff.py wizards`: `Assets/uv/folk/runtime/u-firewizard-*-ai.json`, Tavern presets),
  all with the fire robe and the gnarled crescent staff: cone-wild (the classic cone, wild hair pushed out under the brim), wide-long (a
  14 px drooping brim, gold trim, long hair falling from under it), tall-curls (a tall straight tip, a double gold band, curls at the sides),
  flop-braid (a flopped crown, a straw braid), curl-beard (the tip curled down behind, stars, a flowing white beard), hood (a raised cowl, a
  short beard), circlet (gold and ruby, long parted hair), bare (wild ginger hair, stubble). Sample: `screenshots/tavern/r15-firewizard.png`
  (idle, walk, and the cast with the fireball in the crescent).

## Round 24 ??

Ground items and support, the stab, pole swing, throw and chant, worn robes and witch hats, the reactive trim, the ponytail and the
Lancin, Wearg, Coven and witch units: docs/folk/support.md.
