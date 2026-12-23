extends Behaviour

# Starblade (lent by the Starblade): a melee hit gives its holder back Power - (gross damage / the target's base stat total) x
# `share` x (1 + its weapon's enchantment) of its max Energy, rounded by luck.

@export var share := 1.0


func passive_moments(p: CastPlan, _rank: int) -> Array[StringName]:
	return [&"blown"] if p.foe and Battle.next_to(p.caster.cell, p.target.cell) else []


func passive_act(p: CastPlan, _moment: StringName, rank: int) -> void:
	if p.gross > 0:
		blown(p.battle, p.caster, rank, p.target, p.gross)


func blown(_b: Battle, holder: Unit, _rank: int, t: Unit, gross: int) -> void:
	var w := holder.wielding()
	if w:
		var got := float(gross) / maxi(t.base_total(), 1) * share * (1 + w.enchant)
		holder.grant_energy(Luck.settle(got * holder.max_energy, holder.luck, true))


func describe(_rank: int) -> String:
	return "A melee hit gives back Power: damage / the target's base stats x %s (x (1 + its weapon's enchantment)) of max" % Skill.num(share)


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("drawing Power from its melee hits")
