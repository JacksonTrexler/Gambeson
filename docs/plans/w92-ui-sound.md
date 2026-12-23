# w92-ui-sound: global UI sound and controller feel

The user (2026-12-23): "making content should be fun and easy, ui buttons should make satisfying sound, be controller friendly". Forges (on PR #5's builder kit) get all of it for free.

## Goal
One generic hook (no per-button code): every Control sounds through `Feedback.fire`; focus reads on every screen; keys/pad reach every control; shoulders switch tabs.

## As built
- `Scripts/UiFeel.gd` (class_name `UiFeel`; autoload `UiFeelHub`, registered after `FeedbackHub`): connects `SceneTree.node_added`, filters by class (`is Control` first, then BaseButton / Slider / TabContainer / TabBar / LineEdit / ItemList / Tree; one `WIRED` meta so a re-entered node isn't wired twice). Per control: hover (`mouse_entered`, not on touch, not disabled), focus (`focus_entered` within a frame of a nav press: keys or pad only), press (`pressed`; toggle buttons fire `ui_toggle` with `on` 1/0), slider step (`value_changed` while held or focused, `ratio` ctx), tab (`tab_clicked`), option pick (`item_selected`), error (a left click on a disabled button), back (a Back/Close/Cancel button by text or name, meta `ui_cue` overrides; `ui_cancel` with a control focused).
- Rate limits: each cue's own `CueSound.cooldown` (hub reads it, so `Feedback.fired` holds only what played).
- Opt-out: meta `ui_silent` = true on a control silences it and everything below it (`UiFeel.silent()`); `ui_cue` names a button's own cue.
- Cues `Cues/ui_{hover,focus,press,toggle,slide,tab,pick,back,error}.tres` on the UI bus; WAVs `Assets/Audio/ui_*.wav` from `Util/sfx.py` recipes (UI family: root A 440 Hz, sine body + a quick overtone + a soft low-passed puff at the start, 50 to 230 ms, no square; rise = on/forward, fall = off/back; hover -14 dB, focus -11, press -5). `sfx.py` gained wave kinds `puff` and `tri`; `check` also names every `ui_*` cue `UiFeel.gd` fires.
- Controller: theme `Focus` style is a 2 px pale ring (expanded 1 px outside) distinct from the gold selected border; also set for TabBar/TabContainer tabs, HSlider/VSlider, ItemList, Tree, and LineEdit's focus. New input actions `ui_tab_prev` / `ui_tab_next` (LB/RB; Ctrl+Shift+Tab / Ctrl+Tab). The hub moves itself to the root's last child (the last node hears an input first), so the shoulders switch tabs before the HUD steps units; with no visible tab bar it does nothing and the board's LB/RB stay units.
- Landing: a screen that opens under a pad or keys with nothing focused gets `Pad.focus_into` (3 frames after the scene changes); a nav press with nothing focused does the same. Not where the screen has a `PadWatch` (Entry, Arena, HUD, WalkHall land their own). `Pad.first_focus/focus_into` now take any Node.
- `SkillSlot` carries `ui_silent`: its press is the cast fill's (confirm/cancel/held cues).
- `Util/ui_check.gd` gained `focus` (each shot with the screen's first control focused).

## Calls
- [T1] One cue per role, nine in all (hover and focus apart: a pad has no pointer, so its focus tone is louder than a mouse's incidental hover). Rate limits read from the cue's own `CueSound.cooldown`, not a second table.
- [T1] Opt-out is a meta (`ui_silent`), checked up the parents at fire time (so a container silences its children and a node can set it after it enters the tree). Marked: `SkillSlot` (its use is the cast fill's confirm/cancel/held cues). End turn keeps its press: `turn_end` is a different, conditional sound (the clock's), layered, not a duplicate. Nothing else in the HUD is a button that fires a fill cue (fill events come from board clicks and `use_slot`).
- [T1] "Back" is by text or node name starting back/close/cancel (every screen's way out is named so), overridable per button with meta `ui_cue`; `ui_cancel` sounds back only when a control holds focus (a board Esc sounds nothing here).
- [T1] A tab sound on `tab_clicked` and on the shoulder action; programmatic `current_tab` changes stay silent. Sliders sound only held or focused, for the same reason (screens set values when they open).
- [T1] The hub reorders itself to the root's last child because Godot calls `_input` on later nodes first; that is what lets LB/RB mean tabs when a tab bar shows and units otherwise. `Controls`' "hears every input first" comment is the other way round: left alone.
- [T1] Focus ring: pale (0.96, 0.98, 1) 2 px, 1 px outside, because the old 1 px gold ring was indistinguishable from the gold selected border (Entry's side/class/scenario cards, Settings toggles). Gold stays "chosen", white is "here".
- [T1] Neighbour dead ends: the existing `focus_walk_test` found none on Entry, Settings, Party, Arena; a new `test_halls` walks Home's bench menu, the Library's desk and gate: none either, so no neighbour edits were needed. First focus on screens with a `PadWatch` was already handled; the hub covers the rest.
- [T0] Tuning: `UiFeel.OPEN_WAIT` 3 frames; cue volumes -14 (hover), -11 (focus), -10 (slide), -8 (error), -7 (back), -6 (toggle/tab/pick), -5 (press); cooldowns .03 to .12 s in the recipes.
- [T2][taste] Sounds are synthesized, unheard by an ear: placeholders (like icons) until FREESOUND_API_KEY pulls real ones; each is a path swap in its cue.
- [T3] none.
- Needs from the host (not edited here): nothing in `Feedback.gd` / `CueSound.gd`. The Sound Lab may list `ui_*` cues for review.

## Tests
- `Tests/ui_feel_test.gd` (5 tests, 24 checks): press/toggle/back/own-cue/error/silent/hover; focus sound only after a nav press; slider burst gives one tone (ratio ctx) and the next after the cooldown; tab actions through the real input map (RB/LB, Ctrl+Tab, Ctrl+Shift+Tab) wrap past hidden tabs, do nothing with no visible bar or a silent one; hub is the root's last child and `land()` focuses the first control unless a PadWatch lands its own.
- `Tests/focus_walk_test.gd`: `test_halls` added. No existing test changed; none saw ui_* cues.
- Mutation spot-checks (each fails the named test, reverted): press fire removed; `silent()` always false; cooldown gate removed; tab step direction flipped.
- Suite: 16163 checks (1587 tests) before; 16192 checks, 0 failed (1593 tests) after.

## Shots
`.ui-check/before` and `.ui-check/after` (sizes=all states=all focus, 80 captures each): both `UI-CHECK 10 errors, 585 warnings, 0 notes` (the errors are the known portrait window-size ones). Looked at entry, settings, turn, spellbook, help, sheet: the white ring reads on the gold Play button, the selected-gold cards' neighbours, the settings tab, help's list and the character sheet's buttons at every size; the HUD board itself takes no focus (the cursor is its pointer).
UI board: no change to layout.

## Undone
- Sounds not auditioned by a person; real samples wait on the key.
- Hover on touch is skipped; a gamepad rumble for focus is not wired (CueHaptic exists).
- Popup menu (OptionButton list) navigation is silent; its pick sounds.
