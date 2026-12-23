class_name SoundWave
extends Control

# The Sound Lab's waveform: the source's peaks, the shaped sound drawn bright over the dim source, and handles to shape it - trim
# lines, fade knobs on the top edge, dead zones (drag across empty wave to add one; drag an edge or the middle to move it). A click
# seeks. The wheel zooms round the pointer, Shift+wheel (or a sideways swipe) scrolls. Edits go out as edited(patch, gesture): one
# press-drag-release is one gesture, so the Lab's undo merges it into one step.

signal edited(patch: Dictionary, gesture: String)
signal seeked(t: float)
signal view_changed

const GRAB := 4.0  # design px from a handle that picks it up
const KNOB := 3.0  # half a fade knob's size
const MIN_ZONE := 0.005  # seconds: a dead zone narrower than this is dropped
const ZOOM_STEP := 1.25
const NUDGE := 0.01  # of the view an arrow moves the playhead

var frames := PackedVector2Array()
var length := 0.0  # seconds
var shaping := {}  # SoundShape fields (trim_end made real)
var playhead := 0.0
var view_from := 0.0
var view_len := 1.0
var selected := -1  # the dead zone picked (Delete removes it)

var _peaks := PackedVector2Array()
var _peaks_key := ""
var _drag := ""  # what the press holds: trim_start, trim_end, fade_in, fade_out, zone_a, zone_b, zone_move, new, ""
var _drag_at := 0.0  # where the press began (s)
var _drag_x := 0.0
var _drag_zone := Vector2.ZERO
var _gestures := 0


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_IBEAM
	clip_contents = true


func set_source(f: PackedVector2Array) -> void:
	frames = f
	length = f.size() / float(SoundShape.rate())
	view_from = 0.0
	view_len = maxf(length, 0.01)
	selected = -1
	_peaks_key = ""
	queue_redraw()
	view_changed.emit()


func set_shaping(s: Dictionary) -> void:
	shaping = SoundShape.fields(s, length)
	if selected >= zones().size():
		selected = -1
	queue_redraw()


func zones() -> PackedVector2Array:
	return shaping.get("dead_zones", PackedVector2Array())


func t_at(x: float) -> float:
	return clampf(view_from + x / maxf(size.x, 1.0) * view_len, 0.0, length)


func x_at(t: float) -> float:
	return (t - view_from) / view_len * size.x


func zoom(by: float, around: float) -> void:
	var t := t_at(around)
	view_len = clampf(view_len / by, 0.002, maxf(length, 0.01))
	view_from = t - around / maxf(size.x, 1.0) * view_len
	scroll_to(view_from)


func scroll_to(from: float) -> void:
	view_from = clampf(from, 0.0, maxf(length - view_len, 0.0))
	queue_redraw()
	view_changed.emit()


func set_playhead(t: float) -> void:
	playhead = t
	if t > view_from + view_len or t < view_from:  # follow the playhead off the edge
		scroll_to(t - view_len * 0.1)
	queue_redraw()


func delete_selected() -> bool:
	if selected < 0 or selected >= zones().size():
		return false
	var z := zones()
	z.remove_at(selected)
	selected = -1
	_gestures += 1
	edited.emit({dead_zones = z}, "")
	return true


# --- Drawing

func _draw() -> void:
	var w := size.x
	var h := size.y
	var mid := h * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), Ui.PANEL)
	if frames.is_empty():
		return
	var bins := int(w)
	var r := SoundShape.rate()
	var key := "%d:%f:%f:%d" % [frames.size(), view_from, view_len, bins]
	if key != _peaks_key:
		_peaks = SoundShape.peaks(frames, int(view_from * r), int((view_from + view_len) * r), bins)
		_peaks_key = key
	var dim := Color(Ui.MUTED, 0.35)
	var lit := Ui.MOVE
	for x in bins:
		var p := _peaks[x]
		var a := Vector2(x + 0.5, mid - p.y * mid)
		var b := Vector2(x + 0.5, mid - p.x * mid + 1.0)
		draw_line(a, b, dim)
		var g := SoundShape.gain(t_at(x + 0.5), shaping)
		if g > 0.0:
			draw_line(Vector2(x + 0.5, mid - p.y * mid * g), Vector2(x + 0.5, mid - p.x * mid * g + 1.0), lit)
	draw_line(Vector2(0, mid), Vector2(w, mid), Color(Ui.MUTED, 0.2))
	# Cut away, dead zones, fades.
	var t0: float = shaping.trim_start
	var t1: float = shaping.trim_end
	var shade := Color(0, 0, 0, 0.45)
	if x_at(t0) > 0:
		draw_rect(Rect2(0, 0, x_at(t0), h), shade)
	if x_at(t1) < w:
		draw_rect(Rect2(x_at(t1), 0, w - x_at(t1), h), shade)
	var zs := zones()
	for i in zs.size():
		var zr := Rect2(x_at(zs[i].x), 0, maxf(x_at(zs[i].y) - x_at(zs[i].x), 1.0), h)
		draw_rect(zr, Color(Ui.FOE, 0.22 if i != selected else 0.4))
		draw_rect(zr, Color(Ui.FOE, 0.8 if i == selected else 0.5), false, 1.0)
	var fi: float = shaping.get("fade_in", 0.0)
	var fo: float = shaping.get("fade_out", 0.0)
	draw_line(Vector2(x_at(t0), h), Vector2(x_at(t0 + fi), 0), Ui.GOLD, 1.0)
	draw_line(Vector2(x_at(t1 - fo), 0), Vector2(x_at(t1), h), Ui.GOLD, 1.0)
	for t: float in [t0 + fi, t1 - fo]:
		draw_rect(Rect2(x_at(t) - KNOB, 0, KNOB * 2, KNOB * 2), Ui.GOLD)
	for t: float in [t0, t1]:
		draw_line(Vector2(x_at(t), 0), Vector2(x_at(t), h), Ui.GOLD, 1.0)
		draw_rect(Rect2(x_at(t) - KNOB, h - KNOB * 2, KNOB * 2, KNOB * 2), Ui.GOLD)
	draw_line(Vector2(x_at(playhead), 0), Vector2(x_at(playhead), h), Color.WHITE, 1.0)
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO, size), Ui.GOLD, false, 1.0)


# --- Input

func _hit(pos: Vector2) -> String:
	var t0: float = shaping.trim_start
	var t1: float = shaping.trim_end
	var near := func(t: float) -> bool: return absf(pos.x - x_at(t)) <= GRAB
	if pos.y <= KNOB * 2 + GRAB:  # the fade knobs ride the top edge
		if near.call(t0 + shaping.get("fade_in", 0.0)):
			return "fade_in"
		if near.call(t1 - shaping.get("fade_out", 0.0)):
			return "fade_out"
	if near.call(t0):
		return "trim_start"
	if near.call(t1):
		return "trim_end"
	var zs := zones()
	for i in zs.size():
		if near.call(zs[i].x):
			return "zone_a:%d" % i
		if near.call(zs[i].y):
			return "zone_b:%d" % i
	for i in zs.size():
		var t := t_at(pos.x)
		if t >= zs[i].x and t <= zs[i].y:
			return "zone_move:%d" % i
	return "new"


func _gui_input(e: InputEvent) -> void:
	if frames.is_empty():
		return
	if e.is_action_pressed(&"ui_left", true) or e.is_action_pressed(&"ui_right", true):  # nudge the playhead (Shift: ten times)
		var by := view_len * NUDGE * (10.0 if e is InputEventWithModifiers and e.shift_pressed else 1.0)
		seeked.emit(clampf(playhead + (by if e.is_action(&"ui_right") else -by), 0.0, length))
		accept_event()
		return
	if e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if e.shift_pressed:
					scroll_to(view_from + view_len * 0.1 * (-1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0))
				else:
					zoom(ZOOM_STEP if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP, e.position.x)
				accept_event()
				return
			MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT:
				scroll_to(view_from + view_len * 0.1 * (-1.0 if e.button_index == MOUSE_BUTTON_WHEEL_LEFT else 1.0))
				accept_event()
				return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			grab_focus()
			_gestures += 1
			_drag = _hit(e.position)
			_drag_at = t_at(e.position.x)
			_drag_x = e.position.x
			if _drag.begins_with("zone"):
				selected = int(_drag.get_slice(":", 1))
				_drag_zone = zones()[selected]
			queue_redraw()
		else:
			if _drag == "new" or _drag.begins_with("zone_move") and absf(e.position.x - _drag_x) < GRAB:
				if _drag == "new":
					selected = -1
				seeked.emit(t_at(e.position.x))
			_drag = ""
			queue_redraw()
		accept_event()
	elif e is InputEventMouseMotion:
		if _drag == "":
			var h := _hit(e.position)
			mouse_default_cursor_shape = Control.CURSOR_IBEAM if h == "new" else (Control.CURSOR_MOVE if h.begins_with("zone_move") else Control.CURSOR_HSIZE)
			return
		_dragged(t_at(e.position.x), e.position.x)
		accept_event()


func _dragged(t: float, x: float) -> void:
	var g := "wave#%d" % _gestures
	var t0: float = shaping.trim_start
	var t1: float = shaping.trim_end
	var zs := zones()
	match _drag.get_slice(":", 0):
		"trim_start":
			edited.emit({trim_start = clampf(t, 0.0, t1 - MIN_ZONE)}, g)
		"trim_end":
			edited.emit({trim_end = clampf(t, t0 + MIN_ZONE, length)}, g)
		"fade_in":
			edited.emit({fade_in = clampf(t - t0, 0.0, t1 - t0)}, g)
		"fade_out":
			edited.emit({fade_out = clampf(t1 - t, 0.0, t1 - t0)}, g)
		"new":
			if absf(x - _drag_x) < GRAB:
				return
			zs.append(Vector2(minf(_drag_at, t), maxf(_drag_at, t)))
			selected = zs.size() - 1
			_drag = "zone_b:%d" % selected if t >= _drag_at else "zone_a:%d" % selected
			_drag_zone = zs[selected]
			edited.emit({dead_zones = zs}, g)
		"zone_a", "zone_b":
			var i := int(_drag.get_slice(":", 1))
			var other := _drag_zone.y if _drag.begins_with("zone_a") else _drag_zone.x
			zs[i] = Vector2(minf(other, t), maxf(other, t))
			edited.emit({dead_zones = zs}, g)
		"zone_move":
			var i := int(_drag.get_slice(":", 1))
			var w := _drag_zone.y - _drag_zone.x
			var a := clampf(_drag_zone.x + t - _drag_at, 0.0, maxf(length - w, 0.0))
			zs[i] = Vector2(a, a + w)
			edited.emit({dead_zones = zs}, g)

