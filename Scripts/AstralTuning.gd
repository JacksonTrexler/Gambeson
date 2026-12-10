class_name AstralTuning
extends Resource

# The Nexus's numbers (Tuning/astral.tres): edit in the Inspector, no recompile. Guesses (F84, F105).
@export var spacing := 6  # tiles at least between two generators (either axis), and from the landing (AstralNexus, Starnest)
@export var horde := Vector2i(3, 5)  # starmen, least to most, at difficulty 1: x difficulty
@export var rare := 0.04  # chance the nest has a neutral Astral Princess
@export var rare_horde := 1.75  # ...and this much more of a horde


static var _current: AstralTuning


static func current() -> AstralTuning:
	if _current == null:
		_current = load("res://Tuning/astral.tres")
	return _current
