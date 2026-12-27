class_name Home
extends WalkHall

# Home (the user, F286, 2026-12-22): "home is where a unit decides what to do next, it's a spacious, though when starting out empty caravan
# carriage / wagon. only library and 'venture on' are home options at present." A hall you walk (WalkHall), reached from the entry screen's
# Home button: its two features are the door to the Library (Library.gd, whose own way out comes back here) and the driver's bench, which
# ventures on (set_out(): the saved starter into the scenario the entry screen had picked). Esc goes back to the entry screen. Later options
# join as features; the wagon fills as the party's caravan does.
# The features are one table (features(): cell, label, mark, open): a new option is one row, and the walking, the labels and the drawing all loop it.
# The Crucible (the user, 2026-12-23: "in home new option \"Crucible, creates content\""): the anvil on the back wall, the door to the forges (Crucible.gd).
# The Tavern (the user, 2026-12-23: "from home new area \"tavern\" for player / dev unit creation"): the back door left of the lantern (Tavern.gd).
# The Arena (the user, 2026-12-23: "arena as home option"): the banner on the back wall, the saved starter and its party on to the Arena screen
# (its presets, the scenario builder's among them), whose Back comes home again (ArenaScreen.back_to).

const SCENE := "res://Scenes/home.tscn"
const HALF := Vector2i(6, 3)  # the wagon: floor within this many tiles of the centre across and down, a wall round it
const DOOR := Vector2i(-6, 0)  # to the Library
const BENCH := Vector2i(6, 0)  # venture on
const CRUCIBLE := Vector2i(3, -3)  # the forges: the back wall, beside the lantern
const ARENA := Vector2i(-3, -3)  # the Arena screen: the back wall, the lantern's other side
const TAVERN := Vector2i(-5, -3)  # the door out to the Tavern: the back wall, past the Arena's banner
const NOTICES := Vector2i(3, 3)  # the journeys: a noticeboard on the front wall (pick a way to play, Venture on plays it)
const BOARD := Color(0.74, 0.58, 0.4)  # the floor's planks
const DEEP := Color(0.36, 0.24, 0.15)
const LAMP := Color(1.0, 0.82, 0.45)
const EMBER := Color(1.0, 0.5, 0.18)  # the Crucible's glow
const STEEL := Color(0.62, 0.66, 0.74)

static var next_scene := Play.MUSEUM  # where Venture on goes (the entry screen sets it to its scenario)
static var arrive := Vector2i.ZERO  # where the walker stands on coming in: a place that leads back here sets it (come_back_from())

var went := ""  # the scene it left for (travels off: where it would have gone)


# --- The wagon

func reach() -> Vector2i:
	return HALF


func _start() -> void:
	map.modulate = BOARD
	place(arrive)
	arrive = Vector2i.ZERO


# The options: one row each. cell: where its stands; label: its name on the wall; mark: draws it at a point (a Callable taking the tile's centre);
# open: what stepping onto it does.
func features() -> Array[Dictionary]:
	return [
		{cell = DOOR, label = "Library", mark = _mark_door, open = open_library},
		{cell = BENCH, label = "Venture on", mark = _mark_bench, open = open_bench},
		{cell = CRUCIBLE, label = "Crucible", mark = _mark_crucible, open = open_crucible},
		{cell = TAVERN, label = "Tavern", mark = _mark_tavern, open = open_soulforge},
		{cell = ARENA, label = "Arena", mark = _mark_arena, open = open_arena},
		{cell = NOTICES, label = "Journeys", mark = _mark_notices, open = open_journeys},
	]


func feature(c: Vector2i) -> bool:
	return features().any(func(f: Dictionary) -> bool: return f.cell == c)


# The tile just inside the wall from a feature's cell (a way back from it lands here: the wall's side only).
static func inward(c: Vector2i) -> Vector2i:
	return Vector2i(-signi(c.x) if absi(c.x) == HALF.x else 0, -signi(c.y) if absi(c.y) == HALF.y else 0)


# Home is the next scene, the walker beside the feature at c (the place that led out calls this on its way back).
static func come_back_from(c: Vector2i) -> void:
	arrive = c + inward(c)


# --- Walking

func _arrive() -> void:
	for f in features():
		if f.cell == cell:
			_path.clear()
			f.open.call()
			return


# Through the door: the Library, open or sealed as its own setting says (LibraryTuning.locked).
func open_library() -> void:
	_go(Library.SCENE, DOOR + inward(DOOR))


# The anvil: the Crucible's hub of forges, open or locked as its own tuning says (CrucibleTuning), whose way out comes back to this cell.
func open_crucible() -> void:
	_go(Crucible.SCENE, CRUCIBLE + inward(CRUCIBLE))


# Out the back door: the Tavern, where the party's looks are made (Tavern.gd), whose way out comes back to this cell.
func open_tavern() -> void:
	_go(Tavern.SCENE, TAVERN + inward(TAVERN))


# The Tavern's door (D1, docs/plans/ws3-roster.md): Soulforge on the party, the leader first (UnitBuilder roster mode), whose Back comes back to this cell.
# The Tavern screen stays a dev tool (open_tavern(), and from Soulforge's Look tab).
func open_soulforge() -> void:
	if travels:  # (a test only notes where it would go)
		UnitBuilder.open_roster(null, 0, SCENE)
	_go(UnitBuilder.SOULFORGE, TAVERN + inward(TAVERN))
# The banner: the saved starter (and its party) ready, on to the Arena screen, whose Back comes back to this cell.
func open_arena() -> void:
	set_out()
	ArenaScreen.back_to = SCENE
	_go(ArenaScreen.SCENE, ARENA + inward(ARENA))


# The noticeboard's panel (wt4-journeys): a button per journey (the game's, then the player's), the one picked marked; a pick is the active
# journey at step 1 (Journey.start()), which Venture on plays and the save keeps; Off drops it. Back to the wagon.
func open_journeys() -> void:
	close_menu()
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	for j in Journey.all():
		var b := Button.new()
		b.name = "Journey_" + Catalogue.id_of(j.name)
		b.text = ("> " if Journey.active and Journey.active.resource_path == j.resource_path else "") + j.name
		b.pressed.connect(pick_journey.bind(j))
		col.add_child(b)
	var off := Button.new()
	off.name = "Off"
	off.text = "No journey"
	off.pressed.connect(pick_journey.bind(null))
	col.add_child(off)
	var no := Button.new()
	no.name = "Back"
	no.text = "Back"
	no.pressed.connect(close_menu)
	col.add_child(no)
	menu = centre
	_root.add_child(centre)
	(col.get_child(0) as Button).grab_focus.call_deferred()


func pick_journey(j: Journey) -> void:
	if j:
		j.start()
	else:
		Journey.unpack(null)
	close_menu()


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
	_go(Journey.next_or(next_scene), BENCH + inward(BENCH))  # a journey being played (Journeyforge) goes on to its next step first


# The saved starter ready for a battle (it opens in preparation, Battle.prep), as Continue sets it.
static func set_out() -> void:
	Game.starter = Game.hero.duplicate()
	Game.starter.prep = true


# Off to scene (travels), or, as in a test, noted in `went` and the walker put at `back`.
func _go(scene: String, back: Vector2i) -> void:
	went = scene
	if travels:
		Save.save()
		arrive = back  # (the next place that leads back here sets its own: come_back_from())
		Play.go(get_tree(), scene)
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
	for f in features():
		var at := map.map_to_local(f.cell)
		f.mark.call(at)
		_label(font, at + Vector2(0, -18), f.label, Ui.GOLD)
	var cot := map.map_to_local(Vector2i(-HALF.x + 2, HALF.y))  # a bedroll against the side, all it holds so far
	_marks.draw_rect(Rect2(cot - Vector2(14, 6), Vector2(28, 12)), Color(0.45, 0.5, 0.58))
	_marks.draw_rect(Rect2(cot - Vector2(14, 6), Vector2(8, 12)), Color(0.8, 0.78, 0.7))
	var lamp := map.map_to_local(Vector2i(0, -HALF.y))  # a lantern hung from the roof
	_marks.draw_line(lamp + Vector2(0, -16), lamp + Vector2(0, -6), DEEP, 1.0)
	_marks.draw_circle(lamp, 5.0, Color(LAMP, 0.25))
	_marks.draw_rect(Rect2(lamp - Vector2(2, 4), Vector2(4, 7)), LAMP)


func _mark_door(door: Vector2) -> void:  # the Library's door, in the wagon's back wall
	_marks.draw_rect(Rect2(door - Vector2(10, 14), Vector2(20, 28)), DEEP)
	_marks.draw_arc(door + Vector2(0, -8), 10.0, PI, TAU, 12, Ui.GOLD, 1.0)
	_marks.draw_rect(Rect2(door - Vector2(10, -6), Vector2(20, 8)), Color(0.5, 0.35, 0.22))
	_marks.draw_circle(door + Vector2(5, 0), 1.5, Ui.GOLD)


func _mark_bench(seat: Vector2) -> void:  # the driver's bench, the road ahead
	_marks.draw_rect(Rect2(seat - Vector2(12, 8), Vector2(24, 16)), DEEP)
	_marks.draw_rect(Rect2(seat - Vector2(12, 8), Vector2(24, 5)), Color(0.55, 0.4, 0.26))
	_marks.draw_line(seat + Vector2(10, -2), seat + Vector2(16, 6), Color(0.3, 0.2, 0.12), 1.0)  # the reins


func _mark_crucible(at: Vector2) -> void:  # an anvil with the forge's glow on it
	_marks.draw_circle(at + Vector2(0, -4), 15.0, Color(EMBER, 0.14))
	_marks.draw_circle(at + Vector2(0, -4), 9.0, Color(EMBER, 0.22))
	_marks.draw_rect(Rect2(at + Vector2(-9, 6), Vector2(18, 4)), STEEL.darkened(0.45))  # foot
	_marks.draw_rect(Rect2(at + Vector2(-4, 0), Vector2(8, 6)), STEEL.darkened(0.25))  # waist
	_marks.draw_rect(Rect2(at + Vector2(-11, -6), Vector2(22, 6)), STEEL)  # face
	_marks.draw_colored_polygon(PackedVector2Array([at + Vector2(-11, -6), at + Vector2(-17, -4), at + Vector2(-11, -1)]), STEEL)  # horn
	_marks.draw_rect(Rect2(at + Vector2(-5, -8), Vector2(10, 2)), EMBER)  # the hot iron on it
	_marks.draw_rect(Rect2(at + Vector2(-3, -9), Vector2(6, 1)), Color(1.0, 0.9, 0.6))


func _mark_tavern(inn: Vector2) -> void:  # the back door out to the Tavern, a sign over it
	_marks.draw_rect(Rect2(inn - Vector2(10, 4), Vector2(20, 12)), DEEP)
	_marks.draw_rect(Rect2(inn - Vector2(7, 14), Vector2(14, 7)), Color(0.55, 0.4, 0.26))
	_marks.draw_circle(inn + Vector2(0, -10.5), 2.0, LAMP)  # a tankard's foam on the sign
func _mark_notices(at: Vector2) -> void:  # a board with two pinned notes
	_marks.draw_rect(Rect2(at - Vector2(11, 9), Vector2(22, 16)), DEEP)
	_marks.draw_rect(Rect2(at - Vector2(8, 6), Vector2(7, 9)), Color(0.85, 0.8, 0.65))
	_marks.draw_rect(Rect2(at + Vector2(1, -4), Vector2(7, 8)), Color(0.8, 0.74, 0.58))
	_marks.draw_line(at + Vector2(0, 7), at + Vector2(0, 11), DEEP, 1.0)


func _mark_arena(flag: Vector2) -> void:  # a pennant on a pole, two crossed blades on it
	_marks.draw_line(flag + Vector2(-8, 8), flag + Vector2(-8, -10), DEEP, 1.0)
	_marks.draw_colored_polygon(PackedVector2Array([flag + Vector2(-8, -10), flag + Vector2(8, -6), flag + Vector2(-8, -2)]), Color(0.62, 0.2, 0.18))
	_marks.draw_line(flag + Vector2(-5, -8), flag + Vector2(1, -4), Ui.GOLD, 1.0)
	_marks.draw_line(flag + Vector2(-5, -4), flag + Vector2(1, -8), Ui.GOLD, 1.0)
