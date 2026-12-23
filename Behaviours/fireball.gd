extends Behaviour

# Fireball (the user's name): an explosion of fire on a tile (Blast: radius 1 + ln(rank), the shared area), high damage to every unit in it
# but the caster. The caster must first aim it: a medium check (Skill.difficulty at its rank impact) of d20 + its stat's mod + its range
# rank (the skill's `blurry`; Check.aim()). Passing, it lands whole. A near miss (short by under Check.blur_band of the DC) lands as if
# its caster had Check.NEAR_RANK and NEAR_MOD: rank 1's size and dice, no mod. A clear miss fizzles: nothing is hurt, however wide it
# would have been. Allies in the blast are hurt as foes are (fire is no respecter).
# - pattern: its footprint (Scripts/Pattern.gd); none: Blast's burst. Size -1 reaches its blast size (1 + ln rank).

@export var pattern: Pattern


func apply_at(c: Cast, cell: Vector2i) -> void:
	var b := c.battle
	var caster := c.caster
	var skill := c.skill
	var t := skill.tier(c.impact_rank())
	var dc := Difficulty.dc(skill.difficulty, c.impact_rank()) + c.check_shift()
	var vs := b.check(caster, t.stat if t and t.stat else &"intelligence", null, dc, {bonus = c.range_rank(), tags = c.tags})
	var aim := Check.aim(vs.mine.total - vs.theirs.total, dc, c.tags)
	if aim == Check.Aim.MISS:
		b._miss(c)
		b.exploded.emit(caster, skill, cell, {})
		return
	var near := aim == Check.Aim.NEAR
	var power_rank := Check.NEAR_RANK if near else c.impact_rank()
	var radius := Blast.size(Check.NEAR_RANK if near else c.range_rank())
	var tier := skill.tier(power_rank)
	var tags := c.tags
	var hit := {}
	var strike := func(w: Unit, share: float) -> void:
		if share <= 0.0 or not tier:
			hit[w] = hit.get(w, 0)
			return
		var mod := 0 if near else (c.stat_mod(caster.mod(tier.stat, tags)) if tier.stat else 0)
		var power := tier.power + b.roll(tier.dice) + mod + int(b.requirement(caster, skill, w, c.rank)[1])
		hit[w] = hit.get(w, 0) + w.hit(power * share * (1.0 + caster.stat(&"damage", tags)), tags, caster)
		b._lose_cover(w)
	Blast.blow(c, cell, radius, strike, Callable(), pattern)
	b.exploded.emit(caster, skill, cell, hit)


func footprint(c: Cast, cell: Vector2i) -> Array[Vector2i]:
	return Blast.tiles(c.battle, cell, Blast.size(c.range_rank()), pattern, c.caster.cell)


func tile_target() -> StringName:
	return &"area"


# Its blast is rank range (1 + ln rank), its dice rank impact; the aim is a check.
func terms(t: SkillTerms) -> void:
	t.add(&"rank_range", "blast")
	t.add(&"rank_impact", "damage")
	t.check = true



func describe_as(c: Cast) -> String:
	return "Explodes on a tile: a {r:%.1f} tile blast (1 + ln rank) of fire to everyone in it but the caster. First a %s %s (%s + {r:%d}): %s, short by a third of the DC or less it lands as rank %d, no mod, short by more it fizzles" % [
			Blast.size(c.range_rank()), Glossary.term(&"standard", "medium"), Glossary.term(&"check", "check"), Glossary.mod(&"int"), c.range_rank(),
			Glossary.term(&"blurry"), Check.NEAR_RANK]
