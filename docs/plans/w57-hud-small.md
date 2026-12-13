# w57-hud-small (track U)
Goal: six small HUD items (docs/plans/duet-backlog.md). Screens: S/shot_w57_{before,after}_{tip,siphon}/ (driver S/driver-w57.gd).

## Calls
1. Tip: was `_mouse + (10,10)`; `_mouse` is stale (0,0) when the hover comes from a look-over/pad/focus, so it sat on the card's name. Now `HUD.tip_place(tile_rect, size, free)` (static): right of the hovered TILE, level with it; left if no room; clamped into `_free_rect()` (viewport less the left bar while in, less the right panel). Same for the mouse (tile is under the pointer anyway). HP line dropped from `_unit_line` (leader and others: the unit's bar shows HP); "Healthy/Bloodied" kept (a read, no bar number).
