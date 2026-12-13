# w55-controller (track U)

Baseline suite: 15125 checks, 0 failed (1358 tests)

## Readings
- Controller layer = InputMap actions (project.godot) + `Scripts/Pad.gd` (static: last-input mode, glyphs, deadzone, cursor repeat). HUD reads it; screens use Godot's ui_* focus.
- Board: tile cursor `HUD.pad_cell`; stepping calls `hover_cell` (as mouse motion), A calls `click` (as a mouse click once the tile is focused: no TARGET_HOLD for a pad).
- Right stick = camera_* axes (BattleCamera.stick_vector via addon hook `PanZoomCamera.stick_vector()`).

## Calls
(see below)

## Done
## Next

## Calls (judgement)
- Actions added: cursor_up/down/left/right (d-pad, left stick, numpad 8/2/4/6), confirm (A, Enter), prev_unit (LB, Shift+Tab), slot_prev/slot_next (LT/RT, [ ]), log (Select, T), help (R3, F1); pad events added to cancel (B), next_unit (RB), skills (X), spellbook (Y), end_turn (Start), look_over (L3), camera_* (right stick).
- Keyboard cursor on the numpad (arrows already pan the camera, WASD collides with S); rebindable in Settings > Controls (KeyBinds lists every action).
- Hold/Party/Hurry/Auto have no pad button (all 14 buttons used); reachable from the card's own buttons.
- Pad.gd static layer (no autoload): HUD._input notes the last input; glyph names Xbox, PlayStation names when the joy name says so.
