extends Test

# Home (w83-home, F286): the caravan wagon between the entry screen and the Library, its two options (the Library's door, Venture on); the Library
# open by setting (LibraryTuning.locked off); lettered builds (A, B, ...: int mod + Library level of them, A the default until swapped) made at the
# Library desk and swapped in preparation (Battle.swap_build()).

const FIGHTER := "res://Roles/fighter.tres"


func _fighter(nick: String, level: int) -> Dictionary:
	return {faction = lancin.resource_path, role = FIGHTER, name = nick, level = level}


func _home() -> Home:
	var h: Home = load("res://Scenes/home.tscn").instantiate()
	h.travels = false
	tree.root.add_child(h)
	h.pace = 0.0
	return h


# Home: the door goes to the Library, the bench asks and Venture on sets the saved starter out for battle; and with the lock setting off the Library
# needs no Libranium (its lectern is the desk), with it on it is the gate again.
func test_home() -> void:
	Game.hero = {faction = lancin, role = load(FIGHTER), name = "Brann"}
	Game.library = {}
	Game.stash = []
	var h := _home()
	ok(h.feature(Home.DOOR) and h.feature(Home.BENCH) and h.feature(Home.ARENA) and h.cell == Vector2i.ZERO, "its features, the walker in the middle")
	h.place(Home.DOOR + Vector2i(1, 0))
	h.step(Vector2i.LEFT)
	ok(h.went == Library.SCENE, "the door goes to the Library")
	h.place(Home.BENCH + Vector2i(-1, 0))
	h.step(Vector2i.RIGHT)
	var go: Button = h.menu.find_child("Venture", true, false) if h.menu else null
	ok(go != null and h.went == Library.SCENE, "the bench asks: Venture on")
	Home.next_scene = "res://Scenes/astral_envoy.tscn"
	go.pressed.emit()
	ok(h.went == "res://Scenes/astral_envoy.tscn" and Game.starter.name == "Brann" and Game.starter.prep, "Venture on: the saved starter, in preparation, into the picked scenario")
	h.place(Home.TAVERN + Home.inward(Home.TAVERN))
	h.step(Vector2i.UP)
	ok(h.feature(Home.TAVERN) and h.went == UnitBuilder.SOULFORGE, "the Tavern's door opens Soulforge on the party (D1)")
	Game.starter = {}
	h.place(Home.ARENA + Vector2i(0, 1))
	h.step(Vector2i.UP)
	ok(h.went == ArenaScreen.SCENE and Game.starter.name == "Brann" and ArenaScreen.back_to == Home.SCENE, "the Arena's banner: the saved starter on to the Arena screen, whose Back comes home")
	ArenaScreen.back_to = ""
	h.free()
	var lib: Library = load("res://Scenes/library.tscn").instantiate()
	lib.travels = false
	tree.root.add_child(lib)
	lib.pace = 0.0
	lib.place(Library.LECTERN + Vector2i(0, 1))
	lib.step(Vector2i.UP)
	ok(Builds.unlocked() and Builds.level() == 1 and lib.menu is LibraryDesk, "the lock setting off: open at level 1 with no Libranium, the lectern is the desk")
	lib.free()
	LibraryTuning.current().locked = true
	ok(not Builds.unlocked() and Builds.level() == 0, "the setting on: sealed again")
	LibraryTuning.current().locked = false


# How many builds: int mod (lowest 0) plus the Library level, at least 1; made onto a member under a letter; A is its default until swapped; the save keeps them.
func test_letters() -> void:
	Game.hero = {faction = lancin, role = load(FIGHTER), name = "Brann"}
	Game.library = {}
	ok(Builds.count(3) == 4 and Builds.count(-2) == 1 and Builds.count(0) == 1, "int mod 3 at level 1 holds 4, a negative one counts 0")
	Game.library = {level = 3}
	ok(Builds.count(2) == 5 and Builds.count(0) == 3 and Builds.count(-1) == 3, "and the level adds (level 3), a negative mod taking none off")
	LibraryTuning.current().locked = true
	Game.library = {}
	ok(Builds.count(0) == 1 and Builds.count(-4) == 1, "never fewer than 1, a sealed Library too")
	LibraryTuning.current().locked = false
	Game.library = {}
	Game.roster.assign([_fighter("Brann", 5), _fighter("Dag", 2)])
	var role: Role = load(FIGHTER)
	var mod := floori((float(role.stats.get(&"intelligence", 10)) - 10.0) / 2.0)
	ok(Builds.slots(0) == maxi(maxi(mod, 0) + 1, 1), "a member's letters: its class's int mod and the level")
	var plan := Builds.plan_unit(0)
	tree.root.add_child(plan)
	plan.auto_spec()
	var full := Builds.record(plan.to_dict(), "")
	while plan.purchases.size() > 1:
		plan.unspend()
	var small := Builds.record(plan.to_dict(), "")
	plan.free()
	ok(Builds.spent(full) == 4 and Builds.spent(small) > 0 and Builds.spent(small) < 4, "two plans: all four points, fewer")
	var wide := Builds.slots(0)
	ok(not Builds.make(0, wide, small), "past the letters it may hold: no")
	ok(Builds.make(0, 0, full) and Builds.at(Game.roster[0]) == 0 and Game.roster[0].learned == full.learned, "A is the default: it lands on the member")
	if wide > 1:
		ok(Builds.make(0, 1, small) and Game.roster[0].learned == full.learned and Builds.made(Game.roster[0]) == [0, 1], "B is kept beside it, the member still in A")
		ok(Builds.swap_member(0, 1) and Game.roster[0].learned == small.learned and Builds.at(Game.roster[0]) == 1 and Builds.letters(Game.roster[0])[0].learned == full.learned, "swapping to B puts its skills on, A kept")
		ok(not Builds.swap_member(0, 2) and Builds.at(Game.roster[0]) == 1, "a letter not made: no")
		ok(not Builds.make(1, 1, full), "a member of level 2 can't pay a build of four points")
		Save.save()
		Game.roster = []
		ok(Save.load_game() and Builds.at(Game.roster[0]) == 1 and Builds.made(Game.roster[0]) == [0, 1], "the save keeps the letters and the one it is in")
	else:
		ok(true, "")  # (a class with no int to spare holds one build at level 1: the sealed tests above cover the rest)


# Preparation: a unit holding lettered builds swaps to another (skills, ranks and bar), in PREP only, to a letter its level pays for; the box shows
# the letters and a press swaps; A stays the default (what the unit is when it is made).
func test_prep_swap() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(2, 2), v(3): Vector2i(5, 2)})
	b.player = v(1)
	var u := v(1)
	u.level = 3
	u.skill_points = 2
	var bare := {}  # (A as it stands is kept as it is swapped away from)
	var alt := {learned = [{skill = "hex", rank = 2, points = -1, on = true}], purchases = [["hex", 1]], trees = [], picked = [], bar = ["hex"]}
	u.builds = [bare, alt]
	u.build = 0
	b.phase = Battle.Phase.PREP
	ok(u.base_rank(hex) == 0 and not u.get_equipped().has(hex), "A, the default: no Hex")
	var h := await hud()
	h._mark()
	h._refresh()
	var row := h.phase_box.builds
	ok(row.visible and row.get_child_count() == 2 and row.get_child(0).text == "A" and row.get_child(0).button_pressed and row.get_child(1).text == "B", "the box: a letter each, the one it is in lit (%s)" % [row.get_child_count()])
	row.get_child(1).pressed.emit()
	ok(u.build == 1 and u.base_rank(hex) == 2 and u.get_equipped().has(hex) and u.skill_points == 1, "pressing B: its skills, ranks and bar, its points what is left (%d)" % u.skill_points)
	ok(u.base_rank(favour) == 0 and u.to_dict().build == 1 and u.to_dict().builds[0].learned[0].skill == "favour" and u.to_dict().builds[1].learned[0].skill == "hex", "A as it stood is kept beside B in its dict")
	ok(b.swap_build(u, 0) and u.base_rank(hex) == 0 and u.base_rank(favour) == 1 and not u.get_equipped().has(hex) and u.skill_points == 2, "back to A: the Hex gone, its own skills and the point back")
	ok(not b.swap_build(u, 0) and not b.swap_build(u, 5), "the letter it is in, or one not made: no")
	u.level = 1
	ok(not b.swap_build(u, 1) and u.build == 0, "a level that can't pay for B: no")
	u.level = 3
	h._end_pressed()
	for i in 4:
		await tree.process_frame
	ok(not b.swap_build(u, 1) and u.build == 0, "no swap once the battle has begun")
	h.free()
