extends Behaviour

# Load Bearing: the AP penalties of allies within rank tiles (Winded, Sprint's debt, Interdict) come off the holder's Con AP first
# (Behaviour.docking(), Unit.dock_ap()), after the ally's own Con AP.


func docking(b: Battle, holder: Unit, rank: int, t: Unit, left: float) -> float:
	if left <= 0.0 or t.faction != holder.faction or Command.tiles(t.cell, holder.cell) > mods_on(holder).irank(rank, &"rank_range"):
		return left
	return left - holder.absorb_ap(left)


func terms(t: SkillTerms) -> void:
	t.add(&"rank_range", "allies within")
	t.impact = &"tame"



func describe_as(c: Cast) -> String:
	return "AP penalties on allies within {r:%d} tiles come off its Con AP, after their own" % c.range_rank()


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("taking allies' AP penalties on itself")
