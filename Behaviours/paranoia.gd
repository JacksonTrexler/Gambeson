extends Behaviour

# Paranoia (a curse, Elmon): rank units within its range (rank + cha mod) - the one it is aimed at and up to
# rank - 1 more its caster picks among the foes it makes out there (none picked: the nearest) - become Wary
# (Effects/wary.tres: they can't be ambushed, and rest half as well) and Hypervigilant at its rank
# (Hypervigilance's effects, Skill.grants: + rank to Wary checks, and every hidden unit counts, friend or not)
# for rank turns. No roll. The skill's own effects land on the aimed one (Battle.cast()); apply() puts the
# same on the rest.


# The others it lands on: those picked, still alive, made out and in range, up to rank - 1; none picked, the nearest.
static func others(c: Cast) -> Array[Unit]:
	var b := c.battle
	var n := c.range_rank() - 1
	var out: Array[Unit] = []
	for o in c.picked:
		if out.size() < n and o != c.target and o not in out and _fits(b, c, o):
			out.append(o)
	if not out.is_empty() or n <= 0:
		return out
	var near: Array[Unit] = []
	for o: Unit in b.units.values():
		if o != c.target and _fits(b, c, o):
			near.append(o)
	near.sort_custom(func(x: Unit, y: Unit): return Command.tiles(x.cell, c.caster.cell) < Command.tiles(y.cell, c.caster.cell))
	return near.slice(0, n)


static func _fits(b: Battle, c: Cast, o: Unit) -> bool:
	return o.is_alive() and not Faction.friends(o.faction, c.caster.faction) and b.read(c.caster, o).located() \
			and b.in_reach(c.caster, c.skill, o)


func picks(c: Cast) -> int:
	return maxi(c.range_rank() - 1, 0)


func apply(c: Cast) -> void:
	var aimed := c.target
	var n := c.skill.lasts(c.rank, c.caster)
	for o in others(c):
		c.target = o
		for e in c.skill.effects + c.skill.grants.effects:
			c.put(e, n)
	c.target = aimed


func terms(t: SkillTerms) -> void:
	t.add(&"rank_range", "units")


func describe(rank: int) -> String:
	return describe_as(Cast.at(rank))


func describe_as(c: Cast) -> String:
	var n := c.range_rank()
	return "Lands on {r:%d} unit%s in range: the one it is aimed at and up to {r:%d} more you pick, else the nearest. Each is %s: it can't be ambushed and rests half as well, and it checks for hidden units of any side (false positives)" % [
			n, "" if n == 1 else "s", n - 1, Glossary.term(&"wary", "Wary")]
