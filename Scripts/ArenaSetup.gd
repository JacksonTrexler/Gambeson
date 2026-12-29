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
@export var ground: Locale  # ground painted by hand (L11): its rows are laid over the grass and its heights stand in for the noise's, a tile at a time; none: all generated


# A deep copy to edit without touching the preset.
func copy() -> ArenaSetup:
	var s: ArenaSetup = duplicate()
	s.sides = []
	for side in sides:
		s.sides.append(side.duplicate())
	s.modifiers = modifiers.duplicate()
	if ground:
		s.ground = ground.duplicate()
		s.ground.rows = ground.rows.duplicate()  # (packed arrays are shared by a duplicate)
		s.ground.heights = ground.heights.duplicate()
		s.ground.key = ground.key.duplicate()
	return s


# The ground a battle of this setup draws beyond the grass, as terrain resource paths: the hand-painted ground's key, what its modifiers' pieces lay
# (SetPieces.terrains_for) and the flood's (flood_level) (GroundLayer.warm_first, by Scenario.terrains_in).
func terrains() -> PackedStringArray:
	var out := PackedStringArray()
	var ts: Array = ground.key.values() if ground else []
	if flood_level > 0:
		ts.append(Battle.FLOOD)
	for t: Terrain in ts:
		if t and t.resource_path and not t.resource_path in out:
			out.append(t.resource_path)
	for p in SetPieces.current().terrains_for(modifiers):
		if not p in out:
			out.append(p)
	return out


# Its file name from its name: "Flooded Ruins" -> flooded_ruins.
func id() -> String:
	return Catalogue.id_of(name)


# Every preset by path: the game's, then the player's own (Content: user://content/arenas, and the older user://arenas). Shared by
# the Arena screen and the scenario builder.
static func presets() -> Dictionary:
	var out := {}
	for p in Content.all(&"arena"):
		var r := Content.load_path(p) as ArenaSetup
		if r:
			out[p] = r
	return out


# Saves it as a preset: into Arenas/ where the game's folders can be written (a run from the source), else the player's own
# (user://content/arenas). Returns the path, or "" (no name, or nowhere to write).
func save_preset() -> String:
	if id() == "":
		return ""
	var path := "res://Arenas/%s.tres" % id()
	if ResourceSaver.save(self, path) == OK:
		return path
	DirAccess.make_dir_recursive_absolute(Content.user_dir(&"arena"))
	path = "%s/%s.tres" % [Content.user_dir(&"arena"), id()]
	if ResourceSaver.save(self, path) != OK:
		return ""
	Content.drop_legacy(&"arena", id())
	return path
