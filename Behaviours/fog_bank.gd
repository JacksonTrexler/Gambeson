extends Behaviour

# Fogbank, aimed at a tile: every tile whose centre lies within rank range + the caster's mod in the skill's
# radius stat of it gets a Brainfog layer (Battle.fog()) at the caster's rank impact, for as many of its side's
# turns. Whoever steps in or is caught in it saves (constitution, unfair) or has its information lowered by
# the rank, no lower than emote-reading (Terrain/brainfog.tres, Unit.information()).


func apply_at(c: Cast, cell: Vector2i) -> void:
	var b := c.battle
	var r := c.impact_rank()
	for at in footprint(c, cell):
		b.fog(at, r, r, c.caster)
		var u := b.unit_at(at)
		if u and u.is_alive():
			b.ground_afflicts(u, b.terrain(at))


# Every tile whose centre lies within rank range + the caster's mod of the cell.
func footprint(c: Cast, cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var reach := c.range_rank() + maxi(c.caster.mod(c.skill.radius_mod), 0)
	for dx in range(-reach, reach + 1):
		for dy in range(-reach, reach + 1):
			var at := cell + Vector2i(dx, dy)
			if Vector2(dx, dy).length() <= reach and c.battle.on_map(at):
				out.append(at)
	return out


# Its rank off a foe's information for rank turns: half an HP a rank, a guess (FOG_WORTH).
const FOG_WORTH := 0.5


func leaves(c: Cast) -> Dictionary:
	return {turns = c.impact_rank(), worth = FOG_WORTH * c.impact_rank()}


func tile_target() -> StringName:
	return &"tile"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_range", "fogbank")
	t.add(&"rank_impact", "fogbank")


func describe(rank: int) -> String:
	return _say(rank, rank)


func describe_as(c: Cast) -> String:
	return _say(c.range_rank(), c.impact_rank())


func _say(reach: int, r: int) -> String:
	return "Lays Brainfog on every tile within {r:%d} (and the caster's mod) of the target, for {t:%d turns}: whoever it meets saves (%s, very difficult) or takes {r:%d} off its information, no lower than reading emotes" \
			% [reach, r, Glossary.mod(&"con", true), r]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Shrouds"
	p.add("raising a bank of fog")
