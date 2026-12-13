# w55-controller (track U)

Baseline suite: (fill)

## Readings
- Controller layer = InputMap actions (project.godot) + `Scripts/Pad.gd` (static: last-input mode, glyphs, deadzone, cursor repeat). HUD reads it; screens use Godot's ui_* focus.
- Board: tile cursor `HUD.pad_cell`; stepping calls `hover_cell` (as mouse motion), A calls `click` (as a mouse click once the tile is focused: no TARGET_HOLD for a pad).
- Right stick = camera_* axes (BattleCamera.stick_vector via addon hook `PanZoomCamera.stick_vector()`).

## Calls
(see below)

## Done
## Next
