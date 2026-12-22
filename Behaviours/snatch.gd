extends Behaviour

# Snatch: a light blow, adjacent only, that takes the foe's weapon from its hand. Landing, a contest - d20 + its
# dex check mod + rank against the foe's dex save - and won, with a weapon to take, the foe is Disarmed for rank
# rounds (Effects/disarmed.tres: its weapon slot is disabled, Unit.wielding()) and the thief Plunders (Effects/
# plunder.tres): its own weapon's rank, and its damage on strength attacks, up by the skill's rank for as long as
# that foe stays disarmed by it (Unit.weapon_rank()). A hit on the thief from the disarmed foe, or from a friend of
# it no further off than the lower of the two's dex mods (at least 1), ends it (answered(): Battle's hit signal).

const DISARMED: Effect = preload("res://Effects/disarmed.tres")
const PLUNDER: Effect = preload("res://Effects/plunder.tres")
const DISARMED_TURN := 0.5  # the share of a foe's turn a lost weapon takes: what the AI counts (Behaviour.foresee() `afflicts`)


func apply(c: Cast) -> void:
	if not c.foe or not c.target.is_alive() or c.target.wielding() == null:
		return
	var b := c.battle
	var vs := b.check(c.caster, &"dexterity", c.target, &"dexterity", contest(c))
	b.contested.emit(c.caster, c.target, vs.mine.total, vs.theirs.total)
	c.bag[&"snatched"] = vs.won
	if not vs.won:
		return
	var n := c.impact_rank()
	c.put(DISARMED, n)
	var loot := c.caster.afflict(PLUNDER, n + 1, n)  # + 1: it outlasts the disarm by a turn at most; Unit.weapon_rank() ends it with the disarm
	loot.by = c.target
	loot.total = n


# The contest's helper options (apply() rolls them, foresee() weighs them): + rank, the caster's tags on its
# side and the skill's on the foe's, rolled as a save.
static func contest(c: Cast) -> Dictionary:
	return {bonus = c.impact_rank() + c.check_shift(), tags = c.tags, their_tags = c.skill.tags, kind = Check.Kind.SAVE}


# Its contest's odds (as apply() rolls it): the disarm is a rider that lands that often.
func foresee(c: Cast) -> Dictionary:
	if not c.foe or c.target.wielding() == null:
		return {}
	var p := Battle.odds(c.caster, &"dexterity", c.target, &"dexterity", contest(c))
	return {notes = ["Disarms it (%d%%)" % roundi(p * 100.0)] as Array[String], riders = 0.0, afflicts = p * DISARMED_TURN}


# `u`, the thief, was hit by blow.by while `held` is disarmed (e, a) by it: the foe itself, or a friend of the foe
# within the lower of their dex mods in tiles of the thief, gets its weapon back.
func answered(_b: Battle, held: Unit, e: Effect, _a: Unit.Applied, u: Unit, blow: Dictionary) -> void:
	if e.stat != "disarm":
		return
	var by: Unit = blow.by
	if by != held and not near(held, by, u):
		return
	held.timed.erase(e)
	if u.timed.has(PLUNDER) and u.timed[PLUNDER].by == held:
		u.timed.erase(PLUNDER)
	held.refit()
	held._arrange()
	u.refit()


# Whether `by`, a friend of the disarmed `held`, is close enough to the thief to give the weapon back by landing a hit.
static func near(held: Unit, by: Unit, thief: Unit) -> bool:
	if not Faction.friends(by.faction, held.faction):
		return false
	return Vector2(by.cell).distance_to(Vector2(thief.cell)) <= maxi(mini(held.mod(&"dexterity"), by.mod(&"dexterity")), 1) + 0.0001


# Its terms: + rank on its contest (a check), its rounds and loot by rank (impact), an impactful effect.
func terms(t: SkillTerms) -> void:
	t.check = true
	t.hit_per_rank += 1.0
	t.add(&"rank_impact", "contest, rounds and loot")
	t.impact = &"impactful"



func describe_as(c: Cast) -> String:
	var n := c.impact_rank()
	return "Adjacent only. A hit: a %s, {o:dex mod} + {r:%d} vs the foe's {d:dex mod}. Won, with a weapon to take, the foe is %s for {t:%d round%s}: its weapon slot is disabled. Its weapon rank and strength damage go up by {r:%d} while it is. Ends if the foe, or a friend of it within the lower of their dex mods in tiles, hits the thief" % [
			Glossary.term(&"contest"), n, Glossary.term(&"disarmed", "Disarmed"), n, Prep.s(n), n]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("snatching its weapon")
