# Folk faces, emotes and reactions ??

Subtle faces on folk figures, emotes that show a feeling, and reactions a unit plays as strongly as what happened means to it.

## Face: nose and mouth (static shading)

- `Util/folk_face.py` (reference) and `addons/paperdoll/folk_face.gd` (`UvFolkFace`) draw the same pixels; `Tests/folk_test.gd`
  checks the composed figures, `Tests/folk_face_test.gd` the rest.
- A nose and a mouth are a pixel or two each, drawn on the head's own skin, darker than it: the channels times 224/256 (depth 1)
  or 188/256 (depth 2), integer maths. Only pixels that are skin in the head drawing (its sidecar's `skin` tones, within its tolerance)
  take it; hair, a beard or an eye over the spot keeps its colour, and so does a spot jostled hair moved onto.
- Placed from the eyes: nose on the eyes' lower row, between them a pixel toward the way it faces (`eye_at + ((gap + 1) // 2, 1)`),
  mouth on the row under the eyes a pixel behind it (`eye_at + ((gap + 1) // 2 - 1, 2)`).
- Overrides: a head sidecar's `"nose": {"at": [x, y], "kind": "hook"}` and `"mouth": {"at": [x, y], "kind": "closed"}`; a figure spec's
  `"nose": "witch"` picks the nose kind. Kinds `none` draw nothing.
- Nose kinds: `button` (default), `hook`, `witch` (longer, a dark tip; lively: it wrinkles by itself with a gasp, grin, frown or
  grimace), `none`.
- Hooks: `prepare()` ends with `folk_face.prepare(fig, ctx)` / `UvFolkFace.prepare(fig, ctx)` (`ctx["face"]`); `frame()` draws
  `pixels(ctx, pose, jostled_head)` over the head (Godot: one more layer in the head's stack, so a tilt squashes it with the head).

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

`godot --headless --path . -s Tests/run.gd -- folk_face`: the face is subtle (a few pixels, skin only, darker but not dark), mouths and
noses differ by a pixel or two, the witch's nose is longer and lively, a full helm hides it, the new eyes differ subtly, every emote has
steps and scales, the hit flash deepens and the wince grows with damage, a burn scorches, a debuff reels, cleansing plays relief, a buff
cheers and a bigger one more, a heal relieves, sleepy loops until stopped, and Bioforge's pickers and emote buttons work.
