extends Behaviour

# The channel verb (Metea): cast on a tile, its caster begins channeling there (apply_at(): Battle.begin_channel()); cast again
# while it channels, for strike_ap AP and strike_cost Energy (at the rate the channel was paid at: Unit.strike_ap(), Exhaustion),
# it strikes (cast_at(): Battle.detonate()) - a tile within (its side's turns since the channel began) tiles of where it was cast
# explodes, hitting everyone within blast x rank range tiles of it but the caster. The channel ends.
# Was Skill.channel, strike_ap, strike_cost and blast (w97-verbs-b, docs/plans/forges.md L4).

@export var strike_ap := 0.0  # the strike's AP
@export var strike_cost := 0  # the strike's Energy
@export var blast := 0.0  # the explosion's radius, per rank range


# No forced move or worth to foresee (AI._line_up(), Battle._foresee()).
func foresees() -> bool:
	return false


func tile_target() -> StringName:
	return &"tile"


# The explosion's radius at u's rank in the skill, through its modifiers (what Battle.detonate() and the AI read).
func radius(u: Unit, s: Skill) -> float:
	return blast * u.mods(s).rank(u.rank(s), &"rank_range")


# Cast again while its caster channels it: the strike. Out of the channel's reach or unpaid, the cast is refused.
func cast_at(c: Cast, cell: Vector2i) -> bool:
	var u := c.caster
	if not (u.channel and u.channel.skill == c.skill):
		return false
	c.refused = not c.battle.detonate(u, c.skill, cell, radius(u, c.skill))
	return true


func apply_at(c: Cast, cell: Vector2i) -> void:
	c.battle.begin_channel(c.caster, c.skill, cell)


func terms(t: SkillTerms) -> void:
	if blast > 0.0:
		t.add(&"rank_range", "blast")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.key(&"magic_damage")
	p.add("detonating at will")


func describe_as(c: Cast) -> String:
	var m := c.mods if c.mods else Modifiers.NONE
	return "%s on a tile. Cast again for %s AP and %d cost to strike: a tile within (its side's turns since) tiles of it explodes, hitting everyone within {r:%s} tiles but the caster" % [
			Glossary.term(&"channeled", "Channels"), Skill.num(strike_ap), strike_cost, Skill.num(snappedf(blast * m.rank(c.rank, &"rank_range"), 0.01))]
