# wt1-dualgrid: battles draw the Ground layer (card in docs/plans/tileparts.md 4, wave 1)

## Hard requirements and facts (first, one line each)
- The user, 2026-12-27 (verbatim): "visual tiling logic", within "have mac session similarly expand and implement tileforge/worldforge to similar extent".
- Meets R11 (every look number a knob: LookTuning Ground group), R10 groundwork (the composer's atlas serves battles and forges alike).
- Dual grid half a tile up-left; display cell d's corners are world cells d-(1,1), d-(0,1), d-(1,0), d (TL TR BL BR = bits 1 2 4 8, TileCompose's order).
- Terrains without art: unchanged. A map with no art leaves the layer empty (test).
- Variation by h3(ground_seed, x, y), never Battle.rng: soak combat digest 1155142943 and w96 Arena.plan digests identical to base 50a37111.
- Budget: 40x30 arena compose under 75 ms on M3 (300 ms target); nothing per frame.
- TilePart / TileLook / TileCompose public signatures untouched; TileCompose gained compose_open(), cliff_layers(), cliff_of().
- Baseline suite (50a37111, clean worktree): 18625 checks, 0 failed (1824 tests).

## Files
- new Scripts/Tiles/GroundLayer.gd, Tests/groundlayer_test.gd
- Scripts/Tiles/TileCompose.gd (+compose_open, cliff_layers, cliff_of), Scripts/LookTuning.gd (+overlay_heights, Ground group)
- Scripts/Battle.gd (signal painted; paint() body -> _paint_cell(); `ground` made at _ready), Scripts/Overlay.gd (heights gate, fog memory of Ground)

## Calls
- [T1] Ground is a child of `$Map` (offset -16,-16), not a sibling: the HUD inserts the Overlay at map+1 after Battle._ready, which put a sibling over the Overlay (seen in ui_check: reach circle gone). As a child it is always over the map, under everything after it.
- [T1] `$Map` stays visible (spec said hide): a corner with no art is see-through (compose_open), so no-art cells show the map's tile exactly as before. Art cells are covered fully.
- [T1] A corner with no art counts as lowest: art laps over it by its edge noise at a boundary; away from art it is untouched.
- [T1] Height edges are not baked into ground tiles: with the height mask in the signature a hilly 40x30 had 782 unique tiles (153 ms). Rim and shadow are two see-through layers per (edge, cliff part, mask) from TileCompose.cliff_layers() (rim added through an ADD material, shadow black at 1 - shadow): same pixels as compose()'s cliff, 295 signatures, 36 ms.
- [T1] Height wash is a static world-grid TileMapLayer (a white tile, an alternative per level, Overlay.height_shade's colours) for every cell with a height, art or not. Overlay._heights with overlay_heights off draws only plain cells' cliff lines, from `ground.plain`, not the whole heights dict.
- [T1] A rim only where art is drawn (mask bits of plain corners clear); the shadow of art high ground may fall onto adjacent plain ground.
- [T1] Concealed terrain (looks_like set, concealment > 0) composes as the shipped terrain of that name (GroundLayer.named(), res://Terrain by Terrain.name). Laid snares never touch the map, so they already show the ground.
- [T1] Builds only where drawn: `GroundLayer.wanted()` = knob on and DisplayServer not headless, so headless suites and sims pay nothing; tests call over() themselves.
- [T1] Atlas shared across battles (static TileSet, 16x16-tile pages, a new signature re-uploads one 1 MB page); MAX_SLOTS 4096 then it starts over. Disk cache `user://cache/tiles/ground.bin` (raw pages + slot map), keyed by engine version, GroundLayer/TileCompose md5, tiles.json knobs and ramps md5; written when a layer leaves the tree, read at the first setup. Signatures carry a fingerprint of every part setting, so an edited part never reuses a stale tile.
- [T1] Fog memory: art cells are not copied to Overlay.memory; their 4 display cells go to `memory_ground` (desaturated), a child of a Node2D with clip_children that draws only frozen cells' squares, redrawn on fog change only. Edge case: a no-art cell painted with art while out of sight shows live art through the frozen copy's see-through part.
- [T1] Animated signatures: frames = max of the corner looks' frames (capped 16), laid in a row; fps from the liquid part, else ground_glow_fps.
- [T1] _ground_avg (reticle halos) still reads the map tile (art terrains' look is their own icon: the same colours).
- [T2][taste] Layer name Ground ?? (code name GroundLayer, no ?? in ids); children Shades, Rims, Wash.
- [T0] ground_variants 2, ground_seed 0, ground_glow_fps 4, overlay_heights false (tileparts D3 default: top-down), PAGE 16, MAX_SLOTS 4096.

## As built
- Commits: 100b3f86 (layer, atlas, disk cache, cliffs/wash layers, Overlay, tests), 98855ab2 (map child fix), this plan.
- Suite: start (base 50a37111) 18625 checks, 0 failed (1824 tests); final 18629 checks, 0 failed (1827 tests); after merging origin/main 18650 checks, 0 failed (1830 tests). Targeted ground tile terrain overlay battle: 344 checks, 0 failed. tile.py, tileforge, skill.py checks ok (known_tags staleness pre-existing). Launch log clean (only 'resources still in use').
- Perf (M3, 40x30 duel arena seed 9, 1271 display cells, 295 signatures): composing all 36 ms; fresh run with the atlas on disk 22 ms (0 composed); warm 21 ms; the very first run on a machine with no disk cache 253 ms (TileCompose builds macro textures and masks: wt1-parts' ~200 ms). In game: flooded_ruins 1257 cells, 207 new signatures composed in 29 ms. Per frame: 0 (static TileMapLayers; Overlay's heights loop now plain cells only).
- Tests/groundlayer_test.gd: trap shows looks_like (4 signatures unchanged); repaint touches 4 display cells and changes exactly those, no-art ground empties the layer; load budget (fresh run from disk and composing, each < 75 ms).
- Mutation spot-checks: looks_like branch off -> trap test fails; repaint adds a 5th cell -> fails (5 touched); atlas lookup off -> budget fails (272 ms from disk).
- Digests: w96 Arena.plan per preset identical to base and to w96-digest-after; soak combat + cast_plan 371 checks 0 failed, digest 1155142943 on base and branch.
- Frames: S/shot_wt1-dualgrid/{duel,flooded_ruins}*.png looked at: no seams at display-cell edges, ruin stone blends with soft edges, units and HUD read on top, Overlay (reach, flood, fog) draws over the ground, fog memory greys frozen cells. The wash stays tile-square (as before); shadows read as contour lines, busy on hilly maps.
- ui_check prep,turn before (S/uic-dg-before, base) and after (S/uic-dg-after): 72 findings each, same lines (portrait `window` ERROR is the OS size, pre-existing). Seen: S/uic-dg-cmp.png.

## Undone / next
- First-ever compose on a machine 253 ms M3 (~1 s target), once: prewarm at boot or ship a cache (follow-up).
- 16 fixed masks per edge: a lone low cell has the same silhouette everywhere (wave 2 tile_qa / mask variants).
- Flood and liquids stay Overlay squares (wave 2 `Over ??`); mirages draw as today; Meadows streams through repaint (not measured).
