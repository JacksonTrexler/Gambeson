class_name BattleCamera
extends PanZoomCamera

# Follows the fight on a map bigger than the screen (the Meadows): centred on the player's unit (its
# side's commander, once the player's down), or on the active unit once it's far enough off centre -
# the one the player selects, or the last to act that the player's side makes out (one acting unseen
# doesn't draw the view: that would give it away). The arrow keys pan it (camera_left/right/up/down,
# rebindable in KeyBinds), and so does the mouse pushed to the screen's edge (edge_pan, a Setting; not
# over the HUD's side panels, nor with one open, nor when it's likely outside the window), a middle-drag
# (sideways, past the panels), a trackpad two-finger scroll and a two-finger touch drag (PanZoomCamera, which also
# zooms: pinch, two-finger touch pinch, the wheel - about the pointer, within the map; Tuning/camera.tres); a panned view stays
# put until someone acts, the turn or the selection changes, or Home. Home refocuses on the selected unit; Home again goes back to the player's unit.

const FAR := 110.0  # how far off centre (world pixels) the active unit gets before the view goes to it
const EASE := 8.0  # how quickly it glides there
const PAN := 360.0  # how fast the keys pan it, world pixels a second
const KEEP := 40.0  # how far in from the screen's edge (design pixels) the pad's cursor keeps (reveal())
const EDGE := 3.0  # how far past a HUD panel's rect (design pixels) still counts as over it
const EDGE_DEAD := 0.88  # the edge zone starts outside this ellipse (a fraction of the view's half-size) and reaches full speed at 1.0
const WINDOW_RING := 2  # screen pixels at a window's rim where windowed panning pauses (the cursor is likely off it)

static var edge_pan := true  # Settings: the mouse at the screen's edge pans (HUD sets it from Prefs)
static var pan_slider := CameraTuning.current().pan_default  # Settings: pan sensitivity (trackpad, mouse and touch drag), 0..100 (0 is x8, the floor; CameraTuning.pan_mult())
static var zoom_slider := CameraTuning.current().zoom_default  # Settings: zoom sensitivity, 0..100 (75 is how it was; CameraTuning.zoom_mult())
static var mouse_pan := CameraTuning.current().mouse_pan_default  # Settings: a mouse press-and-drag pans the view (fingers always do)

@export var framed := false  # the view opens where the scene put it (an authored opening shot: the Starnest) and holds there through preparation, till the player pans or the battle begins
var hud: Node  # HUD: who's the player's, who's selected
var battle: Battle
var focus: Unit  # Home's pick: the unit it keeps to, until Home goes back to the player's unit
var actor: Unit  # the active unit (above)
var panned := false  # moved by hand: it holds there
var _chasing: Unit  # the active unit it went to once far off centre, kept to till another takes over
var _selected: Unit  # the HUD's pick, as last seen
var _arrived := false
var _mouse: Variant = null  # the pointer in screen (HUD) space; null when it's left the window or hasn't moved


func _ready() -> void:
	if settings == null:
		settings = (load("res://Tuning/camera.tres") as PanZoomSettings).duplicate()  # its own copy: the Settings sliders write into it
	feel()
	super._ready()
	battle = get_parent().get_node_or_null("Battle")
	position_smoothing_enabled = false
	if battle:
		battle.traveled.connect(func(u: Unit, _from: Vector2i, _path: Array[Vector2i]): acted(u))
		battle.used.connect(func(u: Unit, _s: Skill, _at: Variant, _dealt: int): acted(u))
		battle.turn_changed.connect(func(_was: Faction, _now: Faction): _let_go())


# The Settings sliders and the mouse option, as the camera's settings (every frame: a slider may move at any time).
func feel() -> void:
	var t := CameraTuning.current()
	settings.pan_sensitivity = t.pan_mult(pan_slider)
	settings.drag_sensitivity = t.pan_mult(pan_slider)  # the one slider: trackpad scroll, mouse and finger drags (and their glide) alike
	settings.zoom_sensitivity = t.zoom_mult(zoom_slider)
	settings.mouse_drag = mouse_pan
	settings.stick_speed = PAN


# The reset key's short press: back to the battle view - the zoom it began with, the player's unit centred, nothing held by Home or a pan.
func reset_view() -> void:
	reset_zoom()
	focus = null
	actor = null
	_chasing = null
	panned = false
	_arrived = false  # the next frame goes straight to the unit: a reset is not a glide


func _process(delta: float) -> void:
	feel()
	super._process(delta)
	if bounds.size == Vector2.ZERO and map_size() != Vector2.ZERO:  # the map's rect, once there is one
		bounds = Rect2(Vector2(battle.map.get_used_rect().position * battle.map.tile_set.tile_size), map_size())
	if not hud:
		for n in get_tree().get_nodes_in_group(&"hud"):
			hud = n
		if hud and hud.has_signal(&"view_reset_asked"):
			hud.view_reset_asked.connect(reset_view)
		if hud and hud.has_signal(&"beat_framed"):
			hud.beat_framed.connect(func(u: Unit): acted(u, true))  # a cause's follow-up blows land on one foe: the view goes there for the beat
		if hud and hud.get(&"pads"):
			hud.pads.moved.connect(reveal)  # the pad's cursor: the view keeps it in sight
	var picked: Unit = hud.selected if hud else null
	if picked != _selected:
		_selected = picked
		if picked:
			acted(picked)
	if stick_vector() == Vector2.ZERO and edge_pan and _mouse != null and hud and not (hud.has_method("_panel_open") and hud._panel_open()):
		if _pointer_in_window():
			var clear := hud_panels()  # (typed: edge_vec() takes Array[Rect2], and a typed array plus a plain one is a plain one)
			if bottom_bar().size != Vector2.ZERO:
				clear.append(bottom_bar())
			var v := edge_vec(_mouse, get_viewport_rect().size, clear) * map_gain(map_size(), get_viewport_rect().size)
			if v != Vector2.ZERO:
				pan(v * PAN * delta / zoom.x)
	var to := target()
	if to:
		var at := to.global_position
		if not _arrived:  # the first frame: straight there
			global_position = at
			_arrived = true
		global_position = global_position.lerp(at, 1.0 - exp(-EASE * delta))
	clamp_view()  # (a panel opening or growing moves the safe rect)


# The arrow keys and the right stick (camera_left/right/up/down in the input map): PanZoomCamera moves the view by it.
func stick_vector() -> Vector2:
	return Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down")


# The pad's cursor went to a tile: the view pans just enough to keep it inside the middle of the open screen.
func reveal(cell: Vector2i) -> void:
	if not battle or not hud:
		return
	var at: Vector2 = hud.pads.screen_of(cell)
	var inner := safe_rect().grow(-KEEP)
	var by := at - at.clamp(inner.position, inner.end)
	if by != Vector2.ZERO:
		pan(by / zoom.x)


# How hard, and which way, a pointer at p pushes the view (length 0..1): out from the view's centre, the
# edge zone being outside an ellipse (EDGE_DEAD of the half-size), its speed rising smoothly to 1 at the
# ellipse's own rim - so the middle of an edge and a corner move the view equally fast, the corner on the
# diagonal. Zero over one of `clear` (the HUD's panels sit on the edges).
static func edge_vec(p: Vector2, view: Vector2, clear: Array[Rect2]) -> Vector2:
	for r in clear:
		if r.grow(EDGE).has_point(p):  # a panel sits a few pixels in from the edge: its margin counts
			return Vector2.ZERO
	var q := (p - view / 2.0) / (view / 2.0)
	var r := q.length()
	if r <= EDGE_DEAD:
		return Vector2.ZERO
	return (q / r) * smoothstep(EDGE_DEAD, 1.0, r)


# How much faster a big map pans than a small one (edge and trackpad): the root of the map's longer side
# in views, kept between 0.75 and 2 - a map of one screen pans at 1, a four-screen one twice as fast.
static func map_gain(map_px: Vector2, view: Vector2) -> float:
	return clampf(sqrt(maxf(map_px.x / view.x, map_px.y / view.y)), 0.75, 2.0)


func pan_gain() -> float:
	return map_gain(map_size(), get_viewport_rect().size)


func map_size() -> Vector2:  # world pixels
	if not battle or not battle.map or not battle.map.tile_set:
		return Vector2.ZERO
	return Vector2(battle.map.get_used_rect().size * battle.map.tile_set.tile_size)


# Is the pointer inside the window (and, windowed, off its rim)? With no events once it has left, the last
# one can sit at the edge for ever; the OS cursor says where it really is.
func _pointer_in_window() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	var w := get_window()
	var rect := Rect2i(w.position, w.size)
	if w.mode != Window.MODE_FULLSCREEN and w.mode != Window.MODE_EXCLUSIVE_FULLSCREEN:
		rect = rect.grow(-WINDOW_RING)
	return rect.has_point(DisplayServer.mouse_get_position())


func hud_panels() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not hud:
		return out
	var c := hud.get_node_or_null("Root/Left") as Control  # the one bar (w77: no right one)
	if c and c.is_visible_in_tree():  # (the UI hidden: no panel stands over the map)
		out.append(c.get_global_rect())
	return out


# The skills bar along the bottom, while it is shown (w78: Settings' Bottom layout): its rect, else an empty one.
func bottom_bar() -> Rect2:
	var c := hud.get_node_or_null("%BottomBar") as Control if hud else null
	return c.get_global_rect() if c and c.is_visible_in_tree() else Rect2()


func _input(e: InputEvent) -> void:
	if e is InputEventMouse:
		_mouse = e.position
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_MIDDLE:  # the side panels cover the left and right edges: drag the view sideways too
		pan(drag_by(e.relative, zoom.x, settings.drag_sensitivity))
	else:
		super._input(e)


# TODO: panning (the trackpad, a drag) should work even when the pointer is over a menu or panel; today a gesture there is the menu's (_free_of_hud()).
func accepts(at: Vector2) -> bool:
	return _free_of_hud(at)


# The screen between the HUD's side panels: the map is kept inside the bounds there, so it can be panned out from under them.
func safe_rect() -> Rect2:
	return fit_panels(super.safe_rect(), hud_panels(), bottom_bar())


# The screen `safe` less the side panels' columns and the skills bar's rows (`bar`, empty when it isn't shown: it stands along the
# bottom, so the map's lowest row is never under it). Never an empty view (panels all but meeting: `safe` itself).
static func fit_panels(safe: Rect2, panels: Array[Rect2], bar := Rect2()) -> Rect2:
	var left := safe.position.x
	var right := safe.end.x
	var bottom := safe.end.y
	if bar.size != Vector2.ZERO:
		bottom = minf(bottom, bar.position.y - EDGE)
	for r in panels:
		if r.get_center().x < safe.get_center().x:
			left = maxf(left, r.end.x + EDGE)
		else:
			right = minf(right, r.position.x - EDGE)
	if right - left < 16.0 or bottom - safe.position.y < 16.0:
		return safe
	return Rect2(left, safe.position.y, right - left, bottom - safe.position.y)


# Is p clear of the HUD's panels and screens (so a scroll there is the camera's, not a list's)?
func _free_of_hud(p: Vector2) -> bool:
	if hud and hud.has_method("_panel_open") and hud._panel_open():
		return false
	if bottom_bar().grow(EDGE).has_point(p):
		return false
	for r in hud_panels():
		if r.grow(EDGE).has_point(p):
			return false
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse = null


# Moves the view by hand; it holds there (target() is null) until something draws it back.
func pan(by: Vector2) -> void:
	panned = true
	focus = null
	_arrived = true
	super.pan(by)


# u acted (moved, used a skill) or was selected: the active unit, if the player's side makes it out.
func acted(u: Unit, force := false) -> void:
	if not force and hud and hud.get(&"beat_hold") and u != _selected:
		return  # a side's resolve has framed the view (HUD.beat_hold): no hop to each unit that acts in it
	if not is_instance_valid(u) or (hud and hud.has_method("view") and u != _selected and not hud.view(u).located()):
		return
	actor = u
	panned = false


# A new turn: back to the player's unit until someone acts.
func _let_go() -> void:
	panned = false
	actor = null
	_chasing = null


# Whom the view keeps to: Home's pick while it lasts; nobody while panned; the active unit, once it's
# far off centre (and from then on, till another's active); else the player's unit (its commander,
# once it's down).
func target() -> Unit:
	if focus and is_instance_valid(focus) and focus.is_alive():
		return focus
	focus = null
	if panned or holds_frame():
		return null
	var a: Unit = actor if actor and is_instance_valid(actor) and actor.is_alive() else null
	if a and a != player() and (a == _chasing or a.global_position.distance_to(global_position) > FAR):
		_chasing = a
		return a
	_chasing = null
	return player()


# Whether it holds the scene's framing (framed) now: in preparation, not panned by hand since.
func holds_frame() -> bool:
	return framed and battle != null and battle.phase == Battle.Phase.PREP


func player() -> Unit:
	if battle and battle.player and is_instance_valid(battle.player) and battle.player.is_alive():
		return battle.player
	return hud.observer() if hud and hud.has_method("observer") else null


# Home: the selected unit; again, back to the player's unit.
func home() -> void:
	panned = false
	var selected: Unit = hud.selected if hud else null
	if focus == null and selected and selected != player():
		focus = selected
	else:
		focus = null
		var p := player()
		if p:
			global_position = p.global_position


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"camera_home"):
		home()
		get_viewport().set_input_as_handled()
