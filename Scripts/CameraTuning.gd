class_name CameraTuning
extends Resource

# How the player's camera feels: the Settings sliders' curves and defaults, and the reset key's hold time
# (Tuning/camera_feel.tres; edit in the Inspector or live in the Remote scene tree). All guesses until tuned in
# play (w30: parametize everything). A slider is 0..100 and a multiplier of what the camera did before the
# sliders (the user, 2026-12-08: today's pan is "0/100", today's zoom "75/100, a little sensitive").

@export_group("Pan sensitivity")
@export var pan_at_min := 8.0  # the pan's multiplier at slider 0, and the floor (PAN_FLOOR, never set lower): x8 is the speed the user was feeling when they called it "absolute lowest, if lower than that" (w36's default, 2026-12-10)
@export var pan_at_max := 64.0  # the multiplier (trackpad scroll, mouse and touch drag, a drag's glide) at slider 100; between the ends it grows geometrically, so the middle (50) is sqrt(min * max), about x22.6
@export var pan_default := 50  # a new player's slider: pan_mult(50) is about x22.6

@export_group("Zoom sensitivity")
@export var zoom_at_min := 0.2  # the zoom's multiplier at slider 0
@export var zoom_today := 75  # the slider position that is today's zoom (x1)
@export var zoom_at_max := 1.5  # the multiplier at slider 100; between the three points it is geometric
@export var zoom_default := 60  # a new player's slider

@export_group("Mouse")
@export var mouse_pan_default := false  # a mouse drag pans the view (off: the user's call, 2026-12-08; fingers always do)

@export_group("Reset key")
@export var reset_hold := 0.5  # seconds the reset key (backslash) must be held for its long press: back to the battle view with every window closed

@export_group("Left bar")
@export var bar_fade_out := 3.0  # how far (of the whole move) the left bar goes a second, fading and sliding off to the left, while nothing is selected (1 / this = seconds)
@export var bar_fade_in := 4.5  # ...and back, fading and sliding in from the left, when something is
@export var bar_slide_ease := 2.0  # the slide's easing: 1 is linear, higher starts fast and settles gently (the fade stays linear)

const PAN_FLOOR := 8.0  # the slowest pan ever: below it the user found the camera too slow
const PAN_CURVE := 2  # Prefs "pan_curve": 2 is this floor (x8..x64); a pan_sens saved before it (curve 1: x1..x24) is converted once

static var _current: CameraTuning


static func current() -> CameraTuning:
	if _current == null:
		_current = load("res://Tuning/camera_feel.tres")
	return _current


# The pan multiplier for a slider (0..100): pan_at_min (never under PAN_FLOOR, x8) at 0, pan_at_max at 100, geometric between.
func pan_mult(slider: float) -> float:
	var lo := maxf(pan_at_min, PAN_FLOOR)
	return lo * pow(maxf(pan_at_max, lo) / lo, clampf(slider, 0.0, 100.0) / 100.0)


# The zoom multiplier for a slider (0..100): zoom_at_min at 0, x1 at zoom_today, zoom_at_max at 100, geometric between.
func zoom_mult(slider: float) -> float:
	var s := clampf(slider, 0.0, 100.0)
	var today := float(zoom_today)
	if s <= today:
		return pow(zoom_at_min, 1.0 - s / maxf(today, 0.0001))
	return pow(zoom_at_max, (s - today) / maxf(100.0 - today, 0.0001))


# A pan slider saved under the old curve (x1 at 0 to x24 at 100), as the slider that gives the same speed now, never under x8 (slider 0).
func migrate_pan(old_slider: float) -> int:
	var old := pow(24.0, clampf(old_slider, 0.0, 100.0) / 100.0)
	var lo := maxf(pan_at_min, PAN_FLOOR)
	var hi := maxf(pan_at_max, lo)
	if hi <= lo:
		return 0
	return int(round(clampf(100.0 * log(maxf(old, lo) / lo) / log(hi / lo), 0.0, 100.0)))
