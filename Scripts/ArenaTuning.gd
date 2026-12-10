class_name ArenaTuning
extends Resource

# Numbers and pieces an Arena runs on (Tuning/arena.tres: Inspector). Guesses until tuned in play (F185).
@export var max_height := 6  # heights run 0..this
@export var hill_scale := 0.09  # noise frequency of the height map (lower: broader hills)
@export var hill_gain := 1.8  # stretches the noise (about +-0.5) over the height range; above 1 the hills reach 0 and max_height more often
@export var max_depth := 5  # a flood is never deeper than this
@export var clear := 5  # tiles round a side's anchor kept dry, bare and free of pieces
@export_range(0.1, 0.5, 0.01) var spread := 0.34  # how far from the middle sides stand, share of the map
@export var gap := 2  # tiles between combatants of a side's line
@export var pieces: Array[ArenaPiece] = []

static var _current: ArenaTuning


static func current() -> ArenaTuning:
	if _current == null:
		_current = load("res://Tuning/arena.tres")
	return _current


# Every modifier tag some piece answers to (for the setup screen's list).
func known_tags() -> Array[StringName]:
	var out: Array[StringName] = []
	for p in pieces:
		for t in p.tags:
			if t not in out:
				out.append(t)
	return out
