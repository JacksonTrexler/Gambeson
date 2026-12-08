class_name PredictionTuning
extends Resource

# How many guesses a unit makes a turn (Prediction.pool(), scoped(); Tuning/prediction.tres): edit in the Inspector.
# The user (F148): "at +6 str +4 wis, unit can evaluate first 6 attack actions OR 2 attack actions and 4 move actions at +0 dex: the
# specific stat mod overage grants bonus estimates to scoped activities". A shared pool of wis mod x wis_weight (any kind), plus
# per kind max(0, its stat's mod - wis mod) x stat_weight spendable only on it, spent first. Weights are guesses.
@export var least := 1  # guesses a unit always has in all (the shared pool's floor)
@export var wis_weight := 1.0  # how much of its wis mod is the shared pool
@export var stat_weight := 1.0  # ...and of a stat mod's overage of wis is that kind's own (the skill's stat, dex for a move)

# w35: how blurry an estimate is, and how a predicted loss flashes (Prediction.spread(), flash(); all guesses, the user gave none).
@export var base_spread := 0.3  # how far off an estimate may be, either way, at wis mod 0 and within the budget (a share of it)
@export var wis_sharpen := 0.05  # ...less this per wis mod
@export var spread_floor := 0.05  # ...but never sharper than this
@export var over_spread := 0.15  # ...plus this for each guess made past the budget (players only: the AI has a hard cap)
@export var spread_max := 1.0  # the widest it gets (sureness 0)
@export var aware_wis := 1  # the wis mod that makes a unit self-aware (reads its own spread and its chance of success)
@export var flash_rate_sure := 6.0  # the predicted-loss flash's speed (radians a second) when sure...
@export var flash_rate_unsure := 2.0  # ...and when not at all
@export var flash_mute := 0.4  # its strength at no sureness (1 at full)
@export var flash_colour := Color(1.0, 1.0, 1.0)  # its colour when sure...
@export var flash_unsure_colour := Color(0.72, 0.72, 0.8)  # ...and greyed toward this as it is less sure


static var _current: PredictionTuning


static func current() -> PredictionTuning:
	if _current == null:
		_current = load("res://Tuning/prediction.tres")
	return _current
