# wt2b-art: art for every terrain, a smooth fog edge (tileparts wave 2b)

## Hard requirements and facts (first, one line each)
- The user, 2026-12-27 (verbatim): "components for tile parts to create new tiles in-game / visual tiling logic"; standing: "look good / not stiff"; delegates "double check work to catch breaks and artifacting".
- Meets R10 (tile.py part/art + tileforge are the dev path), R11 (every new number a knob or part setting).
- 26 terrains lacked `art`; each drew its old square TileSet tile (glyphs "Re") beside the blended ground.
- Rules must not move: a part's tags merge into its terrain's (tile.py art), so a part may only imply tags its terrain already has (turf: grass, flagstone: stone, sheen: wet, ripple: water+wet, glow: light -> light zones). New parts carry no tags unless every user has them.
- Traps/illusions: trap composes as its looks_like (Grass) already (GroundLayer.look_of); with art it must equal Grass's look (tile_qa TRAP).
- Layers with art draw on GroundLayer's Over (dual grid); Overlay._stack skips their fill. Illusions were left off Over (and so drew nothing once given art).
- fog_explored is 0: the fog image only darkens never-seen ground (0.75); memory (desaturated) shows explored-out-of-sight ground through _memory_clip.
- Digest guard: soak combat + cast_plan; w96 Arena.plan. Load budget 40x30 <= 75 ms M3.

## Files
- Scripts/Tiles/{TilePart (+halo, pattern), TileLook (+alpha), TileCompose (decals blade/reed/leaf/thorn/star/bubble; prop_cells, props, prop_marks, halo_marks, icon_image; compose_frames), GroundLayer (Over: illusions, alpha, props via compose_frames; cached keys; clip via FogMask), FogMask (new)}.gd
- Scripts/Overlay.gd (fog shader, memory clip, art layers skip leaf/glass drawings, no pane squares under art)
- Util/tileforge.py (same decals, props, halo, icon), Util/tile.py (art --alpha)
- Assets/tiles/ramps.json (+void, star, fog, glass, wood, metal, shrine, plant.*, liquid.pond/stew, stone.pale), tiles.d/30-props.json (altar, pylon, spikes, bookshelf), parts/*.tres (21 new), ref/*.png
- Terrain/*.tres (26 given art by tile.py art), Tiles/*.png; Tests/{tilecompose,groundlayer}_test.gd; Assets/content/known_tags.json

## Calls
- [T1] Parts only imply tags their terrains already carry: grass looks on bramble/foliage/weeds use Loam + a plant ramp (Turf implies grass), star/glass floors a new tagless Starfloor (Flagstone implies stone), Gleam is a tagless sheen (Sheen implies wet), Simmer a tagless liquid for stew (Ripple implies water/wet), no Glow anywhere (light makes glare zones). Rules and digests untouched.
- [T1] Trap = Grass's exact look (turf, tufts, edge_soft, 3): tile_qa TRAP holds; GroundLayer already draws it as its looks_like.
- [T1] Illusory Spikes draws on Over for every viewer (Overlay drew its look for all before); art = disturbed loam + Spikes prop, as its old picture. No real visible spike tile exists to differ from.
- [T1] Props: new `pattern` field (tiles.d/30-props.json rows of ramp tones), drawn per corner quadrant centred on the world cell (the dual-grid tile's corner), never past the cell; icon draws it centred. `sprite` stays schema only.
- [T1] Void glow edge: edge part `halo` (weight) + `colour`: the look's own px 8-touching a higher look glow 1 px; clamped neighbours make it seamless (a tile's edge px equal the next tile's).
- [T1] Over alpha: water (depth > 0) by rank as before; other layers by new TileLook.alpha (brainfog 0.5, glass 0.6, rest 1).
- [T1] Layers with art skip Overlay's leaf/glass decorations (their art has them); a cracked startile's mending arc stays. Lattice pane squares not drawn when the Ground layer is on (panes show as art; links and source stars stay).
- [T1] Fog edge: fog Sprite2D gets FogMask shader (each cell's shade through edge_soft masks, variant = GroundLayer.mask_variant's hash in GLSL). clip_children shows a shaded parent and a TileMapLayer's tiles (seen as white), so memory and Over clips are Node2Ds drawing white mask tiles (FogMask.Clip/lay); Over clip = complement of the out-of-sight mask so it meets memory exactly. Rules read cells (sight_cells, fog_at) as before.
- [T1] Perf: compose_frames works out order/masks/halo/prop px once for all frames; halo and prop marks cached; GroundLayer passes cached look keys; mask cache keys are Arrays. No clip laid when sight is unlimited.
- [T2][taste] Part names (AI): Void ??, Starfloor ??, Mist ??, Blades ??, Reed stalks ??, Leaf litter ??, Fronds ??, Thorns ??, Weed tufts ??, Starmotes ??, Stardrift ??, Bubbles ??, Cracks ??, Current ??, Simmer ??, Gleam ??, Void edge ??, Altar ??, Pylon ??, Spikes ??, Bookshelf ??; ramps and patterns AI-made in the existing procedural style (Tier 3 default kept).
- [T0] priorities: voids -2, water/pond/current 0, reeds/stew 1, brainfog 2, grass-likes 3, bramble/foliage/leaves/stardust 4, stone-likes & star tiles 5, starway/generator/shelf 6; halo 150 #b48cff; streak periods divide 128 (16/8) or tile_qa SEAM fires.

## As built
- Commits 269ce7ce (art + engine), 22f49e86 (fog), 5c2bcdc4 (caches, shelf, panes), known_tags.
- Every terrain has art: tilecompose_test.test_terrain_without_art_unchanged sweeps it (mutation: weeds without art -> fails) and keeps the no-art path with an inline Terrain; groundlayer_test fixture now an inline Terrain.
- tile_qa check --gate 0 new errors (141 CONTRAST warnings, luma-only, ungated); --godot PARITY clean (32 looks); tile.py, tileforge, skill.py, mechanic.py checks ok.
- Digests: soak combat + cast_plan 371 checks 0 failed, digest 1155142943 (= base); w96 Arena.plan 4 presets identical to base.
- Load (M3, composing, warm composer): duel 32x24 29 ms; flooded_ruins 40x30 68 ms (test) / 74 ms (in game, loaded machine); astral_nexus 24 ms; olentian_incursion 50x32 37 ms; librarium 49x34 50 ms; meadows 48x48 97 ms (2304 cells, ~50 ms per 40x30).
- Frames S/shot_wt2b-art/: duel, flooded, museum, meadows, librarium, bedlam, astral_nexus, olentian_incursion, astral_envoy (-fit, -zoom); sheet-all.png / fields-all.png. Looked at: no square tiles or letters left, trap = grass, fog/memory/Over edges soft and varied, units read.
- ui_check prep,turn base vs branch: 2 errors / 70 warnings each, same findings.
- Suite: start 18810 checks, 0 failed (1847 tests); final 18811 checks, 0 failed (1847 tests). Launch log: only "11 resources still in use".

## Undone / next
- Square shading seen on olentian_incursion ring corners is Overlay per-cell zone shading (present on base, also with Wash/Rims hidden), not tiles.
- Map holes (cells with no tile, e.g. incursion pit centres) stay black squares, art laps over their edges (as before).
- Bramble reads weakly at 1x; the altar is small; first-ever compose (no disk cache) still the wt2-dress cost.
