extends Smite

# Vetruvis: earth damage radiates from it to everyone within r tiles but the caster, the damage / (tiles away + 1).


func hit(b: Battle, caster: Unit, t: Unit, r: int, gross: int) -> void:
	for o: Unit in b.units.values():
		var d := Command.tiles(o.cell, t.cell)
		if o != caster and o != t and o.is_alive() and d <= r:
			o.hit(gross / (d + 1.0), [&"earth"] as Array[StringName], caster)


func describe(_skill: Skill, n: int) -> String:
	return "radiates to everyone within {r:%d} tile%s, the damage / (tiles away + 1)" % [n, Prep.s(n)]
