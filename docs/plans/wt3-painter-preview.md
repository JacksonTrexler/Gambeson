# wt3-painter-preview: the painters draw the composed ground (tileparts wave 3)

## Hard requirements and facts (one line each)
- The user, 2026-12-27 (verbatim): "visual tiling logic / players can use tiles to create their own setpieces, maps, scenarios, campaigns".
- Meets R10 (one path: the painter uses the battle's composer, not its own), R11 (grid alpha `RowsView.GRID` a const knob).
- Painter drawing only: gestures still signal (`pressed/dragged/released`), builders unchanged in how they paint.
- Battle behaviour identical: GroundLayer additions are new static/instance helpers; `look_of`, `flush`, `_sig`, `_slot` untouched.
- Display cell d draws the dual-grid tile whose corners are world cells d-(1,1) .. d; same atlas, signature, variant hash as a battle.
- Facts: first stone compose is ~165 ms cold (composer macro/mask caches, same cost a battle pays once); warm stroke 2 ms.

## Files
- `Scripts/Tiles/GroundLayer.gd`: `static look_for(t)`, `tile_of(looks, d)` (the shared atlas tile: [texture, region]), `signature_of(looks, d)`.
- `Scripts/Builders/RowsView.gd`: draws composed tiles; `_sync()` diffs each tile's effective terrain (key, else scatter, else `under`) and recomposes only the 4 display cells touching a change (`composed` counts); `origin`, `last_ms`, `signature(d)`; faint multiline grid (`GRID`); the wash (`shade`) is one pixel a tile drawn smoothed.
- `Scripts/Builders/WordsBox.gd` (new): the Words card + refusal note; `SetPieceBuilder.say_words`, `ScenarioBuilder.say_words` (Map tab).
- `Util/ui_check.gd`: the piece state says a Words line and scrolls the painter into view.
- `Tests/painter_test.gd` (3 tests), `docs/help/worldforge.md` (Stamp, shapes, brush sizes, Words, Share/.gworld).

## Calls
- [T1] The painter composes through a node-less `GroundLayer` (no map) calling `tile_of`: one signature, one atlas, one disk cache with battles; first frame only (animated liquids/glows show frame 0).
- [T1] Corners outside the grid clamp to the nearest tile (edge tiles show full ground, not half-transparent); a battle has no such cells.
- [T1] Cells whose terrain has no art keep their flat look under the composed tiles (same see-through rule as the battle).
- [T1] Painter respects the `ground_layer` knob (off: flat squares as before); not the display check (headless tests compose).
- [T1] Diff in the painter, not a builder signal: builders/WorldStroke/undo/recipes change rows in place and any of them redraws, so one place sees all.
- [T2][taste] Grid lines: one faint (alpha .16) multiline, not per-cell outlines; wash smoothed (linear), anchor marks stay squares.
- [T2][taste] Words placeholder lines: piece `paint stone 0,0-4,0`, map `paint stone 3,4-8,4`; card after the Ground/Paint card (piece 1, map 2).
- [T0] texture filter linear on the painter (32 px tiles drawn at 10-24 px).

## As built
- Test: `painter_test`: (1) a 10x8 patch of a 40x30 battle composes the signatures the battle Ground layer lays for the same cells (via `origin`), `tile_of` gives a drawable tile, a stroke recomposes 4 display cells and changes at most those; (2) 40x30 stroke recompose; (3) both Words boxes say the verbs, bad word refused with the nearest and nothing recorded.
- Mutation spot-checks (each failed, reverted): stroke touching 1 cell not 4; a corner dropped from the signature. (Dropping `dress` did not fail: the duel has no dressed tags.)
- Perf (M3, non-headless, 40x30, shade fn + marks): first full draw 100 ms; warm redraw after one stroke 1.8-2.4 ms (compose of 4 cells inside it) vs 8 ms budget; the sync alone 0.6 ms.
- ui_check `worldforge_map`, `worldforge_piece` at 8 sizes: before 2 errors / 393 warnings, after 2 errors / 405 (same errors; +12 tap-small/text-small = the new Words rows, as the Tile tab's). LOOKED at piece (wide, mac) and map (portrait, wide): ground reads as blended grass/stone/water, grid faint, no squares except the anchor marks.
- Suite: start 18894 checks, 0 failed (1856 tests); final 18901 checks, 0 failed (1859 tests). tile.py/skill.py check ok; launch log only 11 resources in use. ui_check scratch: S/ui-before, S/ui-after.
