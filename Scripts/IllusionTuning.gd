class_name IllusionTuning
extends Resource

# The numbers of illusions (Behaviours/illusion.gd, Battle.hollow() and lure_cost()) as one resource to tweak (Tuning/illusion.tres;
# IllusionTuning.current()): edit it in the Inspector, or live in the Remote scene tree. All guesses until tuned in play (w35).
@export var lure_cost := 2.0  # movement more a foe it fools pays for each tile it enters within a lure's reach (Blinthe's Beautiful Boy: "a high movement cost"; plain ground costs 1)
@export var lure_reach_offset := 1  # a lure's reach, in tiles, is its stat (the spell's rank) less this ("within rank - 1 tiles")

static var _current: IllusionTuning


static func current() -> IllusionTuning:
	if _current == null:
		_current = load("res://Tuning/illusion.tres")
	return _current
