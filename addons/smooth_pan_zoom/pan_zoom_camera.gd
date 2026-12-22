class_name PanZoomCamera
extends Camera2D

# A reusable smooth pan and zoom camera for Godot 4: a 2D view that moves like a canvas under your hand. It knows
# nothing of any game. Drop it in as a Camera2D with a PanZoomSettings resource (see the README).
#  - Pan: two-finger trackpad scroll (the ground follows the fingers; macOS's own momentum passes through), a
#    press-and-drag with the mouse or one finger (a short press is still a click: it is let through on release),
#    two-finger touch drag. Letting go mid-drag sets the view gliding (inertia, with friction).
#  - Zoom: trackpad pinch, two-finger touch pinch and the mouse wheel, about the pointer (or the fingers'
#    midpoint), gliding to the target zoom by exponential damping, within zoom limits.
#  - Bounds: if `bounds` is set the view stays within them (plus a margin); `safe_rect()` says which part of the
#    screen counts (leave out a panel that covers some of it).
# `view_changed` says when the view moved or zoomed. Every number is in `settings` (PanZoomSettings).
# To bend it, override: pan() (every hand move goes through it), accepts() (is a gesture at this screen point the
# camera's?), pan_gain() (a multiplier on trackpad scroll), stick_vector() (a game pad's stick, or keys: see below) and safe_rect(). Call super._process(delta) and
# super._input(e) from overrides of those. A one-finger drag arrives as the emulated mouse (Godot's
# emulate_mouse_from_touch, on by default).

signal view_changed(centre: Vector2, zoom_level: float)  # the view's centre (world) or zoom changed

@export var settings: PanZoomSettings
@export var bounds := Rect2()  # the world rect the view stays inside (plus settings.bounds_margin); zero size: unbounded

const REPLAY := &"smooth_pan_zoom_replay"  # meta on the press and release it re-sends when a press turns out to be a click
const GESTURE_QUIET := 250  # ms after a native pan or pinch gesture during which two-finger touch drags are ignored (a platform may send both)

var _zoom_to := 1.0  # the zoom it's gliding to
var home_zoom := 1.0  # the zoom it began with: reset_zoom() returns to it
var _anchor := Vector2.ZERO  # the screen point that stays put as it zooms
var _touches := {}  # finger index -> where it is (a touch screen)
var _seen_centre := Vector2.INF
var _seen_zoom := 0.0
var _held: InputEventMouseButton  # a press the camera is keeping back until it knows if it is a click or a drag
var _held_at := Vector2.ZERO
var _dragging := false  # the held press (or finger) has moved past the slop: it pans
var _two := false  # two fingers have been panning
var _samples: Array[Vector3] = []  # (x, y, seconds) of the drag's recent points, for the glide's speed
var _fling := Vector2.ZERO  # the glide's speed, screen pixels a second
var _gesture_until := 0


func _ready() -> void:
	if settings == null:
		settings = PanZoomSettings.new()
	_zoom_to = zoom.x
	home_zoom = zoom.x
	set_notify_transform(true)


func _process(delta: float) -> void:
	if not is_equal_approx(zoom.x, _zoom_to):
		step_zoom(delta)
	var held := stick_vector()
	if held != Vector2.ZERO:
		_fling = Vector2.ZERO
		pan(held * settings.stick_speed * delta / zoom.x)
	if _fling != Vector2.ZERO:
		_glide(delta)


# The inertia: carries the view on at the speed the drag let go with, slowing by friction, stopping at a bound.
func _glide(delta: float) -> void:
	var by := drag_by(_fling * delta, zoom.x, settings.drag_sensitivity)
	var before := global_position
	pan(by)
	var got := global_position - before
	if absf(by.x) > 0.001 and absf(got.x) < absf(by.x) * 0.5:
		_fling.x = 0.0
	if absf(by.y) > 0.001 and absf(got.y) < absf(by.y) * 0.5:
		_fling.y = 0.0
	_fling *= exp(-settings.inertia_friction * delta)
	if _fling.length() * _px() < settings.inertia_min_speed:
		_fling = Vector2.ZERO


func is_gliding() -> bool:
	return _fling != Vector2.ZERO


# Glides the zoom toward its target by `delta` seconds, the anchor point staying under itself.
func step_zoom(delta: float) -> void:
	var from := zoom.x
	var k := 1.0 if settings.zoom_damping <= 0.0 else 1.0 - exp(-settings.zoom_damping * delta)
	var now := exp(lerpf(log(from), log(_zoom_to), k))
	if absf(log(now) - log(_zoom_to)) < 0.0005:
		now = _zoom_to
	var size := get_viewport_rect().size
	var world := global_position + (_anchor - size / 2.0) / from  # the point under the anchor
	zoom = Vector2(now, now)
	var shift := world - (_anchor - size / 2.0) / now - global_position
	if shift.length() > 0.001:
		pan(shift)
	else:
		clamp_view()
	_emit_if_changed()


# Zooms by `ratio` (above 1 in) about `at`, a screen point; it glides there (see step_zoom).
func zoom_by(ratio: float, at: Vector2) -> void:
	_zoom_to = clampf(_zoom_to * ratio, settings.zoom_min, settings.zoom_max)
	_anchor = at


# Zooms to `level` at once, about the screen point `at`.
func zoom_to(level: float, at: Vector2) -> void:
	_zoom_to = clampf(level, settings.zoom_min, settings.zoom_max)
	_anchor = at
	step_zoom(INF)


# Back to the zoom it began with (glides there about the screen's centre), and any glide stopped.
func reset_zoom() -> void:
	_fling = Vector2.ZERO
	zoom_by(home_zoom / _zoom_to, get_viewport_rect().size / 2.0)


func zoom_target() -> float:
	return _zoom_to


# Moves the view by hand, by world pixels (overridden to know of it).
func pan(by: Vector2) -> void:
	global_position += by
	clamp_view()


# The part of the screen the content should be kept inside the bounds for (screen pixels, the viewport's own space):
# all of it, unless a game covers some with a panel and overrides this to leave it out.
func safe_rect() -> Rect2:
	return Rect2(Vector2.ZERO, get_viewport_rect().size)


# Pulls the view inside `bounds`: the safe rect stays within them, or - if they're smaller than it - they're centred in it.
func clamp_view() -> void:
	if bounds.size == Vector2.ZERO:
		return
	var size := get_viewport_rect().size
	var safe := safe_rect()
	var r := bounds.grow(settings.bounds_margin)
	global_position = Vector2(
		clamp_axis(global_position.x, r.position.x, r.end.x, safe.position.x, safe.end.x, size.x, zoom.x),
		clamp_axis(global_position.y, r.position.y, r.end.y, safe.position.y, safe.end.y, size.y, zoom.x))


# One axis of clamp_view: the camera's centre `c` (world) for a view `size` wide at `zoom_x`, bounds r0..r1 (world), safe s0..s1 (screen).
static func clamp_axis(c: float, r0: float, r1: float, s0: float, s1: float, size: float, zoom_x: float) -> float:
	var lo := r0 - (s0 - size / 2.0) / zoom_x  # the centre when the safe edge sits on the bounds' start
	var hi := r1 - (s1 - size / 2.0) / zoom_x
	return clampf(c, lo, hi) if lo <= hi else (lo + hi) / 2.0


# Is a gesture at screen point `at` the camera's (not, say, a list's under it)?
func accepts(_at: Vector2) -> bool:
	return true


func pan_gain() -> float:
	return 1.0


# How far, and which way, a stick (or keys) holds the view moving now, each axis -1..1 (length up to 1): a game pad's
# right stick, say, as Input.get_vector() reads it. Zero here (the camera reads no input action); a game overrides it.
# The view moves stick_speed world pixels a second at full tilt.
func stick_vector() -> Vector2:
	return Vector2.ZERO


# How far a trackpad scroll of `delta` moves the view (world pixels); `speed` is screen pixels a unit (see gesture_speed()).
static func gesture_by(delta: Vector2, zoom_x: float, gain: float, speed: float = 1.0) -> Vector2:
	return delta * speed * gain / zoom_x


# Screen pixels one unit of a trackpad scroll is worth, the ground following the fingers (times settings.pan_gesture_speed).
func gesture_speed() -> float:
	var unit := settings.pan_gesture_unit
	if unit <= 0.0:
		unit = DisplayServer.screen_get_scale() if OS.get_name() == "macOS" else 1.0  # macOS reports points, not pixels
	return settings.pan_gesture_speed * settings.pan_sensitivity * unit / _px()


# Window pixels a screen (viewport) pixel is: the stretch (and any hi-DPI scale) between them.
func _px() -> float:
	return maxf(get_viewport().get_final_transform().get_scale().x, 0.0001)


# How far a drag of `rel` screen pixels moves the view: the ground follows the pointer, `gain` times (settings.drag_sensitivity).
static func drag_by(rel: Vector2, zoom_x: float, gain := 1.0) -> Vector2:
	return -rel * gain / zoom_x


func _input(e: InputEvent) -> void:
	if e.has_meta(REPLAY):
		return
	if e is InputEventMagnifyGesture and accepts(e.position):
		_gesture_until = Time.get_ticks_msec() + GESTURE_QUIET
		_fling = Vector2.ZERO
		zoom_by(pow(e.factor, settings.magnify_gain * settings.zoom_sensitivity), e.position)
	elif e is InputEventPanGesture and accepts(e.position):  # two fingers on a trackpad (macOS sends its own momentum too)
		_gesture_until = Time.get_ticks_msec() + GESTURE_QUIET
		_fling = Vector2.ZERO
		pan(gesture_by(e.delta, zoom.x, pan_gain(), gesture_speed()))
	elif e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN) and accepts(e.position):
		_fling = Vector2.ZERO
		var n: float = e.factor if e.factor > 0.0 else 1.0
		zoom_by(pow(settings.wheel_step, (n if e.button_index == MOUSE_BUTTON_WHEEL_UP else -n) * settings.zoom_sensitivity), e.position)
	elif e is InputEventMouseButton and e.button_index == settings.drag_button and _drags(e):
		if e.pressed:
			if accepts(e.position) and _touches.size() < 2:
				_fling = Vector2.ZERO
				_held = e
				_held_at = e.position
				_dragging = false
				_samples.clear()
				get_viewport().set_input_as_handled()  # kept back: a click is re-sent on release, a drag never reaches anyone
		elif _held != null:
			_press_up(e)
	elif e is InputEventMouseMotion and _held != null:
		if not e.button_mask & (1 << (settings.drag_button - 1)):  # the release went unseen
			_held = null
			_dragging = false
		else:
			_drag(e)
	elif e is InputEventScreenTouch:  # fingers on a touch screen: two or more drag the view, two pinch it (one is the mouse)
		if e.pressed:
			_fling = Vector2.ZERO
			_touches[e.index] = e.position
			if _touches.size() >= 2:
				_held = null  # not a click, not a one-finger drag
				_dragging = false
				_samples.clear()
		else:
			var had := _touches.size()
			_touches.erase(e.index)
			if had == 2 and _two:
				_two = false
				_start_glide()
	elif e is InputEventScreenDrag and _touches.size() >= 2 and _touches.has(e.index) and Time.get_ticks_msec() >= _gesture_until:
		var apart := _spread()
		_touches[e.index] = e.position
		_two = true
		pan(drag_by(e.relative / _touches.size(), zoom.x, settings.drag_sensitivity))  # the fingers' midpoint moves by a share of this one's move
		_sample(_midpoint())
		if _touches.size() == 2 and apart > 1.0:
			zoom_by(pow(_spread() / apart, settings.pinch_gain * settings.zoom_sensitivity), _midpoint())


# Does a press-and-drag by this button event pan (drag_enabled, and mouse_drag unless it's a finger's emulated mouse)?
func _drags(e: InputEventMouseButton) -> bool:
	return settings.drag_enabled and (settings.mouse_drag or e.device == InputEvent.DEVICE_ID_EMULATION)


# A press-and-drag moved: past the slop it's a drag, and the view follows from where it began.
func _drag(e: InputEventMouseMotion) -> void:
	if not _dragging:
		var slop := (settings.touch_slop if e.device == InputEvent.DEVICE_ID_EMULATION else settings.drag_slop) / _px()
		var moved := e.position - _held_at
		if moved.length() < slop:
			return
		_dragging = true
		pan(drag_by(moved, zoom.x, settings.drag_sensitivity))
	else:
		pan(drag_by(e.relative, zoom.x, settings.drag_sensitivity))
	_sample(e.position)
	get_viewport().set_input_as_handled()


# The held button came up: after a drag it sets the view gliding; otherwise it was a click, which goes on to whoever wanted it.
func _press_up(release: InputEventMouseButton) -> void:
	var press := _held
	_held = null
	get_viewport().set_input_as_handled()
	if _dragging:
		_dragging = false
		_start_glide()
		return
	for e: InputEvent in [press, release]:
		var again := e.duplicate() as InputEvent
		again.set_meta(REPLAY, true)
		get_viewport().push_input(again, true)


func _sample(at: Vector2) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_samples.append(Vector3(at.x, at.y, now))
	while _samples.size() > 2 and now - _samples[0].z > 0.25:
		_samples.pop_front()


# Sets the view gliding at the speed the pointer (or the fingers' midpoint) had over the last moments of the drag.
func _start_glide() -> void:
	_fling = Vector2.ZERO
	var now := Time.get_ticks_msec() / 1000.0
	var recent := _samples.filter(func(s: Vector3) -> bool: return now - s.z <= settings.inertia_sample_time)
	_samples.clear()
	if not settings.inertia_enabled or recent.size() < 2:
		return
	var a: Vector3 = recent[0]
	var b: Vector3 = recent[-1]
	if b.z <= a.z:
		return
	var v := Vector2(b.x - a.x, b.y - a.y) / (b.z - a.z)
	var fast := v.length() * _px()
	if fast < settings.inertia_min_speed:
		return
	_fling = v * minf(1.0, settings.inertia_max_speed / fast)


func _midpoint() -> Vector2:
	var sum := Vector2.ZERO
	for p: Vector2 in _touches.values():
		sum += p
	return sum / maxf(_touches.size(), 1)


func _spread() -> float:
	var v: Array = _touches.values()
	return (v[0] as Vector2).distance_to(v[1]) if v.size() == 2 else 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_emit_if_changed()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:  # a press or a finger the window never sees end
		_held = null
		_dragging = false
		_touches.clear()


func _emit_if_changed() -> void:
	if global_position != _seen_centre or zoom.x != _seen_zoom:
		_seen_centre = global_position
		_seen_zoom = zoom.x
		view_changed.emit(_seen_centre, _seen_zoom)
