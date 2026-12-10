class_name Anticipation
extends RefCounted

# How much of the fight a unit plans (the user, F184: "just look at how many moves can be predicted ahead in chess ... If we need a cap
# int mod prediction depth, wis mod prediction breadth"; F200). A planner: depth is how many plies of its foes' replies it weighs when it
# picks a tile (int mod), breadth how many candidate tiles it prices (wis mod, and the move guesses its stat and foresight add:
# Prediction.scoped(), so Trained Eye and Trailblazer carry over). A unit with neither goes by its nature (behaviours, temper, feelings:
# AI._approach() prices the nearest tiles and no replies). Numbers: Tuning/anticipation.tres. docs/plans/w38-anticipation.md.


# Plies of replies u weighs: its int mod, 0 to the cap.
static func depth(u: Unit) -> int:
	var t := AnticipationTuning.current()
	return clampi(floori(t.depth_base + t.depth_per_int * u.mod(&"intelligence") + 0.0001), 0, t.depth_cap)


# Candidate tiles u prices: its wis mod and its move guesses, 1 to the cap.
static func breadth(u: Unit) -> int:
	var t := AnticipationTuning.current()
	var n := t.breadth_base + t.breadth_per_wis * maxi(0, u.mod(&"wisdom")) + t.breadth_per_guess * (Prediction.scoped(u, Prediction.MOVE) + maxi(0, roundi(u.stat(&"foresight"))))
	return clampi(floori(n + 0.0001), 1, t.breadth_cap)


# The nearest `breadth(u)` of the tiles `cells` (nearest u first; the list's order breaks ties).
static func shortlist(u: Unit, cells: Array[Vector2i]) -> Array[Vector2i]:
	var n := breadth(u)
	if cells.size() <= n:
		return cells
	var ranked := cells.duplicate()
	ranked.sort_custom(func(a: Vector2i, b: Vector2i): return Vector2(u.cell).distance_squared_to(Vector2(a)) < Vector2(u.cell).distance_squared_to(Vector2(b)))
	var out: Array[Vector2i] = []
	out.assign(ranked.slice(0, n))
	return out


# The foes u weighs replies from: [cell, reach, walk, blow] for each it has located and reads as a foe (AI._blow(): its best blow on u).
static func foes(b: Battle, u: Unit, reads: Dictionary[Unit, Read]) -> Array:
	var out := []
	if depth(u) <= 0:
		return out
	for t: Unit in reads:
		var r: Read = reads[t]
		if not t.is_alive() or not r.located() or not AI._foe(u, r) or t.stopped():
			continue
		var reach := AI.MELEE
		for s: Skill in r.skills:
			if s.hostile and s.attacks():
				reach = maxf(reach, b.skill_reach(t, s))
		out.append([r.cell, reach, maxf(t.walk_range(), 1.0), AI._blow(b, u, r, t)])
	return out


# What ending a walk at c is expected to cost u over its next depth(u) plies, in tiles of walking (`foes()` read once): each ply k the foes
# that can walk and strike c by then deal their blows (k = 1: their next turn), each ply counting reply_discount of the last, none past
# what u has left. 0 for a unit that plans no replies.
static func replies(u: Unit, c: Vector2i, known: Array) -> float:
	return _cost(u, c, known)[0] * AnticipationTuning.current().reply_weight


# How badly it could go for u at c, 0 to 1: the replies' cost (replies() before its weight) as a share of what u could lose in all its plies. 0 for a unit
# that plans no replies (Social.success).
static func danger(u: Unit, c: Vector2i, known: Array) -> float:
	var r := _cost(u, c, known)
	return clampf(r[0] / (maxf(float(u.hp), 1.0) * r[1]), 0.0, 1.0) if r[1] > 0.0 else 0.0


# [the discounted blows taken over the plies (HP), the sum of the plies' weights (what a full HP at every ply would weigh)]
static func _cost(u: Unit, c: Vector2i, known: Array) -> Array:
	var t := AnticipationTuning.current()
	var cost := 0.0
	var weight := 1.0
	var total := 0.0
	for k in range(1, depth(u) + 1):
		var hp := 0.0
		for f in known:
			if float(Command.tiles(f[0], c)) <= f[1] + f[2] * k:
				hp += f[3]
		cost += weight * minf(hp, float(u.hp))
		total += weight
		weight *= t.reply_discount
	return [cost, total]
