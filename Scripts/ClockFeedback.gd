class_name ClockFeedback
extends RefCounted

# What the turn clock running down sounds and looks like (the spec's clock tint; HUD._tick_clock() calls update() each frame): a tick at
# amber_at seconds left, then a tick and a heartbeat each second from red_at, a low tone at none; the panels' borders (the shared Panel
# stylebox in Scenes/UI/theme.tres) and the clock's numbers warm to amber, then the clock's own red, pulsing each second, the numbers
# growing a pixel on the pulse so it reads without colour. High contrast adds a pixel of border; Reduce motion keeps it steady; plain
# while Settings or Help is open (the clock pauses) and again at the turn's end (reset()). It sets Feedback's &"tension" from the time left.

var reduce_motion := false
var high_contrast := false
var _prev := NAN  # seconds left last frame (NAN: the clock wasn't running)
var _look := []  # the look last applied: [border colour, width, label colour, label size] (applied only when it changes)
var _panel: StyleBoxFlat
var _base_color: Color
var _base_width := 1


static func level(left: float, t := FeedbackTuning.current()) -> StringName:
	if left <= t.red_at:
		return &"red"
	return &"amber" if left <= t.amber_at else &"plain"


# The pulse's height (0..1) at left seconds: 1 as a second passes, fading over pulse_secs, in pulse_steps shades; 0 under Reduce motion.
static func pulse(left: float, reduce: bool, t := FeedbackTuning.current()) -> float:
	if reduce:
		return 0.0
	var since := ceilf(left) - left  # seconds since the last whole second passed
	var p := clampf(1.0 - since / t.pulse_secs, 0.0, 1.0)
	return roundf(p * t.pulse_steps) / t.pulse_steps


# The border's colour at a level and pulse (plain: null, the theme's own).
static func tint(lvl: StringName, p: float, t := FeedbackTuning.current()) -> Variant:
	if lvl == &"plain":
		return null
	var c: Color = t.red if lvl == &"red" else t.amber
	c.a = lerpf(t.tint_rest, t.tint_peak, p)
	return c


# The cues the clock running from prev to now seconds left sets off, in order: [[cue, ctx], ...]. Ticks at amber_at and each whole second
# from red_at down to 1, a heartbeat under each of the last, out_of_time at 0. A clock going up (time given back) sets off none.
static func due(prev: float, now: float, t := FeedbackTuning.current()) -> Array:
	var out := []
	if is_nan(prev) or now >= prev:
		return out
	var marks: Array[float] = [t.amber_at]
	var s := floorf(t.red_at)
	while s >= 1.0:
		if s < t.amber_at:
			marks.append(s)
		s -= 1.0
	for m in marks:
		if prev > m and now <= m:
			out.append([&"tick", {left = m}])
			if m <= t.red_at:
				out.append([&"heartbeat", {left = m}])
	if prev > 0.0 and now <= 0.0:
		out.append([&"out_of_time", {}])
	return out


# Tension for the music: 0 with tension_span seconds or more left, rising to 1 at none.
static func tension(left: float, t := FeedbackTuning.current()) -> float:
	return 1.0 - clampf(left / t.tension_span, 0.0, 1.0)


# A frame of the clock: left seconds; running: it's the player's turn with the clock on; plain: Settings or Help is open.
func update(left: float, running: bool, plain: bool, label: Label) -> void:
	if not running:
		reset(label)
		return
	var t := FeedbackTuning.current()
	for c: Array in due(_prev, left, t):
		Feedback.fire(c[0], c[1])
	_prev = left
	Feedback.set_param(&"battle", 1.0)
	Feedback.set_param(&"tension", 0.0 if plain else snappedf(tension(left, t), 0.01))
	var lvl := &"plain" if plain else level(left, t)
	var p := pulse(left, reduce_motion, t)
	var border: Variant = tint(lvl, p, t)
	var grow := 0 if lvl == &"plain" else (t.label_grow if (reduce_motion or p >= 0.5) else 0)
	var lc: Color = Color.WHITE if lvl == &"plain" else (t.red if lvl == &"red" else t.amber)
	_apply([border, _base_width + (t.contrast_border if high_contrast and border != null else 0), lc, Ui.SIZE_HEADING + grow], label)


# The clock's off (the turn ended, or the HUD's going): the panels plain, no tension.
func reset(label: Label = null) -> void:
	_prev = NAN
	Feedback.set_param(&"tension", 0.0)
	_apply([null, _base_width, Color.WHITE, Ui.SIZE_HEADING], label)


# The HUD's going: the clock's look put back and the music stopped.
func stop(label: Label = null) -> void:
	reset(label)
	Feedback.set_param(&"battle", 0.0)


func _apply(look: Array, label: Label) -> void:
	if look == _look:
		return
	if _panel == null:
		_panel = Ui.theme().get_stylebox(&"panel", &"PanelContainer") as StyleBoxFlat
		if _panel == null:
			return
		_base_color = _panel.border_color
		_base_width = _panel.border_width_top
	_look = look
	_panel.border_color = _base_color if look[0] == null else look[0]
	_panel.set_border_width_all(look[1])
	if label:
		label.add_theme_color_override(&"font_color", look[2])
		label.add_theme_font_size_override(&"font_size", look[3])
