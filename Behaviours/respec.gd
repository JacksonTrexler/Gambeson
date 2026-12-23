extends Behaviour

# Its user may then move up to its rank in points between its core stats, a point down for each point up - no more than it
# already knew itself before this (self_known, read before its own effects land) - Meditate. Was Skill.respecs (docs/plans/w82-cast-b.md).


func foresees() -> bool:
	return false


# (What it knew of itself is taken at the plan's first ask, before its effects: plan_landing() asks at &"opens" first.)
func moments(p: CastPlan) -> Array[StringName]:
	p.bag.get_or_add(&"known", roundi(p.caster.stat(&"self_known")))
	return [&"effects"]


func act(p: CastPlan, _moment: StringName) -> void:
	p.caster.respec_room = mini(p.ri, p.bag[&"known"])
	p.battle.meditated.emit(p.caster, p.caster.respec_room)


func impact() -> StringName:
	return &""


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "respecs")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.lead("reshaping its stats")
	p.key(&"buff")


func describe_as(c: Cast) -> String:
	var ri := c.impact_rank()
	return "Then move up to {r:%d} point%s from its core stats into others, a point down for each point up - no more than it already knew itself (%s)" % [ri, Prep.s(ri), Glossary.term(&"self_knowledge", "self-knowledge")]
