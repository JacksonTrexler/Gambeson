# Folk dark demo: lighting tags, the death knight, starmen, parties ??

All runtime composition (docs/folk/runtime.md): every unit is a live `FolkTree`, posed by tags and modifiers, lit by its own part tags.
Jackson, 2026-12-27:

- "what does gaunt/death knight look like using this system applies to one of the dark shadowey swords in imported assets? or at least a
  big sword tweaked ingame to look shadowy."
- "float animation style, legs hanging in air knees slightly bent ^ starmen use this."
- "demo scene of tired villager in a star nest, two nearby starmen, protected a randomized adventuring party, and a traditional adventuring
  party: classic Wizard, paladin, rogue, barbarian with 2h axe. map is dark, emissives should be more brilliant / visible and have greater
  visual impact on sprites. extend lighting unit component tags as necessary."
- "fighter should have an energetic idle animation and bouncy, long curly hair (3:4 curl segments that sway)"
- "share gif of the demo scene"; "use composition / tags heavily"

**Staging.** The sentence about who protects whom reads two ways; the scene stages it as: the two starmen float beside the star nest,
guarding the tired villager dozing in it; the classic party comes in from the west, the randomized party (led by the energetic fighter)
from the east; the gaunt death knight watches from the dark above the nest.

- Scene: `Scenes/folk_demo_dark.tscn` (`Scripts/FolkDemoDark.gd`). Capture: `Util/folk_demo_capture.gd` (needs xvfb, see its header):
  `demo-dark.gif` (3x, 24 fps, one 8 s loop), `demo-dark.png`, close-ups `demo-deathknight.gif`, `demo-starmen.gif`,
  `demo-fighter-hair.gif` (4 to 6x) in screenshots/tavern.
- Code: `addons/paperdoll/folk_light.gd` (`FolkLight`: lighting tags, the cut's lights and auras, the shading maths on the CPU),
  `addons/paperdoll/folk_light_rig.gd` (`FolkLightRig`: gathers the lights each frame, feeds the shader),
  `addons/paperdoll/shaders/folk_lit.gdshader`, `addons/paperdoll/folk_party.gd` (`FolkParty`: the randomized party),
  `FolkCombat.energized` (the energetic idle), `FolkHair.sway_curls` (curls that sway).
- Data: `Assets/rigs/folk.d/78-demo.json` (written by `python3 Util/folk_demo.py build`: catalogue entries, item tags, the energetic
  modifier, lighting defaults, the party's pools). Art: `python3 Util/folk_demo.py art` (the shadow greatsword, the greataxe, the star
  nest, the night meadow tiles).
- Presets (`Assets/uv/folk/runtime/`): `u-death-knight-ai`, `u-starman-ai`, `u-villager-tired-ai`, `u-wizard-classic-ai`,
  `u-paladin-ai`, `u-rogue-hooded-ai`, `u-barbarian-greataxe-ai`, `u-fighter-curly-ai`.
- Tests: `Tests/folk_demo_test.gd`. Quick look at one figure: `godot --headless --path . -s Util/folk_demo_peek.gd -- <fig> <anim> <fps>
  <out.png>`.

## Lighting as part tags

On any part the figure's `part_tags` name (joints, items, aliases; inherited by the parts below, `!` parent_only, `-tag` takes one away),
plus the head's own layers by name (`eyes`, `hair` for all its layers, `helm`, `beard`, `face`):

| tag | the part |
|---|---|
| `light=#rrggbb` | gives off light of that colour (itself lit as anything else) |
| `glow=#c` / `emissive=#c` | shines: drawn full-bright (the night doesn't darken it) and gives off light |
| `aura=#rrggbb` | wears a halo: a 1 px ring round it where nothing else is drawn (55 % beside, 25 % at the corners), full-bright; gives off light |
| `light_radius=N`, `light_power=N`, `flicker=N` | how far (px), how strong (percent; negative drinks the light round it), 0 steady .. 3 guttering |
| `radiant`, `embers`, `frost`, `arcane`, `lightning`, `venom`, `sparking`, `radiating` | the magic tags shine (their specks and tints full-bright) and give off their own colour |
| `shadow` | darkens round it (power -45) besides its wisps |

Material tags (`material_tags`, a starry robe's `robe_pattern`, a staff's `weapon_head`) give off light too when every key carries a
lighting tag (otherwise their overlay mixes lit and unlit changes, a fabric's trail with a pattern's glow, and stays lit as the rest).

- **The cut** (`FolkTreePose.cut` → `FolkLight.cut_hook`): glowing layers are marked `glow`, auras added (`aura@<part>`), and the cut
  carries its lights: `{part, at (the middle of the part's pixels), colour, radius, power, flicker}`. `FolkTree.lights()` gives them in
  world px. `render()` includes the auras (exports keep the halo).
- **The shading** (the shader; `FolkLight.shade` is the same maths on the CPU, for tests and exports): ambient plus each light within
  its radius: `(1 - d / r)` stepped up to 4 whole bands (rings of light, never a smooth ramp), squared (a bright core, a faint rim), times
  power, `gain` and colour; per game pixel (the world position floored). On units the light is **directional**: a pixel whose neighbour
  toward the light is empty (an edge facing it) takes `rim` (70 %) more, one whose neighbour away from it is empty takes `back` (30 %)
  less; a faint **moon** (`moon.color`, `moon.dir` up-left) lights the edges facing it, so silhouettes read in the dark. A unit's own
  lights reach it at `self` (30 %): a glowing sword doesn't burn out the hand holding it; no lit pixel goes past `most` (140 %), so only
  what shines is the brightest thing on screen (`glow_boost` 125 %).
- **The rig** (`FolkLightRig`): `add_tree` before `build` (each tree gets its own copy of the unit and glow materials: its `self_id`),
  `add_static(at, tags)` for set pieces (the nest: `light=#f0d070`, radius 40, power 110, flicker 1), the map's layer takes `map_mat`
  (no rim). Each frame: the statics and every tree's lights, flickered (`light.flicker` rows by phase), strongest first, at most 32.

## The death knight

`u-death-knight-ai`: tall, thin build (`arm_w`, `leg_w`, `torso_w` -1), posture 2, knees 1, grey skin, dark plate, long grey hair, its
own pose keys `pose_keys: {lid: 1, bags: 2}` (new: a figure's face and stance keys under every pose, an emote's win) for sunken eyes,
eyes `glow=#ff2a40`, `relaxed` so the greatsword hangs low instead of before its face. The sword is **the imported void-shades dark
sword** (`Assets/sorted/sheet-base-sprites-void-shades-monsters-auto/weapon-dark-sword.png`) brought in through the catalogue as
`shadow-greatsword` (two_hand, blade, point; glint): its 45-degree drawing is the icon itself, set so its wrap under the guard is the hand
(12, 12); its rest drawing (nne) redrawn from it three rows a column in the icon's own colours. Tagged
`aura=#9a4cff, shadow, after_image=3:40, fast_motion=2`: a violet halo that shines round a nearly black blade, shadow wisps, ghosts and a
smear as it swings. The two-handed preset (`twohand`) and the grip solve are the claymore's.

## Starmen and the star nest

`u-starman-ai`: small, modifier `float` (combat.md: 3 px up, a slow 1 px bob over 8 phases, legs hanging with the knees bent, swaying),
blue-white skin, a stiff wild crown of gold spikes tagged `glow` and `aura` (a star), gold glowing eyes, a short starry robe whose
pattern radiates, and `light!` on the body (parent_only: one light, radius 60). The star nest (`Assets/props/star-nest-*-ai.png`): a
woven bowl in two halves, the back behind the villager, the front rim over its shins; its star motes drawn with the glow material; a
static light. The villager (`u-villager-tired-ai`: `drowsy`, bags 1) plays the `doze` emote, then `sleep` (faces.md), on its tree.

## The energetic fighter and the curls

- Modifier **energetic** (`combat.energetic`; `FolkCombat.energized`, after the float in `FolkCombat.after`): in the idle loops, 8
  phases: a 1 px bounce on the up beats (`air`), the weight shifting foot to foot (`x`, `lean`), both knees dipping on the low beats
  (`FolkBuild.kneed`: the lower foot stays down, so the body sinks), the arms a beat behind (not on a two-handed grip), the head bobbing,
  the loose hair swaying the other way (`sway`) and bouncing (`hair` up/down). The walk and blows are untouched.
- **Curls that sway** (`FolkHair.sway_curls`, live tree): a generated hair with `"sway": 1..2` in its spec swings its loose strands
  curl by curl: the strands' rows in bands of the curl's height (`seg`: seg_len - 1), each band moved whole by round(amount x band / last
  band), the top curl holding, the lowest swinging furthest. The amount is the pose's `sway` (the energetic idle: -2..2), a run's lean
  or a strong jostle (`FolkHair.sway_amount`).
- `u-fighter-curly-ai`: nimble, energetic, long copper curls (`curly`, `length: long`, `seg_len` 4: about four curls a strand below the
  crown; `bouncy` material tag), cuirass, sword and round shield, the sword's warm `light`.

## The parties

- Classic: `u-wizard-classic-ai` (blue robe and pointed hat with gold stars, a flowing beard, a staff whose head is `arcane` and gives
  off violet light), `u-paladin-ai` (full plate, a bastard sword in one hand, the holy symbol `radiant` in the other, alert),
  `u-rogue-hooded-ai` (an elf, hood up, a dagger in each hand, paranoid, `fast_motion=3` and `after_image` on the knife arm),
  `u-barbarian-greataxe-ai` (large, wild red hair and beard, bare chest, the new **greataxe**: two_hand, heavy, blade, so it swings with
  the maul set).
- Randomized: `FolkParty.member(seed, i)` / `party(seed, n)`: species, body (halflings small, dwarves stout), style, outfit, skin, hair
  style and colour, eyes, ramps, a main item from the catalogue, an off item only where the hand rules allow it (`FolkItems.fits`, never
  beside a two-handed item), maybe a magic glow on the focus or the weapon, maybe a mood (alert, relaxed, energetic), `fast_motion` on
  the weapon arm. `FolkParty.problems(fig)` names anything invalid; the test runs 50 seeds. The scene's seed is `party_seed` (7).

## Not yet

- The lighting is the demo's rig: battle units (`Unit`, isolated trees with the unit's own shader) don't take the lit materials yet.
- Light doesn't cast shadows (a unit between a light and another doesn't block it); rim tests a part's own texture, so internal part
  edges catch rim light too.
- The Python reference draws none of this (live tree only): the curls' sway, `pose_keys`, auras.
- The baked fallback (`UvFolk.frames`) gets the energetic idle and the float (through `pose_of`), not the sway or the lighting.
