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
  labelled sheet of the seven powered tiles, `starnest-tiles.png`, and `python3 Util/starnest_style.py sheet` the style guide's sheet,
  `starnest-style.png` (drawn by `tileforge.compose`, the Python reference of the battles' Ground layer). (The first dark-meadow captures, `demo-*`, are kept as they were.)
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

**Light orbs (Dec 29).** Jackson: "offhand "weapon" holding magic light / element ball to illuminate "magic lightsource"". The rogue,
out past every light at the west platform's edge, carries a small radiant light in its off hand (for its second dagger), the wizard a flame
orb (`FolkDemoDark.ORBS`; docs/folk/magic.md "Light orbs"): each lights its holder, its neighbours and the floor. The rogue walks
(`WALKS`: two cells east at 2.0 s, back at 5.4 s, in whole pixels, facing the way it goes, then turned back the way it stood), so its
pool of light moves across the rock. Capture `-- main=r16-demo crops=0` (`r16-demo.gif`, 3x, 24 fps).

## The Starnest style guide ??

Jackson, Dec 27 (verbatim): "artificial star tiles / circuits are a little bit like boardgame tiles: think green square white plus on it,
smooth yellow tiles for star tiles with star pattern, aether or celestial glass for starpanes. Generators have orange power star symbol on
them. / Include chunks of plain purple rock the circuits embed into: they bleed into the rocks the tiles infest but freestanding / next to
one another clean boundaries of grid tile system. / use starman sprite for starmen in this scenario."

How the tiles follow it (all of it data the Ground layer already reads, plus one edge setting; `python3 Util/starnest_style.py build`
rebuilds everything below, `sheet` draws `screenshots/tavern/starnest-style.png`):

- **A circuit tile** is a smooth face (ground `circuitface ??`: one tone, its ramp's face), a **bevel** (prop `bevel`, 32 x 32: a dark
  outline, a lit top and left, a two-pixel lower side, drawn in the face's own ramp through its `ground` slot) and a **bold symbol**
  (prop `sym_*`: a tone-2 fill lit on its top-left rim, a tone-0 drop shadow down-right, in its own ramp). Props sit on their world cell,
  so every circuit cell is a whole square tile; the grout between two tiles is their two outlines.
- **Startile**: smooth yellow (`circuit.star`) with a star pattern (prop `starface`: an embossed star and four twinkles). **Cracked
  startile**: duller yellow, split corner to corner (`crackface`). **Starpane**: aether glass (ground `glassface ??`: two close cool blues
  in soft blotches, the refraction; `gleam` streaks; `starmotes` seen through it; the bevel lit cyan). **Generator**: dark steel with an
  orange power star (`sym_power_star`).
- **Powered tiles**, board-game pairs (colour and shape, so they read without colour too): heal green + white plus, empower red + white
  chevron, protect blue + white shield, energize teal + white bolt; the harmful ones on dark faces with coloured symbols: debuff slate +
  amber down arrow, daze plum + pink spiral, damage black-red + red skull. A tile's own symbol says its power, so the dresser adds no
  corner sigil over it (`sigil_shown` in `Assets/tiles/tiles.d/40-starnest.json`; a generator's power siphon says energize, its power star
  says it). Tiles without a symbol keep the corner sigils (wt5-powerlook).
- **Purple Rock** (`Terrain/purple_rock.tres`, Jackson's own words, so no ` ??`): plain rock, ground `purplerock ??` (`rock.purple`),
  a rough edge (`edge_rock`, priority 1), tags `rock`, `stone` (ordinary rock rules).
- **The blends: one new edge setting.** Every circuit has the grid edge `edge_grid` (`TilePart.grid`, `bleeds`, `bleed`): over any lower
  look it covers its own cells exactly (the dual-grid mask is its corners' quadrants whole: a clean square at the grid line), and only over
  a look whose ground is in `bleeds` (`purplerock`) does its rough mask, pushed outward by `bleed` (0.16), spill into that look's cells.
  So a circuit inside rock creeps into it, a circuit beside another circuit, or over the void, meets it on a clean grid line, and the rock
  meets the void with its own rough edge (the void's violet rim round both). `TileCompose.look_mask` / `tileforge.look_mask`, at 0 px
  parity (`Assets/tiles/ref/_starnest.png`, `folk_demo_test.test_starnest_blends_match_the_reference`). An edge without `grid` draws as
  before, byte for byte.
- **One word for agents**: `boardgame` (an adjective in `40-starnest.json`: `ground circuitface`, `edge grid`, `over 5`, `part bevel`).
  The seven were remade with it: `Util/god tile "Healing Star ??" boardgame circuit.heal glowy sym_plus --on-turn-end heal --agent`.
  The star terrains and the rock went through `Util/tile.py part` / `art` (the shipped startile, cracked startile, starpane and
  generator: game-wide, rules untouched).

## The Starnest map

There is no Starnest scenario: Starnest is the top skill of the Starbuilding tree (`Skills/starnest.tres`, `Behaviours/star_place.gd`
`_nest`), which grows generators from the cell it's cast on, SPACING (6) apart, each wired by a straight starpane run to the one it grew
from, and lays the star flooring by the Astral Nexus's rules. `FolkDemoDark.space_map()` does that on a 16 x 10 map: cast on
`NEST_CELL` (7, 4), two generators grown west and east (`GROWN`), a starpane spur north (`SPUR`, the death knight's perch), laid by
`AstralNexus.layout()` (startile platforms PLATFORM 2 round each generator, starpanes, walkways; its rng seeded `MAP_SEED`), the Astral
Nexus's void (`Terrain/astral_void.tres`, with main's starry sky, wt9-starsky) everywhere else. To the style guide (`rock_cells`): each
generator's platform sits in a chunk of Purple Rock (`ROCK_REACH` 4 out, Manhattan, one more by cell hash; never `ROCK_SIDE` 3 or more
across, so the gap columns between the chunks stay void; never north of the nest's platform, so the spur stands over the void), plus a few
free-floating chunks (`ROCKS`). The layout's Stardust isn't laid (the rock is the ground round the nest). The wires between the chunks
are single starpanes over the void (freestanding: clean edges); the platforms' rims creep into the rock; the spur's pane and walkways
stand clean over the void. The villager's nest sits on the first generator; the starmen float on the cells beside it; the classic party
stands on the west generator's platform, the randomized party (with the fighter) on the east's.

It is drawn as a battle draws its ground: a logic `TileMapLayer` whose tiles carry their `Terrain` (custom data `terrain`) under a
`GroundLayer` (the dual grid of each terrain's `TileLook`, composed once into the shared atlas; not in headless runs), both with the rig's
map material. Units stand on cells (`FOOT`: a frame's top-left 6 px above its cell's).

## Powered star tiles (the tile creator)

Made with the tile creator's one verb layer, as an agent, with the seven words themselves (wt5-powerwords) and the style guide's
`boardgame` word: `Util/god tile "<Name> ??" boardgame <ramp> glowy <symbol> --on-turn-end <word> --agent`, saved where it saves them
(`Terrain/<id>.tres` with its `.recipe.json`, `Tiles/<id>.png`; `python3 Util/tileforge.py render` for `Assets/tiles/ref/`). Each lies
under a unit, on its cell and the one in front of it (the one behind where the front one is a wire: `powered_cells`), and the unit shows
what it does (`SHOWS`):

| word | tile | look words | turn-end effect (`--on-turn-end <word>`) | unit, what it shows |
|---|---|---|---|---|
| heal | Healing Star ?? | `boardgame circuit.heal glowy sym_plus` | `heal` (regen 10 %) | paladin: a green aura |
| empower | Empowering Star ?? | `boardgame circuit.empower glowy sym_chevrons` | `empower` (damage +15 %) | barbarian: a gold aura, the axe `radiating` |
| protect | Warding Star ?? | `boardgame circuit.protect glowy sym_shield` | `protect` (mitigate +20 %) | fighter: a blue aura |
| energize | Energizing Star ?? | `boardgame circuit.energize glowy sym_bolt` | `energize` (AP +10 %) | wizard: `energetic`, the free hand `sparking` |
| debuff | Withering Star ?? | `boardgame circuit.debuff glowy sym_arrow_down` | `debuff` (damage -15 %) | random 1: the `exhausted` emote |
| daze | Dazing Star ?? | `boardgame circuit.daze glowy sym_spiral` | `daze` → `dazed` (AP -10 %) | random 2: the `squint` emote |
| damage | Searing Star ?? | `boardgame circuit.damage glowy sym_skull` | `damage` → `venom` (poison 4 % a turn) | random 3: wounds (dirt 2, blood 2, blood_mouth 1), `hit_front` twice a loop |

Notes from making them (the first, PR 20, look): a hex tint (`#rrggbb`) and the glow verb both tripped `tile_qa` OFFRAMP: the glow's wash
and its halos blend a pixel toward the glow colour more than once. `tile_qa.glow_mix` counts a colour on the line from a ramp tone to the
glow colour, within `GLOW_SLACK` (4) a channel, as declared. Tints are named ramps; parts that imply `water`/`wet` or `ice` are left off
so the tiles don't take those rules. `god tile` refuses a name that's taken: the old tile files go first (their gids change).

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
- The circuits' creep into the rock is the circuit's own face in rough lumps: it doesn't draw traces or a darker inlay yet.
- Starpane wires between generators SPACING apart are one pane a wire on this small map (the platforms cover the rest).
- Purple Rock is plain: no decals or height; the void's starry sky (main) is untouched.

- The lighting is the demo's rig: battle units (`Unit`, isolated trees with the unit's own shader) don't take the lit materials yet.
- Light doesn't cast shadows (a unit between a light and another doesn't block it); rim tests a part's own texture, so internal part
  edges catch rim light too.
- The Python reference draws none of this (live tree only): the curls' sway, `pose_keys`, auras.
- The baked fallback (`UvFolk.frames`) gets the energetic idle and the float (through `pose_of`), not the sway or the lighting.
