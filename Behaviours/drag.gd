extends Behaviour

# Drown: on a foe, its check (the skill's contest, -its range penalty a tile it must drag the foe) in place of an attack, before
# anything else lands; won (or nearly, blurry), it drags the foe to the nearest ground tagged `to` the caster could walk to, and both go
# in (Battle.drag()). Only a foe with such ground in reach (fits()). Was SkillCheck.drags_to and its _cast block (docs/plans/w82-cast-b1b.md).

@export var to := &""  # the ground it drags to (Drown: water)


func drags() -> StringName:
	return to


func foresees() -> bool:
	return false


func fits(b: Battle, caster: Unit, target: Unit) -> bool:
	return b.drag_spot_to(caster, to, target) != null


func unfit() -> String:
	return "Nowhere to drag it"


# Where to, as its caster could walk before paying for it.
func unpaid(b: Battle, caster: Unit, _skill: Skill, target: Unit) -> Dictionary:
	return {&"drag_to": b.drag_spot_to(caster, to, target)}


# Where to, taken before it was paid for - or now, if a reaction swapped its foe: none left, it can't be tried (a Contest with no rolls).
func vies(c: Cast, _o: Dictionary) -> Check.Contest:
	var spot: Variant = c.bag.get(&"drag_to") if c.target == c.meant else c.battle.drag_spot_to(c.caster, to, c.target)
	if spot == null:
		return Check.Contest.new()
	c.bag[&"drag_to"] = spot
	return c.battle.skill_check(c.caster, c.skill, c.target, {tiles = Command.tiles(c.target.cell, spot)})


func won(c: Cast) -> void:
	c.battle.drag(c.caster, c.target, c.bag[&"drag_to"], to)


func lost(c: Cast) -> void:
	c.battle._lose_cover(c.target)


func impact() -> StringName:
	return &"impactful"


func describe_as(c: Cast) -> String:
	var s := c.skill
	var ri := c.impact_rank()
	var pen := s.check.range_penalty if s and s.check else 0
	return "%s (%s vs %s) in place of an attack, -%d a tile it must drag the foe%s. Won: drags it to the nearest %s the caster could walk to, and both go in" \
			% [Glossary.term(&"contest"), Glossary.mod(s.stat()) if s else "its stat", Glossary.mod(s.check.theirs(s), true) if s and s.check else "theirs", pen, " (less {r:%d})" % (ri - 1) if ri > 1 else "", to]
