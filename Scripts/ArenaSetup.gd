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


# A deep copy to edit without touching the preset.
func copy() -> ArenaSetup:
	var s: ArenaSetup = duplicate()
	s.sides = []
	for side in sides:
		s.sides.append(side.duplicate())
	s.modifiers = modifiers.duplicate()
	return s
