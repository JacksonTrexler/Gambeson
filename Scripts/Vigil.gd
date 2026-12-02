class_name Vigil
extends RefCounted

# Rest Efficiency and Hypervigilance's price and perks, every number in one place (the user, F125/F128: parametize
# for easy tweaking). All guesses until tuned in play.

const REST_RUNG := 2.0  # recovery a resting turn x REST_RUNG ^ Rest Efficiency (+1 doubles, -1 halves, -2 a quarter)
const WARY_REST := -1.0  # Rest Efficiency a Wary unit loses (Unit.wary(): it rests half as well)
static var _tuning: RestTuning


# The resting numbers (Tuning/rest.tres), loaded once.
static func tuning() -> RestTuning:
	if _tuning == null:
		_tuning = load("res://Tuning/rest.tres")
	return _tuning


# The share of max HP a resting turn heals at con mod m, before Rest Efficiency (natural regeneration, small).
static func rest_hp(m: float) -> float:
	var t := tuning()
	return clampf(t.hp_base + t.hp_per_con * m, t.hp_min, t.hp_max)
const PROOF := 1.0  # hypervigilance at or above: it can't be ambushed, a hidden foe never gets the drop (Battle.ambushes())
const HOSTILE := 1.0  # hypervigilance at or above: it takes every unit not of its side for a foe, even one that would leave it be (Read.attitude())
const DISTRUST := 1.0  # hypervigilance at or above: it trusts no other unit, allies included: no orders, no party (Battle._trusts())


# The multiplier Rest Efficiency e puts on what a resting turn gives back.
static func rest_mult(e: float) -> float:
	return pow(REST_RUNG, e)
