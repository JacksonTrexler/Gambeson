extends Behaviour

# Breathtaking: its holder's curses (skills tagged curse) that land on a foe - or deal it damage - give it a stack of Asphyxia,
# each 1% x rank of its max HP gone (Applied.scale), holding for (1 + rank) of its turns since the last, then falling a stack a
# turn. Its rank is rank impact, through its holder's modifiers. Humble's cut chokes too (Battle.cursed()).


func passive_moments(p: CastPlan, _rank: int) -> Array[StringName]:
	return [&"closing"] if p.foe and &"curse" in p.skill.tags else []


func passive_act(p: CastPlan, _moment: StringName, rank: int) -> void:
	if p.target.is_alive() and (not p.put.is_empty() or p.target.hp < p.before):
		cursed(p.battle, p.caster, rank, p.target)


func cursed(b: Battle, holder: Unit, rank: int, t: Unit) -> void:
	var k := holder_rank(holder, rank)
	var a: Unit.Applied
	if Battle.ASPHYXIA in t.timed:
		a = t.timed[Battle.ASPHYXIA]
		a.rank += 1
	else:
		a = t.afflict(Battle.ASPHYXIA, 1, 1)
	a.turns = 1 + k + (1 if t.faction == b.turn else 0)
	a.fades = true
	a.scale = maxf(a.scale, k)
	a.by = holder
	a.since = b.turns_begun
	t.refit()


func describe_as(c: Cast) -> String:
	var k := c.impact_rank()
	return "Breathless: its curses that land give a stack of Asphyxia: %s%% of max HP gone a stack, falling a stack a turn after %s turns" % [Skill.num(k), Skill.num(1.0 + k)]


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "effects")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("choking cursed foes")


func impact() -> StringName:
	return &""  # priced as the Effect stat it was (no rider impact)
