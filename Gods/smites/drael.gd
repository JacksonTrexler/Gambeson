extends Smite

# Drael: r ranks of its buffs come off (Battle.dispel()).


func hit(b: Battle, _caster: Unit, t: Unit, r: int, _gross: int) -> void:
	b.dispel(t, r)


func describe(_skill: Skill, n: int) -> String:
	return "takes {r:%d} rank%s of its buffs off" % [n, Prep.s(n)]
