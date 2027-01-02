# Folk looks from parameters: hair, face details, the cowboy hat, plate colours ??

Jackson, 2027-01-01: "would like to see samples with more unit variation / parametized options etc. / hair with longer / more
components based on parameters / use remaining week budgets to refine, create and expand hair, accessory, details, and armor options /
long curly dark brown hair that frames the face / mustache / freckles / short - medium beard / lipstick / eyeshadow / cowboy hat /
monocle / long wavy hair (curls / curl tightness tags or config? / bald / very short hair options. / armor for high fantasy: paladins /
heavy plate knights in blue silver, white gold palettes".

Nothing here is drawn by hand: every part is made from its parameters (hair.md, face.md, garb.md), so any unit can mix them.

## Hair parameters (`hair_spec`, FolkHair and Util/folk_hair.py, pixel for pixel)

| key | values | what |
|---|---|---|
| `style` | straight, long, **wavy**, curly, coily, wild, **crop**, **buzz**, **bald** | wavy: long hair whose curtain swings two columns and back every `wave_len` (3) rows; crop: short with no volume and a high hairline; buzz: the dome pressed to the scalp, its outline shaded and the scalp stippled; bald: no hair at all |
| `length` | short 0, **chin 1**, shoulder 3, **mid 5**, long 8, **waist 11**, or a number of rows (0..12) | rows the loose hair hangs past the jaw (curly strands too) |
| `curl` | loose, medium, tight, or 0..100 | a curly or coily style's curl size (`seg_len` 4, 3, 2); a spec's own `seg_len` wins |
| `frame` | 0, 1, 2 | locks that frame the face: one past the face's front edge (behind it) from the top of the face, one over the near cheek (in front) from two rows under the eyes, both down to the hair's length; `2` makes straight locks two columns wide. On curly hair they are chains of curls, over the cheek 3 px at most so the face stays in view |
| `wave`, `wave_len` | 0, 1, 2; rows | 1: long hair's old one-column wave; 2: wavy's two-column swing |

Beards (`beard_spec.length`): stubble, **mustache** (the moustache alone, over the mouth's corners and a row over them), short,
**medium** (three rows under the chin, squared off a column in from the front), long, flowing. Tags `mustache` and `beard-medium` pick
them too. New generated parts (`hair_gen.parts`): long dark brown curls framing the face, long chestnut waves, tight black curls to mid
length, loose auburn curls to the waist, cropped blond, a black buzz cut, very long raven hair with bangs framing the face, a brunette
moustache, a medium dark brown beard. New ramps: dark_brown, raven.

## Face details (`face.accessories`, the face kit, live tree only)

- **lipstick**, **lipstick_rose**: the lips tinted. The mouth's own line this drawing goes a tone down, so a smile, a gasp or a grimace
  still shows through; the rest of the lips is the skin toward the colour (`mix`/256).
- **eyeshadow** (violet), **eyeshadow_smoky**, **eyeshadow_gold**: the brow row over each shown eye where no brow is drawn, and the
  outer corner beside the eye, the skin toward the colour. Drawn under the brows.
- **monocle**: a lens catching the light over the near eye's white (the same eye whichever way the head faces), a gold rim round it
  and a fine chain of alternating tones down the cheek from the lower rim.
- **freckles_dense**: more freckles on each cheek. (freckles, glasses, scar, beauty mark, the eyepatch and studs were already there.)

The Tavern's and Bioforge's Face panel lists each as a box (Scripts/FolkFaceUi.gd reads `face_kit.accessories`).

## The cowboy hat (garb hat kind `cowboy`, FolkGarb and Util/folk_garb.py, pixel for pixel)

A brim `brim` wide (the bottom row, the widest and lowest, so `seat_helm` seats it over the eyes) with both ends turned up a row, a band
`trim_rows` high as wide as `crown`, a crown `tip` rows over it a column narrower each side at the top, the top pinched down in the middle
(the crease, its shadow under it). Lit from the upper left. A pattern other than none studs the band with `pattern_color`. It stands
firm (no swinging tip). Samples: cowboy-tan, cowboy-black-silver (silver studs, metallic), cowboy-white. The Tavern's Hat grid shows them,
and its Kind picker offers cowboy for any hat.

## Plate colours (Assets/parts/ramps.json)

armor: **silver**, **white** (white enamelled plate); armor2 (tabards, cloth): **royal** (blue), **white**; armor3 (trim): **gold**,
**azure**. The plate presets wear the cuirass, pauldrons, arm and leg plate, gauntlets, a tabard and the knight's fauld and tassets.

## Presets (`python3 Util/folk_looks.py presets` -> Assets/uv/folk/runtime/u-look-*-ai.json, listed in the Tavern)

paladin-blue-silver (crop blond, freckles, tower shield), knight-blue-silver (kettle helm, azure trim, halberd), paladin-white-gold
(bald, medium white beard, warhammer, radiant holy symbol), knight-white-gold (great helm, claymore), raven-framed (very long raven hair
with bangs framing the face, silver plate, smoky eyeshadow), bald-bruiser (medium ginger beard, brigandine, maul), buzz-soldier (stubble,
mail, axe and shield), curls-framed (long dark brown curls framing the face, freckles, lipstick), waves-eyeshadow (long chestnut waves,
violet eyeshadow, rose lipstick), waist-curls (loose auburn curls to the waist, gold eyeshadow), tight-curls (tight black curls to mid
length, dense freckles), cowboy (cowboy hat, moustache), cowboy-black (studded black hat, long wavy black hair, stubble), monocle
(buzz cut, moustache, heavy brows).

## Variety

`python3 Util/folk_looks.py random N [--seed S]` writes N units with every parameter drawn from the option lists (hair style, colour,
length, curl, frame; beard; face details; outfit from shirt to full plate; weapon and off hand; a cowboy hat now and then; skin and eye
colour) to Assets/uv/folk/looks-random/ (not kept in the repository: capture them, then delete the folder).
`python3 Util/folk_looks.py sheet` draws the hair and beard parameters side by side on one face.

## Tavern

Hair: the made-for-this-face cells now include wavy, crop, buzz and bald; beards include mustache and medium. With made hair worn, a row
of pickers under the grid sets its length, curl (curly and coily), frame and fringe, remaking it at once.

## Samples (screenshots/tavern)

- r23-looks.gif: the 14 presets, idle, walk and attack.
- r23-random.gif: 24 seeded random units, idle and walk.
- r23-hair-options.png: length, curl, style and beard options side by side.

## Tests

Tests/folk_looks_test.gd (every preset draws; bald draws no hair; framing locks add hair; lipstick, eyeshadow, the monocle and dense
freckles change the face; the cowboy hat's brim, upturned ends and crease, drawn as folk_garb.py wrote it; the plate colours), and
Tests/folk_hair_test.gd test_hair_from_parameters (lengths, curl, frame, wavy, buzz, crop, the new beards).

## Round 24 ??

Ground items and support, the stab, pole swing, throw and chant, worn robes and witch hats, the reactive trim, the ponytail and the
Lancin, Wearg, Coven and witch units: docs/folk/support.md.
