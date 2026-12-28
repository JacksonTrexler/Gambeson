extends Test

# A unit's effects are found once and kept across stretches (Unit.begin_read()) while nothing it is found from has changed (Unit._fx_key()).
# The rule: whatever changes between two stretches, the second reads what a fresh find gives; and an untouched unit keeps its cache.


func _trait(stat: String, amount: float) -> Skill:
	var s := Skill.new()
	s.name = "Test " + stat
	s.passive = true
	s.tags = [&"trait"] as Array[StringName]
	s.effects = [effect(stat, amount)] as Array[Effect]
	return s


# What u's strength reads in a stretch of its own, and outside any (found afresh).
func _in_stretch(u: Unit) -> float:
	Unit.begin_read()
	var r: float = u.stat(&"strength")
	Unit.end_read()
	return r


func test_changes_between_stretches_are_seen() -> void:
	var u := v(1)
	Unit.verify_fx = true
	var stale := Unit.fx_stale
	var plus := _trait("strength", 3)
	var slot_ := slot(plus)
	var gift := Item.new()
	gift.slot = "trinket"
	gift.effects = [effect("strength", 5)] as Array[Effect]
	var table := {
		"a skill learned": func(): u.learned.append(slot_),
		"its switch off": func(): slot_.on = false,
		"its switch on": func(): slot_.on = true,
		"a status": func(): u.afflict(effect("strength", 7), 3),
		"the status gone": func(): u.timed.clear(),
		"disabled": func(): u.disable(plus, 3),
		"an item worn": func(): u.trinket = gift,
		"the item off": func(): u.trinket = null,
		"a base stat": func(): u.strength += 2,
	}
	var base: float = _in_stretch(u)
	for what: String in table:
		var kept: float = _in_stretch(u)  # (the cache is held, and found)
		table[what].call()
		var fresh: float = u.stat(&"strength")  # outside a stretch: found afresh
		ok(_in_stretch(u) == fresh, "%s: the next stretch reads %s, not the %s it kept" % [what, fresh, kept])
		if what == "a skill learned":
			ok(fresh == base + 3, "a trait's +3 reads (%s from %s)" % [fresh, base])
	ok(Unit.fx_stale == stale, "no carried cache was stale")
	u.learned.erase(slot_)
	Unit.verify_fx = false


func test_untouched_unit_keeps_its_effects() -> void:
	var u := v(1)
	Unit.begin_read()
	var first: Array = u._held_fx(null).all
	Unit.end_read()
	Unit.begin_read()
	ok(is_same(u._held_fx(null).all, first), "nothing changed: the next stretch holds the same effects")
	Unit.end_read()
	u.hp -= 1  # (what changes between its stretches in a fight: not what its effects are found from)
	Unit.begin_read()
	ok(is_same(u._held_fx(null).all, first), "its HP is not part of them")
	Unit.end_read()


# An AI turn is one stretch (Unit.hold_turn()): what it found holds between its changes, and each change made at the turn's level - an action
# (Journal: put by, Unit.suspend()) or one outside them (Unit.changed(): a status, a switch, suspicion) - is read afresh after it, as with no turn stretch.
func test_turn_stretch_finds_afresh_after_a_change() -> void:
	var u := v(1)
	var o := v(3)
	var plus := _trait("strength", 3)
	var slot_ := slot(plus)
	u.learned.append(slot_)
	u.afflict(effect("trickery", 6), 9)  # (it lies: what o makes of its trick drops with o's suspicion, Perception.trick_rank())
	var gift := Item.new()
	gift.slot = "trinket"
	gift.effects = [effect("strength", 5)] as Array[Effect]
	var strength := func() -> float: return u.stat(&"strength")
	var table := {
		"a status": [func(): u.afflict(effect("strength", 7), 3), strength],
		"a switch off": [func(): slot_.on = false, strength],
		"suspicion": [func(): b.suspect(o, u, 2, true), func() -> float: return Perception.trick_rank(u, o, b)],
		"an action": [func(): b.equip(u, gift), strength],
	}
	for what: String in table:
		var level := Unit.hold_turn()
		var before: float = table[what][1].call()  # (found, and held for the stretch)
		table[what][0].call()
		var held: float = table[what][1].call()
		Unit.release_turn(level)
		var fresh: float = table[what][1].call()
		ok(held == fresh and fresh != before, "%s inside a turn's stretch: read afresh (%s), not kept (%s)" % [what, held, before])
	ok(Unit.reading == 0, "the turn's stretch closed")
	u.learned.erase(slot_)


# A cast is one stretch of its own (Journal.HELD, Unit.hold_action()): each change in it (AP paid, a blow, a status, suspicion) ends what was
# found before it (Unit.changed()), so every read and held value inside reads what a fresh find gives (verify: Unit._stamp(), Battle._verify_read()),
# and what it really does still wakes passives as outside one (Unit.planning() false at its level, true in a stretch inside it).
func test_cast_stretch_reads_afresh_after_each_change() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	soak(v(3))
	v(1).learned.append(slot(hex)); v(1).sync_bar()
	v(1).afflict(effect("trickery", 6), 9)  # (it lies: v(3)'s read of it moves with suspicion)
	Unit.verify_fx = true
	var stale := Unit.fx_stale
	var levels: Array = []
	b.used.connect(func(_c, _s, _t, _d): levels.append([Unit.reading, Unit.planning()]), CONNECT_ONE_SHOT)
	for i in 3:
		v(1).ap = v(1)._pools(false)  # (AP for each Strike)
		b.cast(v(1), strike, v(3))
	b.cast(v(1), hex, v(3))
	ok(Unit.fx_stale == stale, "no read or held value in a cast was stale (%d)" % (Unit.fx_stale - stale))
	ok(levels.size() == 1 and levels[0][0] > 0 and not levels[0][1], "inside a cast: a stretch (%s), and what happens is no plan" % [levels])
	ok(Unit.reading == 0, "the cast's stretch closed")
	Unit.begin_read()
	ok(Unit.planning(), "a plain stretch is planning")
	Unit.end_read()
	Unit.verify_fx = false
