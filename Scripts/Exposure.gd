class_name Exposure
extends RefCounted

# How exposed a tile is to a unit's foes: the one estimate the planner (Anticipation: replies over its plies) and the strategies
# (Strategy.price(): Turtle and Survive shun it, Blitz ignores it; F188 "units may need to calculate exposure of certain moves when
# following these strategies") both read. Exposure of a tile = how many foes could walk up and strike it by a given ply, and the
# blows they would deal (AI._blow(): each foe's best blow on u, as u reads it). No new map: it is the foes' reach and walk.


# The foes u reckons with: [cell, reach, walk, blow] for each it has located and reads as a foe that can still act. No depth gate here
# (Anticipation.foes() gates what a dull unit plans; a strategy asks of any unit it commands).
static func foes(b: Battle, u: Unit, reads: Dictionary[Unit, Read]) -> Array:
	var out := []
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


# What standing on `c` costs by ply `ply` (1: the foes' next turn) given `known` (foes()): {count: the foes that can walk and strike it
# by then, damage: their blows summed (uncapped: the caller caps at what it has left)}.
static func at(known: Array, c: Vector2i, ply := 1) -> Dictionary:
	var n := 0
	var hp := 0.0
	for f in known:
		if float(Command.tiles(f[0], c)) <= f[1] + f[2] * ply:
			n += 1
			hp += f[3]
	return {count = n, damage = hp}
