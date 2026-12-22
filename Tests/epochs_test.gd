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
