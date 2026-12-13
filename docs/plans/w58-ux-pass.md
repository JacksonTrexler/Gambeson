# w58-ux-pass (track U)
Card: UI audit + fixes; pad rebinding; Gamut's Tower pad/keyboard cursor; study_cursor/confirm_ring placement by hovered cell.

## Calls
- Pad rebind table: Prefs "pad_binds" {action: "b:N" | "a:N"} + "pad_mod" (trigger axis; -1 either). Pad.bind/bind_modifier/reset_binds/load_saved. An action's pad slot = its buttons + trigger axes (stick axes stay: cursor/camera keep the stick, take a new button).
- Pad.LAYER / Pad.MOD stay as the defaults; live copies Pad.layer / Pad.mods. Layered actions (hold, party, hurry, auto_battle) take buttons only; modifier takes a trigger only (waits otherwise).
- KeyBinds is a VBox now: key row + "Pad" row (button, "(also X)" duplicate warning, Rebind pad); dropdown gets a last entry "Pad: order modifier". Prompt has a Keep button (a pad user has no Esc). Settings Reset (Controls) also resets pad binds.
- Duplicates allowed (warned, not blocked): unintended interactions welcome / no swap logic.

## Done
1. Pad rebind (Pad.gd, KeyBinds.gd, SettingsPanel.gd, test pad_test.test_pad_rebind; mutation: _clear no-op -> fails).
2. study_cursor / confirm_ring: `HUD._pointer()` = the pointer while over the hovered tile, else that tile's centre (look-over, pad cursor, focus hover leave `_mouse` stale). Mouse keeps its feel. Test: hud_test.test_tip_place (+3 checks; mutation `_pointer` = `_mouse` -> fails).
3. Tower: arrow keys/WASD already stepped; added pad d-pad/left stick/numpad stepping (`GamutsTower.move()`, Pad.Repeat: step, wait, repeat; four ways only: a diagonal takes its x). Menu keeps its own focus (Enter focused; cancel steps back). Hint line names the pad once used (Pad.watch). Test tower_test.test_pad_steps (mutation: no diagonal rule -> fails). No free cursor: step movement is the fix (the hall is 11 tiles wide; click stays).
