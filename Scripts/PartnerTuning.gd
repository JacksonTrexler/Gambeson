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
@export var devote_gain := 1.0  # Loyal is earned over time (the user, F187: "coveted and non-trivial"): each of its side's turns a kept unit whose keeper is trusted (trusts(): bond and partner skills) gains this devotion...
@export var devote_loss := 2.0  # ...and loses this when not (a friendly blow drops the bond: respect is lost faster than it is won)
@export var devote_at := 8.0  # at this much devotion it is Loyal (Unit.devoted: the AI's loyal follow, tempered(loyal))...
@export var devote_keep := 4.0  # ...and stays so until it falls to this
@export var bond_free := 1  # Bond (the tag: worn gear and skills that carry it, by rank; F221): a pet can reach this loyalty rank with none (each takes devote_at rapport)...
@export var bond_per_rank := 1.0  # ...and one more for each this much of its keeper and its own Bond
@export var bond_weight := 0.5  # a loyalty rank above the first adds this to how much loyalty counts for (its temper's control bonus x(1 + this per rank above 1), a loyal healer's PARTY regard)
@export var bond_check := 1.0  # each point of Bond adds this to the pair's defensive wisdom checks, and to perceiving what passes between them
@export var respect_gain := 1.0  # Bond a keeper and its pet earn (Mutual Respect, up to its rank) each time both follow their own planner's pick (Partners.respect, Suggestion) in a side's turn
@export var turns := 1  # how long it goes its own way (Disturbed, its own turns)

static var _current: PartnerTuning


static func current() -> PartnerTuning:
	if _current == null:
		_current = load("res://Tuning/partner.tres")
	return _current
