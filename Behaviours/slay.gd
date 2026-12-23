extends Behaviour

# Death: on a foe, in place of an attack roll, its last stand against an execute at the skill's rank impact (cut by how hurt it is),
# against d20 + the caster's mod in its stat (the caster wins ties). Failing, it takes 1 true damage and dies at once - keeping the HP
# it had for revival and die-hard effects (Unit.slain_from). A heart left, it goes down as usual. Was Skill.kills and Battle._death()
# (docs/plans/w82-cast-b.md).


func foresees() -> bool:
	return false


func stands_in() -> bool:
	return true


func slays() -> bool:
	return true


func takes(c: Cast, ri: int, req: Array) -> int:
	var b := c.battle
	var caster := c.caster
	var t := c.target
	var vs := b.check(caster, c.skill.stat(), t, &"", {bonus = int(req[0]) + c.skill.roll_bonus + c.skill.roll_per_rank * ri, edge = int(req[2]), tags = caster.skill_tags(c.skill), their_bonus = Battle.stand_bonus(t, ri), cut = Battle.stand_share(t, ri)})  # its last stand; the caster wins ties
	b.contested.emit(caster, t, vs.mine.total, vs.theirs.total)
	b._lose_cover(caster)
	b._lose_cover(t)
	if not vs.won:
		return 0
	t.slain_from = t.hp
	if not Downed.finish(t):  # one already Downed dies of it
		t.damage(1)
		t.slay()
	caster.gain(&"kill", 1)
	return 1


# The chance it takes t: the contest against its last stand, as Battle.odds() weighs it (the forecast and the AI's score read it
# through hit_chance()).
func odds(u: Unit, s: Skill, t: Unit, ri: int, b: Battle) -> float:
	var req: Array = b.requirement(u, s, t, u.rank(s)) if b else [0, 0, 0, 0, 0.0]
	return Battle.odds(u, s.stat(), t, &"", {bonus = int(req[0]) + s.roll_bonus + s.roll_per_rank * ri, edge = int(req[2]), tags = u.skill_tags(s), their_bonus = Battle.stand_bonus(t, ri), cut = Battle.stand_share(t, ri)})


func impact() -> StringName:
	return &"impactful"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "kills")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("threatening to kill it outright")
	p.key(&"execute")


func describe_as(c: Cast) -> String:
	var me := Glossary.mod(c.skill.stat()) if c.skill else "the caster's mod in its stat"
	if c.skill and c.skill.roll_bonus != 0:
		me += " %s %d" % ["+" if c.skill.roll_bonus > 0 else "-", absi(c.skill.roll_bonus)]
	return "Its %s x (its HP left / {r:%d}) vs a %s (%s): failing, it takes 1 %s damage and dies" \
			% [Glossary.term(&"last_stand"), c.impact_rank(), Glossary.term(&"check", "check"), me, Glossary.term(&"true", "true")]
