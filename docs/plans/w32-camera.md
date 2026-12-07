# w32-camera
Goal: smooth pinch/two-finger zoom + two-finger pan, decoupled (user 2026-12-07).
## Built
- `Scripts/Lib/PanZoomCamera.gd` (Camera2D, no game types): magnify gesture, wheel, 2-finger touch pinch, trackpad pan gesture, 2-finger touch pan; zoom about pointer/midpoint, log-space exponential damping, zoom limits, optional `bounds`, `view_changed(centre, zoom)`; hooks `pan()`, `accepts(at)`, `pan_gain()`.
- `Scripts/Lib/PanZoomSettings.gd` + `Tuning/camera.tres`: all numbers.
- `BattleCamera` now extends it: keeps follow/Home/keys/edge-pan/middle-drag; its own gesture/touch code removed; bounds = map rect (set lazily); HUD gating via `accepts`.
## Calls (guesses, to confirm)
- zoom_min 0.5, zoom_max 3.0, zoom_damping 14/s, wheel_step 1.12, magnify/pinch gain 1.0, pan speed 1.5 (was const GESTURE), bounds_margin 48 px.
- Zoom about a point off-centre counts as a hand pan (view stops following); at centre it keeps following.
- Follow also clamps to bounds. Pan itself undamped (OS gestures already inertial).
- Names: PanZoomCamera/PanZoomSettings (no ??: plain code names, host's suggestion).
## Test
`meadows_test.test_camera` +5 checks (glide, about-cursor, limit, wheel, bounds). Mutation: zero the anchor shift -> fails.
## Undone
No keyboard zoom action, no zoom in Settings.
