class_name Home
extends WalkHall

# Home (the user, F286, 2026-12-22): "home is where a unit decides what to do next, it's a spacious, though when starting out empty caravan
# carriage / wagon. only library and 'venture on' are home options at present." A hall you walk (WalkHall), reached from the entry screen's
# Home button: its two features are the door to the Library (Library.gd, whose own way out comes back here) and the driver's bench, which
# ventures on (set_out(): the saved starter into the scenario the entry screen had picked). A third (the user, 2026-12-23: "arena as home
# option"): the Arena's banner, which takes the saved starter and its party to the Arena screen (its presets, the scenario builder's
# among them), whose Back comes home again. Esc goes back to the entry screen. Later options join as features; the wagon fills as the
# party's caravan does.

const SCENE := "res://Scenes/home.tscn"
const HALF := Vector2i(6, 3)  # the wagon: floor within this many tiles of the centre across and down, a wall round it
const DOOR := Vector2i(-6, 0)  # to the Library
const BENCH := Vector2i(6, 0)  # venture on
const ARENA := Vector2i(3, -HALF.y)  # to the Arena screen: a banner against the far wall, right of the lantern (the near side's middle is the Tavern's door, PR 8)
const BOARD := Color(0.74, 0.58, 0.4)  # the floor's planks
const DEEP := Color(0.36, 0.24, 0.15)
const LAMP := Color(1.0, 0.82, 0.45)

static var next_scene := "res://Scenes/play.tscn"  # where Venture on goes (the entry screen sets it to its scenario)
static var back_from_library := false  # arriving from the Library: the door's side of the floor
static var back_from_arena := false  # arriving from the Arena screen: beside its banner

var went := ""  # the scene it left for (travels off: where it would have gone)


# --- The wagon

func reach() -> Vector2i:
	return HALF


func _start() -> void:
	map.modulate = BOARD
	place(DOOR + Vector2i(1, 0) if back_from_library else (ARENA + Vector2i(0, 1) if back_from_arena else Vector2i.ZERO))
	back_from_library = false
	back_from_arena = false


func feature(c: Vector2i) -> bool:
	return c == DOOR or c == BENCH or c == ARENA


# --- Walking

func _arrive() -> void:
	if cell == DOOR:
		_path.clear()
		open_library()
	elif cell == BENCH:
		_path.clear()
		open_bench()
	elif cell == ARENA:
		_path.clear()
		open_arena()


# Through the door: the Library, open or sealed as its own setting says (LibraryTuning.locked).
func open_library() -> void:
	_go(Library.SCENE, DOOR + Vector2i(1, 0))


# The banner: the saved starter (and its party) ready, on to the Arena screen, whose Back comes back here.
func open_arena() -> void:
	set_out()
	ArenaScreen.back_to = SCENE
	back_from_arena = true
	_go(ArenaScreen.SCENE, ARENA + Vector2i(0, 1))


# The bench's panel: Venture on, or back to the wagon.
func open_bench() -> void:
	close_menu()
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(btns)
	var go := Button.new()
	go.name = "Venture"
	go.text = "Venture on"
	go.theme_type_variation = &"Primary"
	go.pressed.connect(venture)
	btns.add_child(go)
	var no := Button.new()
	no.name = "Back"
	no.text = "Back"
	no.pressed.connect(close_menu)
	btns.add_child(no)
	menu = centre
	_root.add_child(centre)
	go.grab_focus.call_deferred()


# Out on the road: the saved starter, as the entry screen's Continue sets it, into the scenario (next_scene).
func venture() -> void:
	set_out()
	_go(next_scene, BENCH + Vector2i(-1, 0))


# The saved starter ready for a battle (it opens in preparation, Battle.prep), as Continue sets it.
static func set_out() -> void:
	Game.starter = Game.hero.duplicate()
	Game.starter.prep = true


# Off to scene (travels), or, as in a test, noted in `went` and the walker put at `back`.
func _go(scene: String, back: Vector2i) -> void:
	went = scene
	if travels:
		Save.save()
		get_tree().change_scene_to_file(scene)
	else:
		close_menu()
		place(back)


# Esc: back to the entry screen, where the party and the settings are.
func leave() -> void:
	_go(ENTRY, Vector2i.ZERO)


func _unhandled_input(e: InputEvent) -> void:
	if not menu and (e.is_action_pressed(&"cancel") or e.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		leave()
		return
	super(e)


# --- Drawing

func _draw_marks() -> void:
	var font := ThemeDB.fallback_font
	var door := map.map_to_local(DOOR)  # the Library's door, in the wagon's back wall
	_marks.draw_rect(Rect2(door - Vector2(10, 14), Vector2(20, 28)), DEEP)
	_marks.draw_arc(door + Vector2(0, -8), 10.0, PI, TAU, 12, Ui.GOLD, 1.0)
	_marks.draw_rect(Rect2(door - Vector2(10, -6), Vector2(20, 8)), Color(0.5, 0.35, 0.22))
	_marks.draw_circle(door + Vector2(5, 0), 1.5, Ui.GOLD)
	_label(font, door + Vector2(0, -18), "Library", Ui.GOLD)
	var seat := map.map_to_local(BENCH)  # the driver's bench, the road ahead
	_marks.draw_rect(Rect2(seat - Vector2(12, 8), Vector2(24, 16)), DEEP)
	_marks.draw_rect(Rect2(seat - Vector2(12, 8), Vector2(24, 5)), Color(0.55, 0.4, 0.26))
	_marks.draw_line(seat + Vector2(10, -2), seat + Vector2(16, 6), Color(0.3, 0.2, 0.12), 1.0)  # the reins
	_label(font, seat + Vector2(0, -14), "Venture on", Ui.GOLD)
	var flag := map.map_to_local(ARENA)  # the Arena's banner: a pennant on a pole, two crossed blades on it
	_marks.draw_line(flag + Vector2(-8, 8), flag + Vector2(-8, -10), DEEP, 1.0)
	_marks.draw_colored_polygon(PackedVector2Array([flag + Vector2(-8, -10), flag + Vector2(8, -6), flag + Vector2(-8, -2)]), Color(0.62, 0.2, 0.18))
	_marks.draw_line(flag + Vector2(-5, -8), flag + Vector2(1, -4), Ui.GOLD, 1.0)
	_marks.draw_line(flag + Vector2(-5, -4), flag + Vector2(1, -8), Ui.GOLD, 1.0)
	_label(font, flag + Vector2(0, 16), "Arena", Ui.GOLD)  # under it: above is the wall
	var cot := map.map_to_local(Vector2i(-HALF.x + 2, HALF.y))  # a bedroll against the side, all it holds so far
	_marks.draw_rect(Rect2(cot - Vector2(14, 6), Vector2(28, 12)), Color(0.45, 0.5, 0.58))
	_marks.draw_rect(Rect2(cot - Vector2(14, 6), Vector2(8, 12)), Color(0.8, 0.78, 0.7))
	var lamp := map.map_to_local(Vector2i(0, -HALF.y))  # a lantern hung from the roof
	_marks.draw_line(lamp + Vector2(0, -16), lamp + Vector2(0, -6), DEEP, 1.0)
	_marks.draw_circle(lamp, 5.0, Color(LAMP, 0.25))
	_marks.draw_rect(Rect2(lamp - Vector2(2, 4), Vector2(4, 7)), LAMP)
