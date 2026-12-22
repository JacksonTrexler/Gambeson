extends Behaviour

# Blade Dance (passive): the move AP its holder pays to Evade (Battle.evasion_for()) goes further: movement efficiency +1
# (Evasion.efficiency, each tile's price divided by 1 + 1: half). It gives no reach of its own: it works beside Evasive Technique,
# Limbo, or the dex part of armor's dodge (Battle.dex_dodge()).

const EFFICIENCY := 1.0  # efficiency a Blade Dance adds


func evading(_b: Battle, _holder: Unit, _rank: int, ev: Evasion) -> void:
	ev.efficiency += EFFICIENCY


func terms(t: SkillTerms) -> void:
	t.impact = &"tame"


func describe(_rank: int) -> String:
	return "Movement efficiency +%d for the move AP it spends to {k:Evade}: half the price" % int(EFFICIENCY)


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("evading further")
