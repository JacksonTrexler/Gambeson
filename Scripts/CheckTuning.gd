class_name CheckTuning
extends Resource

# How hard a rung of Difficulty is to a unit that is frail against an effect's tags (Effect stat frail; Unit.check_bonus();
# Tuning/check.tres): edit it in the Inspector, or live in the Remote scene tree, no recompile. A guess until tuned in play (w30).
@export var rung_dc := 3  # DC less on a defensive check or save against a tagged effect, for each rung of frailty (about a ladder step at low ranks)

static var _tuning: CheckTuning


static func rung() -> int:
	if _tuning == null:
		_tuning = load("res://Tuning/check.tres")
	return _tuning.rung_dc
