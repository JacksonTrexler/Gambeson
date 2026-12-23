class_name ArenaSetup
extends Resource

# An arena scenario as data (Arenas/*.tres; edit in the Inspector or on the Arena screen): who fights, on what ground. The generator
# (Arena.generate()) reads only this, so any scenario may build one and call it.
@export var name := "Arena"
@export var sides: Array[ArenaSide] = []
@export var modifiers: Array[StringName] = []  # tags: each places what SetPieces answer to it (a pond, a shrine, a Point of Interest, scattered brush)
@export var size := Vector2i(40, 30)
@export var seed := 0  # 0: a fresh arena each time
@export var flood_level := 0  # water fills every tile lower than this height (0: dry); depth = level - height


const DIRS: Array[String] = ["res://Arenas", "user://arenas"]  # presets: the game's, then the player's own


# A deep copy to edit without touching the preset.
func copy() -> ArenaSetup:
	var s: ArenaSetup = duplicate()
	s.sides = []
	for side in sides:
		s.sides.append(side.duplicate())
	s.modifiers = modifiers.duplicate()
	return s


# Its file name from its name: "Flooded Ruins" -> flooded_ruins.
func id() -> String:
	return Catalogue.id_of(name)


# Every preset (DIRS), by path. Shared by the Arena screen and the scenario builder.
static func presets() -> Dictionary:
	var out := {}
	for d in DIRS:
		if not DirAccess.dir_exists_absolute(d):
			continue
		for f in DirAccess.get_files_at(d):
			f = f.trim_suffix(".remap")
			if f.ends_with(".tres"):
				var r := load(d + "/" + f) as ArenaSetup
				if r:
					out[d + "/" + f] = r
	return out


# Saves it as a preset: into Arenas/ where the game's folders can be written (a run from the source), else the player's own
# (user://arenas). Returns the path, or "" (no name, or nowhere to write).
func save_preset() -> String:
	if id() == "":
		return ""
	var path := "res://Arenas/%s.tres" % id()
	if ResourceSaver.save(self, path) == OK:
		return path
	DirAccess.make_dir_recursive_absolute("user://arenas")
	path = "user://arenas/%s.tres" % id()
	return path if ResourceSaver.save(self, path) == OK else ""
