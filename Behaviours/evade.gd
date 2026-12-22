extends Behaviour

# A passive that shapes its holder's Evade (Battle.evasion_for(), Behaviour.Evasion), each part a switch or a number: one component
# for the evade family (review-cast-composition.md finding 6; docs/plans/w83-cast-b1d.md). Was blade_dance.gd, evasive_technique.gd
# and limbo.gd.
# - reach: it may Evade an area up to rank range tiles away (the reach the holder's evade passives share: the highest).
# - ease: rank impact rungs easier (Evasive Technique).
# - stay: it Evades without moving: the distance still sets the penalty and its move AP is still paid (Limbo); with slack, the
#   penalty eased by rank impact - 1 rungs.
# - efficiency: movement efficiency added to the move AP it pays to Evade (Blade Dance: +1, each tile's price halved). With no
#   reach it gives none of its own: it works beside the others or the dex part of armor's dodge (Battle.dex_dodge()).

@export var reach := false
@export var ease := false
@export var stay := false
@export var slack := false
@export var efficiency := 0.0


func evading(_b: Battle, holder: Unit, rank: int, ev: Evasion) -> void:
	var m := mods_on(holder)
	if reach:
		ev.reach = maxi(ev.reach, m.irank(rank, &"rank_range"))
	if ease:
		ev.ease += m.irank(rank, &"rank_impact")
	if stay:
		ev.stay = true
	if slack:
		ev.slack += maxi(m.irank(rank, &"rank_impact") - 1, 0)
	ev.efficiency += efficiency


func terms(t: SkillTerms) -> void:
	if reach:
		t.add(&"rank_range", "evade reach")
	if ease:
		t.add(&"rank_impact", "evade ease")
	if slack:
		t.add(&"rank_impact", "distance penalty eased")
	t.impact = &"tame"


func describe_as(c: Cast) -> String:
	var lines: PackedStringArray = []
	if stay:
		lines.append("{k:Evade} within {r:%d} tiles without moving: the distance it would have had to cover still counts against the {o:dex} check and its move AP is still paid, but the penalty is {r:%d} rungs lighter" % [c.range_rank(), maxi(c.impact_rank() - 1, 0) if slack else 0])
	elif reach:
		lines.append("{k:Evade} an area that would land on it: move up to {r:%d} tiles with the move AP it has left to the nearest tile outside it, rolling a {o:dex} check in place of the area's own, {r:%d} rungs easier and a rung harder for each tile it travels. Movement past its allowance is owed against its next turn's" % [c.range_rank(), c.impact_rank() if ease else 0])
	if efficiency:
		lines.append("Movement efficiency +%s for the move AP it spends to {k:Evade}: %s the price" % [Skill.num(efficiency), "half" if is_equal_approx(efficiency, 1.0) else "1 / %s" % Skill.num(1.0 + efficiency)])
	return "\n".join(lines) if not lines.is_empty() else "Its {k:Evade} is unchanged"  # (no part set)


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	if stay:
		p.add("evading without moving")
	elif reach:
		p.add("evading areas that would land on it")
	if efficiency:
		p.add("evading further")
