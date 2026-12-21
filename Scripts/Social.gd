class_name Social
extends RefCounted

# How a unit weighs its behaviours by who it is (the user, 2026-12-10; Tuning/social.tres, docs/plans/w39-social-weights.md). One shared factor
# on a temper's weight: its tags (SocialTuning.tags: pro_social, anti_social, heroic) against the unit's emotional intelligence (cha and wis mods)
# and, for heroics, its read of the odds (int, through the Anticipation planner). Called wherever a temper's number becomes a weight (AI, Partners).


# Mean mod of the emotional-intelligence stats.
static func eq(u: Unit) -> float:
	var t := SocialTuning.current()
	if t.members.is_empty():
		return 0.0
	var sum := 0.0
	for s in t.members:
		sum += u.mod(s)
	return sum / t.members.size()


static func tagged(temper: StringName, tag: StringName) -> bool:
	return tag in SocialTuning.current().tags.get(temper, [])


# The factor on temper's weights for u: pro-social ones follow emotional intelligence, anti-social ones oppose it. 1 for an untagged temper.
static func factor(u: Unit, temper: StringName) -> float:
	var t := SocialTuning.current()
	var f := 1.0
	if tagged(temper, &"pro_social"):
		f *= clampf(1.0 + t.pro_per_mod * eq(u), t.least, t.most)
	if tagged(temper, &"anti_social"):
		f *= clampf(1.0 - t.anti_per_mod * eq(u), t.least, t.most)
		if u.has_tag(&"psychopathic"):
			f *= TemperamentTuning.current().anti_social_x  # (Temperament)
	return f


# v, a weight of `temper`, as u weighs it: by its emotional intelligence (factor()), and a pro-social one (a good behaviour) shrinks with its
# unease too (Anxiety.damp: F184, F210) and grows with its Resolve (Resolve.boost: its mirror). The one hook for every temper's number (AI, Partners, Bio.modifier()).
static func weigh(u: Unit, temper: StringName, v: float) -> float:
	if u == null:
		return v
	v *= factor(u, temper)
	if tagged(temper, &"reactive") and u.tempered(&"cool"):  # a Cool unit is slower to put out fires (F252)
		var t := SocialTuning.current()
		v *= maxf(1.0 - Bio.param(u.bio, &"cool", &"cool_reactive", t.cool_reactive), t.cool_least)
	return Anxiety.damp(u, v) * Resolve.boost(u) if tagged(temper, &"pro_social") else v


# How well u expects things to go where it stands (0..1, its planner's read: Anticipation.danger()); 1 for a unit that plans nothing.
static func success(u: Unit, known: Array) -> float:
	return 1.0 - Anticipation.danger(u, u.cell, known)


# The share of a heroic weight u keeps given its predicted success: all of it at int mod 0 or less (a dull unit follows its nature) or while the
# odds are fair; less the worse they are and the better it reads them.
static func heroics(u: Unit, success_: float) -> float:
	var t := SocialTuning.current()
	if success_ >= t.hopeless_below or u.mod(&"intelligence") <= 0:
		return 1.0
	var despair := 1.0 - success_ / maxf(t.hopeless_below, 0.0001)
	return 1.0 - minf(t.damp_per_int * u.mod(&"intelligence") * despair, t.damp_most)
