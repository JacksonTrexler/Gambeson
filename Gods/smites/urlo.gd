extends Smite

# Urlo: r of its enchantments come off (Battle.disenchant()), and the caster's own items get those r didn't find (Unit.enchant()).


func hit(b: Battle, caster: Unit, t: Unit, r: int, _gross: int) -> void:
	caster.enchant(r - b.disenchant(t, r))


func describe(skill: Skill, n: int) -> String:
	var carry := skill.carry_of(n) if skill else 0.0
	return "%s Energy (or Power) first%s; takes {r:%d} enchantment%s off, enchanting the caster's items with the rest" \
			% [Glossary.term(&"drain", "drains"), ", then {r:%d%%} of the rest goes on to HP" % roundi(carry * 100) if carry > 0 else "", n, Prep.s(n)]
