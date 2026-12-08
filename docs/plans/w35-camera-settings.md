# w35-camera-settings
Card A, wave 35. Baseline suite: 13467 checks, 0 failed (1207 tests).

## Readings
- F168 LICENSE: CC0-1.0 text in `addons/smooth_pan_zoom/LICENSE`, README says so; plugin.cfg author stays empty; no publish.
- F169: today's pan = slider 0 (x1), today's zoom = slider 75 (x1). Defaults pan 50 (x4), zoom 60.
- Mouse drag off by default (a real mouse or pen; touch keeps dragging), Settings checkbox; TODO comment on panning over menus.
- `\` = action `camera_reset`; short press = reset pan+zoom to the battle view; long hold (knob) = back to battle view, close all windows through cancel().
- Selection: leader selected by default (also in prep); Esc steps back, at last unselects; left bar fades when nothing selected.
- F170: no marquee component existed (grep) -> `MarqueeLabel`.

## Calls (guesses; keeper turns into questions)
1. Pan curve: slider 0 = today's trackpad pan (x1), geometric to x16 at 100, so the default 50 = x4 (`CameraTuning.pan_at_max`, `pan_default`).
2. Zoom curve: log-linear through (0, x0.2), (75, x1 = today), (100, x1.5); default 60 = x0.73 (`zoom_at_min`, `zoom_today`, `zoom_at_max`, `zoom_default`).
3. Pan sensitivity scales the trackpad scroll only (the dial in the addon: `pan_sensitivity`); a mouse or finger drag stays 1:1 (the ground under the pointer), and so do keys and edge pan. Zoom sensitivity scales wheel, trackpad pinch and touch pinch (ratio ^ sens).
4. Mouse drag off by default = a real mouse or pen (addon `mouse_drag`); a finger (emulated mouse) still drags, so phones keep one-finger pan. Middle-drag (BattleCamera) untouched. The user said "disable mouse panning"; reading: not touch.
5. `\` = action `camera_reset`, rebindable in Settings Keys ("Camera: reset view (hold: close all)"). Short press (released inside `reset_hold` 0.5 s, a guess) = `view_reset_asked` -> BattleCamera.reset_view(): the zoom it began with, Home focus and pan let go, player's unit centred (jumps, zoom glides). Long = fires at 0.5 s: `back_to_battle()` = cancel() looped (<= 8) while a window, focus look, aim or pick is open, then the reset. The user's "may confirm options / end skill uses": cancel() is what Esc does; real confirmation of option panels not found to exist, so nothing is confirmed. Selection kept.
6. Selection: leader selected from `_ready` (prep too; `select(null)` now means the leader in any phase but OVER). Esc: from another unit back to the leader (as before), from the leader to nothing (`deselect()`); next Esc nothing. The left bar fades (4 /s out, 8 /s in; `bar_fade_*`) and hides at 0; stays while a tile is held up for a look.
7. F170: no marquee component existed. `MarqueeLabel` (Scripts/MarqueeLabel.gd): text waits 1.2 s, scrolls at 14 px/s, waits, returns. Used in the left column's skill slot names (hotbar and trait band) only when the name is still cut at the smallest font (4); a fitting name is drawn as before. Not applied: the card title and sub (they wrap), the right column's party roster buttons (clip_text; the party modal of card B redoes them).
8. Slider values and mouse option saved in Prefs ("pan_sens", "zoom_sens", "mouse_pan").
9. BattleCamera duplicates Tuning/camera.tres per camera (the sliders write into its copy). Addon gains `pan_sensitivity`, `zoom_sensitivity`, `mouse_drag`, `home_zoom`, `reset_zoom()`: all neutral by default.
10. LICENSE fetched from creativecommons.org (CC0 1.0 legalcode text), README says so; plugin.cfg author still empty; nothing published.
11. Guide's Selecting page reworded for Esc and the new key.

## Built
- addons/smooth_pan_zoom: LICENSE, README, settings (3 new), camera (dials, `_drags()`, reset_zoom).
- Scripts/CameraTuning.gd + Tuning/camera_feel.tres; BattleCamera (statics, feel(), reset_view(), TODO comment); HUD (sliders, mouse option, reset_key/_tick_reset/back_to_battle, deselect, _fade_left); hud.tscn Settings rows; KeyBinds name; project.godot `camera_reset`.
- Scripts/MarqueeLabel.gd; SkillSlot uses it.

## Tests
- New: `pan_zoom_test.test_feel` (dials, mouse_drag, reset_zoom, curves, defaults), `hud_test.test_default_selection_and_reset_key`, `ui_small_test.test_marquee_names`; `meadows_test.test_camera` +1 check (reset_view) and the pinch is at neutral zoom sensitivity; `pan_zoom_test.test_apart` now expects the CC0 LICENSE (was "no licence").
- Mutations (each fails, reverted): Esc never deselects (2 fails), long press not closing windows (1), marquee pause removed (2), `mouse_drag` ignored (1).

## Undone
Party roster names (right column) still clip; card title is wrapped not scrolled; no on-device check (synthetic events); the fade makes the camera's safe rect widen when the left bar hides (the map shifts a little).
