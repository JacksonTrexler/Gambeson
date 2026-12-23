extends Behaviour

# Prays to its caster's god as it lands (Battle.pray(): an effect by god, at its rank impact; a prayer to Drael lands on a unit
# in range, the rest on the caster) - Pray. Was Skill.prays (docs/plans/w82-cast-b.md).


func moments(_p: CastPlan) -> Array[StringName]:
	return [&"landed"]


func act(p: CastPlan, _moment: StringName) -> void:
	p.battle.pray(p.caster, p.ri, p.target)


func reaches_others(u: Unit) -> bool:
	return u == null or u.deity() == &"drael"


# What its god would act on now (Battle.pray_worth()), for the AI (AI._radiate(): AiTuning.pray_worth each).
func foresee(c: Cast) -> Dictionary:
	return {worth = AiTuning.current().pray_worth * c.battle.pray_worth(c.caster, c.impact_rank())}


# It carries out what its god does (SkillTerms: no impact of its own); its rank is how much.
func impact() -> StringName:
	return &""


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "prays")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("blessing what is near as its god does")
	p.verb = "Prays to"
	p.target = "its god"


func describe_as(c: Cast) -> String:
	var n := c.impact_rank()
	var s := Prep.s(n)
	return "\n".join([
		"Prays to the caster's god:",
		"Ramut: its side waits {r:%d} turn%s less for Ramut's Ire" % [n, s],
		"Eros: up to {r:%d} unit%s within {r:%d} tile%s that can see it lose a stack of %s of it" % [n, s, n, s, Glossary.term(&"suspicion", "suspicion")],
		"Sol: darkness within {r:%d} tile%s is gone" % [n, s],
		"Urlo: enchants {r:%d} unenchanted item%s of allies within {r:%d} tile%s, weapons first (+1)" % [n, s, n, s],
		"Luun: the ground within {r:%d} tile%s falls into %s for {t:%d turn%s}, concealing its side a level" % [n, s, Glossary.term(&"darkness", "darkness"), n, s],
		"Drael: takes {r:%d} rank%s of debuffs off an ally within {r:%d} tile%s, the highest first" % [n, s, n, s],
		"Vetruvis: the ground within {r:%d} tile%s becomes %s for {t:%d turn%s}, costing its enemies 50%% more to enter" % [n, s, Glossary.term(&"disturbed_earth", "disturbed earth"), n, s],
	])
