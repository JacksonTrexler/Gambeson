class_name ForecastTuning
extends Resource

# How well a viewer reads the dex dodge in a hit forecast (Battle.dodge_stakes(); Tuning/forecast.tres): edit in the Inspector.
# Guesses until tuned in play (the user, F135: a poor judge's forecast ignores or blurs it).
@export var read_floor := 0.0  # share of the dodge a viewer with no judgement (Perception.judge) still reads
@export var read_curve := 1.0  # judgement share ^ this: above 1 only a sharp judge reads it, below 1 most do

static var _current: ForecastTuning


static func current() -> ForecastTuning:
	if _current == null:
		_current = load("res://Tuning/forecast.tres")
	return _current
