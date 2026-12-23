extends Behaviour

# A deception drawing investigation (Hide, Disguise Self, Clever Disguise, Invisibility, Vanishing Act): as it's used, its target rolls
# once (d20 + its mod in the skill's stat + rank impact, advantage under cover when it hides: Battle.guise()); the enemies that saw it
# used (taken before it hides) investigate against that at once (Battle.investigate()), and those who meet it aren't fooled by its
# effects. Later lookers (contact, a teammate's word) read the same roll (Skill.investigated()). Was Skill.investigated and its legacy
# plan step (docs/plans/w82-cast-b1b.md).


func investigated() -> bool:
	return true


func foresees() -> bool:
	return false


# Who saw it used is read at the plan's first ask (before its effects hide the target); its roll comes after its effects.
func moments(p: CastPlan) -> Array[StringName]:
	if not p.bag.has(&"eyes"):
		p.bag[&"eyes"] = p.battle.watchers(p.target)
	return [&"effects"]


func act(p: CastPlan, _moment: StringName) -> void:
	var b := p.battle
	var target := p.target
	var hiding := p.skill.effects.any(func(e: Effect): return e.stat == "concealment")
	var g := b.resolve(b.guise(p.caster, p.skill, target, p.ri, hiding and b.covered(target.cell)))  # cover (Leaves): advantage to hide
	var seen := b.evaluate(target, p.skill, g.d20, g.total)
	for a in p.put:
		a.roll = g.total
		a.evaluated = seen
	b.investigate(target, p.skill, p.bag[&"eyes"], g.total)
	if hiding:
		b._scatter(target, g.total)


# Its roll and the looks into it carry out its effects (SkillTerms: no impact of its own).
func impact() -> StringName:
	return &""


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "investigated")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.lead("drawing investigation")


func describe_as(c: Cast) -> String:
	var ri := c.impact_rank()
	return "A %s as it's used (%s + {r:%d}): enemies that can see it %s against that at once, with %s within their %s - {r:%d} tiles. Those who meet it aren't fooled by it" \
			% [Glossary.term(&"check", "check"), Glossary.mod(c.skill.stat()) if c.skill else "its stat", ri, Glossary.term(&"investigate", "investigate"), Glossary.term(&"advantage", "advantage"), Glossary.mod(&"wis", true), ri]
