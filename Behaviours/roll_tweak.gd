extends Behaviour

# Numbers a blow adds to its attack and damage when its hit's tags match, each part data: one component for the roll-tweak
# family (review-cast-composition.md finding 6; docs/plans/w84-cast-b4.md). Was backstab.gd, spike.gd and gank.gd.
# - needs, unless: the hit's tags (Battle.hit_tags(): ambush when it ambushes, rear from behind) must carry all of `needs` and
#   none of `unless` for any number below to count, on a foe only.
# - rolls: its holder's blows that match roll their damage dice rank impact times and keep the highest (Behaviour.rolls(),
#   Battle.damage_dice() and the forecast): Backstab, an ambush from the rear. Rank I rolls once.
# - edge: advantage (+) or disadvantage (-) on the attack (Gank: -1 unless it ambushes).
# - bonus: + rank impact damage a hit; unspent: the foe adds the AP it left unspent (Unit.unspent) to its Defense (Spike).
# - backed: only on a foe an ally of its caster (on its feet) stands within rank tiles of (Gank).
# - says: its describe line in place of the composed one ("$rank", "$s": rank impact and its plural; "$reach", "$rs": the plain
#   rank, as `backed` reads it); gist: its part of the skill's gist.

@export var needs: Array[StringName] = []
@export var unless: Array[StringName] = []
@export var rolls_rank := false
@export var edge_by := 0
@export var bonus_rank := false
@export var unspent := false
@export var backed := false
@export var says := ""
@export var gist := ""


func met(tags: Array[StringName]) -> bool:
	return needs.all(func(k: StringName): return k in tags) and not unless.any(func(k: StringName): return k in tags)


func rolls(_holder: Unit, rank: int, tags: Array[StringName]) -> int:
	return rank if rolls_rank and met(tags) else 1


func edge(c: Cast) -> int:
	return edge_by if c.foe and met(c.tags) else 0


func guard(c: Cast) -> int:
	return floori(c.target.unspent) if unspent and c.foe and met(c.tags) else 0


func bonus(c: Cast) -> int:
	return c.impact_rank() if bonus_rank and c.foe and met(c.tags) else 0


# Whether an ally of caster's (not caster itself), on its feet, stands within r tiles of target.
static func near_ally(b: Battle, caster: Unit, target: Unit, r: int) -> bool:
	return not b.units_in(target.cell, r, func(o: Unit): return o != caster and o != target and o.hp > 0 and Faction.friends(o.faction, caster.faction), true).is_empty()


# Its rank as caster holds it, for checks that aren't handed one (fits()).
func _rank(caster: Unit) -> int:
	for s in caster.actives:
		if self in s.behaviours:
			return caster.rank(s)
	return 1


func fits(b: Battle, caster: Unit, target: Unit) -> bool:
	return not backed or near_ally(b, caster, target, _rank(caster))


func terms(t: SkillTerms) -> void:
	if rolls_rank:
		t.add(&"rank_impact", "damage rolls kept the best of")
		t.impact = &"tame"
	if bonus_rank:
		t.damage_per_rank = 1.0
		t.add(&"rank_impact", "damage")
	if unspent or edge_by < 0:
		t.penalty = &"major"  # the foe's unspent AP on its Defense; disadvantage unless it matches
	if backed:
		t.contingencies.append(["an ally within rank tiles of the foe", 1.0 / 12.0, false])


func describe_as(c: Cast) -> String:
	var r := c.impact_rank()
	if says != "":
		return says.format({rank = r, s = Prep.s(r), reach = c.rank, rs = Prep.s(c.rank)}, "$_")
	var parts: PackedStringArray = []
	if backed:
		parts.append("Only on a foe with an ally within {r:%d} tile%s of it." % [c.rank, Prep.s(c.rank)])
	if edge_by != 0:
		parts.append("At %s%s." % ["advantage" if edge_by > 0 else "disadvantage", _when()])
	if rolls_rank:
		parts.append("A blow%s takes the best of {r:%d} draw%s of its damage dice." % [_when(), r, Prep.s(r)])
	if unspent:
		parts.append("The foe adds the AP it left unspent last turn to its Defense against it.")
	if bonus_rank:
		parts.append("A hit deals {r:%d} more damage%s." % [r, _when()])
	return " ".join(parts).trim_suffix(".") if not parts.is_empty() else "Its rolls are unchanged"  # (no part set)


# " tagged x and y, unless z": the tags its numbers need, as words.
func _when() -> String:
	var out := ""
	if not needs.is_empty():
		out += " tagged " + " and ".join(needs.map(func(k: StringName): return Glossary.term(k)))
	if not unless.is_empty():
		out += " unless it's %s" % " or ".join(unless.map(func(k: StringName): return Glossary.term(k)))
	return out


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	if gist != "":
		p.add(gist)
