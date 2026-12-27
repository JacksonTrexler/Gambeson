# Folk faces as parameters, emotes, injuries, the wrapped circlet ??

Runtime composition (docs/folk/runtime.md): everything here is a **pose key**, so an emote (a FolkFx step), a unit's state
(`FolkTree.injure`) or Bioforge sets it and the live tree's cut draws it, in-betweens and all. Jackson, 2026-12-27: "implement as
parameters for eyes: how eyes can dynamically present", "use composition / tags heavily", "keep nose / mouth components subtle, too
opaque and it'll be uncanny: they're variable shading (nose less variable)", "curve tiara hat to fit head better ... follow head
tilt/look bias not be displayed as if looking head on". The older face accessories, eye sets and emotes are in face.md.

- Code: `addons/paperdoll/folk_faces.gd` (`FolkFaces`), hooked from `UvFolkFace.eyes` (made eye sets), `FolkTreePose.cut`
  (`head_layers`, `body_layers`), `FolkTree.injure`, `FolkFx` (`loop_from`), `Unit._winced` / `_injured`, `FolkReact.effect_emote`.
- Data: `Assets/rigs/folk.d/76-faces.json` (`face`: the nose's and mouth's depths, every mouth kind's `scream`; `faces`: blood colours,
  dirt, the emote a debuff plays by its name; `emotes`).
- Sample look: `Assets/uv/folk/runtime/u-faces-villager-ai.json` (bare arms, smooth face, a sword). Tests: `Tests/folk_faces_test.gd`.
  Samples: `FOLK_CAPTURE=/tmp/fcap godot --headless --path . -s Tests/run.gd -- folk_faces`, then
  `python3 Util/folk_faces_samples.py /tmp/fcap` (8x `faces-*.png` and `.gif` in screenshots/tavern).

## Eyes as parameters

| key | values | |
|---|---|---|
| `lid` | 0..4 or open, slight, half, severe, closed | how open; from the figure's own eye colours (a monster's two tones too) |
| `squint` | 0..2 | a crease over the eye (2: wider), the lid at least that far down |
| `bags` | 0..2 | shading under the eyes (never running into the mouth) |
| `gaze` | 0..15 | as before: the eye looks, the lids hold on the face (12: looking down under them) |

Each eye is 1 px wide and 2 tall. open: two eye pixels; slight: the top one half under the lid (its colour mixed with the lid's dark
edge); half: the lid's dark edge over the top; severe: the lid the skin itself, a sliver of eye, the lashes running out a pixel;
closed: the eye's spot skin and a **skin-toned shaded horizontal line** two pixels long (outward; at the face's edge it runs in), not
the eye's opaque vertical pixels. Eye names `slight`, `severe`, `shut` ask for parameters too; with no `lid`/`squint` key the old eye
sets draw exactly as before (Python parity). Lids are shading of the skin under them (`UvFolkFace.shaded`), so they wear the skin's
tags.

## Subtle nose and mouth

`face.nose_depth` {1: 236, 2: 222} and `face.mouth_depth` {1: 228, 2: 206, 3: 182} (out of 256) replace the shared depths for the
nose's and mouth's marks: the nose barely varies and stays faint; the mouth goes from faint (closed) to open to a scream (depth 3).
Both runtimes (Util/folk_face.py too); `folk_qa` and `FolkMaterials` know the new shades as skin. New mouth state **scream** for every
kind (its marks a row deeper where the face has room).

## Emotes (76-faces.json `emotes`)

| emote | what it does |
|---|---|
| intimidate | hunches forward (lean 8, head forward), squints, then screams (mouth scream, eyes wide, arms flung back), settles |
| doze | lid 1 > 2 > 3 > 4, gaze down, hunching, the weapon going slack (arms hang, `w` lower), then back through severe and half, a brief straighten as it catches itself (eyes wide, head up), open again |
| sleep | the doze held at its end: `loop_from` 3, breathing between the last two poses (closed eyes, gaze down, weapon at its slackest; the mouth opens and closes: a snore) |
| sleep_back | alt sleep: posture and head thrown back (lean -7, head back, face up), breathing likewise |
| squint | sand or glare: squint 2, nose wrinkled, a grimace, blinking (loops) |
| exhausted | eyes open (at most half), bags, slumped, weapon slack, breathing through the mouth (loops) |
| hit_back | struck from behind: reels forward, eyes shut, mouth open |
| hit_front | struck from the front: reels back, head up, mouth open |

`loop_from` (FolkFx): a looping emote plays once to that step, then loops from there (its index found past peaks held longer:
`FolkFx.scaled_index`). `Unit._winced` plays hit_back / hit_front by where the blow came from (the old hit_left / hit_right stay for
other callers). A sleep debuff plays `sleep` (`Unit.wake()` stops it); a debuff named blinded / dazzled / sand / glare plays squint,
exhausted / fatigue / tired exhausted, drowsy doze (`faces.emotes_by_effect`).

## Injuries

| key | values | |
|---|---|---|
| `dirt` | 0..3 | smudges on the face's skin (`faces.dirt.spots` per level, added up), never on the mouth |
| `blood` | 0..3 | from the brow down beside the front eye (longer the worse); from 2 down the near arm's bare skin, from 3 the far arm's |
| `blood_nose` | 1, 2 | under the nose (only with a nose: none draws nothing) |
| `blood_mouth` | 1, 2 | from the mouth's corner down the chin (only with a mouth) |

Blood goes only on **skin**: a face pixel in the head's skin tones, an arm pixel whose texel is skin in the topmost piece there (never on
a gauntlet or pauldron); it rides its part (`<limb>:blood` layers on the limb's joint, `face_marks` on the head under the eyes). Colour:
the figure's `"blood"`, else `faces.blood.species`, else `faces.blood.default`.

Driven by Unit: each blow that lands (`took_hit`) adds `FolkFaces.blow_injury` (physical tags only: blood 1..3 by impact; blunt from
impact 0.35 a bloody nose; 0.6 a bloody mouth) and sets `dirt` by the share of health gone (`FolkFaces.dirt_level`: 25 / 50 / 75 %
lost). A heal recomputes the dirt; healed to three quarters, the blood goes. `Unit.injury` is kept over a new look.

## The wrapped circlet

A garb circlet without horns (or with `"wrap": true` in the figure's garb circlet) is drawn on the tree as a band round the head, in
place of its flat drawing: the row two over the eyes, a pixel past the head each side; its **front** (the face's middle, the nose's
column) lowest, rising a row toward the sides as it wraps round (two when the head looks down, flat when it looks up); the front follows
the head's turn (1 px, 2 at turn 2), its tilt and look; lit at the front, a tone down along the sides, darkest where it goes round; a
tiara's peak and gem at the front, the peak's side points on the band. A horned circlet keeps its own drawing (the horns root on it).

## Not yet

- The Python reference draws none of the new pose keys (made eyes, injuries, the wrapped band); old figures don't use them.
- Blood on the torso, legs or a bare head; dirt on the body.
- Bioforge pickers for lid / squint / bags / injuries (an AnimationPlayer can key them through FolkFx holds).
