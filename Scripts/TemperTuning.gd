class_name TemperTuning
extends Resource

# The numbers a temper (Bio.behaviour) runs on, as one resource to tweak (Tuning/temper.tres; Bio.tuning()): edit it in the
# Inspector, or live in the Remote scene tree while the game runs, no recompile. Bio.param() scales them by a temper's rank (F157: the
# numbers a behaviour is written with are its rank 1 default; a step is how much each rank above 1 moves one, the one shared path).
@export var steps: Dictionary[StringName, float] = {&"harm": 0.25, &"feed": -0.2, &"hunger": 0.25, &"grudge": 0.25, &"grudged": 0.25, &"grudges": 0.34, &"grow": 0.25, &"craven_hp": 0.1, &"craven_reach": 0.34, &"fell": 0.25, &"orders": 0.25, &"smitten": 0.25, &"want": 0.25, &"modifier": 0.25, &"cool_reactive": 0.25, &"cool_anxiety": 0.5}  # how much a rank above 1 moves each number: value = default * (1 + step * (rank - 1))
@export var flippant := 0.18  # the share of its max HP a flippant unit loses in a fight before it turns aggressive (Unit.temper())
@export var opportunist_start := 0.25  # boldness on its first turn (Bio.boldness()); 1 is an ordinary unit
@export var opportunist_grow := 0.15  # boldness gained per turn lived
@export var opportunist_risk := 3.0  # a dash for a likely kill is allowed while no more than floor(boldness x this) other foes can reach the tile
# What a behaviour adds to or takes from a number a system asks of every unit (Bio.modifier(bio, kind)): the sum over the tempers a bio holds,
# each scaled by its rank (steps.modifier). The user, 2026-12-08 (F161): "Behavior adds modifiers. Loyal being the highest bonus and defiant being
# the highest penalty." control: the chance a partner does as its keeper bids (Partners.control()). Guesses.
# w37 (the user, 2026-12-08: "Modest ... Insolent ... Arrogant ... Bleeding heart", and "over/under estimations have bearing on cost, outcome prediction"):
# the kinds `<what>_<relation>` are the share an estimate is skewed (Perception.skew(), the one hook), `what` power (a unit's stats, the damage
# it seems to deal), defense, wounds (its HP read as less), cost (the AP its own action seems to take), `relation` self, ally or foe of the one
# judging; `told_` ones are what a unit tells its reader (Sycophant). Rank-scaled like the rest. All guesses; no temper's row names code.
@export var modifiers: Dictionary = {
	&"control": {&"loyal": 0.25, &"compliant": 0.15, &"coordinated": 0.1, &"sycophant": 0.1, &"vindictive": -0.1, &"opportunistic": -0.1, &"flippant": -0.1, &"defiant": -0.3},
	&"cost_self": {&"modest": 0.2},
	&"power_ally": {&"insolent": -0.15},
	&"power_foe": {&"insolent": -0.15},
	&"defense_ally": {&"insolent": -0.15},
	&"defense_foe": {&"insolent": -0.15},
	&"power_self": {&"arrogant": 0.15},
	&"wounds_ally": {&"bleeding_heart": 0.25},
	&"told_power_ally": {&"sycophant": 0.25},
	&"told_power_foe": {&"sycophant": -0.25},
	# Disposition.lean() (the user, 2026-12-28: spiteful, fanatic, pious): lean_<group> on any target, spite_<group> on a foe it dislikes; a group
	# is what a skill is (Disposition.groups(): divine, hinder, blow, support, escape). faith: HP-worth added to a prayer (AI._radiate()). Guesses.
	&"lean_divine": {&"pious": 1.0, &"fanatic": 0.5},
	&"faith": {&"pious": 2.0, &"fanatic": 1.0},
	&"spite_hinder": {&"spiteful": 1.0, &"vindictive": 0.25},
	&"spite_blow": {&"spiteful": -0.3, &"fanatic": 0.5},
	&"lean_blow": {&"spiteful": -0.2},
}
# What a behaviour gives a unit at advantage on a kind of check (Bio.edge(u, kind)): Defiant, on trickery (Battle.doubt()). The user (F161): "Defiant behaving units get advantage on trickery checks".
@export var edges: Dictionary = {&"defiant": [&"trickery"]}
