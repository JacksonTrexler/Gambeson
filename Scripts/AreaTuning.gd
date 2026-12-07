class_name AreaTuning
extends Resource

# How big an area skill's blast is and what an Evade costs (Blast.size(), Evasion; Tuning/area.tres): edit it in the Inspector,
# or live in the Remote scene tree, no recompile. All guesses until tuned in play (w30: parametize everything).
@export var blast_base := 1.0  # the size at rank 1 (and the least)
@export var blast_curve := 1.0  # x the natural log of the rank, added: size 1 + log(rank), widening ever more slowly
@export var evade_per_tile := 1  # rungs harder for each tile an Evade must travel (Evasion.per_tile's default)

@export var ally_cost := 1.0  # what an AI weighs an ally it would catch in a blast against a foe it would (AI._spill(): a foe is +1)
@export var neutral_cost := 1.0  # and one that leaves it be (Read.attitude(): ignore - the Olent): caught, it turns on the caster, so it counts as a loss, not a bystander

static var _current: AreaTuning


static func current() -> AreaTuning:
	if _current == null:
		_current = load("res://Tuning/area.tres")
	return _current
