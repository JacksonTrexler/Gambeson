class_name Library
extends Node2D

# The Library (the user, 2026-12-22: "2 to unlock library in home area ... its new kind of like gamut's tower"): a hall you walk, as Gamut's
# Tower is, reached from the entry screen's Library button (until the home area it belongs to exists). Sealed until LibraryTuning.cost
# Libranium - a rare drop for winning the Librarium - are spent on its gate (Builds.unlock(), kept in the save). Open, its lectern
# opens the build desk (LibraryDesk): plan a build on the skills screen, save it, load it onto a party member. All of it is
# seen through the dust (Scenes/UI/dust.gdshader: the standard skill UI, colour-shifted and dimmed to look older).
# Arrow keys or WASD walk a tile at a time, a click walks to a tile, a pad's d-pad or stick steps (move()).

const SCENE := "res://Scenes/library.tscn"
const ENTRY := "res://Scenes/entry.tscn"
const HALF := Vector2i(6, 4)  # the hall: floor within this many tiles of the centre across and down, a wall round it
const LECTERN := Vector2i(0, -3)  # the build desk, behind the gate while the Library is sealed
const OUT := Vector2i(0, 4)  # the way back to the entry screen
const TILE := 32
const STONE := Vector2i(4, 0)  # its tile in Tiles/placeholder.png
const FLOOR := Color(0.78, 0.66, 0.5)  # the hall's stone, a warm brown
const DARK := Color("#141218")  # beyond the walls
const SHUT := Color(0.55, 0.5, 0.45)
const DIRS := {KEY_W: Vector2i.UP, KEY_UP: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_DOWN: Vector2i.DOWN,
		KEY_A: Vector2i.LEFT, KEY_LEFT: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_RIGHT: Vector2i.RIGHT}

@export var travels := true  # leaving changes the scene (off for tests)

var cell := Vector2i.ZERO
var pace := 0.09  # seconds a step takes; 0: at once
var menu: Control  # the gate's panel or the desk, while one is up
var map: TileMapLayer
var walker: Sprite2D
var dust: ColorRect  # over everything
var _marks: Node2D
var _astar := AStarGrid2D.new()
var _path: Array[Vector2i] = []
var _moving := false
var _tween: Tween
var _root: Control
var _repeat := Pad.Repeat.new()


func _ready() -> void:
	var back := CanvasLayer.new()
	back.layer = -1
	var dark := ColorRect.new()
	dark.color = DARK
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(dark)
	add_child(back)
	map = TileMapLayer.new()
	map.tile_set = _tiles()
	map.modulate = FLOOR
	add_child(map)
	_marks = Node2D.new()
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	walker = Sprite2D.new()
	var look: Texture2D = Game.starter.role.look if Game.starter and Game.starter.get("role") else load("res://Units/Journeyer.png")
	walker.texture = look
	add_child(walker)
	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	walker.add_child(cam)
	_astar.region = Rect2i(-HALF.x - 1, -HALF.y - 1, 2 * HALF.x + 3, 2 * HALF.y + 3)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for x in range(-HALF.x - 1, HALF.x + 2):
		for y in range(-HALF.y - 1, HALF.y + 2):
			var c := Vector2i(x, y)
			map.set_cell(c, 0, STONE, 0 if walkable(c) else 1)
			_astar.set_point_solid(c, not walkable(c) or feature(c))
	_build_ui()
	place(Vector2i(0, HALF.y - 1))
	Pad.watch(self, func() -> Control: return menu)


func _tiles() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://Tiles/placeholder.png")
	src.texture_region_size = Vector2i(TILE, TILE)
	src.create_tile(STONE)
	ts.add_source(src, 0)
	var wall := src.create_alternative_tile(STONE)
	src.get_tile_data(STONE, wall).modulate = Color(0.32, 0.32, 0.38)
	return ts


# --- The hall

func walkable(c: Vector2i) -> bool:
	return absi(c.x) <= HALF.x and absi(c.y) <= HALF.y


# Whether c holds the lectern or the way out (stepping onto it does something).
func feature(c: Vector2i) -> bool:
	return c == LECTERN or c == OUT


# --- Walking

# Puts the walker on c at once.
func place(c: Vector2i) -> void:
	if _tween:
		_tween.kill()
	cell = c
	_path.clear()
	_moving = false
	walker.position = map.map_to_local(c)


# One tile in dir. False where there's no floor, or it's busy.
func step(dir: Vector2i) -> bool:
	if menu or _moving:
		return false
	_path.clear()
	return _step_to(cell + dir)


# Walks to c by the shortest way (a click). False if there's no way.
func walk_to(c: Vector2i) -> bool:
	if menu or not walkable(c) or c == cell:
		return false
	for x in [cell, c]:
		_astar.set_point_solid(x, false)  # the lectern or the way out only at either end of the walk
	var path := _astar.get_id_path(cell, c)
	for x in [cell, c]:
		_astar.set_point_solid(x, feature(x))
	if path.size() < 2:
		return false
	_path.assign(path.slice(1))
	if not _moving:
		_next()
	return true


func _next() -> void:
	if not _path.is_empty() and not menu:
		_step_to(_path.pop_front())


func _step_to(c: Vector2i) -> bool:
	if not walkable(c):
		return false
	cell = c
	if pace <= 0.0:
		walker.position = map.map_to_local(c)
		_arrive()
		if not _path.is_empty():
			_next()
		return true
	_moving = true
	_tween = create_tween()
	_tween.tween_property(walker, ^"position", map.map_to_local(c), pace)
	_tween.finished.connect(func() -> void:
		_moving = false
		_next())
	_arrive()
	return true


# What stepping onto the walker's tile does: the lectern opens the gate (sealed) or the desk, the way out leaves.
func _arrive() -> void:
	if cell == LECTERN:
		_path.clear()
		open_desk() if Builds.unlocked() else open_gate()
	elif cell == OUT:
		_path.clear()
		leave()


func leave() -> void:
	if travels:
		Save.save()
		get_tree().change_scene_to_file(ENTRY)
	else:
		place(OUT + Vector2i(0, -1))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Save.save()


# --- Input

func _process(delta: float) -> void:
	if not menu:  # (the screen takes the stick for its own focus)
		move(Input.get_vector(&"cursor_left", &"cursor_right", &"cursor_up", &"cursor_down"), delta)


# A held direction (the stick's vector) for `delta` seconds: a step, and again while it is held (Pad.Repeat).
func move(dir: Vector2, delta: float) -> void:
	var s := _repeat.tick(Pad.step_of(dir), delta)
	if s.x != 0 and s.y != 0:
		s = Vector2i(s.x, 0)
	if s != Vector2i.ZERO:
		step(s)


func _unhandled_input(e: InputEvent) -> void:
	if menu:
		if e.is_action_pressed(&"cancel") or e.is_action_pressed(&"ui_cancel"):
			close_menu()
			get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		walk_to(map.local_to_map(map.get_local_mouse_position()))
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and DIRS.has(e.keycode):
		step(DIRS[e.keycode])
		get_viewport().set_input_as_handled()


# --- The gate and the desk

# The sealed gate: the Libranium held against what it costs, and the one button that spends it.
func open_gate() -> void:
	close_menu()
	var cost := LibraryTuning.current().cost
	var have := Builds.libranium()
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	panel.add_child(col)
	var head := Label.new()
	head.text = "Library"
	head.theme_type_variation = &"Title"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var pic := TextureRect.new()
	pic.texture = (load(Builds.LIBRANIUM) as Item).icon()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(24, 24)
	pic.tooltip_text = "Libranium"
	row.add_child(pic)
	var count := Label.new()
	count.name = "Count"
	count.text = "%d / %d" % [have, cost]
	count.add_theme_color_override(&"font_color", Ui.GOLD if have >= cost else Color(1, 1, 1, 0.55))
	row.add_child(count)
	col.add_child(row)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	var go := Button.new()
	go.name = "Unlock"
	go.text = "Unlock"
	go.theme_type_variation = &"Primary"
	go.disabled = have < cost
	go.pressed.connect(unlock)
	btns.add_child(go)
	var no := Button.new()
	no.name = "Back"
	no.text = "Back"
	no.pressed.connect(close_menu)
	btns.add_child(no)
	col.add_child(btns)
	menu = centre
	_root.add_child(centre)
	(no if go.disabled else go).grab_focus.call_deferred()


# Spends the Libranium (Builds.unlock()), saves, and opens the desk. False if it falls short.
func unlock() -> bool:
	if not Builds.unlock():
		return false
	Save.save()
	_marks.queue_redraw()
	open_desk()
	return true


func open_desk() -> LibraryDesk:
	close_menu()
	var d := LibraryDesk.new()
	d.closed.connect(close_menu)
	menu = d
	_root.add_child(d)
	return d


# Back from the gate or the desk, a step toward the middle of the hall.
func close_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
		if feature(cell):
			place(cell - Vector2i(signi(cell.x), signi(cell.y)))
		Save.save()


# --- Drawing

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Ui.theme()
	ui.add_child(_root)
	var over := CanvasLayer.new()  # the dust, over the hall and everything on it
	over.layer = 10
	add_child(over)
	dust = ColorRect.new()
	dust.name = "Dust"
	dust.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://Scenes/UI/dust.gdshader")
	var t := LibraryTuning.current()
	mat.set_shader_parameter(&"tint", Vector3(t.tint.r, t.tint.g, t.tint.b))
	mat.set_shader_parameter(&"fade", t.fade)
	mat.set_shader_parameter(&"dim", t.dim)
	mat.set_shader_parameter(&"grain", t.grain)
	dust.material = mat
	over.add_child(dust)


func _draw_marks() -> void:
	var font := ThemeDB.fallback_font
	for x in range(-HALF.x, HALF.x + 1):  # shelves along the far wall
		if absi(x) > 1:
			var at := map.map_to_local(Vector2i(x, -HALF.y))
			_marks.draw_rect(Rect2(at - Vector2(13, 14), Vector2(26, 28)), Color(0.28, 0.17, 0.1))
			for k in 3:
				_marks.draw_line(at + Vector2(-12, -8 + k * 9), at + Vector2(12, -8 + k * 9), Color(0.55, 0.38, 0.22), 1.0)
				for j in 4:
					_marks.draw_rect(Rect2(at + Vector2(-11 + j * 6, -13 + k * 9), Vector2(4, 5)), Color.from_hsv(0.02 + 0.07 * ((x * 3 + j + k) % 5), 0.5, 0.55))
	var open := Builds.unlocked()
	var desk := map.map_to_local(LECTERN)
	var col := Ui.GOLD if open else SHUT
	_marks.draw_rect(Rect2(desk - Vector2(11, 9), Vector2(22, 18)), Color(0.3, 0.19, 0.11))
	_marks.draw_rect(Rect2(desk - Vector2(11, 9), Vector2(22, 18)), col, false, 1.0)
	if open:
		_marks.draw_rect(Rect2(desk - Vector2(7, 6), Vector2(14, 8)), Color(0.9, 0.85, 0.7))  # a book open on it
		_marks.draw_line(desk + Vector2(0, -6), desk + Vector2(0, 2), Color(0.4, 0.3, 0.2), 1.0)
	else:  # a padlock
		_marks.draw_rect(Rect2(desk - Vector2(5, 3), Vector2(10, 8)), SHUT)
		_marks.draw_arc(desk + Vector2(0, -3), 4.0, PI, TAU, 12, SHUT, 1.5)
	_label(font, desk + Vector2(0, -13), "Library" if open else "Sealed", col)
	var out := map.map_to_local(OUT)
	_marks.draw_rect(Rect2(out - Vector2(11, 11), Vector2(22, 22)), Color(0.12, 0.11, 0.1, 0.85))
	_label(font, out + Vector2(0, 24), "Out", Ui.GOLD)


func _label(font: Font, at: Vector2, text: String, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
	_marks.draw_string(font, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, col)
