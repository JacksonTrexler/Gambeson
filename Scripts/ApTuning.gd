class_name ApTuning
extends Resource

# The AP that isn't spent on acts: Con AP and the AP penalty path (Tuning/ap.tres; Unit.dock_ap(), Unit._pools()). Guesses until tuned in play.
# Con AP (Constitution AP: the Effect stat con_ap, 1 a rank) = rank x (con_flat + con_per_mod x its con mod, 0 up).
@export var con_flat := 1.0
@export var con_per_mod := 0.5
# Sprint (Behaviours/sprint.gd): the share of the dex AP it grants that comes off its next turn, through the AP penalty path (the user: "the same amount").
@export var sprint_debt := 1.0
# Con AP's own colour on the unit card (the user: "whiteish yellowish").
@export var con_color := Color("#f4eeb4")

static var _current: ApTuning


static func current() -> ApTuning:
	if _current == null:
		_current = load("res://Tuning/ap.tres")
	return _current
