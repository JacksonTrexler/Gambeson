class_name PredictionTuning
extends Resource

# How many guesses a unit makes a turn (Prediction.pool(), scoped(); Tuning/prediction.tres): edit in the Inspector.
# The user (F148): "at +6 str +4 wis, unit can evaluate first 6 attack actions OR 2 attack actions and 4 move actions at +0 dex: the
# specific stat mod overage grants bonus estimates to scoped activities". A shared pool of wis mod x wis_weight (any kind), plus
# per kind max(0, its stat's mod - wis mod) x stat_weight spendable only on it, spent first. Weights are guesses.
@export var least := 1  # guesses a unit always has in all (the shared pool's floor)
@export var wis_weight := 1.0  # how much of its wis mod is the shared pool
@export var stat_weight := 1.0  # ...and of a stat mod's overage of wis is that kind's own (the skill's stat, dex for a move)


static var _current: PredictionTuning


static func current() -> PredictionTuning:
	if _current == null:
		_current = load("res://Tuning/prediction.tres")
	return _current
