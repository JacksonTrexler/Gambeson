extends Behaviour

# Peel (passive): coming to an engaged ally's aid. With an ally within rank + wis mod tiles of where it
# steps from, and a foe it can place within rank tiles of that ally, each step bringing it closer to
# that foe costs half the tiles it closes less - at most half the step - for rank steps a turn
# (Unit.tally). Battle.walk() asks it of each step, so the HUD's reach and costs show it. Its reach (the
# ally's and the foe's) is rank range and its wis mod stat range; its steps a turn are rank impact.


func step_cost(b: Battle, holder: Unit, rank: int, from: Vector2i, to: Vector2i, cost: float, bag: Dictionary) -> float:
	var m := mods_on(holder)  # its modifiers: rank and wis mod are both reach, rank also the steps
	if cost <= 0.0 or bag.get(&"peel", 0) + holder.tally.get(&"peel", 0) >= m.irank(rank, &"rank_impact"):
		return cost
	var near := m.rank(rank, &"rank_range") + m.stat(holder.mod(&"wisdom"), &"stat_range")
	var aid := m.rank(rank, &"rank_range")  # how far the foe may be from that ally
	var best := 0.0
	for a: Unit in b.units_in(from, near, func(a: Unit): return a != holder and a.hp > 0 and Faction.friends(a.faction, holder.faction), true):
		for e: Unit in b.units_in(a.cell, aid, func(e: Unit): return e.is_alive() and not Faction.friends(e.faction, holder.faction), true):
			var closer := Vector2(from).distance_to(Vector2(e.cell)) - Vector2(to).distance_to(Vector2(e.cell))
			if closer / 2.0 > best and b.read(holder, e).located():
				best = closer / 2.0
	if best <= 0.0:
		return cost
	bag[&"peel"] = bag.get(&"peel", 0) + 1
	return cost - minf(best, cost / 2.0)


# Its terms: reach by rank and wis mod (both range), the steps a turn by rank (impact); a tame effect.
func terms(t: SkillTerms) -> void:
	t.add(&"rank_range", "ally reach")
	t.add(&"stat_range", "ally reach")
	t.add(&"rank_impact", "steps a turn")
	t.impact = &"tame"



func describe_as(c: Cast) -> String:
	var steps := c.impact_rank()
	return "With an ally within {r:%d} + %s tiles, and a foe within {r:%d} tiles of that ally: each step toward that foe costs half the tiles it closes less, at most half the step, for {r:%d} step%s a turn" % [
			c.range_rank(), c.mod_text(&"wisdom", &"stat_range"), c.range_rank(), steps, Prep.s(steps)]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("rushing to an engaged ally's aid")
