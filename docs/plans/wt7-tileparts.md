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

## Done

## Next
