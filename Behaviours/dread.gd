extends Behaviour

# Dread (the user's name, 2026-12-22: "dread as skill and namesake stacking effect, like anxiety"; docs/plans/w79-death-skills.md; was Garbulon's
# self-only rite, docs/plans/w47-garbulon.md). A glare (Glare.gd: no armor roll; a very hard dodge if noticed, a very hard wis save, then a blurry
# impossible con check, Dampened by armor) that stacks Dread on its target: RiskTuning.dread_per_rank x rank impact x the share that built up (the
# cast's strength: Glare's share, its decay), luck-rounded (CertainDeath.add_dread()). Each stack is foreboding (false skulls), and past its wis
# mod by enough the target is convinced it will die (CertainDeath.convinced()). Glaring works its caster up too: AnxietyTuning.dread_gain unease,
# no check (Anxiety.unsettle()), as the rite did, so Garbulon's Torment and Catharsis still feed on it.


# The stacks a cast at rank impact ri builds when `share` of it builds up.
static func stacks(ri: int, share: float) -> float:
	return RiskTuning.current().dread_per_rank * ri * share


func aim(c: Cast) -> void:
	if c.target != c.caster:
		c.battle.anxiety.unsettle(c.caster, AnxietyTuning.current().dread_gain)


func apply(c: Cast) -> void:
	if c.target == c.caster or not c.foe:
		return
	CertainDeath.add_dread(c.target, c.caster.rounded(stacks(c.impact_rank(), c.strength)))


# What it would take, for the AI (as likely as it lands: score() weighs it by Glare.odds()'s chance): the stacks it expects to build, each worth
# dread_worth, and dread_convinced_worth more where they would convince the target; its caster's unease at its own price (Valuation: a cost by
# default, a gain to a Torment holder, nothing to a Resolute one), and a panic attack it would tip it into, at its price too.
func foresee(c: Cast) -> Dictionary:
	var t := RiskTuning.current()
	var u := c.caster
	var worth := 0.0
	var notes: Array[String] = []
	if c.target != u and c.target:
		var odds := Glare.odds(u, c.skill, c.target, c.impact_rank())
		var n := stacks(c.impact_rank(), odds[1] * c.strength)
		worth += n * t.dread_worth
		if float(CertainDeath.dread(c.target)) + n > CertainDeath.dread_at(c.target) and not CertainDeath.convinced(c.target):
			worth += t.dread_convinced_worth
		notes.append("Stacks Dread")
	var a := AnxietyTuning.current()
	if not Resolve.shielded(u):
		worth += a.dread_gain * Valuation.price(u, &"unease", -a.doom_worth)
		if not u.panicked() and u.unease + a.dread_gain > Anxiety.panic_at(u):
			worth += Valuation.price(u, &"panicked", a.panic_worth)  # tipping its caster into a panic (a Catharsis holder welcomes one)
	return {notes = notes, riders = 0.0, worth = worth}


func impact() -> StringName:
	return &"tame"


# Its terms: rank grows the Dread it stacks and its glare's rungs (impact).
func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "Dread stacks, glare rungs")
	t.check = true
	t.penalty = &"minor"


func describe_as(c: Cast) -> String:
	var r := c.impact_rank()
	return "A {k:glare}: up to {r:%s} stacks of {k:dread}, as much as its blurry con check lets build. Its caster takes %s unease" % [
			Skill.num(stacks(r, 1.0)), Skill.num(AnxietyTuning.current().dread_gain)]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Glares at"
	p.add("stacking dread")
