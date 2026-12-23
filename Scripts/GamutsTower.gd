class_name GamutsTower
extends WalkHall

# Gamut's Tower: a round hall of stone you walk, a floor for each area difficulty (Difficulty.AREA:
# Gentle, Standard, Harsh, bottom up). A staircase up and one down face each other across a ring of
# portals, each a dungeon instance (Dungeon) at its floor's difficulty: the Infernal Meadows open, the
# rest sealed for now. Stepping onto an open portal opens its menu - how it's won, its enemies, and
# what winning it can bring - to enter or step back; the stairs take you up or down a floor, and down
# from the ground floor out of the tower. Arrow keys or WASD walk a tile at a time; a click walks to
# a tile; a pad's d-pad or left stick (or the numpad) steps too, repeating while held (move(), as the battle's cursor does). Later the overworld's dungeon gates lead here.

const FLOORS: Array[float] = [0.5, 1.0, 1.5]  # each floor's difficulty, bottom up
const RADIUS := 5  # the hall: floor within this many tiles of the centre, a wall round it
const UP := Vector2i(0, -3)
const DOWN := Vector2i(0, 3)
const PORTALS: Array[Vector2i] = [Vector2i(3, 0), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(-3, 0), Vector2i(-2, -2), Vector2i(2, -2)]  # the ring between the stairs, the first east
const TINTS := {0.5: Color(0.95, 0.92, 0.84), 1.0: Color(0.74, 0.8, 0.92), 1.5: Color(0.9, 0.62, 0.6)}  # each floor's stone
const SEALED := Color(0.55, 0.55, 0.6)

@export var dungeons: Array[Dungeon] = []  # behind the ring's portals in order (PORTALS); the rest stand sealed

static var level := 0  # the floor it's on (FLOORS), kept between visits

var entered: Dungeon  # the dungeon stepped into (travels off: where it would have gone)
var _floor_label: Label


# --- The hall

func reach() -> Vector2i:
	return Vector2i(RADIUS, RADIUS)


func _start() -> void:
	_show_floor()
	place(Vector2i.ZERO)


# The wall: a ring round the floor.
func wall_at(c: Vector2i) -> bool:
	return Vector2(c).length() <= RADIUS + 1.4


func difficulty() -> float:
	return FLOORS[level]


# Floor underfoot: within RADIUS of the centre.
func walkable(c: Vector2i) -> bool:
	return Vector2(c).length() <= RADIUS + 0.4


# Whether c holds a staircase or a portal (stepping onto it does something).
func feature(c: Vector2i) -> bool:
	return c == UP or c == DOWN or c in PORTALS


# The dungeon behind the portal at c, or null (sealed, or no portal).
func dungeon_at(c: Vector2i) -> Dungeon:
	var i := PORTALS.find(c)
	return dungeons[i] if i >= 0 and i < dungeons.size() else null


func _show_floor() -> void:
	var d := difficulty()
	map.modulate = TINTS[d]
	_floor_label.text = "Gamut's Tower · floor %d of %d: %s (%s)" % [level + 1, FLOORS.size(), Difficulty.AREA_NAMES[d], Skill.num(d)]
	_marks.queue_redraw()


# --- Walking

# What stepping onto the walker's tile does: stairs climb, an open portal opens its menu, a sealed one does nothing.
func _arrive() -> void:
	if cell == UP:
		climb(1)
	elif cell == DOWN:
		climb(-1)
	elif cell in PORTALS:
		_path.clear()
		var d := dungeon_at(cell)
		if d:  # (a sealed one only stands there, named "Sealed")
			open_menu(d)


# Up (n = 1) or down (-1) a floor: out of the stairs that face back the way it came. Down from the ground
# floor leaves the tower; there's nothing above the top one yet.
func climb(n: int) -> void:
	_path.clear()
	if level + n < 0:
		if travels:
			get_tree().change_scene_to_file(ENTRY)
		else:
			place(DOWN + Vector2i(0, -1))
		return
	if level + n >= FLOORS.size():
		place(UP + Vector2i(0, 1))  # (its stairs read "Shut")
		return
	level += n
	_show_floor()
	place(DOWN + Vector2i(0, -1) if n > 0 else UP + Vector2i(0, 1))


# --- Input

# --- The portal's menu

func open_menu(d: Dungeon) -> void:
	close_menu()
	var at := difficulty()
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.07, 0.09, 0.96)
	box.border_color = d.color
	box.set_border_width_all(1)
	box.set_content_margin_all(8)
	panel.add_theme_stylebox_override(&"panel", box)
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	panel.add_child(col)
	var head := Label.new()
	head.name = "Title"
	head.text = "%s · %s (%s)" % [d.name, Difficulty.AREA_NAMES[at], Skill.num(at)]
	head.theme_type_variation = &"Title"
	head.add_theme_color_override(&"font_color", d.color.lightened(0.3))
	col.add_child(head)
	var body := VBoxContainer.new()  # the text scrolls where the screen is short; Enter stays in reach under it
	var scroll := VScroll.wrap(body)
	col.add_child(scroll)
	_para(body, d.goal_at(at), "Goal")
	_know(body, d, &"monsters", "Monsters x%s" % Skill.num(at))
	_know(body, d, &"drops", "Drops")
	_know(body, d, &"mechanics", "Mechanics")
	_know(body, d, &"secrets", "Secrets")
	var rewards := d.rewards_at(at).map(func(it: Item): return it.name if Knowledge.known(d.key(), &"drops", it.name, d.entries(&"drops").find(it.name)) else Knowledge.unknown())
	_para(body, ", ".join(rewards) if rewards else "None", "Rewards", "Rewards")
	for it in Game.stash.filter(func(x: Item) -> bool: return not x.charts.is_empty() and (x.place == "" or x.place == d.key())):
		var read := Button.new()
		read.name = "Read"
		read.text = "Read %s" % it.title()
		read.pressed.connect(_read.bind(it, d))
		col.add_child(read)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var go := Button.new()
	go.name = "Enter"
	go.text = "Enter"
	go.pressed.connect(enter.bind(d))
	go.theme_type_variation = &"Primary"
	row.add_child(go)
	var back := Button.new()
	back.name = "Back"
	back.text = "Step back"
	back.pressed.connect(close_menu)
	row.add_child(back)
	col.add_child(row)
	scroll.reserve = col.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y + 16.0  # title, buttons, margins
	menu = centre
	_root.add_child(centre)
	go.grab_focus.call_deferred()


# One Knowledge category of d's, an entry to a line: what's known as it reads (a monster with its sprite, name and skills), the rest as silhouettes
# or "???" (Scripts/Knowledge.gd).
func _know(body: VBoxContainer, d: Dungeon, cat: StringName, heading: String) -> void:
	var all := d.entries(cat)
	if all.is_empty():
		return
	var h := Label.new()
	h.text = "%s · %s" % [heading, "rank %d" % Knowledge.rank(d.key(), cat) if Knowledge.rank(d.key(), cat) > 0 else "unexplored"]
	h.add_theme_color_override(&"font_color", Ui.GOLD)
	body.add_child(h)
	var tune := KnowledgeTuning.current()
	for i in all.size():
		var row := HBoxContainer.new()
		row.name = "%s%d" % [String(cat).capitalize(), i]
		var seen := Knowledge.known(d.key(), cat, all[i], i)
		var text := tune.unknown
		var sprite: Texture2D = null
		if cat == &"monsters":
			var scene := d.enemy_scene(all[i])
			var u: Unit = scene.instantiate()
			sprite = u.look if u.look else (u.role.look if u.role else null)
			u.free()
			if seen:
				text = d.enemy_line(scene)
		elif seen:
			text = all[i]
		if cat == &"monsters":
			var pic := TextureRect.new()
			pic.texture = sprite
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.custom_minimum_size = Vector2(20, 20)
			pic.modulate = Color.WHITE if seen else tune.silhouette
			row.add_child(pic)
		var l := Label.new()
		l.name = "Line"
		l.text = text
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 320
		l.add_theme_color_override(&"font_color", Color.WHITE if seen else Color("#7d8290"))
		row.add_child(l)
		body.add_child(row)


# Reads chart `it` for d's place from the stash, and shows the menu again with what it told.
func _read(it: Item, d: Dungeon) -> void:
	if Knowledge.use_chart(it, d.key()):
		Game.stash.erase(it)
		Save.save()
		open_menu(d)


func _para(col: VBoxContainer, text: String, heading := "", key := "") -> void:
	if heading:
		var h := Label.new()
		h.text = heading
		h.add_theme_color_override(&"font_color", Ui.GOLD)
		col.add_child(h)
	var l := Label.new()
	if key:
		l.name = key
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 340
	col.add_child(l)


# Through the portal into d, at the floor's difficulty: the battle picks it up (Game.difficulty,
# Game.dungeon: its rewards).
func enter(d: Dungeon) -> void:
	entered = d
	Game.difficulty = difficulty()
	Game.dungeon = d
	if travels:
		get_tree().change_scene_to_file(d.scene)


# --- Drawing

func _build_ui() -> void:
	super()
	_floor_label = Label.new()
	_floor_label.position = Vector2(6, 4)
	_floor_label.theme_type_variation = &"Title"
	_root.add_child(_floor_label)


func _draw_marks() -> void:
	var font := ThemeDB.fallback_font
	_stairs(UP, "Up" if level + 1 < FLOORS.size() else "Shut", font)
	_stairs(DOWN, "Down" if level > 0 else "Out", font)
	for i in PORTALS.size():
		var at := map.map_to_local(PORTALS[i])
		var d: Dungeon = dungeons[i] if i < dungeons.size() else null
		var col: Color = d.color if d else SEALED
		_marks.draw_circle(at, 12.0, Color(col, 0.3 if d else 0.1))
		_marks.draw_arc(at, 12.0, 0.0, TAU, 32, Color(col, 1.0 if d else 0.5), 2.0 if d else 1.0)
		_label(font, at + Vector2(0, 22), d.name if d else "Sealed", Color.WHITE if d else SEALED)


func _stairs(c: Vector2i, text: String, font: Font) -> void:
	var at := map.map_to_local(c)
	var r := Rect2(at - Vector2(11, 11), Vector2(22, 22))
	_marks.draw_rect(r, Color(0.12, 0.11, 0.1, 0.85))
	for k in 4:
		var y := r.position.y + 3.0 + k * 5.0
		_marks.draw_line(Vector2(r.position.x + 2.0 + k * 1.5, y), Vector2(r.end.x - 2.0 - k * 1.5, y), Color(0.85, 0.8, 0.7), 1.0)
	_label(font, at + Vector2(0, -15 if c.y < 0 else 24), text, Ui.GOLD)

