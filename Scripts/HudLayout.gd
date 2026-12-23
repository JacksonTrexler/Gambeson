class_name HudLayout
extends Node

# Adjust UI (the user, 2026-12-22): the player can drag the HUD's sections where they like, resize the left bar, and set the panels'
# opacity and the space between sections, all kept between runs. Off by default; on from Settings > Display > Adjust UI, or the lock in
# the left bar's corner (desktop). A dragged section follows the pointer smoothly, and on release glides onto a screen edge or centre
# line when it is near one (HudTuning.snap). Where a section stands is kept by its nearest edges, so it stays put across window sizes.
# A section dropped on the left bar's dock becomes a window (the user, 2026-12-23: "Panel becomes a window"): it leaves the screen and
# opens from its own dock icon, over the scrim like the log; dragged off the dock's window in Adjust UI, it goes back on screen.
# HUD owns one (HUD.layout) and calls place() each frame after its own layout.

signal adjust_changed(on: bool)

const SECTIONS := {"left": ^"Root/Left", "turn": ^"Root/TurnPanel", "system": ^"Root/SystemBar"}  # what the player can move
const PANELS: Array[NodePath] = [^"Root/Left", ^"Root/TurnPanel", ^"Root/SystemBar", ^"Root/Objective", ^"Root/TilePane", ^"Root/BottomBar", ^"Root/PartyPanel"]  # what UI opacity fades (windows stay solid)
const EDGE := 3.0  # design px every section keeps from the screen's edge
const DOCKABLE := {"turn": "turn", "system": "cog"}  # sections that can become a window, and their dock icon's glyph (the left bar holds the dock)
const DOCK_TIPS := {"turn": "Turn order and End turn", "system": "Help and Settings"}

var hud: HUD
var adjusting := false
var opacity := 1.0
var gap := 4
var width := 81
var placed := {}  # section name -> [right: bool, x from that edge, bottom: bool, y from that edge] (anchor_of())
var lock: IconButton  # the lock in the left bar's corner: desktop only
var grip: Control  # the left bar's resize handle, while adjusting
var _drag := ""  # the section being dragged
var _grab := Vector2.ZERO  # where on it the pointer took hold
var _target := Vector2.ZERO  # where the pointer would put it
var _settling := {}  # section name -> its glide onto a snap (a Tween)
var _resize_from := Vector2.ZERO  # [pointer x, width] as a resize began; x < 0: none
var _outlines := {}  # section name -> its gold frame while adjusting
var docked := {}  # section name -> true: a window opened from its dock icon, not on screen
var open := ""  # the docked section showing as a window now, or ""
var _icons := {}  # section name -> its dock icon
var _home := {}  # section name -> its place among Root's children (it moves above the scrim while open)
var _defaults := {}  # section name -> its offsets as the scene has them (put back when it leaves the player's place: home())
var dock_target: ReferenceRect  # the dock, framed while a dockable section is dragged


func setup(h: HUD) -> void:
	hud = h
	var t := HudTuning.current()
	gap = t.section_gap
	width = int(Prefs.get_pref("bar_width", t.bar_width))
	for k: String in SECTIONS:
		var saved: Variant = Prefs.get_pref("layout_" + k, null)
		if saved is Array and (saved as Array).size() == 4:
			placed[k] = saved
		if k in DOCKABLE and Prefs.get_pref("docked_" + k, false):
			docked[k] = true
		var s := section(k)
		_defaults[k] = [s.offset_left, s.offset_top, s.offset_right, s.offset_bottom]
		s.gui_input.connect(_on_input.bind(k))
		var frame := ReferenceRect.new()  # a frame only: nothing under it is hidden
		frame.name = "Adjust" + k.capitalize()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.editor_only = false
		frame.border_color = Ui.GOLD
		frame.border_width = 1.0
		frame.visible = false
		hud.get_node(^"Root").add_child(frame)
		_outlines[k] = frame
	for k: String in DOCKABLE:
		var icon := IconButton.new()
		icon.name = "Dock" + k.capitalize()
		icon.glyph = DOCKABLE[k]
		icon.side = 13
		icon.tooltip_text = DOCK_TIPS[k]
		icon.pressed.connect(toggle_window.bind(k))
		icon.visible = docked.has(k)
		hud.get_node(^"Root/Left/Column/Dock").add_child(icon)
		_icons[k] = icon
	dock_target = ReferenceRect.new()
	dock_target.name = "DockTarget"
	dock_target.editor_only = false
	dock_target.border_color = Ui.GOLD
	dock_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_target.visible = false
	hud.get_node(^"Root").add_child(dock_target)
	lock = IconButton.new()
	lock.name = "LayoutLock"
	lock.glyph = "lock"
	lock.side = 9
	lock.tooltip_text = "Adjust UI: drag the panels, resize this bar"
	lock.pressed.connect(func() -> void: set_adjust(not adjusting, true))
	hud.get_node(^"Root").add_child(lock)
	grip = Control.new()
	grip.name = "ResizeGrip"
	grip.custom_minimum_size = Vector2(7, 7)
	grip.size = Vector2(7, 7)
	grip.mouse_default_cursor_shape = Control.CURSOR_HSIZE
	grip.draw.connect(func() -> void:
		for i in 3:
			grip.draw_line(Vector2(6, 2 + i * 2), Vector2(2 + i * 2, 6), Ui.GOLD, 1.0))
	grip.gui_input.connect(_on_grip)
	grip.visible = false
	hud.get_node(^"Root").add_child(grip)
	_resize_from = Vector2(-1, 0)


func section(k: String) -> Control:
	return hud.get_node(SECTIONS[k]) as Control


# Adjust mode on or off: the sections take drags (their buttons rest meanwhile) and show a gold frame. save: kept for the next run (the
# lock and the Settings toggle both save; HUD's start does not).
func set_adjust(on: bool, save := false) -> void:
	if on == adjusting:
		return
	adjusting = on
	for k: String in SECTIONS:
		var s := section(k)
		s.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_PASS
		for c in s.get_children():
			if c is Control:
				(c as Control).mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if on else Control.MOUSE_BEHAVIOR_INHERITED
	if not on:
		_drag = ""
		_resize_from.x = -1.0
	if save:
		Prefs.put("adjust_ui", on)
	adjust_changed.emit(on)


func set_opacity(percent: int) -> void:
	opacity = clampf(percent / 100.0, HudTuning.current().opacity_min, 1.0)


func set_gap(px: int) -> void:
	gap = clampi(px, 1, 8)


# Every section back where the HUD puts it, and the bar at its own width (Settings > Display > Reset tab).
func reset_places() -> void:
	placed.clear()
	close_window()
	docked.clear()
	for k: String in SECTIONS:
		home(k)
	for k: String in _icons:
		(_icons[k] as Control).visible = false
	width = HudTuning.current().bar_width
	forget()


# The saved places and width dropped (also from the Entry screen's Settings, where no HUD is listening).
static func forget() -> void:
	for k: String in SECTIONS:
		Prefs.put("layout_" + k, null)
		Prefs.put("docked_" + k, null)
	Prefs.put("bar_width", null)


# Each frame, after the HUD's own layout: the spacing, the bar's width, the opacity, every placed section where the player put it, and
# the lock, frames and grip on top.
func place() -> void:
	var view := hud.get_viewport().get_visible_rect().size
	(hud.get_node(^"Root/Left/Column") as BoxContainer).add_theme_constant_override(&"separation", gap)
	(hud.get_node(^"Root/TurnPanel/Box") as BoxContainer).add_theme_constant_override(&"separation", gap)
	(hud.get_node(^"Root/Left/Column") as Control).custom_minimum_size.x = width
	for p in PANELS:
		(hud.get_node(p) as CanvasItem).self_modulate.a = opacity
	for k: String in SECTIONS:
		var s := section(k)
		if docked.has(k):
			s.visible = open == k or k == _drag  # off the screen; up as a window from its icon
			if open == k and k != _drag:
				s.position = ((view - s.size) / 2.0).round()
		if k == _drag or _settling.has(k) or docked.has(k):
			pass
		elif placed.has(k):
			s.position = position_of(placed[k], s.size, view)
		var frame: ReferenceRect = _outlines[k]
		frame.visible = adjusting and s.visible
		if frame.visible:
			frame.position = s.position - Vector2.ONE
			frame.size = s.size + Vector2(2, 2)
	dock_target.visible = _drag in DOCKABLE
	if dock_target.visible:
		var d := (hud.get_node(^"Root/Left/Column/Dock") as Control).get_global_rect().grow(2.0)
		dock_target.position = d.position
		dock_target.size = d.size
		dock_target.border_width = 2.0 if over_dock(section(_drag).get_global_rect().get_center()) else 1.0
	var left := section("left").get_global_rect()
	lock.visible = hud.scheme() == InputScheme.DESKTOP or adjusting
	lock.badge = 0
	lock.on = adjusting
	lock.position = Vector2(left.end.x - lock.size.x - 3.0, left.position.y + 3.0)
	grip.visible = adjusting
	grip.position = left.end - grip.size - Vector2(1, 1)


func _process(delta: float) -> void:
	if _drag != "":
		var s := section(_drag)
		s.position = s.position.lerp(_target, 1.0 - exp(-HudTuning.current().follow * delta))


func _on_input(e: InputEvent, k: String) -> void:
	if not adjusting:
		return
	var s := section(k)
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var at := (e as InputEventMouse).global_position  # (the event's own, in the HUD's design space: a touch moves no mouse)
		if e.pressed:
			begin_drag(k, at)
		elif _drag == k:
			drop(at)
		s.accept_event()
	elif e is InputEventMouseMotion and _drag == k:
		move_to((e as InputEventMouse).global_position)
		s.accept_event()


# The three steps of a drag, by pointer position (what the mouse handler, a touch, or a test calls).
func begin_drag(k: String, at: Vector2) -> void:
	if _settling.has(k):
		(_settling[k] as Tween).kill()
		_settling.erase(k)
	_drag = k
	_grab = at - section(k).position
	_target = section(k).position


func move_to(at: Vector2) -> void:
	_target = at - _grab


func drop(at: Vector2) -> void:
	if _drag == "":
		return
	var k := _drag
	_drag = ""
	var s := section(k)
	if k in DOCKABLE and over_dock(Rect2(at - _grab, s.size).get_center()):
		dock(k)
		return
	if docked.has(k):  # dragged off the dock's window: back on screen
		undock(k)
	var view := hud.get_viewport().get_visible_rect().size
	var t := HudTuning.current()
	var to := snap(Rect2(at - _grab, s.size), view, t.snap)
	placed[k] = anchor_of(Rect2(to, s.size), view)
	Prefs.put("layout_" + k, placed[k])
	if t.settle <= 0.0 or not s.is_inside_tree():
		s.position = to
		return
	var glide := s.create_tween()
	glide.tween_property(s, "position", to, t.settle).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	glide.finished.connect(func() -> void: _settling.erase(k))
	_settling[k] = glide


# Whether a point (a dragged section's centre) is over the left bar's dock.
func over_dock(at: Vector2) -> bool:
	return (hud.get_node(^"Root/Left/Column/Dock") as Control).get_global_rect().grow(6.0).has_point(at)


# Section k becomes a window opened from its dock icon (kept for the next run).
func dock(k: String) -> void:
	if k not in DOCKABLE:
		return
	docked[k] = true
	Prefs.put("docked_" + k, true)
	(_icons[k] as Control).visible = true
	if open == k:
		close_window()
	section(k).visible = false


func undock(k: String) -> void:
	if open == k:
		_lower(k)
		open = ""
	docked.erase(k)
	Prefs.put("docked_" + k, null)
	(_icons[k] as Control).visible = false
	section(k).visible = true
	home(k)  # where the scene puts it, until a drop places it (its window's centre was for another screen)


# Section k back on its scene anchors and offsets: where the HUD puts it.
func home(k: String) -> void:
	var o: Array = _defaults.get(k, [])
	if o.size() == 4:
		var s := section(k)
		s.offset_left = o[0]
		s.offset_top = o[1]
		s.offset_right = o[2]
		s.offset_bottom = o[3]


# Its dock icon: the docked section opens as a window (the others close, as any window's opening does), or shuts.
func toggle_window(k: String) -> void:
	if open == k:
		close_window()
		return
	hud._close_panels()
	close_window()
	open = k
	var root := hud.get_node(^"Root")
	var s := section(k)
	_home[k] = s.get_index()
	root.move_child(s, root.get_child_count() - 1)  # above the scrim, as a window
	s.visible = true
	(_icons[k] as IconButton).on = true


# The docked window shut (Esc, Close, its icon, another window opening): true if one was up.
func close_window() -> bool:
	if open == "":
		return false
	var k := open
	open = ""
	_lower(k)
	section(k).visible = false
	(_icons[k] as IconButton).on = false
	return true


func window_open() -> bool:
	return open != ""


func _lower(k: String) -> void:
	if _home.has(k):
		hud.get_node(^"Root").move_child(section(k), mini(_home[k], hud.get_node(^"Root").get_child_count() - 1))
		_home.erase(k)


func _on_grip(e: InputEvent) -> void:
	if not adjusting:
		return
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_resize_from = Vector2((e as InputEventMouse).global_position.x, width) if e.pressed else Vector2(-1, 0)
		if not e.pressed:
			Prefs.put("bar_width", width)
		grip.accept_event()
	elif e is InputEventMouseMotion and _resize_from.x >= 0.0:
		resize((e as InputEventMouse).global_position.x - _resize_from.x + _resize_from.y)
		grip.accept_event()


# The left bar's column width, held to its bounds (HudTuning.bar_width..bar_width_max).
func resize(w: float) -> void:
	var t := HudTuning.current()
	width = clampi(roundi(w), t.bar_width, t.bar_width_max)


# Where a section dropped at r goes: each axis onto the near screen edge (EDGE in) or the centre line when within `dist` of it, and
# always whole on screen.
static func snap(r: Rect2, view: Vector2, dist: float) -> Vector2:
	var at := r.position
	for axis in 2:
		var lo := EDGE
		var hi := view[axis] - EDGE - r.size[axis]
		var mid := (view[axis] - r.size[axis]) / 2.0
		at[axis] = clampf(at[axis], lo, maxf(lo, hi))
		for line in [lo, hi, mid]:
			if absf(at[axis] - line) <= dist:
				at[axis] = line
				break
	return at.round()


# A section's place as its nearest edges: [right?, px from that side, bottom?, px from that side].
static func anchor_of(r: Rect2, view: Vector2) -> Array:
	var right := r.get_center().x > view.x / 2.0
	var bottom := r.get_center().y > view.y / 2.0
	return [right, view.x - r.end.x if right else r.position.x, bottom, view.y - r.end.y if bottom else r.position.y]


# ...and back to a position on a screen of `view` for a section of `size`, kept whole on screen.
static func position_of(a: Array, size: Vector2, view: Vector2) -> Vector2:
	var x: float = view.x - a[1] - size.x if a[0] else a[1]
	var y: float = view.y - a[3] - size.y if a[2] else a[3]
	return Vector2(clampf(x, EDGE, maxf(EDGE, view.x - EDGE - size.x)), clampf(y, EDGE, maxf(EDGE, view.y - EDGE - size.y))).round()
