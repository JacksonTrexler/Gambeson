class_name Scenario
extends Resource

# A way to play, as the start screen lists it (Entry): a name, what it opens (a full scene, or a map the Play scene wraps in a battle and
# the HUD, or an ArenaSetup played on the generated arena), an icon and a line saying what wins it. Data first: Scenarios/<id>.tres, and the
# player's in user://content/scenarios/ (Content kind scenario). `rank` fixes the order (the game's first, then a player's by name).
const ARENA_MAP := "res://Scenes/arena.tscn"

@export var name := ""
@export_file("*.tscn") var scene := ""  # a full scene (a screen, or a map Play.go wraps); empty with `arena`: the generated arena
@export var arena: ArenaSetup  # a battle on the generated ground (Arena.chosen); needs no scene
@export var icon: Texture2D
@export var objective := ""  # what wins it, in a few goal words ("Defeat every foe"), never an instruction
@export var marks: Array[Vector2i] = []  # objective cells of its map, drawn as marks; they carry no rule yet (forges D3: win and loss)
@export var rank := 0  # list order, low first; ties by name


# What the start screen opens.
func path() -> String:
	return scene if scene else ARENA_MAP


# Ready to open: an arena scenario hands its setup to the next Arena.
func prepare() -> void:
	if arena and not scene:
		Arena.chosen = arena


# Every scenario in list order: the game's by rank, the player's after by rank (Content.all keeps file order within each).
static func all() -> Array[Scenario]:
	var out: Array[Scenario] = []
	for p in Content.all(&"scenario"):
		var s := Content.load_path(p) as Scenario
		if s and s.name:
			out.append(s)
	out.sort_custom(func(a: Scenario, b: Scenario) -> bool:
		var pa := Content.is_player(a)
		var pb := Content.is_player(b)
		if pa != pb:
			return pb
		return a.rank < b.rank or (a.rank == b.rank and a.name < b.name))
	return out


# The ground a way to play likely draws (GroundLayer.warm_first), as Terrain paths, in the order it will want them. The one entry point: a Scenario
# (its scene's, then its arena's), a scene path or an ArenaSetup (ArenaSetup.terrains(): painted ground, modifier pieces, the flood). A scene is read from
# its dependency list (ResourceLoader.get_dependencies: text or binary, exported or not, nothing loaded): the Terrain files its tile set and locales
# name, then those its scripts name in their source (what they lay at run time, Starnest's, the Incursion's), except Battle.gd's (every battle's).
static func terrains_in(what: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	var found: Array = []
	if what is Scenario:
		found.append_array(terrains_in(what.path()))
		if what.arena:
			found.append_array(terrains_in(what.arena))
	elif what is ArenaSetup:
		found.append_array(what.terrains())
	elif what is String and what != "" and what != ARENA_MAP:
		var scripts: Array[String] = []
		for d in ResourceLoader.get_dependencies(what):
			var p := d.get_slice("::", d.get_slice_count("::") - 1)  # ("uid::type::path" or the path)
			if p.begins_with(TERRAIN_DIR) and p.ends_with(".tres"):
				found.append(p)
			elif p.ends_with(".gd") and p != BATTLE_SCRIPT:
				scripts.append(p)
		for p in scripts:
			found.append_array(_named_in(p))
	for t in found:
		if not t in out:
			out.append(t)
	return out


const TERRAIN_DIR := "res://Terrain/"
const BATTLE_SCRIPT := "res://Scripts/Battle.gd"  # (names the layers every battle may lay: flood, fog, star panes; no reason to warm them first)
static var _named := {}  # script path -> the Terrain files its source names (read once)


static func _named_in(script_path: String) -> PackedStringArray:
	if not _named.has(script_path):
		var names := PackedStringArray()
		for m in RegEx.create_from_string("res://Terrain/[A-Za-z0-9_]+\\.tres").search_all(FileAccess.get_file_as_string(script_path)):
			if not m.get_string() in names:
				names.append(m.get_string())
		_named[script_path] = names
	return _named[script_path]


static func by_path(p: String) -> Scenario:
	for s in all():
		if s.path() == p:
			return s
	return null
