extends Behaviour

# Smite's god rider: its damage takes the tag of its caster's god (God.tag: Urlo's energy drains Energy first), and on a hit that dealt
# damage its god adds its Smite (God.smite: Gods/smites/). A god whose Smite `mends` (Eros) lets it be used on its worshipper's allies:
# there it heals instead, the whole of the cast. `carry`: an energy drain's share past Energy that goes on to HP, x (rank impact - 1).
# Was Skill.god_tag, Skill.carry, Battle._smite() and the Eros path in Battle._cast() (docs/plans/w82-cast-b1b.md).

@export var carry := 0.0  # (Smite: 0.2)


func _smite(u: Unit) -> Smite:
	var god := God.of(u.deity()) if u else null
	return god.smite if god else null


func blow_tags(caster: Unit) -> Array[StringName]:
	var god := God.tag_of(caster.deity())
	return [god] as Array[StringName] if god else [] as Array[StringName]


func carries(ri: int) -> float:
	return carry * (ri - 1)


func aids(u: Unit) -> bool:
	var s := _smite(u)
	return s != null and s.mends


func whole(c: Cast) -> bool:
	return not c.foe and aids(c.caster)


# On an ally (whole()): its god's heal, then Lovely Caster's, as it was.
func apply(c: Cast) -> void:
	if c.foe or not aids(c.caster):
		return
	_smite(c.caster).heal(c.battle, c.caster, c.skill, c.target, c.caster.rank(c.skill))
	c.battle._lovely(c.caster, c.skill, c.target)


func foresees() -> bool:
	return false


func moments(p: CastPlan) -> Array[StringName]:
	return [&"struck"] if p.foe else []


func act(p: CastPlan, _moment: StringName) -> void:
	var s := _smite(p.caster)
	if s and p.gross > 0:
		s.hit(p.battle, p.caster, p.target, p.ri, p.gross)


# Riding on its damage: no impact of its own (SkillTerms).
func impact() -> StringName:
	return &""


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "god_tag")
	if carry:
		t.add(&"rank_impact", "carry")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("calling on its god")


func describe_as(c: Cast) -> String:
	var n := c.impact_rank()
	var lines := ["Its damage takes its caster's god's tag, and on a hit its god adds:"]
	for g in God.all():
		if g.smite:
			lines.append("%s ({x:%s}): %s" % [str(g.id).capitalize(), g.tag, g.smite.describe(c.skill, n)])
	return "\n".join(lines)
