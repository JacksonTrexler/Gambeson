class_name PartnerTuning
extends Resource

# How well a Ranger's partner does as it is bid (Partners.control(); Tuning/partner.tres: edit in the Inspector). The user, 2026-12-07:
# "Ranger partners: powerful summons that often have greater power than their owner ... maintaining good relations / high control is of
# importance here." A kept unit (Unit.keeper) stronger than its keeper is a partner; each side turn it may go its own way (Disturbed).
# All guesses until tuned in play.
@export var over := 1.0  # a kept unit is a partner once its strength is this x its keeper's (a Rabbit never is)
@export var base := 0.7  # the chance a partner does as it's bid, at no bond and a keeper of no wisdom mod, at the keeper's strength
@export var per_rung := 0.1  # ...each rung of their bond (Bonds.mod(): -3..3) adds or takes this
@export var per_mod := 0.04  # ...each point of the keeper's wisdom mod (or whatever Command.stat_for() commands it by) adds this
@export var per_over := 0.3  # ...each whole multiple of the keeper's strength that it outstrips it by takes this (twice as strong: -0.3)
@export var least := 0.1  # it never obeys less often than this
@export var most := 0.97  # ...nor more often
@export var start_bond := 50.0  # the bond a general and its partner start with (Squad.explode(): two rungs, a trained pair)
@export var trust_rung := 1  # a temper's bonus to control (loyal, compliant...: Bio.modifier() above 0) is earned, not given (the user, F187: loyalty "coveted and non-trivial"): it counts only at this bond rung or better...
@export var trust_stat := &"coordinates"  # ...and with the keeper's rank in this stat (the Ranger's partner skills: Field Training), at least...
@export var trust_rank := 2.0  # ...this; its penalties (defiant) always count. 0 here and trust_rung -3: a temper's bonus is free
@export var turns := 1  # how long it goes its own way (Disturbed, its own turns)

static var _current: PartnerTuning


static func current() -> PartnerTuning:
	if _current == null:
		_current = load("res://Tuning/partner.tres")
	return _current
