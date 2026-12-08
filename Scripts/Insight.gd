class_name Insight
extends RefCounted

# The one reading of "a stat that stands over a unit's wisdom" (the user, F148, for guesses: "the specific stat mod overage grants bonus
# estimates to scoped activities"; 2026-12-08, for evaluation: "units with middling wis but otherwise a good stat can still evaluate other
# units on that stat: fighters can size up other fighters etc: stats themselves make up for poor wis at a 2:1 ratio for evaluation
# abilities", and Trained Eye: "1:1 ratio when using stat instead of wis for evaluation purposes, for mod up to rank before back to 2:1").
# Prediction.scoped() counts the overage whole (1:1, x its stat_weight); Judgement judges a stat by the wisdom it lends (bonus()).
# docs/plans/w36-evaluation.md.


# How many mods u's `stat` stands over its wisdom's (a wis mod under 0 counts as 0: an average stat is no overage over a poor wisdom;
# only a good one is). 0 if it doesn't.
static func over(u: Unit, stat: StringName) -> int:
	return maxi(0, u.mod(stat) - maxi(0, u.mod(&"wisdom")))


# The score points u's `stat` adds to its wisdom when it judges by that stat: 2:1 (half the overage in mods is half a mod of wisdom, so
# one score point a mod over, as each mod is two scores), except the first `trained_eye` mods, which count 1:1 (two score points a mod).
static func bonus(u: Unit, stat: StringName) -> float:
	var o := over(u, stat)
	return float(o + mini(o, maxi(0, roundi(u.stat(&"trained_eye")))))
