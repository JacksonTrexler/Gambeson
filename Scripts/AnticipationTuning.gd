class_name AnticipationTuning
extends Resource

# How far ahead and how wide a unit plans (Anticipation; Tuning/anticipation.tres): edit in the Inspector. All guesses (the user, F184:
# "If we need a cap int mod prediction depth, wis mod prediction breadth"; F200: the AI's path-check cap by wisdom and the stat).
@export_group("Depth: plies of foe replies weighed (int mod)")
@export var depth_base := 0.0  # plies at int mod 0 (a dull unit weighs no reply: it goes by its nature)
@export var depth_per_int := 1.0  # ...plus this a point of int mod
@export_range(0, 8) var depth_cap := 3  # the most plies, however sharp
@export_group("Breadth: candidate tiles priced (wis mod, move stat, foresight)")
@export var breadth_base := 3.0  # tiles it prices at wis mod 0 (the nearest ones)
@export var breadth_per_wis := 2.0  # ...plus this a point of wis mod
@export var breadth_per_guess := 1.0  # ...plus this for each move guess its stat adds (Prediction.scoped(MOVE): dex over wis, Trained Eye) and its foresight stat
@export_range(1, 8) var breadth_cap := 8  # the whole ring beside a target
@export_group("Replies")
@export var reply_weight := 0.15  # tiles of walking a point of HP it expects to take on a tile is worth, a ply ahead
@export var reply_discount := 0.6  # each ply further out counts this much of the last (the future is less sure)


static var _current: AnticipationTuning


static func current() -> AnticipationTuning:
	if _current == null:
		_current = load("res://Tuning/anticipation.tres")
	return _current
