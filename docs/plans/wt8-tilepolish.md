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
