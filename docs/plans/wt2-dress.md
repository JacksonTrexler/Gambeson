# wt2-dress: tag dresser at run time, the Over layer, cliffs and wash on the dual grid, `light` read (card in docs/plans/tileparts.md 4, wave 2)

## Hard requirements and facts (first, one line each)
- The user, 2026-12-27 (verbatim): "visual tiling logic", within "have mac session similarly expand and implement tileforge/worldforge to similar extent".
- The user (standing): art must "look good / not stiff"; delegates "double check work to catch breaks and artifacting"; busy fights matter on hardware ~4x slower than the M3.
- Meets R11 (dresser is data: tiles.d/20-dress.json; every new number a knob), R10 (tileforge.py stays the reference at 0 px parity).
- One tag drives both: a tag on a tile's *view* (ground + visible layers: Battle.terrain) dresses its look with parts; a part's tags already join the tile's (wt1-verbs). No bespoke flags.
- Hands off: TerrainBuilder.gd, TileOps.gd (wt2-tileforge), Util/tile_qa.py (wt2-tileqa), folk, Soulforge. TileCompose edits kept in own functions (wt2-tileforge edits glow()).
- Digest guard: soak combat + cast_plan, w96 Arena.plan per preset unchanged. Load budget 40x30 < 75 ms M3.
- Fact: flood is a Layer (Terrain/flood.tres, tags water wet flood, passes), ranked by Battle.ranked() (a duplicate: keeps art); all layer changes go through Battle._restack(c).
- Fact: `light` already has a rule reader: Battle.MOTES (a mote on light ground: Seraph). Perception's light kind is concealment; no terrain can source a light Zone (Terrain.kind is a trap's own concealment).
- Fact: burning ground is Battle.flames (not a tag); ice/snow are tags (MOTES).

## Files
(filled as built)

## Calls
(filled as built)

## As built

## Undone / next
