extends Behaviour

# Bludgeon: a blunt blow, heavier from one already bludgeoning - wielding a weapon that deals blunt, or
# bare-handed (Strike's rule: Battle.hit_tags()): + 1d4 a hit. Landing, it leaves the foe Winded: it
# loses rank AP, at once if it's acting, else as its next turn opens (the winded stat: Unit.winded()).

const WINDED: Effect = preload("res://Effects/winded.tres")
const BLUNT_DIE := Vector2i(1, 4)


# Whether u's blows are blunt already: a blunt weapon, or none.
static func bludgeoning(u: Unit) -> bool:
	return (u.wielding().damage_tag if u.wielding() else &"blunt") == &"blunt"


func bonus_dice(c: Cast) -> Vector2i:
	return BLUNT_DIE if c.foe and bludgeoning(c.caster) else Vector2i.ZERO


func apply(c: Cast) -> void:
	if not c.foe or not c.target.is_alive():
		return
	if c.target.faction == c.battle.turn:
		c.target.dock_ap(c.impact_rank())  # acting: at once (the AP penalty path)
	else:
		c.put(WINDED, 1)


# Its terms: Winded (rank AP) is a tame effect that grows with rank.
func terms(t: SkillTerms) -> void:
	t.impact = &"tame"
	t.add(&"rank_impact", "winded")



func describe_as(c: Cast) -> String:
	return "Wielding blunt (or bare-handed): + 1d4 damage. A hit leaves it %s: it loses {r:%d} AP, at once if it's acting, else as its next turn opens" % [
			WINDED.name, c.impact_rank()]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("hitting harder while bludgeoning")
