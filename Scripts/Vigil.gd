class_name Vigil
extends RefCounted

# Rest Efficiency and Hypervigilance's price and perks, every number in one place (the user, F125/F128: parametize
# for easy tweaking). All guesses until tuned in play.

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


# The multiplier Rest Efficiency e puts on what a resting turn gives back.
static func rest_mult(e: float) -> float:
	return pow(tuning().rest_rung, e)
