# wt7-tileparts: art parts real, per-part sliders, pond and flowing water; mask variants; contrast pairs

Branch `wt7-tileparts` off a4628792. Spec `docs/plans/tileparts.md` (2.1 parts, 2.2 verbs, 2.4 dual grid, 2.8 QA); `docs/tile-qa.md`.

## Hard requirements and facts (dense, first)

- The user, 2026-12-27: "components for tile parts to create new tiles in-game / visual tiling logic"; "agents should be able to use similarly to humans ... (want this tile to be green wet and glowy ...)".
- R12 (atomic configurable parts), R16 (pad-steppable), R18 (no instruction text), R20-R25 (every edit one titled event; replay rebuilds).
- TileCompose (GDScript) and Util/tileforge.py held at 0 px parity: integer maths, h32/h4 hashes, no trig, no Battle.rng.
- Facts found: `prop` with `pattern` already drew (wt2b-art: one centred per world cell, clipped to its quadrant); `drawn` (pixels), decal `sprites`, prop `sprite` were schema only.
- Facts found: glow pulse frames already animate in GroundLayer: `TileCompose.frames()` counts `pulse_frames`, `_slot` lays them as TileSet animation frames at `LookTuning.ground_glow_fps` (GPU, no `_process`), prewarm warms each frame. Nothing to add.
- Facts found: mask variants already built by wt2-dress (`mask_variants` 2, `mask_vary` 0.22, border-fixed bump, `GroundLayer.mask_variant` = h3(ground_seed+0x51ED, d) % V; 3/4 tried there: cost, little gain). tile_qa REPEAT reads full tiles only (masks never enter it), so variants can't move it.
- tile_qa before: 0 errors, CONTRAST 131 warnings (4 baselined pairs: grass+rough, grass+stone, grass+wet_rock, rough+stone).

## Calls

- [T1] Card 1 reading: kinds keep the meanings shipped looks rely on (decal scatters, prop is one per world cell), and each gains what was schema only. One `density` rule across kinds: 0 = one (decal: at the tile centre + offset; prop: centred on its cell, today's; drawn: every stroke), n = up to n by hash (decal: as today; prop: scattered inside each quadrant of its cell, never across a display tile edge; drawn: n of its strokes, rotated by hash).
- [T1] `TilePart.density` default 3 -> 0 (every shipped decal file states its density, no prop does: shipped pixels unchanged).
- [T1] New TilePart fields (not Skill.gd): `strokes` (drawn: "tone x,y x,y ..." polylines), `size` (scale 1-3: px blocks for decal/prop marks, pen width for strokes), `shift` (-3..3 ramp tones; ground too), `alpha` (0-1 over what's beneath). Sprites (decal `sprites`, prop `sprite`) draw in the part's ramp by luma (tone = luma x n / 256, alpha < 128 clear): tintable, never off-ramp.
- [T1] `TilePart.token()` (id, plus `~d,s,o,t,a` when tuned) replaces the bare id in `TileLook.key()` (and tileforge's): a tuned copy never shares a cache entry with its file part. Keys of shipped looks with decals change (caches refill; the disk cache is keyed by TileCompose.gd's md5 anyway).
- [T1] Verb: `part <part> <setting> <value>` (setting: density, scale, offset x,y, shift, alpha 0-100), one event per part+setting (Ops: a plan may name its own key/title). Adds the part if absent. The Tile tab's steppers say the same line.

- [T0] tiles.d/30-props.json `prop_skip` 2: a scattered prop's count per quarter is hash % (density + 1 + skip) - skip (density 1: a copy in 1 quarter of 4); its hash takes the window too (16 windows x 2 variants x 4 quarters), so pads don't sit on a 16 px grid.
- [T2][taste] Shipped looks: Pond = loam + Ripple + `Lily Pads ??` (prop, pattern `lilypad`, plant.moss, density 1); Flowing water = loam + Current + `Foam ??` (drawn, 6 strokes along the current, liquid.shallow, density 2, alpha 0.7) + `River Stones ??` (decal, sprites riverstone/shard, stone.grey, density 1). Sprites `Assets/tiles/sprites/{riverstone,shard}.png` (greys: luma picks the tone). A part's slot is its own name (pad, foam, stone) so a look's ground tint leaves it alone.
- [T1] tile_qa OFFRAMP: a see-through mark (alpha < 1) may show its ramp blended over the look's colours, up to 3 deep (a stroke's joints draw twice).
- [T1] Ops: a plan may return `key_words` (a wider recipe slot than the verb table's key); used by `part <p> <setting> <v>` only.
- [T1] Card 2 (mask variants): already built by wt2-dress (2 variants, border-fixed, cell hash); 3 not tried again (wt2-dress measured cost, little gain; REPEAT can't see masks). Added: the variant hash pinned to tileforge.h32 literals (negative cells too) in tilecompose_test. No baseline change.
- [T2][taste] Card 3 (contrast): three new ramps, `ground.dust` (rough), `stone.light` (stone), `stone.soaked` (wet rock), each 4 distinct tones (no ground shift: a shift merges the top tones). Mean luma grass 92.2, rough 103.8 -> 123.7, stone 101.9 -> 148.7, wet rock 82.9 -> 73.4. The 4 baselined pairs clear; CONTRAST 130 -> 104 (32 pairs gone, 5 new: rough vs water/pond/flowing water, stone vs brainfog, wet rock vs shelf, all hue-apart). Baseline now `{}` (edited, not rewritten: `tile_qa baseline` would add the other 104 warnings).
- [T1] Glow pulse frames: already in GroundLayer as TileSet animation (fact above); no change.

## Done

- 961f37b7 parts: drawn strokes, decal sprites (one-off at a spot at density 0), scattered props, tunes (size, shift, alpha, offset, density) in TileCompose and tileforge.py at 0 px; `TilePart.token()` in keys; `tile.py part --stroke/--sprite`; pond and flowing water; `ref/parts.png` probe (7 rows) + `tilecompose_test.test_part_tunes_match_tileforge`.
- 8a1a0eb5 verbs: `part <part> density|scale|offset|shift|alpha <v>` (TileOps.TUNE), Tile tab steppers per part card, `tileops_test.test_part_sliders_are_verbs` (6 rows, refusals, stepper == line); tile_qa see-through blends.
- 63d054fd card 2/3: variant-hash test; contrast ramps and baseline. Suite 18980 checks, 0 failed; tile_qa --gate and --godot clean; tile, skill, mechanic check ok; launch log clean.
- Mutations (each failed, reverted): GD sprite luma /200000 + stroke offset dropped (557 px shipped, 450/90/396 probe); `key_words` dropped (recipe lines collapse); token() always the id (key equal to file's).
- ui_check worldforge, 8 sizes, before/after: errors 1 = 1 (the Mac portrait window size, env); +20 warnings, all tap-small/text-small on touch sizes for the new steppers and labels, the same kinds every chip there already has.

## Undone

- `drawn.pixels` (the PixelCanvas image) is still not drawn by either renderer: the canvas edits `look` (wt1-verbs' undone); strokes are the drawn part's data.
- docs/help/worldforge.md (sibling wt7-maptools owns it) and docs/tile-qa.md calibration lines (the 4 baselined pairs are fixed) want a docs pass.
