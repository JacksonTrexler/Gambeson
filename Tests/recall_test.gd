extends Test

# Places and forces remembered (Memories.take(), F132; Unit.recalls): special ground and Locales up to wisdom mod + int mod
# (+ Surveyor rank), squads of others up to wisdom mod + cha mod (+ Spy rank), told roughly (fuzz, count, condition) until
# rank refines them; a rest moves short-term into the (5x bigger) long-term tier; Brain Drain sets aside the short only.

func test_recall() -> void:
	var u := v(1)
	stage(lancin, {u: Vector2i(4, 3), v(3): Vector2i(7, 3), v(4): Vector2i(7, 4), v(2): Vector2i(1, 5)})
	var shrine: Terrain = load("res://Terrain/shrine.tres")
	for c in [Vector2i(5, 3), Vector2i(5, 4), Vector2i(2, 1)]:
		b.lay_layer(c, shrine)
	var yard := Locale.new()
	yard.name = "Yard"
	yard.area = Rect2i(2, 5, 3, 2)
	b.locales = [yard] as Array[Locale]
	for o in [v(3), v(4)]:
		o.squad = &"orcs"
	v(4).hp = 2
	for s in [&"wisdom", &"intelligence", &"charisma"]:
		u.set(s, 10)
	Memories.take(b, u)
	ok(u.recalls.is_empty(), "mods of nothing, slots of nothing: nothing is kept")
	u.wisdom = 14; u.intelligence = 12; u.charisma = 10  # +2 +1 -> 3 places; +2 +0 -> 2 forces
	Memories.take(b, u)
	var places := Memories.recalled(u, Memories.PLACE)
	ok(places.size() == 3 and Memories.recalled(u, Memories.FORCE).size() == 1, "the shrine's two tiles are one place, the far shrine and the Yard two more; two foes of a squad are one force: %s" % [u.recalls])
	var f: Dictionary = Memories.recalled(u, Memories.FORCE)[0]
	ok(f.count == 2 and f.name == "orcs" and Memories.condition(f) != f.share, "a force's number is kept and its condition told roughly")
	b.lay_layer(Vector2i(2, 2), shrine); u.cell = Vector2i(3, 2)
	Memories.take(b, u)
	ok(Memories.recalled(u, Memories.PLACE).size() == 3, "past its slots, the oldest place goes")
	u.afflict(effect("surveyor", 2), 9); u.afflict(effect("spy", 2), 9)
	ok(Memories.place_slots(u) == 5 and Memories.detail(u, Memories.PLACE) == 2 and Memories.fuzz(2) < Memories.fuzz(0), "Surveyor adds slots and detail")
	f.count = 9; f.detail = 0
	var rough := Memories.count(f)
	f.detail = 3
	ok(rough == 8 and Memories.count(f) == 9 and Memories.condition(f) != Memories.condition({share = f.share, detail = 0}), "detail refines the count and the condition")
	ok(u.long_recalls.is_empty() and Memories.long_place_slots(u) == 25, "nothing is long-term until a rest; its slots are long_factor times the short ones (Surveyor raises both)")
	Memories.settle(u)
	var long_n := u.long_recalls.size()
	ok(long_n == u.recalls.size() and long_n > 0, "a rest consolidates the short-term into the long-term")
	var kept := u.recalls.size()
	u.afflict(load("res://Effects/forgotten.tres"), 1)
	ok(u.recalls.is_empty() and b.forgotten[u][&"recalls"].size() == kept and u.long_recalls.size() == long_n, "Brain Drain sets the short-term aside; the long-term stays")
	ok(Memories.recalled(u, Memories.PLACE).size() > 0 and Memories.any(u), "what is long-term is still recalled meanwhile")
	var n := 0
	while u.forgotten() and n < 20:
		b.end_turn()
		n += 1
	ok(not u.forgotten() and u.recalls.size() >= kept - 1, "they come back: %d of %d" % [u.recalls.size(), kept])


# What it recalls steers the AI: a harmful place it can't see costs a walk (Memories.dread()), a force pulls the bold and repels the timid (pull()).
func test_recalls_steer() -> void:
	var u := v(1)
	u.recalls = [{kind = Memories.PLACE, key = "p", name = "Pit", cell = Vector2i(3, 3), detail = 3, bad = true, since = 0}, {kind = Memories.FORCE, key = "f", name = "orcs", cell = Vector2i(6, 3), detail = 0, since = 0, count = 3, share = 1.0}] as Array[Dictionary]
	ok(Memories.dread(u, Vector2i(3, 3)) == Battle.SUSPECT_TILES and Memories.dread(u, Vector2i(5, 3)) == 0.0 and Memories.pull(u, Vector2i(6, 3), -1) < 0.0 and Memories.pull(u, Vector2i(6, 3), 1) > 0.0 and Memories.pull(u, Vector2i(30, 3), 1) == 0.0, "a remembered pit weighs on a walk, a remembered force draws or repels")
