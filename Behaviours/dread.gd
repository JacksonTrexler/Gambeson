extends Behaviour

# Dread (Garbulon's, an evil rite: docs/plans/w47-garbulon.md): its caster works itself up on purpose - rank x AnxietyTuning.dread_gain unease with no
# check (Anxiety.unsettle()). Anxiety is what Garbulon's skills feed on (Torment's damage, Catharsis's mending), and past its wis and con mods it is
# a panic attack (Anxiety.judge()), so the cost of overdoing it is the rest-lock; Resolute converts it to Resolve like any other unease.


func apply(c: Cast) -> void:
	c.battle.anxiety.unsettle(c.caster, c.impact_rank() * AnxietyTuning.current().dread_gain)


# What it would take, for the AI (AI._radiate()): the unease it stirs at its caster's own price (Valuation: a cost by default, a gain to a Torment holder,
# nothing to a Resolute one), and a panic attack, if it would tip it over, at its price too (a Catharsis holder welcomes one).
func foresee(c: Cast) -> Dictionary:
	var t := AnxietyTuning.current()
	var u := c.caster
	var gain := c.impact_rank() * t.dread_gain
	var worth := gain * Valuation.price(u, &"unease", -t.doom_worth)
	if Resolve.shielded(u):
		worth = 0.0
	elif not u.panicked() and u.unease + gain > Anxiety.panic_at(u):
		worth += Valuation.price(u, &"panicked", t.panic_worth)
	return {notes = ["Stirs unease in its caster"] as Array[String], riders = 0.0, worth = worth}


func impact() -> StringName:
	return &"tame"


# Its terms: rank grows the unease it stirs (impact).
func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "unease")
	t.penalty = &"minor"



func describe_as(c: Cast) -> String:
	return "Works its caster up: {r:%s} unease, no check. Anxiety feeds Garbulon's skills; above its higher {k:wis} or {k:con} mod it is a panic attack, resting until it is down to the lower" % Skill.num(c.impact_rank() * AnxietyTuning.current().dread_gain)


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Works"
	p.target = "itself up"
	p.add("trading unease for strength")
