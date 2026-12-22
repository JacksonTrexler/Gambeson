extends Behaviour

# Identify (F243: "unravel mysteries and concealed information on an item, up to rank level mysteries of rank quantity"): the caster unravels on each item
# it has on (Unit.items()) up to rank (its rank impact) of the item's hidden mysteries (Item.mysteries), each of level rank or less - a rank 2 Identify
# takes two mysteries of level 1 or 2 from an item; deeper ones wait for a higher rank. An item's lines say "???" until its mystery is out (Item.mystery_lines()).


# What `u`'s items give up at this rank: [item, mysteries unravelled].
static func unravel(u: Unit, rank: int) -> Array:
	var out := []
	for it in u.items():
		var got := it.unravel(rank, rank)
		if not got.is_empty():
			out.append([it, got])
	return out


func apply(c: Cast) -> void:
	var got := unravel(c.caster, c.impact_rank())
	c.bag[&"unravelled"] = got.reduce(func(n: int, p: Array) -> int: return n + p[1].size(), 0)


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "mysteries and their depth")



func describe_as(c: Cast) -> String:
	return "Unravels up to {r:%d} hidden mysteries of level {r:%d} or less on each item it has on" % [c.impact_rank(), c.impact_rank()]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Unravels"
	p.target = "items"
	p.add("revealing their mysteries")
