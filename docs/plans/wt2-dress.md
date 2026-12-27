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
- Scripts/Tiles/GroundLayer.gd (dresser via view_tags; Over layer + sight clip; wash/rims on the dual grid, every level step; mask variant by hash; corner-look cache per flush)
- Scripts/Tiles/TileCompose.gd: own functions masks_v, mask_image_v, mask_variants, dress, dress_part; `mv` param threaded through compose/compose_open/_compose/cliff/cliff_layers (default 0: shipped refs unchanged); DECAL `flake`
- Util/tileforge.py (masks_v, dress, flake, compose mv; refs Assets/tiles/ref/_masks.png, _dress.png; check: refs, dresser parts exist, variant borders)
- Assets/tiles/tiles.d/20-dress.json (dress table, mask_variants 2, mask_vary 0.22, mask_min_island 16); ramps.json (+ice.frost, fire.ember); parts frost ??, embers ?? (tile.py part); ripple tags +wet
- Terrain/flood.tres (+art: loam+ripple, liquid.shallow; tile.py art), Tiles/flood.png
- Scripts/Battle.gd (painted also on _restack; ground gets `layers`; _relight/_light_scene, light_zone), Scripts/Overlay.gd (heights loop off when baked; art layers left to Over; memory_over; show_only), Scripts/LookTuning.gd (over_alpha/step/max)
- Util/tile_qa.py dresser() comment (already read `dress`); Tests/dress_test.gd (new), Tests/tilecompose_test.gd (+variants/dresser parity)

## Calls
- [T1] Dresser tags = the cell's view (terrain + visible layers), minus illusions, concealed layers and layers with art of their own: a Flood draws itself on Over and its parts already carry wet (Ripple), the dresser's own "tag already carried" rule. So Sheen comes from a wet layer without art (a future soak); under a Flood nothing is drawn twice (halved ground signatures, no sheen leaking a hidden flood's shape).
- [T1] Ripple tagged wet (it is): water/shallows aren't double-dressed with Sheen.
- [T1] Dress table keys only existing tags: wet, light, fire, ice, snow (burning ground is Battle.flames, not a tag; no `frozen`/`rotting` tag exists; mould not made).
- [T1] Over = any layer whose terrain has art (Flood given art via tile.py art). Depth = alternative-tile alpha, the mean of the cell's corners (1/32 steps): one composition serves every depth, depth steps shade smoothly. Over edges use mask variant 0 (it composes 7 frames a signature).
- [T1] Over clipped to the viewer's sight (GroundLayer.show_only from Overlay.fog_of_war; whole map without fog): a layer laid in unseen ground isn't drawn (Overlay never drew it); frozen cells show memory_over. Edges at the sight line are square (as the fog).
- [T1] Heights on the dual grid for art and plain ground alike: wash per level through the masks, every level step gets rim (additive) + shadow (merged into the wash layer); Overlay._heights does nothing when baked (per-frame loop gone). Rim/shade per step cached by mask (_cliff), so composes are blits.
- [T1] `light` reader: no terrain can source a light Zone (Terrain.kind is a trap's own concealment), so light ground sheds a light Zone (Perception's glare kind) of Terrain.level (min 1), radiated as signal (radiate()), faction-less, never wears off, rebuilt on paint/restack; scene scan only if the tile set holds a light terrain. No shipped map has light ground: digests unchanged. MOTES already read `light`.
- [T1] Mask variants: a second noise times a border-zero bump (16u(1-u)v(1-v)), so all variants share variant 0's border px (0 seam steps); variants despeckle at 16 px. Picked by h3(ground_seed+0x51ED, d): never Battle.rng.
- [T1] GroundLayer.setup re-points its children at the shared atlas (a restarted atlas left them on a stale TileSet: seen as garbage tiles in a forget+setup capture).
- [T2][taste] Frost ?? (flake decal, ice.frost), Embers ?? (glow level 2, 4 frames, #ff8c33); layer names Over ??/OverClip; over_alpha 0.6 (+0.1 a rank, max 0.85): water reads as water, ground faint beneath.
- [T0] mask_variants 2 (3 and 4 tried: +cost, little gain), mask_vary 0.22, mask_min_island 16.

## As built
- Commits: ffee29d3, b574e6ca, (merge 41a6160e), tile_qa 0a7d92f8, setup fix 96f0fe33, merge ca7e60ab, dress ref 08140ad9.
- Perf (M3): duel 40x30 composing 48 ms (was 36; 711 signatures), from disk 23 ms; flooded_ruins 40x30 warm compose 65 ms (944 signatures, 562 Over cells; test asserts < 75); first-ever compose with no disk 347 ms duel (masks_v in GDScript). Per frame: 0 CPU for flood (TileSet animation, no _process; test asserts) and the Overlay heights and flood loops are gone when the Ground layer is on.
- Suite: start 18669 checks, 0 failed (1833 tests); final (after merging wt2-tileqa + wt2-tileforge) 18746 checks, 0 failed (1844 tests). Launch log: only "11 resources still in use".
- Tests: dress_test (wet layer -> Sheen and back; Flood on Over, 7 TileSet frames, no _process, depth alpha, drains; light glare 2/1/0 and gone; flooded budget), tilecompose_test.test_variants_and_dresser_parity.
- Mutations (each failed, reverted): dress() off; Over frames 1; light p=0; GDScript mask vary 2.0->2.1 (34 px parity); art layers dressed again (double-dress + budget 84.7 ms).
- Digests: w96 Arena.plan per preset identical (duel 3ffc8250..., flooded_ruins 70d0e6db...); soak combat + cast_plan 371 checks 0 failed, digest 1155142943.
- Shots S/shot_wt2-dress/: fr1-zoom-s.png (whole flooded map, no UI), flooded_ruins-s.png, duel-zoom-s.png, _masks.png, _dress.png looked at: terraces with organic rims, no square height grid; flood edges soft; units read on top; unseen flood hidden.
- ui_check prep,turn before (main a74c01ed, S/uic-dress-before) and after (S/uic-dress-after): same findings (portrait window error is the OS size; tap/text-small portrait F292).
- tile_qa check --gate: 0 new errors (dresser read; a missing dress part fires TAGS); CONTRAST warns flood+shallows (never meet: flood is a layer) and the known rough+stone (ramps untouched).

## Square-artifact diagnosis (host review of S/shot_wt2-dress/fr-noui.png)
- fr-noui.png was taken at 05:54, 2 min before 96f0fe33. Its lime/tan/brown squares were whole ground tiles drawn by Wash/Rims/Over: the capture driver calls GroundLayer.forget() then setup() on the live layer, and those children kept the old TileSet, so new atlas coords were looked up in the old atlas. Fixed in 96f0fe33 (setup re-points them); dress_test now checks that the children follow a restarted atlas (mutation: fails). The game itself makes a new layer each battle, so it never hit this.
- Same camera, main (a74c01ed) vs branch: S/shot_wt2-dress/diag/cmp.png. Main has square flood and square height-wash blocks; the branch blends both.
- Each layer toggled off in turn: diag/toggles.png (no Ground, no Wash, no Rims, no Over, no Fog, map only). Squares left on the branch: "Re" (reeds, no `art`: old TileSet tile with glyph; giving it art is a separate card) and the fog of war's per-cell edge (as on main). Wash/Rims/Over add no squares.
- Final full frames looked at: diag/final-noui-s.png (flooded_ruins), diag/final-duel-noui-s.png.

## Undone / next
- Dressed parts on ground with no art (no look to dress). Sheen from a layer in never-seen ground still shows faintly (ground layer isn't sight-clipped).
- First-ever compose (no disk cache) 347-456 ms M3: masks_v/macro in GDScript; prewarm or ship the cache.
- Embers on Battle.flames (not a tag) would need flames to compose into the view: left.
