extends Behaviour

# Irradiate: its holder's offensive light-damage skill whose roll beat Defense deals the overage (CastPlan.overage) as more light
# damage, up to rank + cha mod, after the blow. Its rank is rank impact, through its holder's modifiers.


func passive_moments(p: CastPlan, _rank: int) -> Array[StringName]:
	return [&"followed"] if p.foe and &"light" in p.tags else []


func passive_act(p: CastPlan, _moment: StringName, rank: int) -> void:
	if p.overage > 0 and p.target.is_alive():
		p.target.hit(mini(p.overage, holder_rank(p.caster, rank) + p.caster.mod(&"charisma")), [&"light"] as Array[StringName], p.caster)


func describe_as(c: Cast) -> String:
	return "Irradiate: an offensive light attack beating Defense deals the overage as light damage too, up to %s + cha mod" % Skill.num(c.impact_rank())


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "effects")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("irradiating foes")


func impact() -> StringName:
	return &""  # priced as the Effect stat it was (no rider impact)
