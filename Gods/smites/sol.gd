extends Smite

# Sol: it burns for 20% x r of the damage as pure fire as its side's turn ends.


func hit(b: Battle, caster: Unit, t: Unit, r: int, gross: int) -> void:
	if t.is_alive():
		var burn := Effect.new()
		burn.stat = "bleed"
		burn.name = "Sunburn"
		burn.tags = [&"fire"]
		burn.amount = maxf(roundf(gross * 0.2 * r), 1.0)
		var a := t.afflict(burn, 1 + (1 if t.faction == b.turn else 0))
		a.by = caster
		a.since = b.turns_begun


func describe(_skill: Skill, n: int) -> String:
	return "it burns again for {r:%d%%} of the damage, pure fire, as its turn ends" % (20 * n)
