# wt8-tilepolish

Goal: four tileforge polish cards (docs/queue.md ?941, ?951, ?952): stamp ghost, help for part sliders/kinds, drawn `pixels` render, zone shading by masks.
Start: suite 19032 checks.

## Facts
- R: parity 0 px between TileCompose and Util/tileforge.py is the gate (tile_qa.py, tilecompose_test probe).

## Calls
- [T1] stamp ghost: `RowsView.hovered(cell)` (no button down; (-1,-1) on leave) -> `WorldStroke.hover(item, piece_id, at, painter)` -> `WorldOps.ghost(&"stamp", ...)`. `WorldOps.stroke(&"stamp", ...)` also says a stamp so the painter-tool table has a row. Ghost goes on tool change.

## As built
1. wt-stamp-ghost: done. Mutation (hover forgets to clear) fails the table test.
2. wt-help-part-sliders: done. Two lines in docs/help/worldforge.md (Tile): part kinds (decal/prop/drawn), the five sliders as `part <part> <setting> <value>`. `help.py check` ok; verbs run (`part foam alpha 70`).
3. wt-drawn-pixels: done. `TileCompose.canvas` / `tileforge.canvas`: a `drawn` part's `pixels` (alpha >= 128 px) in its first slot's ramp by luma (299/587/114 integer, x n / 256000, like sprites), + offset, + shift, at alpha, before its strokes. 0 px parity: probe row 8 (foam + a procedural canvas: bars, half-clear px) in `Assets/tiles/ref/parts.png` (refreshed by `tileforge.py render parts`) and `tilecompose_test.test_part_tunes_match_tileforge`. Python reads a Godot-saved Image sub_resource (RGBA8 only; verified on a ResourceSaver .tres).
- [T1] density and scale don't apply to a canvas (one image, 1:1); offset/shift/alpha do. Documented on `TilePart.pixels`.
- [T1] `TilePart.token()` carries `#<md5 of canvas hex, 8>` so an edited canvas is a new look in key/caches (python too). Test: token differs on a one-px edit.
- Mutations: GD canvas shift dropped -> probe row 666 px differ; token ignoring canvas -> key check fails.
- Undone: the Tile tab's Pixel canvas still edits `look`, not a part's `pixels` (no UI writes `pixels` yet).
