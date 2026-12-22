class_name LibraryTuning
extends Resource

# The numbers the Library runs on (Library.gd, Builds.gd; Tuning/library.tres: edit in the Inspector). The user, 2026-12-22 (F286): "2 to unlock library
# in home area". How often Libranium drops is the Librarium's own Loot (Loot/libranium.tres `chance`, Dungeons/librarium.tres `prize`).
# Every number is a guess until tuned in play.
@export var locked := false  # whether the Library is sealed until `cost` Libranium are spent (the user, 2026-12-22 (F286): "library will be locked later but leave it open for now"); off: it stands open at level 1 at least
@export var cost := 2  # Libranium spent to unlock the Library, once (when `locked`)
@export var upgrades: Array[int] = [2]  # Libranium for each level past the first, in order (the user, 2026-12-22: "a precious metal used to enhance libraries"): [2] is one upgrade, to level 2; more entries, more levels
@export var sim_level := 2  # the Library level that opens the sim desk (F286: "once upgraded, run configurable battle simulations")
@export_group("Sims")  # the sim desk's limits (BuildSim.gd): its fights run a round a frame, so the screen stays live
@export var sim_seeds := 6  # fights a run makes, seeded 1 up (the desk's default; its steps go up to sim_seeds_max)
@export var sim_seeds_max := 20
@export var sim_side_max := 6  # most units a side fields
@export var sim_rounds := 30  # rounds before a fight is called (no win, the build's hit points left as they stand)
@export var sim_field := Vector2i(24, 14)  # the grass the sides meet on
@export var sim_gap := 8  # tiles between the sides' lines at the start
@export var sim_ms := 25000  # run time cap: a run stops here and reports the fights it finished
@export_group("Dust")  # "the standard skill UI, colour-shifted and dimmed to look older and dustier" (Scenes/UI/dust.gdshader, over the whole place)
@export var tint := Color(0.86, 0.74, 0.52)  # what it fades toward: old paper
@export_range(0.0, 1.0, 0.01) var fade := 0.55  # how far its colours go toward the tint (1: all of it, a grey-brown wash)
@export_range(0.0, 1.0, 0.01) var dim := 0.74  # its brightness left
@export_range(0.0, 0.3, 0.005) var grain := 0.05  # the dust: speckle strength

static var _current: LibraryTuning


static func current() -> LibraryTuning:
	if _current == null:
		_current = load("res://Tuning/library.tres")
	return _current
