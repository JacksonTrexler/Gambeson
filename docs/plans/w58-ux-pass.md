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

## 1. Audit (fresh eyes; frames in S/shot_w58_before, before2 / shot_w58_after*)
Driver: S/driver-ux.gd (time-based, saves viewport PNGs: start, party, prep, initiative, select, hover-move, move, aim, cast, enemy phase, kill, victory) and driver-ux2.gd (settings, skills, spellbook, help, party panel, leader-down).
| # | What / where | Why it hurts | Fix | Status |
|---|---|---|---|---|
| 1 | Prep log line: "Preparation: look the field over. Click to study up to 3 allies (your cha mod) and 3 foes or tiles (your wis mod), a recon level better each; Begin when ready" while the top box already says "Preparing / Study: 3 allies, 3 foes or tiles" | wall of text in the first 10 s, jargon, repeats the box | one short line: "Look the field over: click up to 3 allies and 3 foes or tiles to study them, then Begin." | fixed |
| 2 | Log roll "(18 - -1)" | minus sign for "against" reads as subtraction, and a negative Defense makes "- -1" | "(18 vs -1)" (_rolls: attacks, contests, struggles) | fixed |
| 3 | Initiative roll: "Initiative: any key skips" sat in the left card's bottom (far from the dice, 7 px muted) | the skip hint is away from where the eye is for ~3 s | the panel's own foot says "Any key skips" until the totals land; card hint dropped | fixed |
| 4 | Victory/Battle over: End turn and Auto battle stay (greyed) in the right panel | dead controls after the fight; the one action is Main menu | hidden once the phase is OVER | fixed |
| 5 | Settings > Controls: only "Rebind a key" text; pad row new (item 2) | text said keys only; Pad row's button flew to the far right | hint names Rebind pad; row aligned under Keys | fixed |
| 6 | Turn clock "24" top centre has no unit; tooltip only | new player sees a bare ticking number | not changed (tooltip says seconds; red under 5): low payoff | noted |
| 7 | Terrain pane ("Grass / Through Icor: +2.1 MV") parks at the top centre, solid over map tiles, "Through X: +2.1 MV" is jargon | covers the top row; wording needs a reading | not changed; pane placement is w57's (_corners) | noted |
| 8 | A solid blue 40x35 rectangle over the card's STR/CHA labels for one capture (enemy phase) | looked like an uninitialised overlay | not reproduced in 4 runs; likely a capture artefact | noted |
| 9 | Skills bar slots end in a lone "I" (the rank numeral) | rank I on every slot is noise for a new unit | not changed | noted |
| 10 | Victory lists spoils as text and as unnamed icons | duplicate | not changed | noted |
| 11 | Start screen: name field holds the focus (caret in the muted default name), Play is the gold button | caret suggests the name must be typed | not changed (Enter starts the demo: documented) | noted |

## As built (audit fixes)
- HUD: prep log line shortened (_begin); `_rolls` "vs" (tests hud_test updated: test_attack_feedback, test_a_lied_defense_is_believed, test_self_evaluation_ui); initiative panel foot "Any key skips" (card hint dropped); End turn / Auto / Auto battle hidden once OVER (test hud_test.test_over_hides_orders; mutation: end_button stays visible -> fails). settings.tscn hint names Rebind pad; KeyBinds rows aligned. docs/help/controls.md names pad rebinding.
- Screens: S/shot_w58_before{,2}, S/shot_w58_after{,2}, S/shot_w58_after_tower (before/after pairs: prep log, initiative, victory, Settings Controls; tower hint + stick step into a portal).
- Calls: "vs" over "-" (a negative Defense reads "- -1"); hiding (not greying) dead controls after a battle; no change to clock/pane/slot rank (noted rows 6-11).
- Tests changed to the new rule: hud_test.test_attack_feedback, test_a_lied_defense_is_believed, test_self_evaluation_ui (log text "(x vs y)").
- Full suite: 15301 checks, 0 failed (1391 tests). skill.py check ok; launch log clean.
