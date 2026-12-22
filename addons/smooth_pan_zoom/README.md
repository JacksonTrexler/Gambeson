# Smooth Pan Zoom

A drop-in `Camera2D` for Godot 4 that pans and zooms like a canvas under your hand.

| Input | Does |
|---|---|
| Two-finger trackpad scroll | pans, the ground following the fingers (macOS momentum passes through) |
| Mouse press-and-drag, one-finger touch drag | pans once it passes a small slop distance; a short press is still a click |
| Let go of a drag mid-motion | the view glides on (inertia, with friction) |
| Two-finger touch drag | pans; two fingers apart or together also pinch-zoom |
| Trackpad pinch, mouse wheel, touch pinch | zoom about the pointer (or the fingers' midpoint), gliding to the target |

No dependencies, and nothing in it knows of any game.

## Use

1. Copy `addons/smooth_pan_zoom/` into your project's `addons/` (enabling the plugin is optional: the two classes are global).
2. Add a `PanZoomCamera` node (or a `Camera2D` with `pan_zoom_camera.gd` on it) to your scene.
3. Optional: set `settings` to a `PanZoomSettings` resource (save one as a `.tres` for your own numbers), and `bounds` to the world rect the view may not leave.
4. For phones, turn on `input_devices/pointing/android/enable_pan_and_scale_gestures` in Project Settings. One-finger drag arrives as the emulated mouse, so leave `emulate_mouse_from_touch` on (its default).

Try `example/example.tscn`.

### How a click and a drag share one press

The camera holds back a press on its area until it knows what it is. If the pointer moves past the slop it is a drag: the view pans and nobody else ever sees that press or its release. If it lets go first it was a click: the camera re-sends the press and release (marked with the meta `smooth_pan_zoom_replay`) through the viewport, so whatever handles clicks in your game gets them, a moment late. A game that must tell the two apart needs nothing else.

## Settings (`PanZoomSettings`)

| Setting | Default | Meaning |
|---|---|---|
| `zoom_min`, `zoom_max` | 0.5, 3.0 | zoom limits |
| `zoom_damping` | 14 | how fast the zoom glides to its target, a rate a second (0: instant) |
| `magnify_gain` | 1.0 | a trackpad pinch's ratio to this power |
| `wheel_step` | 1.12 | the zoom ratio of one wheel notch |
| `pinch_gain` | 1.0 | a touch pinch's ratio to this power |
| `zoom_sensitivity` | 1.0 | a master dial on every zoom input (each ratio to this power): wire a settings slider to it |
| `pan_gesture_speed` | 1.0 | trackpad scroll as a share of the fingers' travel (1: the ground follows them) |
| `pan_sensitivity` | 1.0 | a master dial on the trackpad scroll's pan (multiplies `pan_gesture_speed`): wire a settings slider to it |
| `pan_gesture_unit` | 0 | window pixels one scroll unit is (0: a point on macOS, a pixel elsewhere) |
| `drag_enabled` | true | press-and-drag panning on or off |
| `mouse_drag` | true | a real mouse or pen drags too (false: only a finger does) |
| `drag_button` | left | the mouse button that drags |
| `drag_slop`, `touch_slop` | 8, 18 | window pixels before a press becomes a drag (mouse, finger) |
| `inertia_enabled` | true | glide after a drag |
| `inertia_friction` | 5 | the glide's decay rate a second (it goes on about speed / friction) |
| `inertia_min_speed`, `inertia_max_speed` | 40, 6000 | window pixels a second: below the first, no glide; the second caps a flick |
| `inertia_sample_time` | 0.08 | seconds of the drag's end its speed is read from (pausing before letting go cancels the glide) |
| `stick_speed` | 360 | world pixels a second the view moves at full tilt of `stick_vector()` |
| `bounds_margin` | 48 | how far past `bounds` the view may reach |

## Hooks (override in a subclass)

- `pan(by: Vector2)`: every hand or glide move goes through it; call `super.pan(by)`.
- `accepts(at: Vector2) -> bool`: is a gesture at this screen point the camera's (return false over your UI)?
- `pan_gain() -> float`: a multiplier on trackpad scroll (a big map might pan faster).
- `stick_vector() -> Vector2`: how far and which way a game pad's stick (or keys) holds the view moving, as `Input.get_vector()` reads it (zero by default: the addon reads no input action). The view moves `stick_speed` world pixels a second at full tilt.
- `safe_rect() -> Rect2`: the part of the screen to keep inside `bounds`; leave out a panel that covers some of it, and the content can be panned from under it. If `bounds` is smaller than the safe rect it is centred in it.
- `reset_zoom()` glides back to the zoom the camera began with (`home_zoom`).
- `clamp_view()`, `zoom_by(ratio, at)`, `zoom_to(level, at)`, `step_zoom(delta)`, `zoom_target()`, `is_gliding()` and the `view_changed(centre, zoom)` signal are public.

Call `super._process(delta)` and `super._input(e)` from overrides of those.

## License

CC0 1.0 Universal (public domain dedication): see `LICENSE`. No attribution or other conditions; use, change and sell it as you like. `plugin.cfg` leaves the author empty.
