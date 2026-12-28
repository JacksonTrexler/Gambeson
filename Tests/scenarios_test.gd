extends Test

# Scenarios (w97-scenarios, forges L6): the start screen lists Scenarios/ (Content kind scenario) in rank order, each one opens, and Play lays any map
# under the HUD and keeps the wrapper names stats and places file by.

const TODAY := ["Museum", "Astral Envoy", "Gamut's Tower", "Olentian Incursion", "Bedlam", "Arena", "Starnest"]


func _names(e: Control) -> Array[String]:
	var out: Array[String] = []
	for b in e.scenario.find_child("Options", true, false).get_children():
		if b is Button:
			out.append(b.text)
	return out


# Entry lists the seven it listed before, in that order, the Museum picked; a player's scenario joins after them and an arena scenario opens the arena.
func test_list() -> void:
	var e: Control = load("res://Scenes/entry.tscn").instantiate()
	tree.root.add_child(e)
	ok(_names(e) == TODAY, "the start screen lists %s" % [_names(e)])
	ok(e.scenario.value == Play.MUSEUM, "the Museum is picked")
	e.free()
	var mine := Scenario.new()
	mine.name = "Pit Fight"
	mine.arena = ArenaSetup.new()
	mine.rank = -1  # a player's goes after the game's whatever its rank
	var dir := Content.user_dir(&"scenario")
	DirAccess.make_dir_recursive_absolute(dir)
	ResourceSaver.save(mine, dir + "/pit_fight.tres")
	var all := Scenario.all()
	ok(all.size() == TODAY.size() + 1 and all[-1].name == "Pit Fight" and all[-1].path() == Scenario.ARENA_MAP, "a player scenario joins last, playing the arena")
	Arena.chosen = null
	all[-1].prepare()
	ok(Arena.chosen == all[-1].arena, "an arena scenario hands its setup to the arena")
	Arena.chosen = null
	DirAccess.remove_absolute(dir + "/pit_fight.tres")


# Each scenario's scene loads; a map (a Battle at its root) opens through Play with the HUD on its Battle, a screen as itself.
func test_open() -> void:
	for s in Scenario.all():
		var ps := load(s.path()) as PackedScene
		ok(ps != null and ps.can_instantiate(), "%s opens (%s)" % [s.name, s.path()])
		if not Play.is_map(s.path()):
			continue
		Play.map = s.path()
		var p: Play = load(Play.SCENE).instantiate()  # built, not run: the HUD wants a starter some maps lay themselves (the Museum's is hud_test's)
		var hud := p.get_children().filter(func(n: Node) -> bool: return n is HUD)
		ok(p.get_child_count() == 2 and hud.size() == 1 and hud[0].battle == p.get_child(0).get_node("Battle"), "%s: the map, then a HUD on its Battle" % s.name)
		p.free()
	for f in DirAccess.get_files_at("res://Dungeons"):  # a dungeon's portal opens a map or a screen too
		var d := load("res://Dungeons/" + f) as Dungeon
		ok(d != null and ResourceLoader.exists(d.scene) and not d.scene.ends_with("_play.tscn"), "%s: its scene exists" % f)
	for screen in ["res://Scenes/arena_setup.tscn", "res://Scenes/gamuts_tower.tscn"]:
		ok(not Play.is_map(screen), "%s is a screen, not a map" % screen)
	ok(Play.is_map(Play.MUSEUM), "the Museum is a map")
	Play.map = Play.MUSEUM


# What a wrapper's file name was is what stats and places still file under.
func test_keys() -> void:
	var p := Play.new()
	for pair in [["museum", "play"], ["bedlam", "bedlam_play"], ["astral_nexus", "astral_nexus_play"], ["arena", "arena_play"]]:
		p.played = "res://Scenes/%s.tscn" % pair[0]
		ok(Play.key_of(p) == pair[1], "%s files as %s" % pair)
	p.free()
