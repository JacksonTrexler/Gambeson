extends Test

# The quick cast (HUD.quick_cast(), Suggestion.aim_for(), Exhaustion.quick; docs/plans/w80-quickcast.md; the user, F281): a skill the player has selected, used
# again - its number key twice, its slot tapped twice, a pad's confirm on its own unit - is cast at the target its unit would pick itself for that skill, and
# its universal exhaustion (the other skills' pressure) counts at Exhaustion.QUICK; its spam exhaustion (its own repeats) counts as usual.

var kick: Skill = load("res://Skills/kick.tres")
var fireball: Skill = load("res://Skills/fireball.tres")
var heal: Skill = load("res://Skills/heal.tres")


func key(n: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = n
	e.pressed = true
	return e


# v(1) at (4,3) with Strike on slot 0, two foes in reach: v(3) beside it in a bulwark, v(4) bare (the planner prefers the likelier hit), v(3) first in line.
func pair() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(4): Vector2i(4, 4), v(2): Vector2i(1, 1)})
	soak(v(3), 999)
	soak(v(4), 999)
	v(3).armor = bulwark()
	v(3).refresh()
	sharp(v(1))



# The second press casts at the planner's pick (the foe it would finish), the first only selects; each way in reaches it: the key, a tap or click, a pad's confirm.
func test_second_press_casts_at_its_pick() -> void:
	for how in [&"key", &"tap", &"pad"]:
		pair()
		var h := await hud(v(1))
		ok(Suggestion.aim_for(b, v(1), strike, h.command) == v(4), "%s: the planner would take the bare foe, not the armoured one first in line" % how)
		match how:
			&"key": h._unhandled_input(key(KEY_1))
			&"tap": h._click_slot(0)
			&"pad":
				h.use_slot(0)
				h.pads.point(v(1).cell)
		ok(v(4).hp == 999 and v(3).hp == 999 and h.armed == strike, "%s: the first press only selects" % how)
		match how:
			&"key": h._unhandled_input(key(KEY_1))
			&"tap": h._click_slot(0)
			&"pad": h.pads.confirm()
		ok(v(4).hp < 999, "%s: the second press struck the planner's pick (%d)" % [how, v(4).hp])
		ok(v(3).hp == 999 and v(1) in h.command.ordered and v(1).exhaustion.quick == null, "%s: the other foe untouched, the order taken, the quick mark put away" % how)
		h.free()


# Nothing it would cast the skill on: nothing happens, with a short note, and nothing is spent; a self skill used again is as ever.
func test_no_target_no_cost() -> void:
	stage(lancin, {v(1): Vector2i(1, 3), v(3): Vector2i(8, 6), v(4): Vector2i(8, 5), v(2): Vector2i(1, 1)})
	Exhaustion.on = true
	var h := await hud(v(1))
	var ap := v(1).ap_for(&"skill")
	var energy := v(1).energy
	ok(Suggestion.aim_for(b, v(1), strike, h.command) == null, "no foe in reach: no pick")
	h._unhandled_input(key(KEY_1))
	h._unhandled_input(key(KEY_1))
	ok(v(1).ap_for(&"skill") == ap and v(1).energy == energy and v(1).exhaustion.uses.is_empty(), "nothing spent, nothing counted")
	ok(h._note.begins_with("No target") and v(1) not in h.command.ordered, "a short refusal, and no order taken (%s)" % h._note)
	h.free()


# A quick cast pays the universal part of its exhaustion at QUICK and the spam part in full.
func test_quick_exhaustion() -> void:
	pair()
	Exhaustion.on = true
	v(1).learned.append(slot(kick)); v(1).sync_bar()
	var e := v(1).exhaustion
	e.strain(strike, 1.0)  # one repeat of itself waiting
	e.strain(kick, 2.0)  # and a busy turn of others
	var spam := e.spam(strike)
	var other := e.universal(strike)
	ok(is_equal_approx(spam, 1.0) and other > 0.0, "its own repeat and the others' pressure are told apart (%.2f, %.2f)" % [spam, other])
	var fund: Variant = v(1).funding(strike)
	var full := v(1).ap_cost(strike, fund)
	e.quick = strike
	var quick := v(1).ap_cost(strike, fund)
	ok(is_equal_approx(e.of(strike), spam + other * Exhaustion.QUICK) and e.spam(strike) == spam and e.universal(strike) == other, "quick: the pressure is spam + QUICK x the others'; neither part itself changes")
	ok(quick < full and quick > Pricing.ap_for(v(1), strike), "quick cost is under the full one, over a fresh one (%.2f < %.2f)" % [quick, full])
	e.quick = null
	e.quick = kick
	ok(is_equal_approx(v(1).ap_cost(strike, fund), full), "quick for another skill leaves this one's cost whole")
	e.quick = null
	var h := await hud(v(1))
	h._unhandled_input(key(KEY_1))
	var before := e.uses[strike]
	h._unhandled_input(key(KEY_1))
	ok(is_equal_approx(v(1).paid_ap, quick), "the retap paid the quick cost (%.2f, wanted %.2f)" % [v(1).paid_ap, quick])
	ok(is_equal_approx(e.uses[strike], before + 1.0), "and counted as a whole use: spam builds as usual")
	h.free()


# The selected skill's slot previews what its re-tap would cost: its exhaustion pips at the quick rate (a number, no words); another slot, and
# a unit's start slot (nothing tapped yet), show the full one.
func test_slot_previews_quick() -> void:
	pair()
	Exhaustion.on = true
	v(1).learned.append(slot(kick)); v(1).sync_bar()
	var e := v(1).exhaustion
	e.strain(strike, 1.0)
	e.strain(kick, 2.0)
	var full := e.of(strike)
	var quick := e.of(strike, true)
	ok(quick < full, "a quick cast of it is lighter (%.2f < %.2f)" % [quick, full])
	var h := await hud(v(1))
	h._refresh_bar()
	var s0 := h.bar.get_child(0) as SkillSlot
	ok(is_equal_approx(s0.exhausted, full), "nothing tapped: the slot shows the full pressure (%.2f)" % s0.exhausted)
	h._unhandled_input(key(KEY_1))
	h._refresh_bar()
	ok(is_equal_approx(s0.exhausted, quick), "selected, a re-tap is a quick cast: the slot shows %.2f, got %.2f" % [quick, s0.exhausted])
	var s1 := h.bar.get_child(v(1).hotbar.find(kick)) as SkillSlot
	ok(is_equal_approx(s1.exhausted, e.of(kick)), "another slot shows its own full pressure")
	h.free()


# An area blow and a heal: the planner's tile (the cluster of foes) and ally (the wounded one), for the same second press.
func test_area_and_heal() -> void:
	v(1).learned.append(slot(fireball)); v(1).sync_bar()
	v(1).intelligence = 16
	v(1).refresh()
	v(1).energy = v(1).max_energy
	stage(lancin, {v(1): Vector2i(2, 3), v(3): Vector2i(5, 3), v(4): Vector2i(5, 4), v(2): Vector2i(1, 1)})
	for t in [v(3), v(4)]:
		soak(t, 40)
	var h := await hud(v(1))
	var i := v(1).hotbar.find(fireball)
	ok(Suggestion.aim_for(b, v(1), fireball, h.command) is Vector2i, "an area skill: a tile")
	h.use_slot(i)
	ok(h.aiming() and v(3).hp == 40, "the first press aims")
	h.use_slot(i)
	ok(v(3).hp < 40 or v(4).hp < 40, "the second casts it at the planner's tile (%d, %d)" % [v(3).hp, v(4).hp])
	h.free()
	v(1).learned.clear(); v(1).learned.append(slot(heal, 2)); v(1).sync_bar()
	v(1).refresh()
	v(1).energy = v(1).max_energy
	stage(lancin, {v(1): Vector2i(4, 3), v(2): Vector2i(5, 3), v(3): Vector2i(9, 6), v(4): Vector2i(9, 5)})
	soak(v(2), 100)
	v(2).hp = 40
	h = await hud(v(1))
	i = v(1).hotbar.find(heal)
	ok(Suggestion.aim_for(b, v(1), heal, h.command) == v(2), "a heal: the wounded ally")
	h.use_slot(i)
	ok(v(2).hp == 40, "the first press selects")
	h.use_slot(i)
	ok(v(2).hp > 40, "the second mends it (%d)" % v(2).hp)
	h.free()
