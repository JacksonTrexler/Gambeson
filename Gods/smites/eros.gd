extends Smite

# Eros: Smite on an ally heals what it would have dealt; past full, it overheals at r x 20% of what's left over (Unit.over_max).


func heal(b: Battle, caster: Unit, skill: Skill, t: Unit, r: int) -> void:
	var m := caster.mods(skill)
	var ri := m.irank(r, &"rank_impact")
	var tier := skill.tier(ri)
	if not tier:
		return
	var n := tier.power + b.roll(Vector2i(tier.dice.x * (ri if skill.dice_per_rank else 1), tier.dice.y)) + (m.stat(caster.mod(tier.stat, skill.tags), &"stat_impact") if tier.stat else 0) \
			+ int(b.requirement(caster, skill, t, r)[1])
	var room := t.max_hp + t.over_max - t.hp
	var over := maxi(n - room, 0)
	var extra := roundi(over * 0.2 * ri)
	t.over_max = maxi(t.hp + mini(n, room) + extra - t.max_hp, t.over_max)
	t.healed_by = caster
	t.heal(mini(n, room) + extra)


func describe(_skill: Skill, n: int) -> String:
	return "used on an ally, it heals what it would deal, overhealing at {r:%d%%}" % (20 * n)
