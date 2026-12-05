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


const AMBUSH := 1.5  # the AI's price (Behaviour.foresee() `worth`), in HP, of an ally's ambush on a foe it makes Wary (an ambush is at advantage)
const FALSE_POSITIVE := 0.5  # what Hypervigilance is worth on a foe with a hidden unit that is no enemy of its own in its sight (a neutral, an allied side's): the Wary check keeps passing on it after Paranoia lapses, resting half as well and cutting off ambushes; a guess
const SPITE := 1.0  # what each foe past the aimed one adds, as Skill-with-effects on a foe does in AI.score(): they rest half as well


# For the AI: each foe it lands on that an ally of the caster's would ambush now (Battle.ambushes()) is an ambush lost, AMBUSH each; the
# aimed foe's own SPITE is score()'s, the others' added here (a Wary one already: nothing).
func foresee(c: Cast) -> Dictionary:
	if not c.foe:
		return {}
	var b := c.battle
	var hit: Array[Unit] = [c.target]
	hit.append_array(others(c))
	var worth := 0.0
	var lost := 0
	for u: Unit in hit:
		if u.wary() or u.vigilant(Vigil.tuning().proof):
			continue
		worth += SPITE if u != c.target else 0.0
		worth += FALSE_POSITIVE if u.stat(&"hypervigilance") <= 0.0 and _false_positive(b, u) else 0.0
		for a: Unit in b.units.values():
			if a != u and a.is_alive() and Faction.friends(a.faction, c.caster.faction) and b.ambushes(a, u):
				worth -= AMBUSH
				lost += 1
	return {notes = ["Costs %d ambush%s" % [lost, "" if lost == 1 else "es"]] as Array[String] if lost > 0 else [] as Array[String], riders = 0.0, worth = worth}


# Whether u would take a hidden unit that is no foe of its own for a threat (Battle._wary_check(), hypervigilance): one in its perception range, not of its own side (no concealment from it).
static func _false_positive(b: Battle, u: Unit) -> bool:
	var reach := b.perception_range(u)
	for t: Unit in b.units.values():
		if t != u and t.is_alive() and (reach < 0.0 or Command.tiles(u.cell, t.cell) <= reach) and (Faction.friends(t.faction, u.faction) or (t.faction and t.faction.neutral)) \
				and b._hidden_from(u, t) > 0:
			return true
	return false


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
	return "Lands on {r:%d} unit%s in range, sure to land: the one it is aimed at and up to {r:%d} more foes you pick, else the nearest. Each takes all of the above" % [
			n, "" if n == 1 else "s", n - 1]
