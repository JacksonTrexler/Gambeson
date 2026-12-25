extends Behaviour

# The grip verb (Drown, Coalescing, Hitch): the skill's effects hold the foe (Skill.holds(): lasting, grappled) until it breaks
# free by moving away - 1 + its holder's mod in the skill's stat tiles of movement and a contest (Battle._break_free()). With
# `drowns`, each turn the foe ends held and submerged (Battle.submerged()) it takes these dice (x rank impact when the skill's
# dice_per_rank) + the holder's mod in the skill's stat (gripping(); the aquatic breathe water).
# Was Skill.grapples and drowns (w97-verbs-b, docs/plans/forges.md L4).

@export var drowns := Vector2i.ZERO  # the drowning dice; zero: it only holds


# No forced move or worth to foresee (AI._line_up(), Battle._foresee()).
func foresees() -> bool:
	return false


func gripping(b: Battle, u: Unit, by: Unit, a: Unit.Applied) -> void:
	var s := a.skill
	if drowns != Vector2i.ZERO and u.is_alive() and b.submerged(u) and not u.has_tag(&"aquatic"):
		var dice := Vector2i(drowns.x * (by.mods(s).irank(a.rank, &"rank_impact") if s.dice_per_rank else 1), drowns.y)  # a die count a rank, when it says so
		var stags := by.skill_tags(s)
		u.hit(b.roll(dice) + by.mod(s.stat(), stags), stags, by)


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.key(&"cc")
	p.add("drowning it" if drowns != Vector2i.ZERO else "holding it")


func describe_as(c: Cast) -> String:
	var me := Glossary.mod(c.skill.stat()) if c.skill else Glossary.mod(&"strength")
	var lines: PackedStringArray = ["%s it: moving away first takes 1 + %s tiles of movement and a %s" % [Glossary.term(&"held", "Holds"), me, Glossary.term(&"contest", "contest")]]
	if drowns != Vector2i.ZERO:
		var ri := c.impact_rank()
		var dice := ("{r:%dd%d}" % [drowns.x * ri, drowns.y]) if c.skill and c.skill.dice_per_rank and ri > 1 else "%dd%d" % [drowns.x, drowns.y]
		lines.append("%s: each turn it ends held and %s, it takes %s + %s" % [Glossary.term(&"drowning", "Drowns it"), Glossary.term(&"submerged", "submerged"), dice, me])
	return "\n".join(lines)
