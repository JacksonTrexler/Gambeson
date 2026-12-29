# Folk heads: facing, ears, the head on the neck, dangling hair, looking around ??

One model for how a folk head turns, on the live part tree (docs/folk/runtime.md, tree.md). Jackson, 2026-12-27: "eye anchor too loose,
they should largely stay in the same face location / not slide around too much unless face profile direction shifts", "right now unit
faces aren't cohesive in rotation adjustments: when a unit looks left, to front, to right, to side profile, where is unit eye positioned?
how much of face is visible? is hair / facial accessories rotating and transforming (expanding and contracting, not just translating?)",
"subtle ears ... pointy options for elves, fairies etc with config for length", "head on neck: less translation", "hair can be more
dangly / less rigid", "emote: looking around calmly, ordinarily, and frantically", "curl segments would be thrown around more at higher
intensities".

- Code: `addons/paperdoll/folk_facing.gd` (`FolkFacing`), called from `FolkTreePose.cut` (the head's layers and the hair behind the body)
  and `FolkTreePose.head_shift` (the soft clamp). Data: `Assets/rigs/folk.d/79-facing.json` (`facing`: steps, ears, head_soft, dangle;
  `emotes`: look_calm, look_ordinary, look_frantic).
- Runtime only. `FolkFacing.enabled` (on) gives the tree this head; off, the tree draws the old head exactly as `UvFolk.frame` and the
  Python reference do (the parity tests, `folk_tree_test`, `folk_wire_test`, switch it off while they compare).
- Tests: `Tests/folk_facing_test.gd`. Samples: `godot --headless --path . -s Util/folk_facing_capture.gd -- /tmp/fcap`, then
  `python3 Util/folk_facing_samples.py /tmp/fcap` (8x `facing-strip.png`, `facing-sweep.gif`, `look-around.gif`, `hair-dangle.gif` in
  screenshots/tavern).

## Facings

A pose's `facing` runs -4 .. 4: -4 left profile, -3 strong 3/4 left, -2 3/4 left, -1 slight left, 0 front, 1 slight right, 2 3/4 right,
3 strong 3/4 right, 4 right profile. Right is the way the unit faces (a unit facing left is flipped whole). The heads are drawn at 3/4
right, so **2 is the drawing as it is**; a pose without `facing` reads its old `turn` as facing 2 + turn (turn 1 is 3, turn 2 the
profile, turn -2 the front), so old animations keep their look. A negative facing is its positive one mirrored about the head's middle
(the head looking back over its shoulder); the gaze, tilt, look and the hair's push are mirrored first, so they stay on screen as asked.

Per facing (`facing.steps`, moves from where the head draws each at facing 2, smooth face columns from the head's middle):

| facing | near eye | far eye | nose | mouth | far eye shows | head |
|---|---|---|---|---|---|---|
| 0 front | -2 | +2 | 0 | 0 | whole: both eyes centred | |
| 1 slight | -2 | +2 | +1 | 0 | whole | |
| 2 3/4 | -1 | +2 | +1 | 0 | whole (the drawing) | |
| 3 3/4+ | 0 | +2 | +2 | +1 | its top pixel: the nose's bridge over the rest | |
| 4 profile | +1 | round the head | +3 | +2 | hidden: one eye | the skull a column longer at the back, a nose pixel past the front |

What moves with the layout and nothing else: the eyes, their lids and brow creases, the nose and mouth shading, bags, dirt, blood from
the brow, nose and mouth, a wrapped circlet's front (its gem on the nose's line). Each facing's face is a view of the head made once a
look (`FolkFacing.view`, cached in ctx): the head drawing with its old eye pixels painted over, remapped, its skin and hair masks with it.

### Eyes anchored

- Each eye sits on its socket and the gaze never moves it (see Glances below): lids and brows stay, no glance toward the back of a strong
  facing (|facing| >= 3) unless the pose says `gaze_free`, a narrowed far eye doesn't glance.
- No more retrying: the old eye layer, when hair covered the spot, tried the eyes without the gaze, then at rest (a jump). Now an eye
  under the hair stays where it is and the hair covers it.
- Tilt and look move the whole head (soft-clamped, below), so the eyes stay put on the face. Holding a facing through idle and walk, the
  eyes never move on the face (tested).

### Glances (shading, not sliding)

Jackson, 2026-12-29: "eye changes should be more subtle (use shading / light shadow / make existing eye pixels more transparent if not
looking in a direction, distance between should stay the same while looking for slight right, center, slight left". Code:
`FolkFaceKit.glance` (both the kit's eyes and a drawn head's, `FolkFacing.eyes`); data: `face_kit.glance` in `81-face-kit.json`.

- **Small turns keep the eyes.** Slight left, front and slight right (facings -1, 0, 1) draw the front's eyes: the same anchor columns,
  the same spacing, the front's drawing (pupils in on the viewer, the far eye the near one's mirror so a flick sits at each outer corner)
  shaded toward the turn (`glance.eye_facing`: `{"1": 0}`). The kit's face, nose, hair and ears still turn; a drawn head's small turn is
  its front view, glancing. 3/4, 3/4+ and the profile move the anchors as before.
- **The gaze shades, it never moves a pixel.** Looking across, the eye's column away from the look fades toward its socket's shade
  (`fade` 112/256); where the pupil is on that side, half of it crosses instead (the white beside it shadowed by `drift` 64/256 of the
  pupil, the pupil paled by `cross` 72/256 of the white), so a glance back reads as the pupil easing over, not jumping. A dot eye (one
  column) gets a half-tone socket pixel on its away side (`dot` 88/256 of the eye over the skin). Looking up fades the eye's bottom row;
  looking down fades its top row and shades the lid above it (`lid`, half a tone). An eye one row high under a drawn lid (narrow,
  droopy): the lid lifts toward the skin looking up, the eye half fades under it looking down. Diagonals do both.
- **Look emotes lead with the eyes.** look_calm and look_ordinary glance the way the head is about to go a beat before it turns (gaze 8
  before turning toward the left, 0 toward the right); every glance in them, and in look_frantic, is shading.
- Tests: `Tests/folk_gaze_test.gd` (anchors and eye pixels identical across -1, 0, 1 for every eye shape and the drawn head, 16 gazes at
  the front and 3/4 move no eye pixel and shade each way differently, dot and lid glances, large turns still move, emotes lead). Samples:
  `godot --headless --path . -s Util/folk_gaze_capture.gd -- <dir>` then `python3 Util/folk_gaze_samples.py <dir> [before_dir]`
  (r15-eyes.png before/after, r15-look.gif in screenshots/tavern).

## Shapes that turn: column remaps

The head drawing, the hair (core, front, back), a whole hair, a beard and a helmet or hat are remapped column by column about the head's
middle (`FolkFacing.remap_free`, `face_map`): knots at the head's back edge, the near eye, the nose's line, the far eye and the front
edge, each moved as the facing's layout moves it, straight between them in whole columns. The far side compresses and the near side
widens; hair beside an eye stays beside it (so a facing never puts hair over an eye the drawing showed); lone specks are dropped. The
face drawing keeps each row's own outline (a head is round from every side) while its shading and features move round it. Hair and hats
change silhouette (a profile's hair a column longer at the back). A wrapped circlet is drawn for the facing (its front on the nose).

## Ears

A figure's `"ears"`: a type name or `{"type": ..., "length": n}`; else its species' (`facing.ears.species`: elf pointy 2, fairy long 4,
orc pointy 1, goblin long 3, gnome pointy 1, dwarf large, starman none, the rest round). Types: round, small, large, pointy (a tip up and
back, 45 degrees), long (a shallower, longer tip), none; length 0..5 for the tip. Colours are the face's own skin a tone up and down (lit
rim, shaded hollow, shaded lobe).

- Front: both ears out at the sides, each rooted on the head's edge column (drawn under the face, the overlap that keeps it attached).
- Slight (1): the near ear out at the side; the far one squished, two pixels behind the cheek.
- 3/4 (2, the default): the near ear on the head's back side (rim lit, hollow shaded, its top a pixel past the back), the far one a
  squished pixel behind the face and the hair.
- 3/4+ (3): the near ear further in; no far ear. Profile (4): the near ear whole, at the middle of the head.
- Round ears go under the hair; pointy and long ears through it (the ear over the hair's core, the tip over everything but a helmet).
- A helmet that covers anything (`covers` other than none, or `ears_covered`) or a garb hood hides them; a circlet or a hat that covers
  nothing leaves them. The ears and the face are always one connected piece (tested for every facing and type).
- Tavern (under Kin) and Bioforge (Body panel): an **Ears** picker (its kin's, or a type) and the tip's length; `UvDoll.ears` keeps it
  in the save.

## The head on the neck

The head's whole offset on the neck (the pose's `head`, its look and its tilt together) is soft-clamped per axis (`facing.head_soft`,
|offset| -> drawn: x 0 1 1 2 2, y 0 1 2 2 2 3): pushed further it moves less, easing to its limit. A turn turns the face round the head
instead of sliding the head a pixel. `FolkTreePose.head_shift` and the smoothness checker (`Util/folk_smooth.gd`) use the same rule.

## Hair that dangles

- Loose hair (the back and front strands) jostles with its stiffness falling off down the chain (`FolkFacing.dangle`): each pixel moves
  round(degree x t x (1 + dangle% x t)), t its depth over the deepest's (`facing.dangle.percent`, 60): the root holds, the far ends
  travel further. Every row stays drawn (gaps along the push are closed).
- Curls (`FolkFacing.sway_curls`): the sway by lean and the hair's push, plus `facing.dangle.throw` pixels at motion intensity 2 and 3,
  the lower curls furthest. Intensity 0..3 (`FolkFacing.intensity`): a pose's own `intensity`, else its lean (>= 6), the hair's push
  (degree 2), air, and its motion's speed (velocity >= 0.5).

## Looking around (79-facing.json emotes)

| emote | fps | what it does |
|---|---|---|
| look_calm | 3 | 3/4, the eyes glance left and the head follows to the front, a look back over the shoulder, the eyes then the head back round to 3/4+, holding each look |
| look_ordinary | 5 | 3/4 to the profile and back across to 3/4 left and home, the eyes leading each way, held a beat at each end (intensity 1) |
| look_frantic | 10 | wide-eyed, jerking between profiles on both sides, small head jerks, the hair flung (intensity 3) |

Played as any emote (`FolkFx`, `Unit.emote`, Bioforge's emote buttons); `facing` passes through the effect's scaling unchanged.

## The face kit: anchors and components

A head the face kit draws (docs/folk/face.md "The face kit": a figure's `"face"`, or the smooth face) replaces the remapped head drawing
with a skin surface made for each facing, and the step table's columns with **projected anchors**: the eyes, brows, nose, mouth, cheeks
and ears sit on the face in 3D and the facing's yaw (`face_kit.yaw`: 0, 15, 28, 50, 90 degrees) moves them, near ones spreading, far ones
compressing, the far eye narrowing behind the nose's bridge and gone round the head in profile. Components only draw at their anchor;
the view keeps this model's shape (eye_at, gap, near_x, far_x, far_mode, nose_at, mouth_at, knots), so the eyes' rules above (a glance
by shading, never against a strong facing, covered under the hair) and every layer reading the view hold. The hair, a beard and a hat take knots from the drawing to the kit's anchors (`FolkFacing.kit_knots`), so the
base hair turns with the face's own eyes and nose.

## Hair per facing, lit from the world

- `FolkFacing.hair_view`: from 2 on the hair is remapped as above; a **front** view (0) grows the back side's hair on the front side too
  (the remapped back half mirrored about the head's middle: the curtain, the temples, the back strands), the hairline opened in the middle
  as wide as the face shows it on its front side, a column kept at each temple; a slight view (1) the same with the front side a column
  narrower. Cached once a look per facing.
- `FolkFacing.relight`: FolkHair lit a hair from the drawing's side (a highlight a row under the crown just left of the middle, the
  strands' left edges below the eyes a step down). A grown pixel, and every pixel of a left facing (mirrored after), keeps its own tone
  less the light its source place had and plus the light its new place has as the screen shows it: the strands and streaks stay, the light
  stays where the world's light is (tested: a left facing's hair is not the right one's mirror image).
- The kit's face is lit from the world too; a head drawing (not the kit's) is still mirrored with its light.

## Not yet

- A head drawing (not the kit's) is still mirrored with its light for a left facing; no head has a drawn back.
- Hair is grown for the front from the 3/4 hair (its back half mirrored), not generated per facing from its spec; a hat is remapped only.
- The small-turn band is the front's only: a 3/4 head glancing to 1 or 3 turns its eyes with the facing (3/4+ narrows the far eye).
- The baked renderers and the Python reference draw the old head (turn slides it, no ears).
