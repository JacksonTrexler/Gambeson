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


# The Terrain files (res://Terrain/*.tres) a scene's file names, read as text, not loaded: the ground its battle likely draws
# (GroundLayer.warm_first). A binary or missing scene names none.
static func terrains_in(scene_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var text := FileAccess.get_file_as_string(scene_path)
	if text.is_empty():
		return out
	var re := RegEx.create_from_string("res://Terrain/[A-Za-z0-9_]+\\.tres")
	for m in re.search_all(text):
		if not m.get_string() in out:
			out.append(m.get_string())
	return out


static func by_path(p: String) -> Scenario:
	for s in all():
		if s.path() == p:
			return s
	return null
