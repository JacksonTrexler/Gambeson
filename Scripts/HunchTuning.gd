class_name HunchTuning
extends Resource

# Hunches (Hunch.gd: what a unit makes of a situational skill now) and orders it doubts (Command.convince()); Tuning/hunch.tres: edit in the
# Inspector, or live in the Remote tree. The user, 2026-12-28 (smarts decide how consistently units judge their skills; trust decides how far
# a commanded unit follows). All guesses until tuned in play.

@export_group("Reading the moment")
@export var right := 0.7  # odds of reading a moment right at int and wis mod 0 (Hunch.odds())
@export var per_mod := 0.07  # more a point of int and wis mod (summed), less a point below 0
@export var least := 0.35  # the worst odds: a dense unit still knows its kit more often than not... nearly
@export var most := 0.97  # the best: even the sharpest misreads now and then
@export var imagined := 0.25  # a dense unit (int mod < 0) that misreads a moment with nothing in it sees an opening or a trap this often

@export_group("What a moment is worth")  # Hunch.moment(): the payoff of each kind, in one scale (a point of hit or damage is 1)
@export var point := 1.0  # a point of hit, damage, turns, bonus, guard or a wound to clear
@export var edge := 3.0  # advantage (disadvantage: the same, below 0)
@export var strength := 4.0  # a contingency's strength (0.5: half again)
@export var bane := 4.0  # the target carries the skill's bane
@export var rebate := 3.0  # all of its price back (a share: less)

@export_group("Orders it doubts")  # Command.convince()
@export var dc := 10  # the leader's convincing (d20 + Command rank + trust) must meet this plus the unit's wis mod...
@export var sure := 2  # ...plus this when the unit reads its skills sharply (Hunch.odds() at most - 0.1 or better)
@export var companion := 3  # trust a keeper and its pet have in each other (Command.trust())
@export var party := 1  # trust a party member has in its leader
@export var devoted := 1  # trust a devoted unit has
@export var leap := 2  # what an order toward a death it believes in takes off its check to go ahead (CertainDeath.ordered()), before its trust
@export var temper := 4.0  # trust from a temper's control modifier (Bio.modifier control: loyal 0.25 -> +1, defiant -0.3 -> -1), times this


static var _current: HunchTuning


static func current() -> HunchTuning:
	if _current == null:
		_current = load("res://Tuning/hunch.tres")
	return _current
