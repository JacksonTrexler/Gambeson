extends Test

# Reeds (Terrain/reeds.tres, the brush tag, F139): dearer to wade, a bonus to concealment, and brush blocks sight
# (Battle.screened()) and has whoever rests on it try to hide (Battle.lie_low()).


func hiding(u: Unit) -> bool:
	return u.timed.keys().any(func(e: Effect): return e.stat == "concealment")


func test_rest_conceals() -> void:
	stage(lancin, {v(1): Vector2i(2, 3), v(2): Vector2i(5, 3), v(3): Vector2i(7, 3)})
	var reeds: Terrain = load("res://Terrain/reeds.tres")
	b.paint(Vector2i(2, 3), reeds)
	ok(b.terrain(Vector2i(2, 3)) == reeds and &"brush" in reeds.tags and reeds.enter > load("res://Terrain/shallows.tres").enter, "reeds: brush, dearer to enter than shallows")
	b.end_turn()  # v(1) and v(2) stood still: rested
	ok(hiding(v(1)), "it rested in the reeds and tried to hide")
	ok(not hiding(v(2)), "on grass, resting hides no one")
	stage(lancin, {v(1): Vector2i(2, 3), v(3): Vector2i(3, 3)})
	v(1).timed.clear()
	v(1).refresh()
	b.cast(v(1), strike, v(3))  # it acted
	b.end_turn()
	ok(not hiding(v(1)), "a turn spent acting isn't a rest")


func test_screens_sight() -> void:
	stage(lancin, {v(1): Vector2i(1, 3), v(3): Vector2i(6, 3)})
	b.sight = true
	v(1).wisdom = 10  # sees 10 tiles, makes out how things look within 5
	ok(b.in_range(v(1), v(3)) == 2, "in the open it makes it out")
	b.paint(Vector2i(3, 3), load("res://Terrain/reeds.tres"))
	ok(b.in_range(v(1), v(3)) == 0, "reeds between: it can't make it out")
	b.move(v(3), Vector2i(3, 3))
	ok(b.in_range(v(1), v(3)) > 0, "standing in the reeds, not beyond them: seen")
	b.move(v(3), Vector2i(6, 6))
	ok(b.in_range(v(1), v(3)) > 0, "another way round the reeds: seen")


# Weeds and Foliage (F156) are reeds without the water; tall grass is difficult ground, not brush. The museum's temples (F154) are Locales.
func test_weeds_foliage_tall_grass() -> void:
	stage(lancin, {v(1): Vector2i(1, 3), v(3): Vector2i(6, 3)})
	for id in ["weeds", "foliage"]:
		var t: Terrain = load("res://Terrain/%s.tres" % id)
		ok(&"brush" in t.tags and &"water" not in t.tags and &"wet" not in t.tags and t.depth == 0 and not t.douses and t.enter == load("res://Terrain/reeds.tres").enter, "%s: reeds' brush rules, no water" % id)
	var tall: Terrain = load("res://Terrain/tall_grass.tres")
	ok(&"brush" not in tall.tags and tall.enter > 1, "tall grass is difficult, not brush")
	b.sight = true
	v(1).wisdom = 10
	b.paint(Vector2i(3, 3), load("res://Terrain/foliage.tres"))
	ok(b.in_range(v(1), v(3)) == 0, "foliage screens sight like reeds")
	var holy: Locale
	var unholy: Locale
	for l in b.locales:
		holy = l if l.name == "Holy temple" else holy
		unholy = l if l.name == "Unholy temple" else unholy
	ok(holy != null and unholy != null, "the museum has both temples as Locales")
	holy.lay(b)  # the tests' museum doesn't lay them on its own (Battle.lay_locales)
	unholy.lay(b)
	ok(_count(holy, "shrine") >= 3 and _count(holy, "trap") == 0, "the holy temple: several healing shrines")
	ok(_count(unholy, "energizing_shrine") == 1 and b.terrain(unholy.center()).name == "Energizing shrine" and _count(unholy, "trap") > 0 and _count(unholy, "stew") > 0 and _count(unholy, "shrine") == 0, "the unholy temple: hidden traps, stew, one energizing shrine at its centre")


func _count(l: Locale, id: String) -> int:
	var n := 0
	for x in range(l.area.position.x, l.area.end.x):
		for y in range(l.area.position.y, l.area.end.y):
			var t := b.terrain(Vector2i(x, y))
			n += int(t.resource_path.get_file() == "%s.tres" % id)
	return n
