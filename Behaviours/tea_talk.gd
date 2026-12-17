extends Behaviour

# Tea Talk (the user's name; "Tea Time" once, read as this), a `rest` skill: its rank is that many Gossips in preparation (no more than its
# cha mod, at least 1: Prep.USES' gossip). A Gossip on a unit asks it for word, a charisma check + rank against how it takes the user (Battle.gossip():
# a friend "medium", a neutral "difficult", an aggravated one "very hard", a foe impossible); won, it tells what it recalls (Memories.tell()).
# In battle the leftover Gossips are used by casting this, at disadvantage, while the unit is rest-eligible (a `rest` skill: Unit.rest_tapped());
# it costs no AP, and commits the unit to resting that turn. Reach: rank + cha mod tiles. Rank is rank impact (charges, roll).


func grants_use() -> StringName:
	return &"gossip"


func fits(b: Battle, caster: Unit, target: Unit) -> bool:
	return target != caster and b.uses_left(caster, &"gossip") > 0 and target not in b.prepped.get(caster.faction, {}).get(b._spent_key(caster, &"gossip"), []) \
			and b.gossip_rung(caster, target) != &"impossible"


func unfit() -> String:
	return "No Gossip left for that one, or it won't talk"


func whole(_c: Cast) -> bool:
	return true


func apply(c: Cast) -> void:
	var b := c.battle
	b.prepped.get_or_add(c.caster.faction, {}).get_or_add(b._spent_key(c.caster, &"gossip"), []).append(c.target)
	b.gossip(c.caster, c.target, -1 if b.phase == Battle.Phase.TURNS else 0)


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "gossips")



func describe_as(c: Cast) -> String:
	return "{r:%d} {k:gossip|Gossips} in preparation (at most its {o:cha mod}, at least 1), each on a unit within {r:%d} + {o:cha mod} tiles: a {o:cha mod} check + {r:%d} against a friend's medium difficulty (a neutral's difficult, one aggravated but not hostile's very hard, a foe's impossible); won, it tells what it recalls. Leftovers are used in battle at disadvantage, while it has not moved or attacked: it then rests the turn" \
			% [c.impact_rank(), c.impact_rank(), c.impact_rank()]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Gossips with"
	p.add("swaying it over tea")
