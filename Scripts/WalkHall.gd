class_name WalkHall
extends Node2D

# A hall you walk (Gamut's Tower, the Library): a tile map with a wall round the floor, a walker that steps a tile at a
# time (arrow keys or WASD; a pad's d-pad or stick, repeating while held: move()) or walks to a clicked tile (walk_to()),
# and "feature" tiles (portals, stairs, a lectern) that do something when stepped onto (_arrive()). A place extends this
# and gives its floor (reach(), walkable(), feature()), what the features do (_arrive()), its marks (_draw_marks()) and
# its first steps (_start()); a menu it opens is held in `menu` and closed by close_menu().

const ENTRY := "res://Scenes/entry.tscn"
const TILE := 32
const STONE := Vector2i(4, 0)  # its tile in Tiles/placeholder.png
const DARK := Color("#141218")  # beyond the walls
const DIRS := {KEY_W: Vector2i.UP, KEY_UP: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_DOWN: Vector2i.DOWN,
		KEY_A: Vector2i.LEFT, KEY_LEFT: Vector2i.LEFT, KEY_D: Vector2i.RIGHT, KEY_RIGHT: Vector2i.RIGHT}

@export var travels := true  # leaving or entering changes the scene (off for tests)

var cell := Vector2i.ZERO  # where the walker stands
var pace := 0.09  # seconds a step takes; 0: at once
var menu: Control  # a place's panel, while one is up
var map: TileMapLayer
var walker: Sprite2D
var _marks: Node2D
var _astar := AStarGrid2D.new()
var _path: Array[Vector2i] = []
var _moving := false
var _tween: Tween
var _root: Control
var _repeat := Pad.Repeat.new()


# --- What a place gives

# How far the floor reaches from the centre, across and down (the wall stands one further).
func reach() -> Vector2i:
	return Vector2i(5, 5)


# Floor underfoot.
func walkable(c: Vector2i) -> bool:
	return absi(c.x) <= reach().x and absi(c.y) <= reach().y


# Whether c holds something stepping onto does something (a walk's path goes round it).
func feature(_c: Vector2i) -> bool:
	return false


# Whether c, off the floor, is drawn as wall.
func wall_at(_c: Vector2i) -> bool:
	return true


# What stepping onto the walker's tile does.
func _arrive() -> void:
	pass


# Where it begins, and anything else once the hall is built.
func _start() -> void:
	place(Vector2i.ZERO)


# After menu is closed.
func _closed() -> void:
	pass


func _draw_marks() -> void:
	pass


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
	var r := reach()
	_astar.region = Rect2i(-r.x - 1, -r.y - 1, 2 * r.x + 3, 2 * r.y + 3)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for x in range(-r.x - 1, r.x + 2):
		for y in range(-r.y - 1, r.y + 2):
			var c := Vector2i(x, y)
			if walkable(c):
				map.set_cell(c, 0, STONE, 0)
			elif wall_at(c):
				map.set_cell(c, 0, STONE, 1)
			_astar.set_point_solid(c, not walkable(c) or feature(c))
	_build_ui()
	_start()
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


# The screen's layer and its root control (_root), for a place's own labels and panels.
func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Ui.theme()
	ui.add_child(_root)


# --- Walking

# Puts the walker on c at once.
func place(c: Vector2i) -> void:
	if _tween:
		_tween.kill()
	cell = c
	_path.clear()
	_moving = false
	walker.position = map.map_to_local(c)


# One tile in dir (arrow keys, WASD). False where there's no floor, or it's busy.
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
		_astar.set_point_solid(x, false)  # a feature only at either end of the walk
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


# Back from a menu, a step toward the middle of the hall.
func close_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
		if feature(cell):
			place(cell - Vector2i(signi(cell.x), signi(cell.y)))
		_closed()


# Quitting mid-hall keeps what's been done.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Save.save()


# --- Input

func _process(delta: float) -> void:
	if not menu:  # (the menu takes the stick for its own focus)
		move(Input.get_vector(&"cursor_left", &"cursor_right", &"cursor_up", &"cursor_down"), delta)


# A held direction (the stick's vector, as Input.get_vector() gives it) for `delta` seconds: a step, and again while it is held (Pad.Repeat).
func move(dir: Vector2, delta: float) -> void:
	var s := _repeat.tick(Pad.step_of(dir), delta)
	if s.x != 0 and s.y != 0:
		s = Vector2i(s.x, 0)  # the hall's steps are the four ways, as the arrow keys' are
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


func _label(font: Font, at: Vector2, text: String, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
	_marks.draw_string(font, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, col)
