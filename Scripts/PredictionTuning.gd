class_name PredictionTuning
extends Resource

# How many guesses a unit makes a turn (Prediction.budget(); Tuning/prediction.tres): edit in the Inspector.
# The user (F147): "units can only guess results of a given action (Move, attack, skill use etc) ceil(Wis mod, associated stat
# (str for str martial skills, dex for movement etc.) times per turn", players and AI alike. The formula is a guess (F148):
# max(least, ceil(wis mod x wis_weight + its associated stat's mod x stat_weight)).
@export var least := 1  # guesses of each kind a unit always has
@export var wis_weight := 0.5  # how much of its wis mod counts
@export var stat_weight := 0.5  # ...and of the mod of the stat the action runs on (the skill's, dex for a move)

static var _current: PredictionTuning


static func current() -> PredictionTuning:
	if _current == null:
		_current = load("res://Tuning/prediction.tres")
	return _current
