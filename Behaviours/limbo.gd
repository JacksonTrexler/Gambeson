extends Behaviour

# Limbo (passive): its holder Evades (Battle.evasion_for()) without moving: the distance it would have had to cover still sets
# the check's penalty and its movement price is still paid, but it stays where it stands (Evasion.stay), the penalty eased by
# rank - 1 rungs (Evasion.slack). Its reach is rank range; it stacks with Evasive Technique's ease.


func evading(_b: Battle, holder: Unit, rank: int, ev: Evasion) -> void:
	var m := mods_on(holder)
	ev.reach = maxi(ev.reach, m.irank(rank, &"rank_range"))
	ev.stay = true
	ev.slack += maxi(m.irank(rank, &"rank_impact") - 1, 0)


func terms(t: SkillTerms) -> void:
	t.add(&"rank_range", "evade reach")
	t.add(&"rank_impact", "distance penalty eased")
	t.impact = &"tame"



func describe_as(c: Cast) -> String:
	return "{k:Evade} within {r:%d} tiles without moving: the distance it would have had to cover still counts against the {o:dex} check and its move AP is still paid, but the penalty is {r:%d} rungs lighter" % [c.range_rank(), maxi(c.impact_rank() - 1, 0)]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("evading without moving")
