extends Behaviour

# Dread (Garbulon's, an evil rite: docs/plans/w47-garbulon.md): its caster works itself up on purpose - rank x AnxietyTuning.dread_gain unease with no
# check (Anxiety.unsettle()). Anxiety is what Garbulon's skills feed on (Torment's damage, Catharsis's mending), and past its wis and con mods it is
# a panic attack (Anxiety.judge()), so the cost of overdoing it is the rest-lock; Resolute converts it to Resolve like any other unease.


func apply(c: Cast) -> void:
	c.battle.anxiety.unsettle(c.caster, c.impact_rank() * AnxietyTuning.current().dread_gain)


func impact() -> StringName:
	return &"tame"


# Its terms: rank grows the unease it stirs (impact).
func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "unease")
	t.penalty = &"minor"


func describe(rank: int) -> String:
	return describe_as(Cast.at(rank))


func describe_as(c: Cast) -> String:
	return "Works its caster up: {r:%s} unease, no check. Anxiety feeds Garbulon's skills; above its higher {k:wis} or {k:con} mod it is a panic attack, resting until it is down to the lower" % Skill.num(c.impact_rank() * AnxietyTuning.current().dread_gain)
