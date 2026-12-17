extends Behaviour

# Fogbank, aimed at a tile: every tile whose centre lies within rank range + the caster's mod in the skill's
# radius stat of it gets a Brainfog layer (Battle.fog()) at the caster's rank impact, for as many of its side's
# turns. Whoever steps in or is caught in it saves (constitution, unfair) or has its information lowered by
# the rank, no lower than emote-reading (Terrain/brainfog.tres, Unit.information()).


func apply_at(c: Cast, cell: Vector2i) -> void:
	var b := c.battle
	var r := c.impact_rank()
	var reach := c.range_rank() + maxi(c.caster.mod(c.skill.radius_mod), 0)
	for dx in range(-reach, reach + 1):
		for dy in range(-reach, reach + 1):
			var at := cell + Vector2i(dx, dy)
			if Vector2(dx, dy).length() <= reach and b.on_map(at):
				b.fog(at, r, r, c.caster)
				var u := b.unit_at(at)
				if u and u.is_alive():
					b.ground_afflicts(u, b.terrain(at))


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
