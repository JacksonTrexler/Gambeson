extends Test

# Snatch (Skills/snatch.tres, Behaviours/snatch.gd; t4 of the Knave tree, a Rogue's own and God.pool's Ruffianism prowess):
# 1d4 + dex, adjacent; a hit: dex contest vs the foe; won (and the foe has a weapon), it is Disarmed for rank
# rounds (its weapon slot disabled: Unit.wielding()) and the thief's weapon rank (and strength damage) is up by
# rank while it stays so; the foe, or a friend within the lower of their dex mods, hitting the thief ends it.

var snatch: Skill = load("res://Skills/snatch.tres")
var dagger: Item = load("res://Items/dagger.tres")


# v(1) with snatch at rank r beside v(3), both with daggers and deep HP; its attack sure to hit (v(3) Defense -100).
func duel_armed(r := 2) -> Unit:
	var t := duel(snatch, r)
	v(1).equip(dagger)
	t.equip(dagger)
	soak(v(1))
	soak(t)
	t.afflict(effect("defense", -100), 9)
	return t


func test_disarm() -> void:
	var t := duel_armed(2)
	sure_save_fail(v(1), snatch, t)
	ok(t.has_tag(&"blade") and is_equal_approx(t.stat(&"opening_ap"), 0.2), "armed: its dagger's tag and effects (%s)" % t.stat(&"opening_ap"))
	ok(b.cast(v(1), snatch, t), "used")
	ok(t.disarmed() and t.wielding() == null and t.weapon == dagger, "won: disarmed, the dagger still in its slot")
	ok(not t.has_tag(&"blade") and is_zero_approx(t.stat(&"opening_ap")), "the weapon lends it nothing: no tag, no effects")
	ok(t.timed[load("res://Effects/disarmed.tres") as Effect].turns == 2, "for rank rounds")
	ok(v(1).weapon_rank() == 2 and v(1).weapon_bonus(&"strength") == 2 and is_equal_approx(v(1).stat(&"opening_ap"), 0.2 * 3), "the thief's weapon rank + rank: its effects, its strength damage (%s)" % v(1).stat(&"opening_ap"))
	t.tick()
	ok(t.disarmed() and v(1).weapon_rank() == 2, "still, after one round")
	t.tick()
	ok(not t.disarmed() and t.wielding() == dagger and t.has_tag(&"blade") and v(1).weapon_rank() == 0, "its weapon back after rank rounds, and the thief's loot gone with it")


func test_contest_lost() -> void:
	var t := duel_armed(1)
	v(1).dexterity = 1
	t.dexterity = 60
	ok(b.cast(v(1), snatch, t), "used")
	ok(not t.disarmed() and v(1).weapon_rank() == 0 and t.hp < t.max_hp, "lost the contest: the blow only, nothing snatched")
	var bare := duel_armed(1)
	bare.weapon = null
	sure_save_fail(v(1), snatch, bare)
	b.cast(v(1), snatch, bare)
	ok(not bare.disarmed() and v(1).weapon_rank() == 0, "nothing to take from a foe with no weapon")


func test_ends_on_a_hit() -> void:
	var t := duel_armed(3)
	var ally := v(4)
	stage(nemes, {v(1): Vector2i(4, 3), t: Vector2i(5, 3), ally: Vector2i(6, 3), v(2): Vector2i(3, 3)})
	soak(ally)
	t.dexterity = 14
	ally.dexterity = 14
	sure_save_fail(v(1), snatch, t)
	t.dexterity = 14  # (sure_save_fail left it at 1: the lower of their mods is what reaches)
	b.turn = lancin
	ok(b.cast(v(1), snatch, t) and t.disarmed(), "snatched")
	v(1).hit(3, [&"pierce"] as Array[StringName], v(2))
	ok(t.disarmed(), "a hit from its own side (the thief's friend) doesn't end it")
	v(1).hit(3, [&"fire"] as Array[StringName], null)
	ok(t.disarmed(), "nor a hit from nobody")
	v(1).hit(3, [&"pierce"] as Array[StringName], ally)  # 2 tiles off, dex mods 2: reaches
	ok(not t.disarmed() and v(1).weapon_rank() == 0, "a hit from its friend within the lower dex mod ends it, and the loot")
	v(1).refresh()
	ok(b.cast(v(1), snatch, t) and t.disarmed(), "snatched again")
	b.move(ally, Vector2i(7, 3))  # 3 tiles off
	v(1).hit(3, [&"pierce"] as Array[StringName], ally)
	ok(t.disarmed(), "a friend past that reach doesn't")
	b.move(t, Vector2i(9, 3))  # 5 tiles off
	v(1).hit(3, [&"slash"] as Array[StringName], t)
	ok(not t.disarmed() and t.wielding() == dagger, "its own hit does, wherever it stands")


func test_where() -> void:
	var knave: SkillRoot = load("res://Trees/knave.tres")
	ok(knave.branches.size() == 1 and knave.depth(snatch) == 4 and knave.tag == &"specialist", "the Knave tree: Snatch alone, tier 4, specialist")
	ok(load("res://Roles/rogue.tres").all_tabs().any(func(x: SkillTab): return x.name == "Knave" and x.offers(snatch)), "every Rogue has the Knave tab")
	ok(God.of(&"luun").offers(["Prowess"]).any(func(x: SkillTab): return x.name == "Ruffianism" and x.offers(snatch)), "Ruffianism, a Prowess, offers it")
	ok(not snatch.ai and "disarmed" in snatch.describe(2).to_lower() and "weapon" in snatch.describe(2), snatch.describe(2))
