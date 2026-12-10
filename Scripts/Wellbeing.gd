class_name Wellbeing
extends RefCounted

# A unit's wellbeing as a check bonus (the user, F184: "a units percieved HP, exhaustion, and debuff load ... details up to you on how that converts
# into a mod that can be used for hybrid checks"). One function, with knobs (Tuning/anxiety.tres): the HP it feels it has (Perception.felt(): a
# numbed or deceived unit's sense), what its exhaustion and the ranks of debuffs on it take. Add it to a hybrid check as a member (Anxiety).


# The share of its max HP u feels it has, 0 to 1.
static func felt_share(u: Unit) -> float:
	return clampf(float(Perception.felt(u, u.hp)) / maxf(float(u.max_hp), 1.0), 0.0, 1.0)


# The ranks of debuffs on u (effects that hurt it).
static func debuff_load(u: Unit) -> float:
	var n := 0.0
	for e: Effect in u.timed:
		if e.helps() < 0:
			n += float(u.timed[e].rank)
	return n


# u's wellbeing as a mod: + when it feels sound, - when hurt, worn out or afflicted.
static func mod(u: Unit) -> int:
	var t := AnxietyTuning.current()
	var m := t.hp_weight * (felt_share(u) - t.hp_ok) - t.tired_weight * u.exhaustion.total() - t.debuff_weight * debuff_load(u)
	return clampi(roundi(m), -t.well_cap, t.well_cap)
