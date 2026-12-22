extends Behaviour

# Links its caster with its teammates within its cha mod in tiles (at least 1: stat range) and its leader, wherever it is, putting
# the skill's effects on each of them as on itself: they pool what they make out (Battle.read(), linked()) - Coordinate. Was
# Skill.links and Battle._link() (docs/plans/w82-cast-b.md).


func foresees() -> bool:
	return false


func moments(_p: CastPlan) -> Array[StringName]:
	return [&"landed"]


# Walks the units itself (not units_in()): teammates() reads each one through the links made so far (linked()), so who counts
# depends on the order.
func act(p: CastPlan, _moment: StringName) -> void:
	var b := p.battle
	var caster := p.caster
	var skill := p.skill
	var near := maxi(caster.mods(skill).stat(caster.mod(&"charisma"), &"stat_range"), 1)  # its reach: stat range
	for o: Unit in b.units.values():
		if o == caster or not o.is_alive() or not b.teammates(caster, o):
			continue
		if Command.tiles(o.cell, caster.cell) <= near or o == caster.follows:
			for e in skill.effects:
				var n := skill.lasts(p.r, caster)
				var a := o.afflict(e, n + (1 if o.faction == b.turn else 0), caster.mods(skill).irank(p.r, &"rank_impact") if e.per_rank else p.r)
				a.skill = skill
				a.by = caster
				a.since = b.turns_begun
				b.drive(o, e, a)  # shove, fear, entrance


func spreads() -> bool:
	return true


# It carries out its effects on more units (SkillTerms: no impact of its own); its reach is its cha mod.
func impact() -> StringName:
	return &""


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "links")
	t.add(&"stat_range", "links")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("linking its teammates")
	p.key(&"buff")


func describe_as(c: Cast) -> String:
	return "Its effects go on its teammates within its %s in tiles (at least 1), and on its leader, too, at rank {r:%d}" % [c.mod_text(&"charisma", &"stat_range"), c.impact_rank()]
