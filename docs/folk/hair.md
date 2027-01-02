# Folk hair and beards: procedural, layered, seeded

Jackson (2026-12-24/25): "hair needs base layer and dangly layer for most styles", "give hair core and dangly components, both in front
and behind head / torso / neck", "top core hair should usually be curved", "hats / hairstyles are a little short / flat ... curly hair
with configurable curl/coil segment length / segment number avg, properties for segments; wild hair with stiffness prop", "flowing beard
option, beard uses tags for length, configurable sway with unit (mostly horizontal) movement", "beards are too bouncy".

Code: `Util/folk_hair.py` (reference) and `addons/paperdoll/folk_hair.gd` (`FolkHair`), the same pixels from the same spec
(`Tests/folk_hair_test.gd`). Data: `Assets/rigs/folk.d/20-hair.json` (`hair_gen`). Renderer hooks: `HOOKS.md` (bf3-hair).

## A hair is drawn for a face

Input: a face part's pixels (its silhouette) and sidecar (`joint`, `eye_at`, `eye_gap`). Output: a part in the face's coordinates
(the canvas grows up and left as needed, the joint moving with it), so it sits on that face as a split hair does.

- **Crown (core):** an integer ellipse from above the face's top down to the row over the eyes, `volume` px wider each side, about as
  tall overall as the head is wide. Its top is always rounded (the first row is narrower than the next: tested for every style). A
  window over the forehead at the front is the hairline (`fringe` 0 high, 1 one brow row, 2 down to the eyes, as bangs in front).
  Nothing juts before the brow (no brim).
- **Hanging hair:** behind the ear to the jaw (short), or a curtain past the jaw by `length` (`shoulder` 3 rows, `long` 8), each
  column ending on its own (seeded), the outer ones shorter; long hair waves a pixel every third row. Never over the face.
- **Layers:** `core` (firm: the crown and the hair behind the ear), `back` (loose, drawn behind the body: the curtain, a tone darker),
  `front` (loose, over the face and torso: bangs, and long hair falling over the near shoulder). Written to the sidecar as
  `"loose": {"back": [[x, y], ...], "front": [...]}`.
- **Shading:** 4 tones of the `hair` material (the spec's `ramp`): a highlight a row inside the crown's top, a shaded underside and back
  edge, a darker parting every third column on hanging straight hair. Orphans dropped, pinholes filled.

## Styles and their properties (defaults in `hair_gen.styles`)

| style | what it is | properties |
| --- | --- | --- |
| straight | crown + hanging hair | crown, volume, length, fringe, ends (end jitter) |
| long | straight, length long, waved | wave |
| curly | strands of curls over the crown | seg_len (curl size, avg), seg_count (curls per back strand, avg), seg_var, segments |
| coily | curly, tighter (seg_len 2), more volume, coils staggered brick-wise | as curly |
| wild | locks out of the crown | stiffness (0 limp .. 100 or 0..1), spikes (count), spike_len |
| wavy | long, the curtain swinging two columns and back | wave (2), wave_len (3) |
| crop | short, no volume, a high hairline | as straight |
| buzz | the dome pressed to the scalp, stippled | (none) |
| bald | no hair | (none) |

Round 23 (looks.md): `length` also takes chin, mid, waist or a number of rows; `curl` (loose, medium, tight, or 0..100) sets a curly
style's `seg_len`; `frame` (1, 2) adds locks framing the face; beards add mustache and medium.

- **Curly / coily** are strands: one from every `seg_len - 1` columns across the crown, running down one curl per segment. A curl is
  an integer disc (2 a square, 3 a plus, 4-5 rounded) lit on its first row's left half and shaded on its last row and right edge; curls
  draw by their lower edge, so each lower curl overlaps the one above and shows its lit top. A strand over the face stops at the brow;
  one at the back runs to the length asked (or `seg_count` curls). `segments: [{thickness, bias, seed}, ...]` is laid on the strands in
  turn: thickness adds to the curl size, bias drifts every other curl sideways, seed reseeds that strand's variation.
- **Wild:** `spikes` locks rooted evenly along the crown's upper outline (a whole-number diamond angle orders it back to front), each
  pointing out (back, up-back, up, up-front), 3 px wide out of the crown, tapering to 1. Every step adds `100 - stiffness`; at 100 the
  lock bends a step down: stiff hair stands, limp hair droops. The locks are firm (core): a jostled tuft would come apart. Stiffness
  also goes into the sidecar `"stiff"`, which damps (>= 70) or loosens (<= 30) the loose layers' jostle (`motion`).

## Beards

`beard(face, side, spec, tags)`: length from the spec's `length`, else the first unit tag in `hair_gen.beard_tags` (sage, wizard,
beard-flowing: flowing; dwarf, beard-long: long; beard, beard-short: short; stubble), else short.

- stubble: a tone-1 shadow along the jaw. short: the jaw from the mouth's row down, a sideburn, a moustache flanking the mouth, a
  chin tuft. long: tapering 4 rows under the chin. flowing: 7 rows, a drooping moustache, a lit strand down the middle and a parting.
- Base (on the face and one row under it) is `core`; the strands below are `front` (over the torso). Sidecar: `root` (the row the
  strands hang from), `sway` (1, at most 2), `length`.
- **Sway** (`sway(pixels, pose, ctx)`, the renderer hook): the loose strands trail sideways against the motion: -1 for a run's lean
  (lean >= 6), -1 more for a degree-2 jostle left (+ for right), set outright by a pose's `sway`, capped by the part's `sway`. Each
  strand pixel moves round(amount x depth / deepest), so the jaw holds and the tip moves most: the beard shears, never slides; a gap
  inside a row is closed. Up and down jostles never move a beard (calm, not bouncy).

## Using them

- Parts: `python3 Util/folk_hair.py gen` writes every `hair_gen.parts` entry to `Assets/uv/parts/folk/<id>-ai.png` + sidecar + a
  SpritePart `.tres` (slot `hair` or `beard`). A figure wears `"hair": ".../gen-hair-...-ai.png"` and `"beard": ".../gen-beard-...-ai.png"`;
  its `ramps.hair` recolours both. Or `"hair_spec": {...}` / `"beard_spec": {...}` makes them on the spot for its own face (the figure's
  `tags` choose the beard's length).
- Generated set (15): gen-hair-wizard-gray (smooth face, long, gray), gen-beard-wizard-gray (smooth, flowing, sway 2),
  gen-hair-brunette-wild (brown-hair face), gen-hair-curly-auburn, gen-hair-coily-black, gen-hair-straight-blond, gen-hair-long-chestnut
  (bangs), gen-hair-curly-shoulder-blond (per-segment properties), gen-hair-wild-ginger (stiff), gen-hair-wild-limp-black (limp),
  gen-hair-shoulder-white, gen-beard-stubble-brunette, gen-beard-short-chestnut, gen-beard-long-ginger, gen-beard-sage-white (length
  from the tag sage).
- Review: `python3 Util/folk_hair.py sample` writes `hair-heads.png` (each part on its face at 8x over its layer map: grey core, blue
  behind, orange in front), `hair-motion.png` (walk and run at 6x) and `hair-run.gif` to /mnt/project-files/screenshots/tavern/.
- Unused hair art found, not yet harvested (candidates for `folk.py harvest-head`): `Assets/sorted/sheet-astral-auto/`
  unit-head-hair-dark-brown, unit-sm-head-sandy, unit-sm-head-white-hair, unit-body-white-hair, unit-body-pink-hair, and the humanoid
  `Assets/parts-sample/duelist-hair-medium*-ai` / `journeyer-hair-medium-ai`.

## On the live tree: facing and dangle

docs/folk/facing.md: every hair layer is column-remapped per facing (compressed on the far side, widened on the near side, a profile a
column longer at the back; a left facing the mirror), loose strands dangle more down their chain (`FolkFacing.dangle`: the far ends
travel further than the root), and curls are thrown further at a higher motion intensity (`FolkFacing.sway_curls`). The baked
renderers keep the jostle and sway above.

## Determinism

A 32-bit LCG (`x * 1664525 + 1013904223`, the top 16 bits) seeded by FNV-1a of a string naming the style and seed; every scan rows then
columns; sorts on full keys (GDScript's sort is not stable); every division of non-negative numbers (or `posmod`); spec numbers read
through `int()` (Godot's JSON gives floats), 0..1 properties as whole percents.

## Round 24 ??

Ground items and support, the stab, pole swing, throw and chant, worn robes and witch hats, the reactive trim, the ponytail and the
Lancin, Wearg, Coven and witch units: docs/folk/support.md.
