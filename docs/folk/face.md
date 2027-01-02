# Folk faces, emotes and reactions ??

Subtle faces on folk figures, emotes that show a feeling, and reactions a unit plays as strongly as what happened means to it.
Eyes as parameters (lid, squint, bags), the newer emotes (intimidate, doze, sleep ...), injuries and the wrapped circlet: faces.md.

On the live tree the head turns by one facing model (docs/folk/facing.md): the eyes, lids, nose, mouth and marks all move with the
facing's layout, the gaze glances by shading and moves no eye pixel (facing.md "Glances"), and an eye under the hair is covered where it is instead of retried elsewhere
(the `eyes()` retries below are the baked renderers' and the Python reference's). Ears: facing.md.

## The face kit (anchored faces) ??

Jackson, 2026-12-27: "face is mostly blank skin color with face shape shading / contours, configurable anchor points for eye distance,
mouth nose ear position / players / agents can pick interchangeable options for eyes, nose, ears, facial accessories etc. / these
components are anchored to their corresponding facial positions: if face is turned they will appear closer or further from one another.
the face handles the anchor point shift / translation when it rotates and transforms. / eyes should probably have consistent width and
height except at extremes ... / the child components need to transform / expand or contract along with the face ... / mouth nose ears,
base hair should be fully coupled to face movement"; "especially if eye shape and eye distance are configurable / accessories: dangly /
chained jewelry for fine chain necklaces and earrings".

- Code: `addons/paperdoll/folk_face_kit.gd` (`FolkFaceKit`: the view, anchors, eyes, brows, accessories), `addons/paperdoll/folk_jewelry.gd`
  (`FolkJewelry`), called from `FolkFacing.build` (facing.md) and `FolkTreePose.cut` (the necklace). Data:
  `Assets/rigs/folk.d/81-face-kit.json` (`face_kit`). Pickers: `Scripts/FolkFaceUi.gd`. Runtime only (the live tree); `FolkFaceKit.enabled`
  off draws the head drawing as before.
- Which heads: a figure's `"face"` (a dictionary; `{"off": true}` opts out), or a head drawing on `face_kit.auto_heads` (the smooth face:
  every runtime look built on it gets the kit).
- Tests: `Tests/folk_face_anchor_test.gd`. Samples: `godot --headless --path . -s Util/folk_face_kit_capture.gd -- /tmp/fkit`, then
  `python3 Util/folk_face_kit_samples.py /tmp/fkit` (8x `face-anchors.png`, `face-options.png`, `face-sweep2.gif`, `jewelry.gif`).

### The skin surface

A shape (`face_kit.shapes`: oval, round, long, square, heart, broad) is rows of `[a, cf, cb]` (pixels): the half width across, the depth
to the face's front and to the skull's back. Each facing turns that solid by its yaw (`face_kit.yaw` by |facing|: 0, 15, 28, 50, 90
degrees): a row spans `-sqrt(a²cos² + cb²sin²) .. sqrt(a²cos² + cf²sin²)` about the head's axis (no row a lone column past both its
neighbours), so a profile is a column deeper at the back and the chin comes forward. Each pixel is lit by its surface's normal (the row's
half-ellipse turned, tilted by how the rows widen) against `face_kit.light`, a fixed world direction (a left facing is drawn as its right
one and mirrored, so it is lit from the other side first and lands lit from the world's side), in four levels (`levels`) of the head
drawing's own skin ramp: deep (the shade a step down), shade, base, light. Contours on top: the nose's bridge a level up between the
eyes, the jaw's underside a level down, no pixel two levels off both neighbours. No outline: the old smooth face's outline was in its hair
tones and got recoloured with the hair (patchy); the kit's face is all skin.

### Anchors

On the face in 3D: x across, y down (head rows), z toward the front. Per figure (`"face"`, clamped to `face_kit.ranges`):

| key | range | moves |
|---|---|---|
| `eye_distance` | -2..2 | the eyes' x, `anchor.eye_x` (1.75) + `eye_step` (0.25) each |
| `eye_height` | -1..1 | the eye row (and everything hung on it: brows, nose, mouth) |
| `nose_y` | 0..1 | the nose a row lower |
| `mouth_y` | 0..1 | the mouth a row lower (to the chin) |
| `ear_y` | -1..1 | the ears' row (`V["ear_y"]`, read by `FolkFacing.ears`) |

Eyes sit `eye_inset` behind the surface, the nose `nose_out` past the face's front, the mouth `mouth_inset` behind it, the brows
`brow_gap` rows over the eyes, the cheeks under the eyes' outer halves, the ears on the head's sides, the lobes at the ears' lowest
pixels. Projected per facing: `screen x = x cos + z sin`; an anchor's **scale** (how square-on its patch of face is: cos of its angle on
the head plus the yaw) narrows an eye a column below `anchor.narrow` (0.55) and hides it below `anchor.hide` (0.1). The eyes round half
away from the axis (a front view is symmetric), the nose and mouth toward it (they move once the turn is a whole pixel). The far eye
stays past the nose's bridge: in front of it a column is dropped; with no face left past the bridge (3/4+) only its top pixel shows over
the bridge. A 7-wide face at the front has two spacings for eyes two wide (a skin column between them, or three: the eyes on the
outline); the turned views and dot eyes show every step.

What the facing does (the default oval, round eyes): front: eyes at columns -2,-1 and 1,2, the nose between; slight: the same, the nose
coming round; 3/4: near eye -2,-1, the nose at 1, the far eye one column (behind the bridge) at 2; 3/4+: near eye -1,0, the far eye's top
pixel at 3; profile: one eye one column wide at 1, the nose a pixel past the face's front.

The face owns the translation: the eyes, brows, nose and mouth kinds (`UvFolkFace.marks` at the view's `nose_at` / `mouth_at`), marks,
glasses, a patch, studs and earrings draw at their anchors only. The view is FolkFacing.view's shape (head, masks, face, eye_at, gap,
near_x, far_x, far_mode, knots), so lids, emotes, bags, dirt, blood and the wrapped circlet work on it unchanged. The hair, a beard and a
hat are remapped by knots from the head drawing (the hair was made for it) to the kit's facing: its back and front edges round the eyes,
the near eye's back column, the nose, the far eye's front column (`FolkFacing.kit_knots`), so hair beside an eye stays beside it and the
base hair turns with the face.

### Components

- **Eyes** (`face_kit.eyes`; the figure's `face.eyes`): `round` (default: white and pupil, 2 x 2), `dot` (the old 1 x 2), `narrow` (a
  lash over the white and pupil), `almond` (a lid over the back), `wide` (a pale lid over it), `droopy` (heavy lids), `sharp` (a lash and
  a flick at the corner). Tokens per eye as the unit faces (the pupil to its front): T/B the figure's eye colours top and bottom, W the
  white (the light skin toward `white` by `white_mix`), L a lash (skin 2 down), l a lid (1 down), c a lifted pale lid. Width and height
  stay put away from the extremes (tested); a narrowed eye keeps its front column. The gaze glances by **shading** (facing.md
  "Glances": the side away from the look fades, a pupil half crosses, a dot gets a half-tone socket pixel, up and down fade a row and
  shade the lid); a front view's pupils look at the viewer (in), the far eye the near one's mirror. Lids: `lid` 0..4,
  `squint`, and the old names (open, half, closed, wide, squint, droopy, slight, severe, shut) close any shape as shading of the skin.
- **Brows** (`face_kit.brows`): none, soft, straight, arched, heavy (the hair's dark tone), stern; marks from each shown eye's back
  column on the brow row, only over the part of the eye that shows.
- **Nose and mouth**: the kinds below (`face.nose` / `face.mouth`, else the figure's `nose` / `mouth`), at their anchors.
- **Ears**: facing.md's types, on the `ear_y` row.
- **Accessories** (`face.accessories`, a list): freckles (dots on the cheeks), scar (pale, across the brow and cheek of the same eye
  whichever way it faces), beauty_mark (a mole beside the mouth), glasses (lenses catching the light over the whites, a bridge, the
  temples), eyepatch (one eye, its strap up and out and up across the brow, inside the head), studs (the ear lobes), nose_stud,
  brow_stud. Marks under the eyes; glasses, the patch and studs over them, under the front strands.

### Jewelry

`face.jewelry`: `{"earrings": {"metal", "gem", "length" (0..3), "drop" (gem, plain, none)}, "necklace": {"metal", "gem", "length" (1..5),
"pendant"}}` (`true` takes the defaults). Metals (`face_kit.metals`: gold, silver, copper, iron; four tones, the last a glint) and gems
(`face_kit.gems`). Earrings hang under each lobe the head shows (the first link touching it); the necklace's ends sit on the collar's top
row three columns each side of the neck (behind the neck and under the chin unseen), its chain down to a pendant with a glint over it,
drawn over the collar, under the near arm and the head (`FolkTreePose.cut`). Fine chain: one pixel a row, links alternating the metal's
mid tone and a step lighter. The drop and pendant **swing**: the hair's push (direction and degree, `FolkMaterials.hair_of`) plus the
motion's intensity (`face_kit.jewelry.swing`), or a hard lean, moves them a pixel or two, a throw up lifts them a row; the chain is
redrawn from its anchor every frame, so it never parts (tested through a walk and a run).

### Picking a face

- Tavern (under Kin) and Bioforge (Body panel): a **Face** toggle opens the face's shape, sliders for eye distance, eye height, the
  nose's, mouth's and ears' rows, the eye shape, brows, nose and mouth kinds, a box per accessory, and earrings and a necklace (a metal,
  and a gem or plain). `UvDoll.face` keeps only what differs from the defaults; it merges over the spec's own `face`, goes into the
  doll's signature and its save.
- SoulOps: `face <part> <choice>`: `face shape heart`, `face eyes almond`, `face eye_distance 1`, `face nose hook`, `face accessories
  freckles+scar` (or `none`), `face earrings gold`, `face necklace none`. One event each, keyed by the part in a recipe.

## Face accessories: nose and mouth (shading on the skin)

- `Util/folk_face.py` (reference) and `addons/paperdoll/folk_face.gd` (`UvFolkFace`) draw the same pixels; `Tests/folk_test.gd`
  checks the composed figures, `Tests/folk_face_test.gd` the rest.
- Kinds are data: `Assets/rigs/folk.d/40-face.json` `face.noses` and `face.mouths`, each `{kind: {state: [[dx, dy, depth]]}}`. Depth 1
  and 2 darken the skin under the mark (channels x `depth` 224 or 188 / 256, integer maths), -1 lifts it (+ (255 - c) x `lift` 36 / 256).
  - noses (states rest, wrinkle; `lively`: the mouth states it wrinkles with by itself): `button` (default), `hook`, `witch`, `broad`,
    `bulbous`, `snub` (a lit tip), `none`.
  - mouths (states closed, open, gasp, smile, grin, frown, exhale, grimace, none): `line` (default, the old mouth), `faint` (nothing at
    rest), `wide`, `pout` (small and deep), `smirk` (to the front), `none`. A state a kind leaves out draws its closed marks.
- Picking: a figure spec's `"nose"` / `"mouth"` name the kinds (so the runtime unit builder just sets them on the figure). A head sidecar's
  `"nose"` / `"mouth"` `{"at": [x, y], "kind": ..., "state": ...}` place them and set the head's own kind and resting mouth state; the
  overlay's `face.heads` {head file name without .png: same} does the same without touching the sidecar (the sidecar comes over it).
  The figure's kind beats both. A pose's `mouth` is the state.
- Placed from the eyes: nose on the eyes' lower row between them, a pixel toward the way it faces (`eye_at + ((gap + 1) // 2, 1)`),
  mouth on the row under that, a pixel behind. Anchored to the face: drawn in the head's layer stack (jostle, look, tilt nudge) and,
  turned (`turn` != 0), 1 px that way with the eyes.
- Only skin takes a mark (the head drawing's `skin` tones within its tolerance, or an old eye pixel's cover); hair, a beard or a pixel
  jostled hair moved onto keeps its colour. A mouth's marks also need face on both sides (never on a cheek's outline); a frown's corner
  below the face's last row is dropped.

## Old eye pixels, eyes kept on the face (the "artifacts" fixed 2026-12-25)

- Harvested faces keep their unit's original eye pixels (a teal iris, black pupils above, a dark under-eye) under the eye layer. When the
  gaze or a turn moved the eyes they peeked out beside them; looking down put eye pixels on the mouth row and chin; looking up put them
  over the hair. Now:
- `ghosts()`: the head drawing's pixels in the eye's two columns, from the row above to the row below, that are in its `eye` tones or
  (harvested faces, sidecar `eye_at`) `ghost` (28) luma darker than its `skin` (in the row above, only between light skin), are painted
  with the skin beside them (light skin first: toward the other eye, then away, above, below) in the face layer, under the eyes.
- `eyes()` places the eye layer (hook below): both eyes by the gaze and the turn, never under the hair's core (a split hair's firm
  part) and never off the face within their own rows; when they would be, it tries the gaze without its vertical part, then without
  its horizontal part, then at rest (and without the turn's shift, as before). A pixel pushed past the eye's own rows (`eyes.rows`,
  -1 to 1) or off the face above/below just hides: looking down lowers the lids, glancing up tucks the eye under the brow.
- Heads with no skin tones keep the old placement exactly.

## Soft eye emotes

An eye set's pixels in its own skin tones (lids, creases, the wide set's pale corners) are drawn as shading of the face under them, not
as the set's hard tones: `face.eyes.soften` maps the tone (darkest first) to a depth: 0 (darkest, a lash line or crease) -> 2,
1 (lid) -> 1, 2 (light lid) -> 0 (the skin itself, covering the eye's spot), 3 (pale) -> -1 (lifted). Over non-skin they are dropped.
The eye itself (`eye` tones) stays as drawn. Closed eyes are a soft lash line; half and droopy, a lid a tone down over the eye.

## Tags from the parent (child components)

`Util/folk_materials.py` / `FolkMaterials` (materials.md for the tags themselves):
- A part's sidecar `"parent": <key>` (a slot like `over`, or a part: `head`, `hair`, `helmet`, `weapon`) makes it a child of the part
  that key names (the first texture with that slot, else that part). Its pixels take the parent's tags first (the parent's sidecar,
  the figure's `*`, the parent's keys, then the parent's `component_tags` for the pixel's material), then its own (sidecar, its keys,
  its own component tags), then the figure's tags for the pixel's material. Its own `-x` takes an inherited `x` away. Chains work.
- The eyes are the head's child. Face accessories are drawn by the head, and shaded or lifted skin tones count as `skin` material, so
  the nose, mouth and soft lids wear the head's and the skin's tags (a wound's `skin: bleeding` too).
- A sidecar's `"component_tags": {material: [tag]}` tags one colour material of a part (a hat's `trim`, a robe's `pattern`) over the
  part's own tags; a figure's material key (`"trim": [...]`) still comes last.
- A component drawn as its own layer: `FolkMaterials.register(st, src, keys, parent, tags)` (Python `register(st, src, keys, parent,
  tags)`), `st = state(fig, ctx)`, owner ids from `COMPONENT` (110) up, `parent` an owner id (-1 / None: none). Claim its pixels with
  that src. A child joins its parent's family (`root()`): one glint, one set of drips, one noise pattern for both.

## Pose keys

| key | values | |
|---|---|---|
| `mouth` | closed, open, gasp, smile, grin, frown, exhale, grimace, none | replaces (pose_plus) |
| `nose` | wrinkle (rest when absent) | a crease above the nose |
| `eyes` | open, half, closed, **wide, squint, droopy** | `Assets/uv/eyes/eyes-<name>-ai.png`, 4 x 2 like the others |
| `hat` | [dx, dy] | jolts the helmet or hat (a spooked jump) |

Eyes: wide puts pale lid tones beside the pupils; squint a dark crease over them; droopy heavy lids over a lash line.
FolkBody has `mouth` (own = the head's) and `nose` (rest) properties (in `JOINTS`, so an AnimationPlayer keys them).

## Emotes (folk.json `emotes`)

Played as effects are: `UvFolk.effect(name)` looks in `effects`, then `emotes`. Steps of pose changes over whatever frame plays.

spooked (flinch back, eyes wide, mouth open, hair and hat up), sleepy (loops: hunched forward, droopy then closed eyes, nodding),
relief (eyes shut, exhale, shoulders roll back, straightens), cheer (fist up, squint, grin, hop), headache (hand to brow, grimace,
wrinkled nose), fear (cowers back, arms up, gasp), reeling (sways side to side, dazed), gratitude (hand to chest, a bow, smile),
scorch (a burn: jumps, grimace, hair up).

- `FolkFx.play(sprite, doll, name, strength)`; `FolkFx.scaled(steps, k)`: numbers (x, air, lean, turn, limbs, head, hat, gaze_add,
  hair degree up to 2) times k, whole pixels rounded; a step marked `"peak": true` is held one frame longer from k 1.25 and two from
  1.75. Strength is clamped 0.25 to 2. `"loop": true` plays on until `FolkFx.stop(sprite)`. `FolkFx.playing`, `.strength`.
- `Unit.emote(kind, k)` plays one at impact k (0 to 1); `Unit.wince(kind, strength)` as before with a strength.

## Reactions (Godot run time only: `Scripts/FolkReact.gd`, `Scripts/Unit.gd`)

- `FolkReact.impact(amount, max_hp)`: 0 to 1, 1 at `SEVERE` (40%) of max HP. `strength(k)` 0.45 to 1.8; `flash_depth(k)` 0.18 to
  0.8; `flash_time(k)` 0.12 to 0.32 s.
- Hits (`taking_hit` -> `Unit._winced`): `Unit.flash_hit(k)` tints the sprite toward red through the desaturate shader's `flash`
  uniform (the FolkFx overlay uses the parent's material, so it flashes too); the wince plays at `strength(k)`; a `fire` blow plays
  scorch, a heavy (k >= 0.6) `blunt`/`bludgeon` one reeling.
- Heals (`recovered`, pool hp -> `Unit._felt_heal`): relief, or gratitude for a big heal (k >= 0.35) from someone else; the lower its HP
  was, the more it means.
- Effects (`Unit.afflict` -> `Unit._felt`, a new effect with turns): a buff cheers as strongly as it changes the unit
  (`FolkReact.effect_impact`: a multiplier by its distance from 1, an amount by its share of the stat); a debuff plays fear (fear,
  entrance, disturbed, scrambled), reeling (jammed, helpless, winded, grappled...), sleepy (sleep; `Unit.wake()` stops it) or headache.
- Cleanse (`Battle.cleanse` -> `Unit.relieved(ranks)`): relief, stronger the more ranks came off.
- No game rule reads any of this. Faces and emotes show only on folk figures (UvDoll); the hit flash on every unit.

## Bioforge

Animate tab: eyes, mouth and nose pickers on the right (saved with the frame), and Emotes on the left: a strength slider and a button per
emote that plays it over the pose (`BioforgeFace`).

## Tests

`godot --headless --path . -s Tests/run.gd -- folk_face`: old eye pixels are covered on every harvested face, the eyes stay on the face
(never under the hair's core, within a row of their own) for every gaze and turn, lids soften to the skin a tone or two down, every
nose and mouth kind looks apart and stays subtle and off the outline, the face turns with the eyes, tags pass from parent to child
(eyes, face shading as skin, registered components, `-x`), the face is subtle (a few pixels, skin only, darker but not dark), mouths and
noses differ by a pixel or two, the witch's nose is longer and lively, a full helm hides it, the new eyes differ subtly, every emote has
steps and scales, the hit flash deepens and the wince grows with damage, a burn scorches, a debuff reels, cleansing plays relief, a buff
cheers and a bigger one more, a heal relieves, sleepy loops until stopped, and Bioforge's pickers and emote buttons work.
