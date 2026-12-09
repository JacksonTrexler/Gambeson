class_name MoveTuning
extends Resource

# What walking costs in AP (Tuning/move.tres; Unit.move_left(), Unit.walked()): there is no base movement allowance, every step is paid
# for in AP. The user, 2026-12-08: "would it be possible / difficult to phase out base movement as a concept? instead dex AP should be more
# efficient for movement than base AP". Guesses until tuned in play.
# AP a point of movement costs, by the pool paying it (AP.only: &"move" is dex AP, &"" the shared base AP). A pool with no entry can't
# pay for walking (wis AP: &"skill"); cheaper pools pay first. Con AP (&"con") walks only for a unit whose movement_ap stat names it (Endurance Runner; Unit._walks()).
@export var efficiency: Dictionary[StringName, float] = {&"move": 1.0, &"": 1.5, &"con": 1.25}
@export var pace_norm := 5.0  # the `movement` stat (pace) that walks at the pools' own efficiency: a stat of 10 halves each step's AP, 2.5 doubles it, 0 can't walk (Haste, Soaked, Floaty act on it)

static var _current: MoveTuning


static func current() -> MoveTuning:
	if _current == null:
		_current = load("res://Tuning/move.tres")
	return _current
