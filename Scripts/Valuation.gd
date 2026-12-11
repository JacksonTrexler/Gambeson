class_name Valuation
extends RefCounted

# What a unit counts a change worth in its own planning (the user, F248: "units should be able to price anxiety and other usually negative effects as
# beneficial or neutral depending on context"; docs/plans/w48-valuation.md). An effect of stat `values` tagged `what` says "this unit values `what` at
# amount, HP a point" (times its rank, per_rank), in place of the default the planner would use: Torment prices unease up, Resolute at 0. The
# effects that name `what` are summed; none, the default. A skill, passive, status or item can carry one, so a rule that prices a change asks here
# rather than for its own flag (Doom.foresee, Dread.foresee).


# Whether any of u's effects values `what`.
static func has(u: Unit, what: StringName) -> bool:
	return u != null and u.lends(&"values") and not _found(u, what).is_empty()


# u's price per point of `what` (HP; below 0 a cost), or `default` where nothing it carries values it.
static func price(u: Unit, what: StringName, default: float) -> float:
	if u == null or not u.lends(&"values"):
		return default
	var found := _found(u, what)
	if found.is_empty():
		return default
	var sum := 0.0
	for w: float in found:
		sum += w
	return sum


static func _found(u: Unit, what: StringName) -> Array[float]:
	var out: Array[float] = []
	var t := Tags.expand([what] as Array[StringName])
	for pair in u._effects(null):
		var e: Effect = pair[0]
		if e.stat == "values" and e.tags.any(func(x): return x in t):
			out.append(e.amount * (pair[1] if e.per_rank else 1) * pair[2])
	return out
