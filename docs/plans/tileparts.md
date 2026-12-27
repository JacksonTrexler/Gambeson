# Tile parts, visual tiling and player worlds (spec, branch `spec-tileparts`, 2026-12-27)

A plan, not code. The host splits section 4 into builder cards. The prototype is `docs/plans/img/tileparts-dualgrid-proto.py`
(plain python3 + PIL). Its output is `img/tileparts-dualgrid-ai.png` (a field) and `img/tileparts-masks-ai.png` (the 16 masks).

## Hard requirements and facts (dense, first)

- The user, 2026-12-27 (verbatim): "have mac session similarly expand and implement tileforge/worldforge to similar extent / components
  for tile parts to create new tiles in-game / visual tiling logic / players can use tiles to create their own setpieces, maps, scenarios,
  campaigns".
- The user, 2026-12-27 (verbatim, via the coordinator): "agents should be able to use similarly to humans: use hooks that both ui editor
  humans and agents can call similarly under same though process (want this tile to be green wet and glowy, apply poison effect on turn end
  etc.)".
- *"Similarly ... to similar extent" = the folk unit system's shape: tagged parts, material ramp slots, overlays in a `.d/` folder,
  Python generator tools with a Godot runtime held at pixel parity, an in-game editor and a QA tool that renders sheets and flags artifacts.
  The tile system is folk's sibling. It is not a copy: tiles have no skeleton and no poses, but they do have neighbours.*
- R5, R9-R13 (forges-requirements.md): Worldforge holds map, set piece and tile editors; it works in the editor and in game; it doubles as
  the dev tools; content is built from composable, atomic, configurable parts; tabs on one kit; Try it is the primary action.
- R20-R25: every edit is a short titled event. Replay from blank rebuilds the thing. The last value per title is its recipe.
- R26-R29, R68, R78: content carries a gid in metadata. Player content goes to `user://content/<kind>/` and is referred to as `user:<id>`.
  A player `.tres` can't name a PNG, so a player tile's look today is an inline ImageTexture, and its recipe carries the whole look as base64
  (`docs/recipes/terrain-example.json`).
- R80: `Util/god build <kind> --recipe <file> [--agent]` replays a recipe headless (`Util/recipe.gd`, builders by kind). `ForgeEditor.credit`
  marks agent work `ai = true` / ` ??`.
- Off limits: the folk renderers, `addons/paperdoll/` edits, Bioforge, the Tavern, `Assets/rigs/folk.d/`, units and Soulforge (sibling spec
  `spec-soulforge-2`). Reading or calling a static from them is fine (`PartOps.dye_ramp`).
- Target device about 4x slower than the M3. Budgets below are given at target (M3 x 4).

## 1. Where things stand

| Area | What exists | File(s) |
|---|---|---|
| Ground kind | `Terrain` resource: costs, tags, effects / afflicts / at_end, trap, layer, concealment (`looks_like`). `look: Texture2D`, one 32x32 picture, or none | `Scripts/Terrain.gd` (68 lines), `Terrain/*.tres` (32) |
| Tile art | 14 PNGs. `Tiles/placeholder.png` is the shared tile that `paint()` tints per terrain. 18 terrains, grass among them, have **no art**: they are the tinted placeholder | `Tiles/` |
| Drawing ground | One logic+visual `TileMapLayer` `$Map` (32 px, custom data `terrain`). `Battle.paint(c, t)` finds a tile carrying `t`, or makes an atlas source from `t.look`, or tints an alternative of the placeholder. **No transitions, edges or variation:** every cell is a hard square | `Battle.gd:6970`, `Scenes/arena.tscn` (+7 map scenes) |
| Heights | `Battle.heights`, drawn **every frame** by `Overlay._heights` as a wash plus 1.5 px cliff lines (about 1200 cells, 4 neighbour reads each) | `Overlay.gd:804` |
| Layers | `Battle.layers` (leaves, glass, flood, startiles), drawn every frame by `Overlay._stack`; illusions go through `lay_mirage` | `Overlay.gd:822`, `Battle.gd:5686/5696` |
| Fog memory | `Overlay.memory`, a desaturated copy of `$Map`'s cells | `Overlay.gd:374-445` |
| Tile editor | Worldforge Tile tab: the Terrain form, a 32x32 `PixelCanvas`, a 3x3 `TileSwatch` (beside a neighbour, beside itself), Try it | `TerrainBuilder.gd`, `TileDraft.gd`, `TileSwatch.gd` |
| Set pieces | Set piece tab: rows painted from a palette, tags, count, scatter. Stroke events `"Temple": ["Stone","Large"]` | `SetPieceBuilder.gd`, `RowsView.gd`, `SetPieces.gd`, `SetPieces/*.tres` |
| Maps | Map tab: ground, height and anchor tools, Fill only (no brush sizes, line, rect or stamp). `ArenaSetup.ground: Locale` | `ScenarioBuilder.gd`, `Arena.gd`, `Locale.gd` |
| Scenarios, journeys | Journeyforge: a `Journey` of steps (Scenario, ArenaSetup or Dungeon); scenario objectives are goal words. The active journey isn't saved; there's no picker on Home and no win gate (D3) | `Journey.gd`, `JourneyBuilder.gd`, `ScenarioTab.gd` |
| Agent path | `god build terrain --recipe` replays events, but a tile's look is a base64 blob, so an agent can't say "green, wet, glowy" | `Util/recipe.gd`, `Util/tile.py` (writes a flat placeholder) |
| User's own tile art | `Assets/arrivals/mapCraggyBend.aseprite`: 32x32 top-down sandy ground with a curved dark rock edge, a 4-tone ramp and soft rounded corners. `Tiles/ocean.gif`: 16x16 water, 7 frames, diagonal light streaks. No tile sheets in `Assets/sorted/` (units, icons, effects) | read-only |

**Missing against the user's words:**
- (a) Tile **parts**. A tile is one picture today.
- (b) **Visual tiling**: no transitions, edges or variation, and heights are lines.
- (c) A **verb layer** that people and agents share.
- (d) Map painting tools beyond tile-at-a-time and Fill: brushes, line, rect, stamping set pieces.
- (e) Placing **scenario** content on a map: side units by anchor exist, but there are no objective cells.
- (f) **Campaigns** that persist and can be picked.
- (g) A **tile QA** gate like `folk_qa`.

## 2. Design

### 2.1 Parts, the folk sibling

| Folk | Tiles |
|---|---|
| skeleton + parts + poses | a **ground** part plus stacked parts, **no poses**; **neighbours** take the place of poses |
| material slots + ramps (`ramps.json`, `recolor.py`) | the same ramps file: new material families `ground`, `stone`, `liquid` and `plant` join `Assets/parts/ramps.json` (or `Assets/tiles/ramps.json` if the folk owner objects); `PartOps.dye_ramp` makes a ramp from any colour |
| `folk.json` + `folk.d/*.json` overlays | `Assets/tiles/tiles.json` + `Assets/tiles/tiles.d/*.json` (parts, edge profiles, words, the tag dresser), merged by name order the way `rig.py merge` does |
| `Util/folk*.py` (reference) + `addons/paperdoll/*` (runtime), held at parity | `Util/tileforge.py` (reference) + `Scripts/Tiles/TileCompose.gd` (runtime), held at parity by a test and `tile_qa --godot` |
| material tags (`soaked`, `metallic`, `dirty`, magic effects) | part tags that **both** visuals and rules read (2.3) |
| live part tree (FolkTree) | not live: tiles are **baked into an atlas** (section 3) |
| Bioforge / Tavern | Worldforge's Tile tab, called **Tileforge** in the docs only. The tab keeps the user's name "Tile" |
| `folk_qa.py` | `Util/tile_qa.py` (2.8) |

**`TilePart ??`** (`Scripts/Tiles/TilePart.gd`, a Resource; shipped parts in `Assets/tiles/parts/<id>.tres`, player parts inline). Each part
has an `id`, a shown `name`, a `kind`, `tags: Array[StringName]`, `slots` (material slot -> ramp name) and the kind's settings, every one an
`@export` with its comment.

| kind | what it draws | settings (T0 knobs) |
|---|---|---|
| `ground` | the tile's body: a 4x4-tile **macro texture**, periodic, from ramp tones over two noise octaves, or a hand-drawn texture (`drawn`) | scale, octaves, tone cut points, seed |
| `edge` | the **profile** of where this ground meets another: roughness, lump scale, despeckle (no islands under N px), seed. It makes the 16 dual-grid masks (2.4) | rough 0.22, lumps 4, min_island 3 |
| `decal` | scattered small marks (pebbles, tufts, cracks, puddles), placed by cell hash, never across a cell edge | sprite list or a generator (dot, tuft, crack), density, ramp slot |
| `prop` | one centred object (a stump, a rock, a bones pile). Visual only unless its tags carry a rule | sprite, offset |
| `sheen` | a wet gloss: the light tone pushed along a diagonal on the ground's own pixels | strength, angle |
| `glow` | emissive: light-tone specks plus a soft halo, with 2 to 4 pulse frames | level 1-3, colour, pulse frames |
| `liquid` | animated water, lava or ooze: N frames (the user's ocean.gif: 7 frames, diagonal streaks) | frames, fps, streak angle |
| `cliff` | the face at a height drop: a lit rim on the high side and a shadow below (2.5) | rim, face px a level, shadow |
| `drawn` | a hand-drawn 32x32 layer, the PixelCanvas's strokes kept as a part, so hand art and parts mix | pixels |

**`TileLook ??`** (`Scripts/Tiles/TileLook.gd`) is a Terrain's art as data:
- `parts: Array[TilePart]`, bottom-up, with exactly one `ground`;
- `edge: TilePart` (default `edge_soft`);
- `ramps: Dictionary[StringName, StringName]` (slot -> ramp; a tint is one entry);
- `priority: int` (who draws over whom at a transition; liquids low, raised stone high);
- `variation: int` (macro windows used, 1-16).

The new field is `Terrain.art: TileLook`, alongside `look`. *Tier 1: Terrain isn't Skill.gd; an unset `art` keeps today's path byte for byte.*
`look` stays the 1x icon, generated from `art` by `TileCompose.icon()`, so icon readers and `ContentCheck` keep working.

Shipped parts in wave 1 (names AI-made, so ` ??` on shown names): Turf ??, Loam ??, Flagstone ??, Ripple ??, Pebbles ??, Tufts ??, Sheen ??,
Glow ??, Soft edge ??, Hard edge ??. The art is procedural, drawn in the look of the user's craggy bend (D1).

### 2.2 Verbs: one layer for people and agents (the user's 12-27 direction)

**One intent-level verb layer. The UI is a thin skin over it, and agents call the same verbs through a CLI or recipe.**
- Same words, same order, same checks, same events either way.

`Scripts/Tiles/TileOps.gd ??` holds static verbs on a draft Terrain plus its `ForgeLog`. Each verb:
- resolves its words (`Words`, below);
- changes fields only through `ForgeLog.record` (one event, one title from the R24 vocabulary);
- returns `{ok, problems}` from the same `ContentCheck` / builder check the UI marks with.

| Verb | Event (title: value) | What it changes (only existing blocks) |
|---|---|---|
| `name(t, "Bog")` | "Name": "Bog" | `name` |
| `ground(t, "loam")` | "Ground": "Loam ??" | `art.parts[0]` |
| `part(t, "pebbles")` / `unpart` | "Part": "Pebbles ??" | `art.parts` |
| `tint(t, "green")` / `tint(t, "#5a8a3a")` | "Tint": "green" | `art.ramps[slot]` (a named ramp, or `dye_ramp` of the colour) |
| `tag(t, "wet")` / `untag` | "Tag": "wet" | `tags` (and the tag dresser adds Sheen, 2.3) |
| `glow(t, 2)` | "Glow": 2 | adds the Glow part at level 2 **and** tag `light` (2.3) |
| `edge(t, "hard")` | "Edge": "Hard edge ??" | `art.edge` |
| `over(t, 3)` | "Over": 3 | `art.priority` |
| `cost(t, 2)` / `exit_cost` | "Enter": 2 | `enter` / `exit` |
| `on_step(t, "soaked")` | "On step": "Soaked" | `afflicts` += `Effects/soaked.tres` |
| `on_turn_end(t, "poison")` | "On turn end": "Poison" | `at_end` += `Effects/venom.tres` (resolved by its Effect stat `poison`) |
| `while_on(t, "regen 0.1")` | "While on": "Regen" | `effects` += an inline Effect |
| `save(t, "con", "difficult")` | "Save": ["con","difficult"] | `save_stat`, `save_diff` |
| `layer(t, …)`, `trap(t, …)`, `conceal(t, …)` | "Layer"/"Trap"/"Conceal" | the Terrain groups as they are |
| `pixel(t, …)` | "Pixel": ["Pencil", "#e0705a"] | the `drawn` part (the old stroke event, kept) |

`Scripts/Tiles/WorldOps.gd ??` does the same for set pieces, maps, scenarios and journeys:

| Verb | Event | Changes |
|---|---|---|
| `paint(m, cells, tile)` | "<map name>": "Stone" (**the titles the Map and Set piece tabs already write**, so old recipes replay) | `Locale.rows` / `key` |
| `line`, `rect`, `brush(size)`, `fill` | the same title, value + shape word | ditto |
| `height(m, cells, h)` | "<map>": "Height 3" | `Locale.heights` |
| `stamp(m, piece, at)` | "Stamp": ["Temple", "4,6"] | lays the set piece's rows into the ground (2.7) |
| `anchor(m, side, cell)` | "Anchor": "Nemes" | `ArenaSide.anchor` (existing) |
| `objective(s, words, cells)` | "Goal": "Hold the shrine" | scenario goal words; a cell list waits on D3 for rules |
| `step(j, scenario)` | "Step": "Museum" (existing) | `Journey.steps` |

**Words, so "green wet glowy" works** (`Scripts/Tiles/Words.gd ??`, data in `tiles.d/10-words.json`). Each word resolves in this order,
first match wins:
1. A colour word or hex. The table maps plain colour words to ramps (green -> moss, brown -> loam, grey -> flagstone, blue -> ripple…), and
   the ramp names in `ramps.json` work as given. A hex goes through `dye_ramp`.
2. A tag word. Read from `Assets/content/known_tags.json` and `Glossary`.
3. An adjective. Read from the table: glowy/glowing -> `glow 1`, wet/soggy -> `tag wet`, mossy -> `part moss`, rocky -> `ground flagstone`,
   rough -> `tag rough` + `cost 2`.
4. A part name or id.
5. An effect: an `Effects/*.tres` id or title, then an Effect stat (poison -> venom).

An unknown word is **refused with the nearest known words**. The UI's search box and the CLI print the same refusal. Nothing is invented
silently. A new tag still goes through `mechanic.py tag`, the existing process.

**CLI.** `Util/god tile "<name>" <words…> [--on-step W] [--on-turn-end W] [--agent] [--to dir]` turns the words into TileOps calls in order.
It writes `<id>.recipe.json`, which is a list of verb events, then does Add to game through the existing `recipe.gd` path. Examples:
- `god tile Bog green wet glowy --on-turn-end poison --agent` gives "Bog ??" with `at_end` = venom.
- `god map Moat paint stone 3,4-8,4 stamp temple 10,2` does the same for a map.

`Util/tile.py new` keeps its role for res:// files and gains `--words` passed through to `god tile`, so one tool and one process serve both.

**The UI is a skin.** Every Tileforge control calls a verb:
- a colour chip calls `tint`;
- a tag chip calls `tag`;
- the Glow slider calls `glow`;
- a part card calls `part`;
- the Effects pickers call `on_step` / `on_turn_end`.

`Form`'s generic rows stay for the fields no verb covers (trap, layer, concealment) and still write through ForgeLog. Undo, redo, rewind
and History work the same on a CLI-made recipe opened in the forge (Start from a recipe).

**How the verbs reach rules: existing mechanics only, no new flags.**
- `on_turn_end` fills `Terrain.at_end`, which `Battle` already applies at turn end (Battle.gd:5102, Magic Stew).
- `on_step` fills `afflicts`, `while_on` fills `effects`, and `save` sets `save_stat`.
- `tag wet` is read by every rule that already reads `wet` (Battle.gd:7945 lists wet with water; douse, Undine). `glow` -> `light` is read
  as 2.3 says.
- A verb that needs a rule nobody has yet is refused, and a refactor-list line is logged. It is never a new Terrain flag.

### 2.3 One tag drives both visuals and rules

**The tag dresser** (`tiles.d/20-dress.json`): tag -> parts drawn whenever a tile carries the tag, at compose time and at run time.
- `wet` -> Sheen ??. `light` -> Glow ??. `burning` -> embers. `frozen` / `ice` -> frost. `rotting` -> mould.
- It runs both ways:
  - A Tileforge author who adds the Sheen part gets `wet` (a part's `tags` merge into the Terrain's `tags` at save, shown as chips).
  - A tile that **becomes** wet in battle (a Flood layer, a future "soak the ground" skill, anything that composes a tagged view) gets the
    sheen with no code. `Battle.terrain(c)` already composes layers into a view; the composer reads that view's tags.
- *The folk side has the same words (`soaked`, `damp`, `dripping`). Mapping "a unit stands on wet ground" to its doll's material tags is a
  one-table hook for the folk owner, so it's noted here and not planned: off limits.*
- `light`: the glow verb adds the tag. The rule reading is `Perception`'s `light` kind (zones). wt2-dress checks whether a terrain can
  source a light zone. If none can, it wires the tag into the existing Zone path the way `power_rank` radiates (`Battle.radiate`), as a
  [T1] new reader of an existing tag (digest moves only on maps with light tiles; none ship). Otherwise it's visual only, plus a
  refactor-list line.
- Concealment: a trap's visible art is its **`looks_like`** terrain's. Its transitions and signature use the perceived terrain, so the edge
  shapes never give a hidden trap away. This is a hard rule for wt1-dualgrid, with a test.

### 2.4 Visual tiling: dual-grid marching squares (chosen)

**Method.** The logic grid is unchanged: `$Map` cells still carry the `terrain` custom data that every rule reads (`Battle.ground_of`).
- A second, display-only `TileMapLayer` **`Ground ??`** is offset by half a tile (-16, -16). Each display cell's four corners are four world
  cells.
- Terrains present at the corners draw lowest `priority` first, as a full tile. Each higher one draws through **mask(bits)**: 4 bits, a bit
  set where that corner's priority is at least its own.
- The mask is the edge part's field, bilinear over the corners, plus **periodic** edge noise (period = one tile), thresholded at 0.5.
  Because the noise is periodic, 16 fixed masks per edge profile meet seamlessly across cells. They are 6 shapes up to symmetry.
- `$Map` is hidden (`self_modulate.a = 0`) when the Ground layer is on. Tile ids and custom data stay, so nothing else changes.

**Variation by hash.**
- The ground part is a periodic **macro texture 4x4 tiles** big. A display cell samples the window at (x mod 4, y mod 4), so fields show 16
  seamless windows and no tile repeats inside 4.
- Decals and props are placed by a visual hash of the cell and the map seed. They never draw from `Battle.rng`, so the soak digest holds.

**Composition cache.**
- A display cell's signature is the 4 corner terrains, the window, the decal pick and a height bitmask. Each unique signature is composed
  once into a dynamic atlas.

**Why not the others:**
- **Blob / 47-tile:** 47 tiles per terrain pair, or a strict hierarchy. Players can't author 47 tiles, and N terrains need about N² pair
  sets.
- **Godot's own terrain sets** (`set_cells_terrain_connect`): hand-authored peering bits per tile, aimed at the editor, slow to repaint at
  run time, and the class name clashes with our `Terrain`.
- **Per-cell marching squares** on the logic grid: the boundary runs through tile centres, so the ground under a unit reads as half another
  terrain. In the dual grid, boundaries fall on cell edges and a unit's own tile reads as its terrain.
- **Dual grid:** 16 masks per edge profile, generated from one part. Any terrain lies over any lower one with no pair art. It's
  neighbour-aware, corners included, by construction. The cost is a second layer and up to 4 terrains a cell, which the cache absorbs.

**Prototype result** (`img/tileparts-dualgrid-ai.png`, a 16x10 field of grass, loam path, water pond and raised flagstone; 4 parts per
ground from ramps):
- 187 display cells, **120 unique composed tiles**. A mostly grass field dedups far more.
- **0 edge pairs with a step over 3 px** across all 16x16 mask adjacencies.
- No visible repetition. Organic rounded edges close to the craggy bend.
- One flaw: 1 to 3 px islands near edges. Hence the `min_island` despeckle knob, and `tile_qa`'s SPECK check.

### 2.5 Elevation and layers

- **Heights:** the signature carries a 4-bit "corner higher than the lowest" mask. The `cliff` part bakes in a lit rim on the high side, a
  shadow below on south and east faces (1 px a level up to a cap) and the height wash (`LookTuning.height_step`). `Overlay._heights` then
  turns off when the Ground layer is on (a `LookTuning.overlay_heights` knob, default off), which removes a per-frame loop.
  *Top-down rim and shadow, no 3/4 offset (no facings; D3 asks).*
- **Layers:** in waves 1 and 2, `Overlay._stack` draws them as today. In wave 2 flood and liquids move to a second dual-grid display layer
  **`Over ??`** (water masks over the ground, animated frames), and the leaf, glass and lattice drawings stay in Overlay.
- **Illusions:** `lay_mirage` composes the illusory terrain like any other, through the same cache.
- **Liquids / animation:** a signature containing an animated part gets F frames laid in atlas columns. `TileSetAtlasSource` animation plays
  them on the GPU with no CPU per frame. Ocean.gif's 7 frames are the reference.
- **Glow:** baked, with 2 to 4 pulse frames as tile animation. **No `PointLight2D`** (cost on target).

### 2.6 Tileforge (the Tile tab grown)

The left column is the Look card, built from **part cards**:
- a Ground picker;
- an add-part row (chips by kind);
- each part with its ramp chips and one or two sliders;
- an Edge picker;
- an Over number;
- the hand-drawn layer (the existing PixelCanvas, now the `drawn` part).

There's also a **words box** that runs `Words` (type "green wet glowy", press Enter: the same verbs, the same events).

The preview is three views (`TileSwatch` grown, or `TileField ??`):
- the tile in a 6x6 field, showing variation;
- a 5x5 island of it in the Beside neighbour and the neighbour in it, showing transitions both ways by priority;
- the tile at 1x beside a unit-sized silhouette, for readability.

Problems are marks plus a count (R19), from the same check the CLI prints. Try it is as today: a patch in a trial arena through
`SetPieces.trying`. Pad: chips are Buttons, sliders are pad-steppable (R16). No instruction text (R18): how-to goes in
`docs/help/worldforge.md`.

### 2.7 Players building worlds

| Editor | Gains |
|---|---|
| Set piece | Paint through WorldOps. Line, rect and brush 1/2/3 (each its own event, keeping the existing title). Painter cells draw **through the composer** (autotiled), not flat swatches. Stamp another piece |
| Map | The same tools plus **Stamp** (a set piece's rows laid at a cell, one event, undoable). Height brush sizes. Crop and pad on resize (w96's undone). A **dual-grid preview** of the whole map at 1x. A side-in-water warning |
| Scenario (Journeyforge Scenario tab) | Pick a map (ArenaSetup) or scene, the sides (existing `ArenaSide`, existing unit scenes only: units stay Soulforge's), goal words, a party size. Objective cells are drawn as tile marks but carry no rule until D3 |
| Journey (campaign) | Shipped `Journeys/*.tres` (one example). A **Journey row on Home's Venture on** (a picker; `Home.features()` row edits stay small, R66). Saving the active journey is D4 |

- **Saving:** in game, `user://content/{terrain,setpieces,arenas,scenarios,journeys}` through `Content` (R29, R68). In source runs, res://
  through the tools (R9).
- A player tile is small data: parts by id plus inline `drawn` pixels. **The recipe becomes words**, not base64.
- Maps refer to player tiles by gid (`user:<id>`). A missing player tile falls back to the nearest shipped terrain by shared tags (T1).
- **Shared ids:** part ids are stable strings. A part's gid lives in metadata like everything else (R26-R28). A tile using an expanded option
  (D2's import, priority past a cap) is Keyed (R27).

### 2.8 Checks: `Util/tile_qa.py` (the folk_qa sibling)

It renders through `tileforge.py`, never a copy. Every threshold is a named knob.
- `check [--only w] [--godot]` exits 1 on errors.
- `sheet <out.png>`: a 4x contact sheet of every terrain's 16 transitions over grass, its 6x6 field and its 1x readability tile, with
  flagged cells boxed red.
- `selftest`: each check fires on a mutated tile.

The checks, by code:
- **SEAM:** masks disagree on a shared edge; macro windows step at their edges.
- **SPECK:** islands under `min_island` px.
- **CONTRAST:** two terrains that meet have a base luma ΔL under the knob, so the border doesn't read.
- **BUSY:** luma variance over the knob, so a 24 px figure would vanish at 1x.
- **REPEAT:** autocorrelation over an 8x8 field above the knob.
- **OFFRAMP:** a colour that's in no declared ramp.
- **TAGS:** a part's implied tag is missing from its terrain, or a dresser tag has no part.
- **PARITY** (`--godot`): `TileCompose` differs from the reference by more than 0 px.
- **TRAP:** a concealed terrain's composed signature differs from its `looks_like`.

`tile.py check` calls `tile_qa check` when any terrain has `art`.

## 3. Performance (target = M3 x 4)

**Recommendation: compose and bake to a dynamic atlas at load. Recompose only the 4 display cells a `paint()` touches. Nothing per frame.**
A live part tree like FolkTree is rejected: about 1300 display cells times several parts each is thousands of nodes.

| Cost | M3 estimate | Target budget |
|---|---|---|
| Masks: 16 per edge profile, about 3 profiles; cached in `user://cache/tiles/` by look hash | under 5 ms once | under 20 ms |
| A 40x30 arena: about 1271 display cells, about 300 to 600 unique signatures, each composed with `Image.blend_rect_mask` | about 60 ms | **under 300 ms at load** (asserted by a timing test with headroom) |
| `paint()` mid-battle (pockets, flood, Well Up): up to 4 recomposes | under 0.5 ms | under 2 ms per paint |
| Per frame | 0: one batched TileMapLayer, same as today. **Minus** Overlay's per-frame heights loop | **net win** for busy fights |
| Atlas memory: 600 x 32x32 RGBA, animated tiles x frames | about 3 to 5 MB | under 8 MB |
| Meadows streaming: `ensure_around` composes a 12x12 chunk's cells as it streams | about 8 ms a chunk | under 30 ms a chunk, sliced through `Pace` if over |

Fog memory: `Overlay.memory` mirrors the **Ground** layer's display cells around a frozen cell (the 4 that touch it), not `$Map`'s.
`_ground_avg` (reticle halos) reads the composed tile's average.

## 4. Builder cards

Rules for every card:
- Read `S/brief-common.md`, this plan, forges-requirements R5/R9-R31/R68-R80, and `pillars.md` / `quality-bars.md`.
- Keep `docs/plans/<card>.md`.
- Digest guard: soak `combat_test` and the w96 plan digest (`Arena.plan()` md5 per `Arenas/` preset) stay unchanged unless a card says
  otherwise.
- AI names get ` ??`.

### Wave 1: parts, verbs and autotiled battles (landable alone; battles visibly gain edges and variation; agents build tiles by words)

**Seed commit:** wt1-parts' first commit is the class skeletons exactly as in 2.1 (`TilePart.gd`, `TileLook.gd`, `Terrain.art`). The host
starts wt1-verbs and wt1-dualgrid from that commit, so the three run in parallel without touching the same files.

| id | goal | files | reads | acceptance | model |
|---|---|---|---|---|---|
| **wt1-parts** | Parts and the composer, at parity | new `Scripts/Tiles/{TilePart,TileLook,TileCompose}.gd`, `Scripts/Terrain.gd` (+`art`), new `Assets/tiles/tiles.json`, `tiles.d/`, `parts/*.tres`, new `Util/tileforge.py` (reference: macro ground, edge masks, decal, sheen, glow), ramps (`ramps.json` new families, or `Assets/tiles/ramps.json`), `art` on grass, stone, water, shallows, wet_rock, rough, dirt-like ground (`tile.py`), `Util/tile.py` (`art` in check), new `Tests/tilecompose_test.gd` | 2.1, 2.3, 2.4, prototype, `folk_materials.py` as precedent | test: the 16 masks seam (0 steps); Godot `compose()` == `tileforge.py` 0 px for the shipped looks; a terrain without `art` is unchanged. Sheet `S/shot_wt1-parts/sheet.png` looked at. `tile.py check` ok | opus / medium |
| **wt1-verbs** | The verb layer, Words and the CLI; Tile tab rerouted | new `Scripts/Tiles/{TileOps,Words}.gd`, `tiles.d/10-words.json`, `Scripts/Builders/TerrainBuilder.gd` (controls call verbs; words box), `Util/recipe.gd` (verb events), `Util/god` + `god.ps1` (`god tile`), `Util/tile.py` (`--words`), `docs/help/worldforge.md`, new `Tests/tileops_test.gd` | 2.2, ForgeLog, recipe.gd, Glossary, known_tags, Effects | test: **`god tile Bog green wet glowy --on-turn-end poison` and the same UI clicks give an identical resource and recipe** (`ForgeLog.same_state` + recipe text); an unknown word is refused with suggestions; poison resolves to venom in `at_end`; undo of a recipe opened in the forge. ui_check before/after on state `worldforge` | opus / medium |
| **wt1-dualgrid** | Battles draw the Ground layer | `Scripts/Battle.gd` (`paint()` notifies; small), new `Scripts/Tiles/GroundLayer.gd` (dual grid, signature cache, dynamic atlas, animation frames), `Scripts/Overlay.gd` (fog memory mirrors Ground; `_heights` behind `LookTuning.overlay_heights`), `Scripts/LookTuning.gd` + `Tuning/look.tres`, map scenes only if a node is needed, new `Tests/groundlayer_test.gd` | 2.4, 2.5 (heights), 3 | test: a trap shows its `looks_like` signature; repaint touches 4 display cells; the load-time budget on a 40x30 arena (M3 under 75 ms); digests unchanged. Frames `S/shot_wt1-dualgrid/` (arena, flooded_ruins) looked at. ui_check before/after (battle) | opus / medium |

### Wave 2: Tileforge proper, QA, liquids and the dresser

| id | goal | files | acceptance | model |
|---|---|---|---|---|
| **wt2-tileforge** | Part cards, ramp chips, field/island/1x previews, Start from a recipe | `TerrainBuilder.gd`, `TileSwatch.gd` (or new `TileField.gd`), `docs/help/worldforge.md`, `Util/ui_check.gd` (state) | a tile made from parts alone publishes, replays and Try-its; ui_check 8 sizes; shots looked at | sonnet / high |
| **wt2-tileqa** | `Util/tile_qa.py` (2.8) + baseline + `--godot` dump | new `Util/tile_qa.py`, `Util/tile_qa_dump.gd`, `Util/tile.py` (check calls it) | `selftest` passes; every shipped look passes; the sheet is looked at | sonnet / high |
| **wt2-dress** | Tag dresser at run time, the Over layer for flood and liquids, cliffs baked, `light` read | `tiles.d/20-dress.json`, `GroundLayer.gd`, `TileCompose.gd`, `Overlay.gd` (`_stack` flood moves to Over), `Battle.gd` (light reader, if 2.3 needs it), new parts (Ripple frames, frost, embers) | test: a tile made wet mid-battle composes with Sheen; flood animates with no per-frame CPU; light reader per 2.3 (digest unchanged on shipped maps) | opus / medium |

wt2-tileforge and wt2-tileqa can run in parallel. wt2-dress touches GroundLayer/TileCompose, which no other wave-2 card does.

### Wave 3: world editors through WorldOps

| id | goal | files | acceptance | model |
|---|---|---|---|---|
| **wt3-worldops** | `WorldOps` verbs + `god map` / `god piece`; line, rect, brush, stamp; Set piece and Map tabs call verbs; crop/pad on resize | new `Scripts/Tiles/WorldOps.gd`, `SetPieceBuilder.gd`, `ScenarioBuilder.gd`, `RowsView.gd`, `Locale.gd`, `Util/recipe.gd`, `Util/god` | test: CLI recipe == clicks for a map with a stamp; old recipes (`"Temple": ["Stone","Large"]`, `"Moat": "Stone"`) replay unchanged; digest unchanged | opus / medium |
| **wt3-painter-preview** | Painters draw through the composer (autotiled preview) at painter scale | `RowsView.gd` drawing only (after wt3-worldops merges), `GroundLayer.gd` (an offscreen compose API) | ui_check before/after on `worldforge_map`, `worldforge_piece`; shots | sonnet / high |
| **wt3-scenario** | Scenario tab: map pick, sides, goal words, objective marks (no rule: D3) | `ScenarioTab.gd`, `Scenario.gd` (only if a field is truly needed: T1 log), `docs/help/journeyforge.md` | test: a scenario on a painted map plays from Journeyforge; ui_check | sonnet / high |

wt3-worldops and wt3-scenario can run in parallel. wt3-painter-preview starts after wt3-worldops (both touch RowsView).

### Wave 4: campaigns, sharing, scale

| id | goal | files | acceptance | model |
|---|---|---|---|---|
| **wt4-journeys** | Journey picker on Home, shipped example journey, save the active journey (if D4 says so) | `Home.gd` (one features row), `Journey.gd`, new `Journeys/*.tres`, `Save.gd` (D4) | test: pick, play step 1, restart, continue at step 2 (D4) | sonnet / high |
| **wt4-share** | Export and import a world bundle (tiles, pieces, map, scenario, journey) as one folder or file with gids; Keyed marks; PNG import if D2 says so | new `Scripts/Tiles/Bundle.gd`, `Content.gd` (import path), Worldforge export button | test: round trip keeps gids; an unsafe file is refused (R29) | opus / medium |
| **wt4-scale** | Meadows chunks and dungeon scenes on the Ground layer; big-map soak timing | `Meadows.gd` (`ensure_around` composes), dungeon map scenes, `Tests/sims/busy_fight` timing line | budgets in 3 hold at x4; frames looked at | sonnet / high |

All three can run in parallel (disjoint files).

## 5. Calls by tier

- [T1] Dual-grid marching squares over blob-47, Godot terrain sets and per-cell squares (2.4 reasons; prototype numbers). The alternative
  would replace `GroundLayer`'s mask lookup only.
- [T1] `Terrain.art: TileLook` added (not Skill.gd; an unset field means today's path). `look` stays as the 1x icon.
- [T1] One verb layer (`TileOps`, `WorldOps`) that the UI and CLI share, with event titles kept compatible with w95/w96 recipes (the user's
  12-27 direction).
- [T1] Verbs reach rules through existing Terrain fields (`at_end`, `afflicts`, `effects`, `save_stat`, `tags`). No new flags. A verb with
  no rule is refused and logged.
- [T1] Words resolve colour, then tag, then adjective, then part, then effect. Unknown words are refused with suggestions, never invented.
- [T1] Bake to an atlas at load; no live tree; no `PointLight2D`; animation is TileSet frames.
- [T1] Visual variation uses a cell hash, never `Battle.rng` (digest safe).
- [T1] Concealed terrain composes as its `looks_like` (no edge-shape tell).
- [T1] Ramps join `Assets/parts/ramps.json` as new families. If the folk owner objects, they go in `Assets/tiles/ramps.json` behind the same
  loader.
- [T1] `light` from a glow is read by the existing light-zone path if a terrain can source one, else visual only plus a refactor line
  (wt2-dress decides).
- [T1] A missing player tile in a map falls back to the nearest shipped terrain by tags.
- [T2][taste] Part names Turf ??, Loam ??, Flagstone ??, Ripple ??, Pebbles ??, Tufts ??, Sheen ??, Glow ??, Soft edge ??, Hard edge ??;
  layer names `Ground ??`, `Over ??`; class names `TilePart ??`, `TileLook ??`, `TileOps ??`, `WorldOps ??`, `Words ??` (code names; no `??`
  in ids). "Tileforge" is a docs name for the Tile tab, the user's own word.
- [T2][taste] Top-down rim and shadow cliffs; colour-word table (green -> moss…); adjective table (glowy -> glow 1).
- [T0] MACRO 4 tiles, edge rough 0.22, lumps 4, min_island 3 px, height face 1 px a level, glow pulse 3 frames, compose budget 300 ms at
  target, painter preview cap. All are knobs in `tiles.json` or `LookTuning`.

### Tier 3 asks (for the next decision sheet, each with a default so building proceeds)

1. **Tile art style.** Parts are drawn procedurally from ramps and noise in the look of your craggy-bend and ocean samples: flat top-down,
   4-tone ramps, soft curved edges. Your hand-drawn tiles drop in as `drawn` parts any time.
   - Decide: procedural / hand-drawn first / both.
   - **Default: both, procedural first**, because it unblocks wave 1 with no art wait.
2. **Players importing PNGs.** Can a player bring their own image into a tile?
   - Decide: no / with Worldkey / yes.
   - **Default: with Worldkey only (Keyed)**, kept to the pixel canvas and parts otherwise. This keeps R29 content safety and R78's
     "no PNG in a player file". It unblocks wt4-share.
3. **How heights look.** Shading with a rim and shadow on flat top-down tiles, or 3/4 cliffs with south faces drawn and raised tiles
   shifted up. That changes how every map reads.
   - Decide: top-down / 3/4.
   - **Default: top-down**, because it matches "no facings" and keeps the grid exact.
4. **Saving a campaign mid-run.** Saving the active journey changes save files.
   - Decide: save it / not yet.
   - **Default: save it** (the journey path plus the step on the save). It unblocks wt4-journeys.
5. **Sharing worlds between players.** Export and import a bundle file only, or later online sharing with Keyed limits.
   - Decide: file only / online later.
   - **Default: file only.** It unblocks wt4-share.

(Scenario win and loss rules are forges D3, already on a sheet: objective cells are drawn but carry no rule until it is answered.)
