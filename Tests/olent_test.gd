extends Test

# The Olent (Factions/olent.tres): a neutral, aloof void side. Aloof (Faction.aloof): it leaves everyone be and is left be - nobody's
# target, a cost to an area that would catch it (AI._spill) - until a blow passes between it and someone (Battle.grudge(), off
# Unit.wrongs): then that unit and it are foes, and nobody else is. And what a faction hands each of its units as it joins the field
# (Battle.issue()): its tags (void), a temperament from its pool (adjective + temper) and its standing issue (a gambeson).

var olent: Faction = load("res://Factions/olent.tres")


func olent_at(id: String, c: Vector2i) -> Unit:
	return b.summon(load("res://Scenes/%s.tscn" % id), olent, c)


func test_aloof_until_a_blow() -> void:
	var o := olent_at("olent_knight", Vector2i(5, 3))
	stage(lancin, {v(1): Vector2i(4, 3), v(2): Vector2i(4, 5), v(3): Vector2i(8, 3), o: Vector2i(5, 3)})
	ok(b.read(v(1), o).attitude(v(1)) == &"ignore" and b.read(o, v(1)).attitude(o) == &"ignore", "neither side takes the other for a foe: left be both ways")
	ok(b.read(v(3), o).attitude(v(3)) == &"ignore", "nor does a third side")
	ok(AI._spill(v(1), b.read(v(1), v(3))) > 0.0 and AI._spill(v(1), b.read(v(1), v(2))) < 0.0 and AI._spill(v(1), b.read(v(1), o)) < 0.0, "an area counts a foe for, an ally and a neutral against")
	v(1).refresh()
	AI.act(b, v(1))
	ok(o.hp == o.max_hp, "its turn doesn't touch the Olent beside it")
	o.bio = Bio.new()
	o.bio.behaviour = &"brave"  # turns at one rung (NeutralTuning.limits)
	b.used.emit(v(1), strike, o, 3)
	ok(is_equal_approx(b.bonds.of(v(1), o), -NeutralTuning.current().wrong) and b.read(v(1), o).attitude(v(1)) == &"ignore", "a blow on it costs bond, not yet a rung: still left be")
	b.used.emit(v(1), strike, o, 3)
	ok(b.read(v(1), o).attitude(v(1)) == &"foe" and b.read(o, v(1)).attitude(o) == &"foe", "a rung of it gone, and it and the one who struck are foes")
	ok(b.read(v(2), o).attitude(v(2)) == &"foe" and b.read(o, v(3)).attitude(o) == &"ignore", "so is the striker's whole side, and nobody else")
	ok(AI._spill(v(1), b.read(v(1), o)) > 0.0, "and it is a target in an area now")


# Battle.can_act: an aloof side that has turned on no one has no turn to show (the HUD skips its band); once it has, it does.
func test_aloof_side_has_no_turn() -> void:
	var o := olent_at("olent_knight", Vector2i(5, 3))
	stage(lancin, {v(1): Vector2i(4, 3), v(2): Vector2i(4, 5), v(3): Vector2i(8, 3), o: Vector2i(5, 3)})
	for u: Unit in b.units.values():
		u.refresh()
	ok(not b.can_act(olent) and b.can_act(lancin), "the camp at peace: nothing to show; the others can act")
	o.bio = Bio.new()
	o.bio.behaviour = &"brave"
	b.used.emit(v(1), strike, o, 3)
	b.used.emit(v(1), strike, o, 3)
	ok(b.can_act(olent), "turned on someone: its turn is a turn")


# A side turns on a faction by temper: two brave (one rung) turn on their own bond, a compliant one (three) follows once half the side
# has, an opportunist (an individualist) never follows but turns on its own bond like anyone.
func test_side_splits() -> void:
	var ids := {&"brave": [Vector2i(5, 3), Vector2i(6, 3)], &"opportunistic": [Vector2i(5, 4)], &"compliant": [Vector2i(6, 4)]}
	var by_temper := {}
	var at := {v(1): Vector2i(2, 3), v(2): Vector2i(2, 5), v(3): Vector2i(8, 3)}
	for t: StringName in ids:
		for c: Vector2i in ids[t]:
			var u := olent_at("olent_knight", c)
			u.bio = Bio.new()
			u.bio.behaviour = t
			by_temper.get_or_add(t, []).append(u)
			at[u] = c
	stage(lancin, at)
	var brave: Array = by_temper[&"brave"]
	var solo: Unit = by_temper[&"opportunistic"][0]
	var meek: Unit = by_temper[&"compliant"][0]
	var foe := func(u: Unit) -> bool: return b.read(u, v(1)).attitude(u) == &"foe"
	for i in 2:
		b.used.emit(v(1), strike, brave[0], 3)
	ok(foe.call(brave[0]) and not foe.call(brave[1]) and not foe.call(meek) and not foe.call(solo), "two blows turn the one struck (brave: a rung); a quarter of the side is not the side")
	for i in 2:
		b.used.emit(v(1), strike, brave[0], 3)
	ok(foe.call(brave[1]) and foe.call(meek), "its neighbours lose bond too (witnesses); half the side has turned, and the compliant one follows")
	ok(not foe.call(solo) and b.read(solo, v(2)).attitude(solo) == &"ignore", "the opportunist goes its own way: left be, and leaving the striker's side be")
	for i in 4:
		b.used.emit(v(1), strike, solo, 3)
	ok(foe.call(solo) and b.read(solo, v(2)).attitude(solo) == &"foe", "struck enough itself, it turns on its own bond")
	ok(b.read(v(3), brave[0]).attitude(v(3)) == &"ignore" and b.read(brave[0], v(3)).attitude(brave[0]) == &"ignore", "a third side is left be throughout")


func test_issue() -> void:
	var words := {}
	for i in 8:
		var o := olent_at("olent_archer", Vector2i(2 + i, 1))
		var word: String = o.bio.adjectives[-1]
		words[word] = true
		ok(o.has_tag(&"void") and o.armor != null and o.trinket == null, "tagged void, in the faction's gambeson, no trinket")
		ok(olent.temperaments.has(word) and o.bio.behaviour == olent.temperaments[word], "its temper is the one its word maps to (%s)" % word)
	ok(words.size() >= 3, "each draws from the pool: %s" % [words.keys()])
	ok(not v(1).has_tag(&"void") and (v(1).bio == null or v(1).bio.adjectives.is_empty()), "another side is issued nothing")
	ok(olent.temperaments.values().all(func(t: StringName): return t in Bio.BEHAVIOURS), "every temperament is a temper the AI knows")
