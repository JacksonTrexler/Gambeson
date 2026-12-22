extends Behaviour

# Evasive Technique (passive): its holder may Evade an area that would land on it (Battle.evasion_for()): move up to rank tiles,
# on the move AP it has left, to the nearest tile outside the area and roll dex in place of the area's own check, rank rungs
# easier and a rung harder for each tile it must travel. Movement beyond its allowance is owed against its next turn's.
# Its reach is rank range, its ease rank impact (a tame effect).


func evading(_b: Battle, holder: Unit, rank: int, ev: Evasion) -> void:
	var m := mods_on(holder)
	ev.reach = maxi(ev.reach, m.irank(rank, &"rank_range"))
	ev.ease += m.irank(rank, &"rank_impact")


func terms(t: SkillTerms) -> void:
	t.add(&"rank_range", "evade reach")
	t.add(&"rank_impact", "evade ease")
	t.impact = &"tame"



func describe_as(c: Cast) -> String:
	return "{k:Evade} an area that would land on it: move up to {r:%d} tiles with the move AP it has left to the nearest tile outside it, rolling a {o:dex} check in place of the area's own, {r:%d} rungs easier and a rung harder for each tile it travels. Movement past its allowance is owed against its next turn's" % [c.range_rank(), c.impact_rank()]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("evading areas that would land on it")
