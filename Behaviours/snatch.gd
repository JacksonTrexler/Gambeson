extends "res://Behaviours/contest_rider.gd"

# Snatch: a light blow, adjacent only, that takes the foe's weapon from its hand. Landing, a contest (contest_rider.gd's: d20 + its
# dex check mod + rank against the foe's dex save) and won, with a weapon to take, the foe is Disarmed for rank rounds (status:
# Effects/disarmed.tres: its weapon slot is disabled, Unit.wielding()) and the thief Plunders (Effects/plunder.tres): its own
# weapon's rank, and its damage on strength attacks, up by the skill's rank for as long as that foe stays disarmed by it
# (Unit.weapon_rank()). A hit on the thief from the disarmed foe, or from a friend of it no further off than the lower of the two's
# dex mods (at least 1), ends it (answered(): Battle's hit signal).

const PLUNDER: Effect = preload("res://Effects/plunder.tres")


func tried(c: Cast) -> bool:
	return c.target.wielding() != null


func won(c: Cast) -> void:
	var n := c.impact_rank()
	var loot := c.caster.afflict(PLUNDER, n + 1, n)  # + 1: it outlasts the disarm by a turn at most; Unit.weapon_rank() ends it with the disarm
	loot.by = c.target
	loot.total = n


# `u`, the thief, was hit by blow.by while `held` is disarmed (e, a) by it: the foe itself, or a friend of the foe
# within the lower of their dex mods in tiles of the thief, gets its weapon back.
func answered(_b: Battle, held: Unit, e: Effect, _a: Unit.Applied, u: Unit, blow: Dictionary) -> void:
	if e.stat != "disarm":
		return
	var by: Unit = blow.by
	if by != held and not near(held, by, u):
		return
	held.timed.erase(e)
	Unit.changed()
	if u.timed.has(PLUNDER) and u.timed[PLUNDER].by == held:
		u.timed.erase(PLUNDER)
		Unit.changed()
	held.refit()
	held._arrange()
	u.refit()


# Whether `by`, a friend of the disarmed `held`, is close enough to the thief to give the weapon back by landing a hit.
static func near(held: Unit, by: Unit, thief: Unit) -> bool:
	if not Faction.friends(by.faction, held.faction):
		return false
	return Vector2(by.cell).distance_to(Vector2(thief.cell)) <= maxi(mini(held.mod(&"dexterity"), by.mod(&"dexterity")), 1) + 0.0001


func describe_as(c: Cast) -> String:
	var n := c.impact_rank()
	return "Adjacent only. A hit: a %s, {o:dex mod} + {r:%d} vs the foe's {d:dex mod}. Won, with a weapon to take, the foe is %s for {t:%d round%s}: its weapon slot is disabled. Its weapon rank and strength damage go up by {r:%d} while it is. Ends if the foe, or a friend of it within the lower of their dex mods in tiles, hits the thief" % [
			Glossary.term(&"contest"), n, Glossary.term(&"disarmed", "Disarmed"), n, Prep.s(n), n]
