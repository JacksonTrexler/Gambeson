# Folk Starnest demo: lighting tags, the death knight, starmen, parties, powered star tiles ??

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

Jackson, 2026-12-27 (later): "use gambeson starnest scenario: its in space, uses star tiles / work with mac session to learn more, use
tile creator to spin up a few powered tiles: heal, empower, protect, energize, / negative: debuff, daze, damage / tone down darkness in
demoscene slightly, unlit units should still be fairly visible, as if at night."

Later (Dec 27): "use starman sprite for starmen in this scenario"; "starmen should have a subtle yellow fiery glow ... a subtle tether
from them to nearby siphoned units ... siphoned units become pale ..., they move slower too"; "another nearby villager in demo scene
unconscious, have them kneel and use sleep, full drain" (docs/folk/spirits.md).

**Staging.** The sentence about who protects whom reads two ways; the scene stages it as: the two starmen float beside the star nest,
guarding the tired villager dozing in it; the classic party comes in from the west, the randomized party (led by the energetic fighter)
from the east; the gaunt death knight watches from the dark above the nest.

- Scene: `Scenes/folk_demo_dark.tscn` (`Scripts/FolkDemoDark.gd`). Capture: `Util/folk_demo_capture.gd` (needs xvfb, see its header):
  `starnest-demo.gif` (3x, exactly 24 fps: 192 frames over 8.0 s, ffmpeg's 4 and 5 cs delays), `starnest-demo.png`, close-ups
  `starnest-nest.gif`, `starnest-west.gif`, `starnest-east.gif` (4x) in screenshots/tavern; `python3 Util/starnest_tiles.py` the
  labelled sheet of the seven powered tiles, `starnest-tiles.png` (drawn by `tileforge.compose`, the Python reference of the battles'
  Ground layer). (The first dark-meadow captures, `demo-*`, are kept as they were.)
- Code: `addons/paperdoll/folk_light.gd` (`FolkLight`: lighting tags, the cut's lights and auras, the shading maths on the CPU),
  `addons/paperdoll/folk_light_rig.gd` (`FolkLightRig`: gathers the lights each frame, feeds the shader),
  `addons/paperdoll/shaders/folk_lit.gdshader`, `addons/paperdoll/folk_party.gd` (`FolkParty`: the randomized party),
  `FolkCombat.energized` (the energetic idle), `FolkHair.sway_curls` (curls that sway).
- Data: `Assets/rigs/folk.d/78-demo.json` (written by `python3 Util/folk_demo.py build`: catalogue entries, item tags, the energetic
  modifier, lighting defaults, the party's pools). Art: `python3 Util/folk_demo.py art` (the shadow greatsword, the greataxe, the star
  nest, the night meadow tiles).
- Presets (`Assets/uv/folk/runtime/`): `u-death-knight-ai`, `u-spirit-lightning-ai` (was `u-starman-ai`; the spirits:
  docs/folk/spirits.md), `u-villager-tired-ai`, `u-villager-drained-ai`, `u-wizard-classic-ai`,
  `u-paladin-ai`, `u-rogue-hooded-ai`, `u-barbarian-greataxe-ai`, `u-fighter-curly-ai`.
- Tests: `Tests/folk_demo_test.gd`. Quick look at one figure: `godot --headless --path . -s Util/folk_demo_peek.gd -- <fig> <anim> <fps>
  <out.png>`.

## The Starnest map

There is no Starnest scenario: Starnest is the top skill of the Starbuilding tree (`Skills/starnest.tres`, `Behaviours/star_place.gd`
`_nest`), which grows generators from the cell it's cast on, SPACING (6) apart, each wired by a straight starpane run to the one it grew
from, and lays the star flooring by the Astral Nexus's rules. `FolkDemoDark.space_map()` does exactly that on a 16 x 10 map: cast on
`NEST_CELL` (7, 4), two generators grown west and east (`GROWN`), a starpane spur north (`SPUR`, the death knight's perch), laid by
`AstralNexus.layout()` (startile platforms PLATFORM 2 round each generator, starpanes, walkways, Stardust; its rng seeded `MAP_SEED`),
the Astral Nexus's void (`Terrain/astral_void.tres`) everywhere else. The villager's nest sits on the first generator; the starmen float
on the cells beside it; the classic party stands on the west generator's platform, the randomized party (with the fighter) on the east's.

It is drawn as a battle draws its ground: a logic `TileMapLayer` whose tiles carry their `Terrain` (custom data `terrain`) under a
`GroundLayer` (the dual grid of each terrain's `TileLook`, composed once into the shared atlas; not in headless runs), both with the rig's
map material. Units stand on cells (`FOOT`: a frame's top-left 6 px above its cell's).

## Powered star tiles (the tile creator)

Made with the tile creator's one verb layer, as an agent, with the seven words themselves (wt5-powerwords, merged from main):
`Util/god tile "<Name> ??" starfloor <ramp> <glow> <parts> --on-turn-end <word> --agent`, saved where it saves them
(`Terrain/<id>.tres` with its `.recipe.json`, `Tiles/<id>.png`; `python3 Util/tileforge.py render <id>` for `Assets/tiles/ref/`). The
Ground layer dresses each with its power sigil (wt5-powerlook: picked from the effect's sign; helpful bottom-right, harmful bottom-left).
Each lies under a unit, on its cell and the one in front of it (`powered_cells`), and the unit shows what it does (`SHOWS`):

| word | tile | look words | turn-end effect (`--on-turn-end <word>`) | unit, what it shows |
|---|---|---|---|---|
| heal | Healing Star ?? | `plant.moss glowy starmotes` | `heal` (regen 10 %) | paladin: a green aura |
| empower | Empowering Star ?? | `shrine.gold bright gleam starmotes` | `empower` (damage +15 %) | barbarian: a gold aura, the axe `radiating` |
| protect | Warding Star ?? | `liquid.deep bright gleam stardrift` | `protect` (mitigate +20 %) | fighter: a blue aura |
| energize | Energizing Star ?? | `liquid.pond glowy starmotes gleam` | `energize` (AP +10 %) | wizard: `energetic`, the free hand `sparking` |
| debuff | Withering Star ?? | `star.dust glowy bubbles simmer` | `debuff` (damage -15 %) | random 1: the `exhausted` emote |
| daze | Dazing Star ?? | `star.way glowy stardrift simmer` | `daze` → `dazed` (AP -10 %) | random 2: the `squint` emote |
| damage | Searing Star ?? | `cloth.crimson glowy spikes cracks` | `damage` → `venom` (poison 4 % a turn) | random 3: wounds (dirt 2, blood 2, blood_mouth 1), `hit_front` twice a loop |

Notes from making them: a hex tint (`#rrggbb`) and the glow verb both tripped `tile_qa` OFFRAMP (no shipped tile used a glow before):
the glow's wash and its halos blend a pixel toward the glow colour more than once. `tile_qa.glow_mix` now counts a colour on the line
from a ramp tone (or a point between two, where a sheen lifted it) to the glow colour, within `GLOW_SLACK` (4) a channel, as declared.
Tints are named ramps (they pass); parts that imply `water`/`wet` (ripple, current) or `ice` (frost) were left off so the tiles don't
take those rules; very light ramps (`star.pale`, `liquid.shallow`) burn out under their own light at night.

## The night: ambient, pools in their light's colour, tiles that light

`light` in `78-demo.json` (written by `python3 Util/folk_demo.py build`, `_night` there):

- `ambient` (`#6a7096`, was `#303452`): every lit pixel times it before any light: a moonlit night, unlit units read clearly
  (`test_night_is_moonlit`: their average brightness over 0.17, under 0.45). `gain` 125 (was 170) keeps the pools from blowing out on it.
- `pool_tint` (14 %) on the map, `unit_tint` (6 %) on units: each light's colour times its stepped strength times the share, added over
  the lit pixel (shader uniform `tint`; `FolkLight.shade(..., tint)` the same on the CPU): a warm pool on green ground reads warm, not
  greener. The map path (rim 0) takes no moon and no back on the CPU either, as the shader.
- `tile_light` (radius 20 + 6 a glow level, power 35 + 10 a level, colour its ground ramp's three-quarter tone lightened `lift` 20 %,
  flicker 1) and `generator` (`#ff9a48`, 44, 80, flicker 2): `FolkDemoDark.tile_light(terrain)`, the lights a glowing tile and a generator
  give off, added as the rig's statics (the nest's own light stands for the generator under it). The starmen's body light is 46 px now
  (was 60), so the nest's middle isn't one lavender blur.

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

The starmen are **the game's Starman art** (`Units/Starman.png`, `STARMEN`), drawn full-bright (beings of starlight): centred on their
cells, feet `combat.float.air` (3) px over the floor line, bobbing a pixel by `float.bob` (a phase every quarter second, each on its own
beat). Each glows by its power (`STARMEN`: power, most; `FolkSpirit.level`, `FolkSpiritFx.add_glow`): the west one at 18 of 20 (level
4), the east one at 7 of 20 (level 2), with a body light of that level (a static: the bob is a pixel). The composed starman is now the
**Spirit of Lightning** (`u-spirit-lightning-ai`, the spirits' template) and shows in the spirit samples. The star nest
(`Assets/props/star-nest-*-ai.png`): a woven bowl in two halves, the back behind the villager, the front rim over its shins; its star
motes drawn with the glow material; a static light. The villager (`u-villager-tired-ai`: `drowsy`, bags 1) plays the `doze` emote,
then `sleep` (faces.md), on its tree.

**The siphon** (`SIPHON`): both villagers are being drained. The dozing villager (HP 15/22, Energy 5/18: pallor 2, 0.76 speed) by both
starmen; the **sleeper** (`u-villager-drained-ai`, cell east-south of the nest, moved `SLEEPER_AT` to kneel at its near rim, facing it)
by the east one, drained dry (HP 1/20, Energy 0/16: pallor 4, 0.52 speed). The sleeper holds `KNEEL` under everything it plays (both
knees down, shins back along the floor: `ll [-4, -85]`, `lr [6, -80]`, stage kneel) and loops the `sleep` emote (its slump: lean, head,
arms). A tether of glitter runs from each to each starman draining it (three; `FolkSpiritFx.add_tether`), and each takes its pallor on
its own materials. The scene steps every tree itself (`advance`: dt x `speed_of(name)`, the emotes too), so a drained unit plays slower.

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

- The glowing tiles' specks are drawn on the map material, so the night darkens them like the ground (only their light shows how they
  glow); a tile's glow could take the glow material as the nest's motes do.
- The powered tiles' looks differ by ramp, sheen and decal only: the creator has no swirl, shield or spark part yet (daze, protect and
  energize read by colour and their unit's show more than by their pattern).
- Starpane wires between generators SPACING apart are mostly covered by the platforms (one or two panes a wire on this small map).

- The lighting is the demo's rig: battle units (`Unit`, isolated trees with the unit's own shader) don't take the lit materials yet.
- Light doesn't cast shadows (a unit between a light and another doesn't block it); rim tests a part's own texture, so internal part
  edges catch rim light too.
- The Python reference draws none of this (live tree only): the curls' sway, `pose_keys`, auras.
- The baked fallback (`UvFolk.frames`) gets the energetic idle and the float (through `pose_of`), not the sway or the lighting.
