class_name PanZoomCamera
extends Camera2D

# A reusable smooth pan and zoom camera; it knows nothing of any game. Two-finger trackpad scroll and
# two-finger touch drag pan it; a trackpad pinch, a two-finger touch pinch and the mouse wheel zoom it
# about the pointer (or the fingers' midpoint), gliding to the target zoom by exponential damping, kept
# within zoom limits and, if `bounds` is set, within those bounds. `view_changed` says when the view
# moved or zoomed. Speeds and limits are in `settings` (PanZoomSettings).
# To bend it, override: pan() (every hand move goes through it), accepts() (is a gesture at this screen
# point the camera's?) and pan_gain() (a multiplier on trackpad scroll). Call super._process(delta)
# and super._input(e) from overrides.

signal view_changed(centre: Vector2, zoom_level: float)  # the view's centre (world) or zoom changed

@export var settings: PanZoomSettings
@export var bounds := Rect2()  # the world rect the view stays inside (plus settings.bounds_margin); zero size: unbounded

var _zoom_to := 1.0  # the zoom it's gliding to
var _anchor := Vector2.ZERO  # the screen point that stays put as it zooms
var _touches := {}  # finger index -> where it is (a touch screen)
var _seen_centre := Vector2.INF
var _seen_zoom := 0.0


func _ready() -> void:
	if settings == null:
		settings = PanZoomSettings.new()
	_zoom_to = zoom.x
	set_notify_transform(true)


func _process(delta: float) -> void:
	if not is_equal_approx(zoom.x, _zoom_to):
		step_zoom(delta)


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


func zoom_target() -> float:
	return _zoom_to


# Moves the view by hand, by world pixels (overridden to know of it).
func pan(by: Vector2) -> void:
	global_position += by
	clamp_view()


# Pulls the view inside `bounds` (its centre, when the view is bigger than the bounds).
func clamp_view() -> void:
	if bounds.size == Vector2.ZERO:
		return
	var half := get_viewport_rect().size / zoom.x / 2.0
	var r := bounds.grow(settings.bounds_margin)
	var p := global_position
	p.x = r.get_center().x if r.size.x <= half.x * 2.0 else clampf(p.x, r.position.x + half.x, r.end.x - half.x)
	p.y = r.get_center().y if r.size.y <= half.y * 2.0 else clampf(p.y, r.position.y + half.y, r.end.y - half.y)
	global_position = p


# Is a gesture at screen point `at` the camera's (not, say, a list's under it)?
func accepts(_at: Vector2) -> bool:
	return true


func pan_gain() -> float:
	return 1.0


# How far a trackpad scroll of `delta` moves the view (world pixels).
static func gesture_by(delta: Vector2, zoom_x: float, gain: float, speed: float = 1.5) -> Vector2:
	return delta * speed * gain / zoom_x


# How far a drag of `rel` screen pixels moves the view: the ground follows the pointer.
static func drag_by(rel: Vector2, zoom_x: float) -> Vector2:
	return -rel / zoom_x


func _input(e: InputEvent) -> void:
	if e is InputEventMagnifyGesture and accepts(e.position):
		zoom_by(pow(e.factor, settings.magnify_gain), e.position)
	elif e is InputEventPanGesture and accepts(e.position):  # two fingers on a trackpad
		pan(gesture_by(e.delta, zoom.x, pan_gain(), settings.pan_gesture_speed))
	elif e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN) and accepts(e.position):
		var n: float = e.factor if e.factor > 0.0 else 1.0
		zoom_by(pow(settings.wheel_step, n if e.button_index == MOUSE_BUTTON_WHEEL_UP else -n), e.position)
	elif e is InputEventScreenTouch:  # fingers on a touch screen: two or more drag the view, two pinch it
		if e.pressed:
			_touches[e.index] = e.position
		else:
			_touches.erase(e.index)
	elif e is InputEventScreenDrag and _touches.size() >= 2 and _touches.has(e.index):
		var apart := _spread()
		_touches[e.index] = e.position
		pan(drag_by(e.relative / _touches.size(), zoom.x))  # the fingers' midpoint moves by a share of this one's move
		if _touches.size() == 2 and apart > 1.0:
			zoom_by(pow(_spread() / apart, settings.pinch_gain), _midpoint())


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


func _emit_if_changed() -> void:
	if global_position != _seen_centre or zoom.x != _seen_zoom:
		_seen_centre = global_position
		_seen_zoom = zoom.x
		view_changed.emit(_seen_centre, _seen_zoom)
