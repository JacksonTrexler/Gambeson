extends Smite

# Urlo: r of its enchantments come off (Battle.disenchant()), and the caster's own items get those r didn't find (Unit.enchant()).


func hit(b: Battle, caster: Unit, t: Unit, r: int, _gross: int) -> void:
	caster.enchant(r - b.disenchant(t, r))


func describe(skill: Skill, n: int) -> String:
	return "%s Energy (or Power) first%s; takes {r:%d} enchantment%s off, enchanting the caster's items with the rest" \
			% [Glossary.term(&"drain", "drains"), ", then {r:%d%%} of the rest goes on to HP" % roundi(skill.carry * (n - 1) * 100) if skill.carry * (n - 1) > 0 else "", n, Prep.s(n)]
