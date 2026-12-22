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

- Mouse takes the view back: a real mouse move (not emulated) clears the cursor (PadControls.note); a pad press shows it on the selected unit.
- A on the board = HUD.click(cell) at once (the mouse's click once the tile is focused; no TARGET_HOLD, a pad has no double click). B = `cancel` action (HUD.cancel(): panel, aim, selection), Pad.back(e) also takes ui_cancel everywhere.
- Triggers LT/RT step the Skills bar (HUD.step_slot: use_slot on the next active skill), 1-6 stay as keys; X skills, Y spellbook, Select log, R3 Help, L3 look over, Start end turn / Begin.
- Right stick: addon hook PanZoomCamera.stick_vector() + PanZoomSettings.stick_speed (generic, no input names); BattleCamera overrides it with camera_* (arrow keys + right stick) and reveal(cell) keeps the pad cursor in sight (KEEP 40 px).
- Focus: PadWatch (child of each screen) notes the last input (glyph mode) and gives the screen's first control the focus when a pad/arrows move in a screen with none (Pad.FIRST meta marks the first: Play, Done, Settings' tab bar, tree, shown spellbook entry, shown Help page). Window buttons lost focus_mode NONE (settings.tscn all, hud.tscn window buttons, popups, Help pages); HUD's bar and Orders buttons keep NONE so Space still ends the turn after a click.
- Skill tree/wheel: focusable; d-pad steps Pad.nearest() among drawn boxes (a step with nothing that way falls to focus nav), accept = a click. Spellbook entries: accept shows, again equips/unequips (u.equip_skill / bar_clear) via SkillEntry.equip_asked.
- Entry: the name box keeps the focus for keys; the first pad input moves it to Play.
- Settings knobs: Stick deadzone 5-60 percent (default 20, applied to camera_*/cursor_*/ui_* directions) and Cursor speed 2-20 steps a second (default 8; WAIT 0.3 s before repeating) on the Controls tab, in Prefs pad_dead/pad_rate, Reset tab covers them.
- Help: docs/help/controls.md (both layouts via {key:action}/{pad:action}; {action} follows the last input), Prep line in play.md. Guide.keys uses Pad.key.
- Theme Primary: Entry Play, PartyPanel Done, GamutsTower Enter (Arena Start already), the End turn button while preparing (Begin).
- Hints now follow the last input: End turn/Begin button, hold/end tips, Party tip, Prep tip, Close tooltips, empty-slot tip; HOLD_TIP/END_TIP consts became functions (they hard-coded keys even when rebound).
- ?-call: numpad cursor keys (arrows pan the camera, WASD collides with S); T for log, F1 for Help; slot_prev/next on [ ].
- ?-call: Hold/Invite/Hurry/Auto have no pad button (see backlog).

## Done
Pad.gd, PadControls.gd, PadWatch.gd; project.godot actions; HUD hooks; Overlay cursor; addon hook; BattleCamera; screens (Entry, PartyPanel, ArenaScreen, SettingsPanel, SkillTree/Grid/Wheel, SkillEntry, Spellbook, HUD windows/popups); controls.md; tests Tests/pad_test.gd (6 tests), pan_zoom_test.test_stick_hook.
Mutation checks: PadControls.confirm click off-by-a-tile -> pad_orders fails 2; point() without hover_cell -> 2; Pad.back without ui_cancel -> back_out fails 2 (returning false: 4); Pad.key without glyph -> 2; stick pan removed -> test_stick_hook fails.
Screenshots: scratchpad/shot_w55/ (p1 entry pad focus, p2 settings controls, p3 board cursor, p4 spellbook focus, p5 help).
