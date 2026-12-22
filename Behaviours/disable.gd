extends Behaviour

# Brainfog: a curse that, its save failed, switches off the caster's luck-rounded sqrt(rank impact) of the foe's skill slots, right to
# left (Unit.disable_order(): pillar skills first, as one slot), for the skill's turns; the foe adds the ranks of the skills in them to
# its save (save_bonus()). Was Skill.disables and Battle.fogged() (docs/plans/w82-cast-b1b.md).


# The slot groups of t's that caster's curse at rank impact ri would switch off.
static func fogged(caster: Unit, t: Unit, ri: int) -> Array[Array]:
	return t.disable_order().slice(0, caster.rounded(sqrt(ri)))


func disables() -> bool:
	return true


func foresees() -> bool:
	return false


func save_bonus(caster: Unit, t: Unit, ri: int) -> int:
	return fogged(caster, t, ri).reduce(func(sum: int, g: Array): return sum + t.slot_weight(g), 0)


# No contest of its own: it reads the slots at stake here, before the save (as the save's bonus does), for prevails().
func vies(c: Cast, _o: Dictionary) -> Check.Contest:
	c.bag[&"fog"] = fogged(c.caster, c.target, c.impact_rank())
	return null


func prevails(c: Cast, req: Array) -> void:
	var b := c.battle
	var r := c.caster.rank(c.skill)
	for g: Array in c.bag.get(&"fog", []):
		for s: Skill in g:
			c.target.disable(s, c.skill.lasts(r, c.caster) + int(req[3]) + (1 if c.target.faction == b.turn else 0), true, c.caster, c.skill)


func impact() -> StringName:
	return &"impactful"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "disables")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("disabling skills")
	p.key(&"curse")


func describe_as(c: Cast) -> String:
	var ri := c.impact_rank()
	var n := floori(sqrt(ri))
	var up := ceili(sqrt(ri))
	return "Failing, {r:%s} of its skill slots are %s, from the right%s; its pillar skills go first, all as one slot. Its save adds the ranks of the skills it would lose" \
			% [str(n) if n == up else "%d (%d while lucky)" % [n, up], Glossary.term(&"disabled", "disabled"), c.skill._lasting(c.rank, c.caster) if c.skill else ""]
