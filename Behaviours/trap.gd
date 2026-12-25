extends Behaviour

# The trap verb (Snare): cast on a free tile - no unit, no trap - it lays `trap` into the ground there (Battle.lay()): its
# concealment and dice multiplier x the setter's rank impact, plus the setter's mod in its bonus stat; its wounds (Snare:
# Bleeding) last rank + that mod turns. The setter knows it; a skill tagged trap tells allies within its cha mod in tiles too.
# Was Skill.lays (w95-verbs-a, docs/plans/forges.md L4).

@export var trap: Terrain  # what it lays: its concealment and dice multiplier are per rank


func tile_target() -> StringName:
	return &"tile"


func fits_at(b: Battle, _caster: Unit, cell: Vector2i, _fall := false) -> bool:
	return not b.unit_at(cell) and not b.terrain(cell).is_trap()


func apply_at(c: Cast, cell: Vector2i) -> void:
	if trap:
		c.battle.lay(c.caster, c.skill, cell, trap)


# Laid ground for the AI's zone path (AI._lay()): one turn of its blow - its dice at the rank's times and bonus, as Battle.lay()
# sets them, and its wounds' first tick - since it springs once.
func leaves(c: Cast) -> Dictionary:
	if trap == null:
		return {}
	var u := c.caster
	var mod := u.mod(trap.bonus_stat, u.skill_tags(c.skill)) if trap.bonus_stat else 0
	var hit := trap.times * maxi(c.impact_rank(), 1) * trap.dice.x * (trap.dice.y + 1) / 2.0 + trap.bonus + mod
	for e in trap.wounds:
		hit += maxf(e.dice.x * (e.dice.y + 1) / 2.0 if e.dice != Vector2i.ZERO else e.amount, 1.0)
	return {turns = 1, worth = maxf(hit, 1.0)}


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "trap")
	if t.impact == &"":
		t.impact = &"tame"


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	if trap:
		p.key(&"trap")
		p.add("laying a %s" % trap.name.to_lower())


func describe_as(c: Cast) -> String:
	if trap == null:
		return "Sets a %s" % Glossary.term(&"trap", "trap")
	var ri := c.impact_rank()
	var bonus := " + %s" % Glossary.mod(trap.bonus_stat) if trap.bonus_stat else ""
	var lines: PackedStringArray = ["Sets a %s: %s {r:%d}, %dd%d x {r:%d}%s %s" % [Glossary.term(&"trap", trap.name.to_lower()), Glossary.term(&"concealment", "concealment"),
			trap.concealment * ri, trap.dice.x, trap.dice.y, trap.times * ri, bonus, " ".join(trap.damage_tags.filter(func(t): return t != &"trap").map(func(t): return "{x:%s}" % t))]]
	if c.skill and &"trap" in c.skill.tags:
		lines.append("Allies within its %s in tiles learn where it is" % Glossary.mod(&"cha"))
	return "\n".join(lines)
