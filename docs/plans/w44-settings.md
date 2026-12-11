# w44-settings (card B1)
Baseline suite: 14189 checks (1304 tests) before my change; the tests I added: pan_zoom_test.test_pan_floor, ui_small_test.test_settings_reset.

## Readings
- Pan today: slider 0 = x1 (`pan_mult(0)`, the pre-sliders speed, ground follows fingers 1:1 via `PanZoomCamera.gesture_speed()`); w36 default 75 = x8. The user (12-10) still calls it "absolute lowest, if lower than that".
- Godot master `godot_content_view.mm` (fetched 12-10): a trackpad scroll with a phase is sent as `InputEventPanGesture` with delta = raw `scrollingDelta` points, unscaled (precise deltas) - so the addon's points-to-pixels (`pan_gesture_unit`, macOS screen scale) is right. No hardware here: not tested with a real trackpad.
- Settings was one HFlowContainer of check buttons + slider rows + keys + stats + guide stacked in a 350x220 panel.
- Left bar already faded (modulate, w35); now also slides.

## Calls (guesses)
1. Settings = TabContainer: Gameplay, Camera, Controls, Display, Stats, Guide (the Guide stays until card B2 moves it to Help). No Audio tab: the game has no audio setting.
2. Each tab has a Muted intro line, every control a tooltip; label left, control right, one column. "Reset tab" button in the header (hidden on Stats and Guide): puts the shown tab's controls to a new player's values through the same signals a click fires (so it applies and saves); Controls resets key binds (`KeyBinds.reset_all()`: project defaults, saved binds dropped).
3. Pan curve: `pan_mult(s) = lo * (hi/lo)^(s/100)`, `lo = pan_at_min = 1.0` (today's speed, clamped never under 1), `hi = pan_at_max` 16 -> 24; default 75 (x8 -> x10.8). Floor kept at today's speed per the card.
4. 1080p: window override 1920x1080 (4x of 480x270, integer stretch).
5. Left bar: slides from x=3 (`HUD.LEFT_REST`) to fully off left with `ease(a, 1/bar_slide_ease)`; shares the fade's progress; speeds `bar_fade_out` 4 -> 3 /s (0.33 s), `bar_fade_in` 8 -> 4.5 /s (0.22 s), `bar_slide_ease` 2. The camera safe rect and the windows beside it use the resting rect (`left_rect()`), so the map holds still.

## Tests
- New: `pan_zoom_test.test_pan_floor` (real PanGesture magnitudes: slider 0 = fingers 1:1, default over x10, a tuning under x1 clamped), `ui_small_test.test_settings_reset` (tabs hold the controls; Reset tab resets and saves only its tab).
- Updated to the new rule: `pan_zoom_test.test_feel` (50 = geometric mean, default over x10), `hud_test` left-bar (slides off, rests at LEFT_REST, mid-slide, settles), `ui_small_test.test_prefs` (AllyGlow found by name, no longer a sibling of HighContrast). `Hard` keeps its text for `autospec_test`.
- Mutation: `pan_mult` without the `maxf(pan_at_min, 1.0)` clamp fails test_pan_floor (reverted).

## Calls 6+
6. Trackpad: no hardware test; Godot master's macOS code sends raw points as PanGesture delta (see Readings), so the slider already multiplies it. If a real trackpad still feels slow, `PanZoomSettings.pan_gesture_unit` (window px per event unit) is the dial; raise it. A saved `pan_sens` pref (written only when the slider is touched) is kept.
7. Reset tab is per tab (not one global reset); Gameplay includes the Suggestion glow, Display the Allied glow.
8. Guide mention of the bar: "the left bar slides away".
