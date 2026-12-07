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
	o.hit(3.0, [], v(1))
	ok(b.read(v(1), o).attitude(v(1)) == &"foe" and b.read(o, v(1)).attitude(o) == &"foe", "a blow on it, and it and the one who struck are foes")
	ok(b.read(v(2), o).attitude(v(2)) == &"ignore" and b.read(o, v(2)).attitude(o) == &"ignore", "the rest are still left be")
	ok(AI._spill(v(1), b.read(v(1), o)) > 0.0, "and it is a target in an area now")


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
