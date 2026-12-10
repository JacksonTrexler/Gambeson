class_name AnimTuning
extends Resource

# Unit animation numbers (Tuning/anim.tres): edit in the Inspector, no recompile. Guesses (F56).
@export var pace: Dictionary[StringName, float] = {&"wounded": 0.6, &"slowed": 0.6, &"hasted": 1.5, &"frightened": 1.5}  # how a unit fares (Unit.moods()) -> its animations' speed, multiplied


static var _current: AnimTuning


static func current() -> AnimTuning:
	if _current == null:
		_current = load("res://Tuning/anim.tres")
	return _current
