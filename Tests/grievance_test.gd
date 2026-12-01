extends Test

# Grievance (Skills/grievance.tres, Behaviours/grievance.gd; docs/plans/w25-grievance.md): a subtle, blurry curse that sours bonds
# (Bonds.dampen()) for rank rounds - one foe with each of its teammates, several with one another (n - 1 share, a pair the most) -
# after each target's difficult wis save; Check.blur() ramps a close save into a part of it; Perception.noticed() and HUD._understood()
# tell it only to a viewer passing an easy wis/cha check, the rest see a mood.

var grievance: Skill = load("res://Skills/grievance.tres")


# v(1) casts Grievance at `rank` on v(3), the nearest foes (v(4), v(2): nemes) beside it; their wis `wis` (-30 never saves, 60 always),
# v(4)'s `wis4` where given. `one`: only v(3) near (the others far off).
func cast_at(rank: int, wis: int, one := 0, wis4 := -99) -> void:
	v(1).learned.clear()
	v(1).learned.append(slot(grievance, rank)); v(1).sync_bar()
	stage(lancin, {v(1): Vector2i(2, 3), v(3): Vector2i(3, 3), v(4): Vector2i(3, 4) if not one else Vector2i(8, 7), v(2): Vector2i(4, 3) if not one else Vector2i(8, 6)})
	v(1).charisma = 10
	v(1).refresh()
	v(1).energy = 10
	for u in [v(2), v(3), v(4)]:
		u.faction = nemes
		u.wisdom = wis
		soak(u)
	if wis4 != -99:
		v(4).wisdom = wis4
	b.cast(v(1), grievance, v(3))


func test_blur() -> void:
	ok(Check.blur(-9, 20) == 1.0 and Check.blur(9, 20) == 0.0, "short or over by a third (6.6) of the DC and more: all of it, none of it")
	ok(is_equal_approx(Check.blur(0, 20), 0.5), "dead on: half")
	ok(Check.blur(-3, 20) > 0.5 and Check.blur(-3, 20) < 1.0 and Check.blur(3, 20) < 0.5 and Check.blur(3, 20) > 0.0, "close either side: a part, more for a near fail than a near pass")
	ok(Check.blur(-2, 20) > Check.blur(0, 20) and Check.blur(0, 20) > Check.blur(2, 20), "sliding with the margin")
	var vs := Check.Contest.new()
	vs.mine = Check.Roll.new(); vs.mine.total = 11
	vs.theirs = Check.Roll.new(); vs.theirs.total = 10
	vs.won = true
	ok(Check.blurred([&"blurry"], vs) > 0.0 and Check.blurred([], vs) == 0.0, "only a blurry effect blurs: another stops dead on a pass")


# One foe: its bond with each teammate falls a rung a rank; the pair, the three share it (n - 1); a save stops it, a pair's half; it lapses.
func test_bonds() -> void:
	var bo := b.bonds
	cast_at(1, -30, 1)
	ok(is_equal_approx(bo.of(v(3), v(4)), -Bonds.STEP) and is_equal_approx(bo.of(v(3), v(2)), -Bonds.STEP) and bo.of(v(4), v(2)) == 0.0 and bo.of(v(1), v(3)) == 0.0,
			"rank I, one foe: its bond with each teammate down a rung, the others' not (%s)" % bo.of(v(3), v(4)))
	b.end_turn()
	ok(bo.of(v(3), v(4)) != 0.0, "a round lasts both sides' turns")
	b.end_turn()
	ok(bo.of(v(3), v(4)) == 0.0, "gone after rank (1) rounds")
	cast_at(2, -30)
	ok(is_equal_approx(bo.of(v(3), v(4)), -Bonds.STEP * 2.0) and bo.of(v(3), v(2)) == 0.0,
			"rank II, a pair (the aimed one and the next nearest): 2 rungs, with one another only (%s)" % bo.of(v(3), v(4)))
	cast_at(3, -30)
	ok(is_equal_approx(bo.of(v(3), v(4)), -Bonds.STEP * 1.5) and is_equal_approx(bo.of(v(4), v(2)), -Bonds.STEP * 1.5) and is_equal_approx(bo.of(v(3), v(2)), -Bonds.STEP * 1.5),
			"rank III, three: 3 rungs shared by n - 1 = 2, on each pair (%s)" % bo.of(v(3), v(4)))
	cast_at(2, 60)
	ok(bo.of(v(3), v(4)) == 0.0 and bo.of(v(3), v(1)) == 0.0, "every save passed: nothing")
	cast_at(2, 60, 1)
	ok(bo.of(v(3), v(4)) == 0.0 and bo.of(v(3), v(2)) == 0.0, "a single save passed: nothing")
	cast_at(2, -30, 0, 60)
	ok(is_equal_approx(bo.of(v(3), v(4)), -Bonds.STEP), "one of the pair saves: half (%s)" % bo.of(v(3), v(4)))


# The HUD: a viewer passing the easy wis/cha check follows the skill; a dull one sees a mood and a mad emote.
func test_seen() -> void:
	v(4).wisdom = 60; v(4).charisma = 60
	v(2).wisdom = -30; v(2).charisma = -30
	ok(Perception.noticed(v(4), v(3), grievance) and not Perception.noticed(v(2), v(3), grievance), "noticed by the sharp, not the dull")
	ok(Perception.noticed(v(2), v(3), strike) and Perception.noticed(v(2), v(2), grievance), "an ordinary skill, or one's own: plain to all")
	await grievance_seen(false)
	await grievance_seen(true)


func grievance_seen(sharp: bool) -> void:
	stage(nemes, {v(1): Vector2i(3, 3), v(2): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	for u in [v(1), v(2)]:
		u.wisdom = 60 if sharp else -30
		u.charisma = 60 if sharp else -30
		soak(u)
	v(3).learned.append(slot(grievance, 2)); v(3).sync_bar()
	v(3).charisma = 10
	var h := await hud(v(1))
	b.cast(v(3), grievance, v(1))
	var text := h.log_box.get_parsed_text()
	var labels := h.overlay.top.get_children().filter(func(f): return f is Label).map(func(f): return f.text)
	if sharp:
		ok("Grievance" in text and "getting along" not in text and Emotes.symbol("mad") not in labels, "a sharp eye follows it: its name (%s)" % text)
	else:
		ok("Grievance" not in text and "getting along" in text and Emotes.symbol("mad") in labels, "a dull one: a mood and a mad face (%s) %s" % [text, labels])
	h.free()
