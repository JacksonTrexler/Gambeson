extends Behaviour

# Backstab: a blow that ambushes from behind - its hit carries both ambush and rear (Battle.hit_tags():
# the foe can't place the attacker, and Unit.side_of() puts it in the foe's rear cone) - rolls its damage dice
# rank times and keeps the highest (rolls(), asked by Battle.damage_dice() on every blow, and by the forecast).
# Rank I rolls once: the first rank only readies it. Directional: it reads which way its target faces.

const NEEDS: Array[StringName] = [&"ambush", &"rear"]


func rolls(_holder: Unit, rank: int, tags: Array[StringName]) -> int:
	return rank if NEEDS.all(func(k: StringName): return k in tags) else 1


# Its terms: rank rolls more (impact); tame.
func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "damage rolls kept the best of")
	t.impact = &"tame"



func describe_as(c: Cast) -> String:
	var n := c.impact_rank()
	return "A blow that is an %s from its target's %s takes the best of {r:%d} draw%s of its damage dice" % [
			Glossary.term(&"ambush"), Glossary.term(&"rear", "rear"), n, Prep.s(n)]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("ambushing from behind")
