# w34-panzoom
Goal (user 2026-12-07): "not able to scroll with mac trackpad to pan, UI is a bit too wide on left side. ensure drag scrolling is enabled and functional for mobile / trackpad, should be smooth as if panning around on a canvas, and built into its own component for loose coupling / later reuse. I should be able to publish it as its own asset ... same with pinch zooming / unzoom for track pad and mobile".

## Root cause (evidence)
The screenshot's battle is the Museum (play.tscn). `Scenes/museum.tscn` (and `astral_envoy.tscn`) had a plain `Camera2D` with no script: only Meadows, Nexus and Incursion used `BattleCamera`. Windowed run at 3302x2018 (driver `drv-pz.gd`, synthetic `InputEventPanGesture` / `InputEventMagnifyGesture` through `Input.parse_input_event` over the map): `cam.get_script()` null, camera stays (160,128) after 40 pan events and 10 pinch events, zoom 1.0. Same events on Meadows (BattleCamera): pans and zooms. Other candidates ruled out: `accepts()` true (panels only cover their own rects), no other `_input` consumed it (HScroll/VScroll guard by position), clamp and re-centring are not involved (the camera was never scripted). The map (320x256) also fits the 480x293 view at 1x, so even a scripted camera needed the next fix.
Found on the way (source of Godot's macOS `godot_content_view.mm`, 4.7-stable): a trackpad scroll's `delta` is raw points (not scaled), so the old `pan_gesture_speed` 1.5 x map gain made the ground race ahead of the fingers (about 9x at 2x retina and a 480-wide view). Now calibrated so the ground follows the fingers.

## Built
- `addons/smooth_pan_zoom/` (own asset: `pan_zoom_camera.gd`, `pan_zoom_settings.gd`, `plugin.cfg`, `plugin.gd`, `README.md`, `example/example.tscn`): moved from `Scripts/Lib/` with `git mv`; class names kept (`PanZoomCamera`, `PanZoomSettings`), `Tuning/camera.tres` points at the new path. No Gambeson reference (test greps for Battle, Unit, HUD, Gambeson, any `res://` outside the folder).
- Drag: press on an accepted point is held back; past `drag_slop` (mouse) or `touch_slop` (finger, the emulated mouse) window px it pans from where it began; released short it is re-sent through `get_viewport().push_input(e, true)` marked with meta `smooth_pan_zoom_replay`, so the HUD (which clicks on press) gets the click on release; a drag's press and release never reach anyone. Two fingers cancel a held press.
- Inertia: samples of the last `inertia_sample_time` s, speed capped by `inertia_max_speed`, below `inertia_min_speed` none; `_process` glides with `exp(-friction dt)`, an axis stops when a bound stops it; any press, wheel or gesture stops it. Two-finger touch release glides too. macOS momentum events pass through untouched (they are PanGestures).
- Settings (all in `PanZoomSettings`): `drag_enabled`, `drag_button`, `drag_slop`, `touch_slop`, `inertia_enabled`, `inertia_friction`, `inertia_min_speed`, `inertia_max_speed`, `inertia_sample_time`, `pan_gesture_speed` (now 1.0 = follows the fingers), `pan_gesture_unit` (0 = a point on macOS, a pixel elsewhere).
- `project.godot`: `input_devices/pointing/android/enable_pan_and_scale_gestures=true`. A native pan or pinch gesture mutes two-finger touch drags for 250 ms (a platform may send both; untested on a device).
- Bounds on the safe area: `PanZoomCamera.safe_rect()` (default the viewport); `BattleCamera.safe_rect()` is the screen between the HUD's side panels. `clamp_axis`: bounds bigger than it must contain it (pan the map clear of a panel); smaller are centred in it. `BattleCamera._process` clamps every frame (a panel growing moves the rect). `hud_panels()` is null-safe.
- Museum and Astral Envoy cameras are `BattleCamera`.
- Pinch/unzoom checked: magnify about the pointer keeps the point under it (existing test), glide ends exactly at the target, wheel and touch pinch use the same path. Nothing off found; the windowed run's pinch reached 2.62x on 10 events of 1.05 (target 2.65).
- Left panel: reproduced 213 of 480 px (44%) at both 1440x810 and 3302x2018. Cause 1: `_fit_bar` only tightens `_fit_room` while its key stays, and a selection's card lays out in stages (colmin 278 then 214), so the room tightened to 58 (4 rows) while the settled room was 106; five slots went to two columns, each as wide as its longest name. Fix: one fresh look a frame after each key change (`_fit_settled`). Cause 2: `BAR_SHARE` 0.45 let the columns take 45% of the width: now 0.4 (hud_test.test_band_rows pins a 3-span bar that needs about this much; 0.37 fails it). Result: 3302x2018 (480x293 view) one column, 74 px (15%), names cut ("Working Knowl"), title wraps; 1440x810 two columns, 192 px.

## Calls (the keeper turns these into questions, ?509 to ?514)
- Museum and Envoy get BattleCamera (follows the player; map kept inside the free screen).
- Trackpad scroll calibrated to the fingers (was 1.5 x map gain, about 9x too fast on a retina Mac); BattleCamera's map gain 0.75 to 2 still multiplies it.
- Click-on-release for map clicks (press held back): a click lands one press length late. Chosen over letting the HUD click on press and undoing it.
- Numbers (guesses): slop 8 px mouse, 18 px finger, friction 5/s, min speed 40, max 6000, sample 0.08 s.
- Android gestures setting on; dedupe window 250 ms is a guess.
- Addon file names snake_case (Godot's addon convention) while the project's own are PascalCase; `plugin.cfg` author blank, version 1.0.0; no LICENSE (user's call).
- BAR_SHARE 0.45 -> 0.4; tall windows give a narrow one-column left panel with cut names.

## Tests
- `pan_zoom_test` (new, 5 tests, 67 checks): click or drag, inertia, safe-rect clamp, the folder's decoupling grep, every battle scene's camera is a BattleCamera. `hud_test.test_fit_looks_again`. `meadows_test.test_camera`: `gesture_by` takes `cam.gesture_speed()`, native-gesture mute reset before touches.
- Mutations (each fails, reverted): no replay (3 fail), no friction, clamp always centred, "Battle" in the addon, slop 0 (4 fail), museum camera script removed, fit relax removed.
- Headless can't see the stretch; hi-DPI and window sizes were checked in windowed runs (`shoot-pz.sh`).

## Undone
No LICENSE. Nothing on a real phone or trackpad (synthetic events only). The Museum map's follow at start centres on the player, not on the free screen.
