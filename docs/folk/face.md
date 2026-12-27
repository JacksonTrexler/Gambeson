# Folk faces, emotes and reactions ??

Subtle faces on folk figures, emotes that show a feeling, and reactions a unit plays as strongly as what happened means to it.
Eyes as parameters (lid, squint, bags), the newer emotes (intimidate, doze, sleep ...), injuries and the wrapped circlet: faces.md.

On the live tree the head turns by one facing model (docs/folk/facing.md): the eyes, lids, nose, mouth and marks all move with the
facing's layout, the gaze moves an eye at most a pixel, and an eye under the hair is covered where it is instead of retried elsewhere
(the `eyes()` retries below are the baked renderers' and the Python reference's). Ears: facing.md.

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
