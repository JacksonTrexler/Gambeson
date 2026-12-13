extends Smite

# Luun: a target left at r x 5% of its max HP or less dies (an execute).


func hit(_b: Battle, _caster: Unit, t: Unit, r: int, _gross: int) -> void:
	if t.is_alive() and t.execute_share() <= 0.05 * r:  # full while hale (Bless)
		t.slain_from = t.hp
		if not Downed.finish(t):  # one already Downed dies of it
			t.slay()


func describe(_skill: Skill, n: int) -> String:
	return "a foe left at {r:%d%%} of its max HP or less dies" % (5 * n)
