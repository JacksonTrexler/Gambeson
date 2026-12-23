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
