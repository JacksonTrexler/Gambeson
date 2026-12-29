class_name Crucible
extends Control

# The Crucible (the user, 2026-12-23: "in home new option \"Crucible, creates content\" takes player to unlockable (not blocked in dev mode) forges";
# "making content should be fun and easy, ui buttons should make satisfying sound, be controller friendly"): the hub of the content forges, reached
# from the anvil in Home (Home.gd) or by ./gforge, Util/god build crucible. One tile for each forge in FORGES (a drawn icon and its name; a forge whose scene
# does not exist yet shows no tile, so a forge appears the day its scene lands: add its row's scene and nothing else). A forge that is locked
# (CrucibleTuning.open(): every forge is open by default, and a debug build always is) is a dimmed tile with a lock and no sentence.
# Every tile is a Button, so UiFeel gives it its sounds and the pad and keys give it their reach: arrows or the d-pad between tiles, Enter or A
# opens, Esc or B goes back to Home, to the anvil. Each forge's own way back returns here (its scene's `back_scene`; the Sound Lab is hosted
# in place and closes by `closed`). How-to: docs/help/crucible.md.
# Under the tiles, the last RECENT drafts of any forge (an autosave or a saved draft, newest first), each a button: A or Enter makes it the forge's work
# in hand and opens that forge (a saved draft takes the autosave's place; what was there stays as its .prev).

const SCENE := "res://Scenes/Forges/crucible.tscn"
const FORGES: Array[Dictionary] = [  # id, shown name, scene (the tile shows once it exists), icon colour; `hosted` runs inside the hub; `debug` only in a debug build
	{id = &"skillforge", name = "Skillforge", scene = "res://Scenes/Forges/skillforge.tscn", tint = Color("#ffa040"), kinds = ["skill", "effect"]},
	{id = &"worldforge", name = "Worldforge", scene = "res://Scenes/Forges/worldforge.tscn", tint = Color("#74c774"), kinds = ["terrain", "setpiece", "scenario"]},
	{id = &"soulforge", name = "Soulforge", scene = "res://Scenes/Forges/soulforge.tscn", tint = Color("#9a9cff"), kinds = ["unit"]},
	{id = &"journeyforge", name = "Journeyforge", scene = "res://Scenes/Forges/journeyforge.tscn", tint = Color("#74c0ff"), kinds = ["journey", "way"]},
	{id = &"allforge", name = "Allforge", scene = "res://Scenes/Forges/allforge.tscn", tint = Color("#e88fd0"), kinds = ["item"]},
	{id = &"bioforge", name = "Bioforge", scene = "res://Scenes/bioforge.tscn", tint = Color("#7fd6c2"), debug = true},
	{id = &"sound", name = "Sound Lab", scene = "res://Scenes/SoundLab/sound_lab.tscn", tint = Color("#e8d86a"), hosted = true},
	{id = &"ui", name = "UI builder", scene = "res://Scenes/Builders/ui_builder.tscn", tint = Color("#b0b8cc"), debug = true},
]
const BACK_W := 44.0  # the Back button's width, and the spacer that keeps the title centred
const TILE := Vector2(84, 84)
const RECENT := 5  # drafts the row under the tiles lists
const BACK_H := 33.0  # tall enough to tap (44 pt on a phone)
const EMBER := Color(1.0, 0.5, 0.18)
const GROUND := Color(0.085, 0.075, 0.08)  # the forge's dark

@export var travels := true  # a forge or Home opens by changing the scene (off for tests)

var debug := OS.is_debug_build()  # a debug build opens every forge (a test sets it, then build())
var went := ""  # the scene it left for (travels off: where it would have gone)
var lab: Control  # the hosted Sound Lab, while it is open
var grid: HFlowContainer
var recent: VBoxContainer  # the recent drafts' buttons
var _main: Control
var _back: Button
var _last := &""  # the tile the hosted tool opened from, taking the focus back
var _glow: TextureRect


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var ground := ColorRect.new()
	ground.color = GROUND
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)
	_glow = TextureRect.new()
	var fire := GradientTexture2D.new()
	fire.gradient = Gradient.new()
	fire.gradient.colors = PackedColorArray([Color(EMBER, 0.34), Color(EMBER, 0.0)])
	fire.fill = GradientTexture2D.FILL_RADIAL
	fire.fill_from = Vector2(0.5, 1.0)
	fire.fill_to = Vector2(0.5, 0.2)
	_glow.texture = fire
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.stretch_mode = TextureRect.STRETCH_SCALE
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)
	add_child(_embers())
	var breathe := create_tween().set_loops()  # the forge's glow, slowly breathing
	breathe.tween_property(_glow, "modulate:a", 0.7, 2.4).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(_glow, "modulate:a", 1.0, 2.4).set_trans(Tween.TRANS_SINE)
	_main = MarginContainer.new()
	_main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		_main.add_theme_constant_override("margin_" + side, 8)
	add_child(_main)
	var col := VBoxContainer.new()
	_main.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	Chrome.watch(self, func() -> Array: return [])  # fits what the sweeps below mark, and what comes into them later (the recent drafts)
	Chrome.sweep(col)  # on a phone Back and the recent drafts have the finger text and tap size (the tiles are already past it)
	_back = Button.new()
	_back.name = "Back"
	_back.text = "Back"
	_back.custom_minimum_size = Vector2(BACK_W, BACK_H)
	_back.pressed.connect(back)
	head.add_child(_back)
	var title := Label.new()
	title.text = "Crucible"
	title.theme_type_variation = &"Display"
	title.add_theme_color_override("font_color", Ui.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(title)
	var balance := Control.new()
	balance.custom_minimum_size.x = BACK_W
	head.add_child(balance)
	var scroll := ScrollContainer.new()  # the tiles and drafts scroll under the title when a short screen can't hold them (Back stays in view)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	body.add_child(_spring(0.8))
	grid = HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	recent = VBoxContainer.new()
	recent.name = "Recent"
	recent.add_theme_constant_override("separation", 2)
	recent.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(recent)
	body.add_child(_spring(1.2))
	build()
	list_recent()


func _spring(weight: float) -> Control:
	var s := Control.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_stretch_ratio = weight
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


# Sparks rising from the bottom of the screen, a few at a time.
func _embers() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 44
	p.lifetime = 4.5
	p.preprocess = 4.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(size.x * 0.5, 2.0)
	p.direction = Vector2.UP
	p.spread = 14.0
	p.gravity = Vector2(0, -3)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 26.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1.0, 0.85, 0.4, 0.0), Color(1.0, 0.7, 0.3, 0.9), Color(EMBER, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	p.color_ramp = fade
	p.position = Vector2(size.x * 0.5, size.y)
	resized.connect(func() -> void:
		p.position = Vector2(size.x * 0.5, size.y)
		p.emission_rect_extents = Vector2(size.x * 0.5, 2.0))
	return p


# --- The tiles

# The forges that have a scene (and may show here), in the table's order.
func shown() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in FORGES:
		if ResourceLoader.exists(f.scene) and (debug or not f.get("debug", false)):
			out.append(f)
	return out


# (Re)makes the tiles from the table.
func build() -> void:
	for t in grid.get_children():
		grid.remove_child(t)
		t.queue_free()
	for f in shown():
		var t := Tile.new()
		t.name = String(f.id)
		t.forge = f.id
		t.title = f.name
		t.tint = f.tint
		t.locked = not CrucibleTuning.open(f.id, debug)
		t.custom_minimum_size = TILE
		if t.locked:
			t.set_meta(UiFeel.CUE, &"ui_error")  # a press on it is an error click, not the press
		t.pressed.connect(open_forge.bind(f.id))
		t.set_meta(Pad.FIRST, grid.get_child_count() == 0)
		grid.add_child(t)


# The last `limit` drafts, newest first: {path, kind, forge (id), auto (the autosave), at}. Only those a forge with a scene can take back.
static func recent_drafts(limit := RECENT) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var places: Array[String] = [Drafts.dir()]
	if DirAccess.dir_exists_absolute(Drafts.drafts()):
		for d in DirAccess.get_directories_at(Drafts.drafts()):
			places.append(Drafts.drafts() + "/" + d)
	for dir in places:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		var auto := dir == Drafts.dir()
		for f in DirAccess.get_files_at(dir):
			if not (f.ends_with(".tres") or f.ends_with(".tscn")) or f.contains(".tmp.") or f.contains(".prev."):
				continue
			var kind := f.get_basename() if auto else dir.get_file().trim_suffix("s")
			var forge := _forge_of(kind)
			if not forge.is_empty():
				out.append({path = dir + "/" + f, kind = kind, forge = forge.id, auto = auto, at = FileAccess.get_modified_time(dir + "/" + f)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at or (a.at == b.at and a.path < b.path))
	return out.slice(0, limit)


# The forge a kind of draft belongs to (its row of FORGES), {} if none has a scene yet.
static func _forge_of(kind: String) -> Dictionary:
	for f in FORGES:
		if kind in f.get("kinds", []) and ResourceLoader.exists(f.scene):
			return f
	return {}


# A draft's name for its button: what it is called, else its kind.
static func draft_name(e: Dictionary) -> String:
	if e.path.ends_with(".tres"):
		var r := ResourceLoader.load(e.path, "", ResourceLoader.CACHE_MODE_IGNORE)
		var n: String = str(r.get("name")) if r and "name" in r else ""
		if n.strip_edges() != "":
			return n
	return e.path.get_file().get_basename().capitalize() if not e.auto else String(e.kind).capitalize()


# (Re)makes the recent-drafts buttons.
func list_recent() -> void:
	for b in recent.get_children():
		recent.remove_child(b)
		b.queue_free()
	for e in recent_drafts():
		var b := Button.new()
		b.text = "%s · %s" % [draft_name(e), _forge_of(e.kind).name]
		b.clip_text = true
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(TILE.x * 2.0, BACK_H)
		b.pressed.connect(resume.bind(e))
		recent.add_child(b)


# Makes a draft the forge's work in hand and opens the forge.
func resume(e: Dictionary) -> void:
	if not e.auto:
		Drafts.retire(e.kind)
		DirAccess.make_dir_recursive_absolute(Drafts.dir())
		DirAccess.copy_absolute(e.path, "%s/%s.%s" % [Drafts.dir(), e.kind, e.path.get_extension()])
	open_forge(e.forge)


# The tile of a forge, or null.
func tile(id: StringName) -> Tile:
	return grid.get_node_or_null(String(id)) as Tile


# Opens a forge: its scene (whose way back returns here), the Sound Lab in place. A locked one does nothing (its press sounded the error).
func open_forge(id: StringName) -> void:
	var f := _row(id)
	if f.is_empty() or not CrucibleTuning.open(id, debug):
		return
	if f.get("hosted", false):
		_host(f)
	else:
		_go(f.scene)


func _row(id: StringName) -> Dictionary:
	for f in FORGES:
		if f.id == id:
			return f
	return {}


# Off to scene (travels), or, as in a test, noted in `went`.
func _go(scene: String) -> void:
	went = scene
	if travels:
		get_tree().change_scene_to_file(scene)


# Back to Home, the walker at the anvil.
func back() -> void:
	if lab:
		close_lab()
		return
	Home.come_back_from(Home.CRUCIBLE)
	_go(Home.SCENE)


# --- A tool hosted in place (the Sound Lab)

func _host(f: Dictionary) -> void:
	_last = f.id
	var box := VBoxContainer.new()
	box.name = "Hosted"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bar := ColorRect.new()  # (the lab brings no ground of its own)
	bar.color = Ui.BACKDROP
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	bar.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	var out := Button.new()
	out.name = "Back"
	out.text = "Back"
	out.custom_minimum_size = Vector2(BACK_W, BACK_H)
	out.pressed.connect(close_lab)
	row.add_child(out)
	Chrome.sweep(row)
	lab = (load(f.scene) as PackedScene).instantiate()
	lab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lab.closed.connect(close_lab.bind(true))
	box.add_child(lab)
	lab.set_meta(&"holder", bar)
	_main.visible = false


# The hosted tool closes and the tiles return (a key or pad, `refocus`, puts the focus back on the tile it came from).
func close_lab(refocus := false) -> void:
	if lab == null:
		return
	var holder: Node = lab.get_meta(&"holder")
	lab = null
	holder.queue_free()
	_main.visible = true
	var t := tile(_last)
	if t and refocus:
		t.grab_focus.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if Pad.back(e):
		get_viewport().set_input_as_handled()
		if lab:
			close_lab(true)
		else:
			back()


# --- The drawn icons: 32 units square, fitted to `r`

static func draw_glyph(c: CanvasItem, id: StringName, r: Rect2, col: Color) -> void:
	var k := r.size / 32.0
	var pts := func(a: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p: Vector2 in a:
			out.append(r.position + p * k)
		return out
	var at := func(x: float, y: float) -> Vector2: return r.position + Vector2(x, y) * k
	var w := maxf(k.x, 1.0) * 2.0
	var pale := col.lerp(Color.WHITE, 0.55)
	match id:
		&"skillforge":  # a spark: an eight-pointed star
			var star: Array = []
			for i in 16:
				var a := TAU * i / 16.0 - PI / 2.0
				star.append(Vector2(16, 16) + Vector2.from_angle(a) * (14.0 if i % 2 == 0 else 5.5))
			c.draw_colored_polygon(pts.call(star), col)
			c.draw_circle(at.call(16, 16), 3.2 * k.x, pale)
		&"worldforge":  # mountains under a sun
			c.draw_colored_polygon(pts.call([Vector2(2, 27), Vector2(11, 11), Vector2(17, 20), Vector2(22, 14), Vector2(30, 27)]), col)
			c.draw_colored_polygon(pts.call([Vector2(11, 11), Vector2(14, 16), Vector2(8, 16)]), pale)
			c.draw_circle(at.call(25, 7), 3.0 * k.x, pale)
		&"soulforge":  # a flame with a bright heart
			c.draw_circle(at.call(16, 20), 9.0 * k.x, col)
			c.draw_colored_polygon(pts.call([Vector2(7.5, 17), Vector2(16, 2), Vector2(24.5, 17)]), col)
			c.draw_circle(at.call(16, 21), 4.0 * k.x, pale)
		&"journeyforge":  # a road winding to a flag
			c.draw_polyline(pts.call([Vector2(5, 29), Vector2(13, 23), Vector2(21, 21), Vector2(14, 15), Vector2(22, 12)]), col, w * 1.5)
			c.draw_line(at.call(23, 3), at.call(23, 13), pale, w * 0.7)
			c.draw_colored_polygon(pts.call([Vector2(23, 3), Vector2(23, 9), Vector2(30, 6)]), col)
		&"allforge":  # a shield
			c.draw_colored_polygon(pts.call([Vector2(6, 5), Vector2(26, 5), Vector2(26, 15), Vector2(16, 28), Vector2(6, 15)]), col)
			c.draw_line(at.call(16, 8), at.call(16, 22), pale, w)
			c.draw_line(at.call(10, 13), at.call(22, 13), pale, w)
		&"bioforge":  # a figure with its joints marked
			c.draw_circle(at.call(16, 6), 3.5 * k.x, col)
			c.draw_polyline(pts.call([Vector2(6, 15), Vector2(11, 12), Vector2(21, 12), Vector2(26, 17)]), col, w)
			c.draw_line(at.call(16, 10), at.call(16, 19), col, w * 1.3)
			c.draw_polyline(pts.call([Vector2(10, 29), Vector2(13, 24), Vector2(16, 19), Vector2(20, 24), Vector2(23, 29)]), col, w)
			for j: Vector2 in [Vector2(11, 12), Vector2(21, 12), Vector2(13, 24), Vector2(20, 24)]:
				c.draw_circle(at.call(j.x, j.y), 2.0 * k.x, pale)
		&"sound":  # a speaker and its waves
			c.draw_colored_polygon(pts.call([Vector2(4, 12), Vector2(10, 12), Vector2(17, 6), Vector2(17, 26), Vector2(10, 20), Vector2(4, 20)]), col)
			c.draw_arc(at.call(18, 16), 6.0 * k.x, -0.9, 0.9, 8, pale, w * 0.8)
			c.draw_arc(at.call(18, 16), 11.0 * k.x, -0.9, 0.9, 10, col, w * 0.8)
		&"ui":  # a window
			c.draw_rect(Rect2(at.call(4, 6), Vector2(24, 20) * k), col, false, w * 0.8)
			c.draw_rect(Rect2(at.call(4, 6), Vector2(24, 5) * k), col)
			c.draw_rect(Rect2(at.call(8, 16), Vector2(9, 5) * k), pale)
		&"lock":  # a padlock
			c.draw_arc(at.call(16, 14), 5.5 * k.x, PI, TAU, 10, col, w)
			c.draw_line(at.call(10.5, 14), at.call(10.5, 16), col, w)
			c.draw_line(at.call(21.5, 14), at.call(21.5, 16), col, w)
			c.draw_rect(Rect2(at.call(7, 15), Vector2(18, 13) * k), col)
			c.draw_circle(at.call(16, 21), 2.2 * k.x, GROUND)


# One forge's tile: its icon over its name, dimmed under a lock when `locked`.
class Tile extends Button:
	var forge: StringName
	var title := ""
	var tint := Color.WHITE
	var locked := false

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			var s := StyleBoxFlat.new()
			s.set_corner_radius_all(3)
			s.set_border_width_all(1)
			s.bg_color = Color(0.13, 0.115, 0.12, 0.92)
			s.border_color = Color(0.3, 0.26, 0.26)
			if state != "normal":
				s.bg_color = Color(0.2, 0.16, 0.14, 0.96)
				s.border_color = Ui.GOLD
			add_theme_stylebox_override(state, s)

	func _draw() -> void:
		var hot := is_hovered() or has_focus()
		var icon := Rect2(Vector2(size.x * 0.5 - 22.0, 9.0), Vector2(44, 44))
		if hot and not locked:
			draw_circle(icon.get_center(), 30.0, Color(tint, 0.16))
			draw_circle(icon.get_center(), 23.0, Color(tint, 0.14))
		Crucible.draw_glyph(self, forge, icon, tint.darkened(0.55) if locked else tint)
		var font := get_theme_font(&"font", &"Button")
		var fs := get_theme_font_size(&"font_size", &"Button")
		var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, size.x - 4.0, fs).x
		var ink := Ui.MUTED.darkened(0.35) if locked else (Ui.GOLD if hot else Color(0.9, 0.91, 0.94))
		draw_string(font, Vector2((size.x - w) * 0.5, size.y - 11.0), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 4.0, fs, ink)
		if locked:
			Crucible.draw_glyph(self, &"lock", Rect2(icon.position + Vector2(9, 9), Vector2(30, 30)), Ui.MUTED)
