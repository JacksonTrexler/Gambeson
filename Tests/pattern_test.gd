extends Test

# Targeting patterns (Scripts/Pattern.gd; docs/plans/w93-pattern.md): one footprint atom the area behaviours read (layer, zone, cone,
# fireball, flamewall; Blast). The fixture is every area skill's footprint at ranks I-V from a fixed caster at two aims, dumped
# before the lift: a footprint, its order and its levels must not move. GAMBESON_DUMP_FIXTURE=1 rewrites it (only on purpose).

const FIXTURE := "res://Tests/pattern_fixture.json"
const CASTER := Vector2i(2, 3)
const AIMS: Array[Vector2i] = [Vector2i(5, 3), Vector2i(4, 5)]


# Every skill with an area behaviour -> aim -> rank -> [[x, y, level], ...] in the order it lays them.
func footprints() -> Dictionary:
	stage(lancin, {v(1): CASTER})
	v(1).charisma = 14  # Fogbank's radius_mod: + 2
	v(1).refresh()
	var out := {}
	for f in DirAccess.get_files_at("res://Skills"):
		if not f.ends_with(".tres"):
			continue
		var s: Skill = load("res://Skills/" + f)
		for beh: Behaviour in s.behaviours:
			if not beh.has_method("footprint") or not (beh.get_script().resource_path.get_file().get_basename() in ["layer", "zone", "cone", "fireball", "flamewall", "star_place"]):
				continue
			if beh.get_script().resource_path.get_file() == "star_place.gd" and beh.shape not in [&"point", &"line"]:
				continue  # a star bridge, pair or nest is not a pattern
			var per := {}
			for at in AIMS:
				var ranks := {}
				for r in range(1, 6):
					var c := Behaviour.Cast.new()
					c.battle = b
					c.caster = v(1)
					c.skill = s
					c.rank = r
					c.mods = v(1).mods(s)
					var lv: Dictionary = beh.levels(c, at) if beh.has_method("levels") else {}
					var rows := []
					for t: Vector2i in beh.footprint(c, at):
						rows.append([t.x, t.y, lv.get(t, 0)])
					ranks[str(r)] = rows
				per["%d,%d" % [at.x, at.y]] = ranks
			out[f.get_basename()] = per
	return out


func test_footprints() -> void:
	var now := footprints()
	if OS.get_environment("GAMBESON_DUMP_FIXTURE") == "1":
		var w := FileAccess.open(FIXTURE, FileAccess.WRITE)
		w.store_string(JSON.stringify(now, "", true))
		w.close()
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var ids := now.keys(); ids.sort()
	var had := was.keys(); had.sort()
	ok(now.size() >= 7 and ids == had, "every area skill is in the fixture: %s" % [now.keys()])
	for id: String in was:
		ok(JSON.stringify(JSON.parse_string(JSON.stringify(now.get(id, {})))) == JSON.stringify(was[id]), "%s's footprint at ranks I-V is as it was" % id)


# The kinds with no shipped skill yet, pure (no Battle): their tiles and levels from a caster at (0,0) aiming at (4,0).
func test_kinds() -> void:
	var at := func(k: StringName, n := 2, less := 0) -> Dictionary: return Pattern.of(k, n, less).levels(Vector2i.ZERO, Vector2i(4, 0), 3, 9.0)
	ok(at.call(&"ring", 2).size() == 8 and not at.call(&"ring", 2).has(Vector2i(4, 0)) and at.call(&"ring", 2).has(Vector2i(6, 0)), "a ring is the burst's edge only")
	ok(at.call(&"line", 3, 1) == {Vector2i(1, 0): 3, Vector2i(2, 0): 2, Vector2i(3, 0): 1}, "a line runs from the caster toward the cell, a level less a tile on")
	ok(at.call(&"cross", 1).keys() == [Vector2i(4, 0), Vector2i(5, 0), Vector2i(3, 0), Vector2i(4, 1), Vector2i(4, -1)], "a cross: the cell and its straight lines")
	var cone := Pattern.of(&"cone", 3)
	cone.width = 90.0
	var lv := cone.levels(Vector2i.ZERO, Vector2i(4, 0), 1, 0.0)
	ok(lv.has(Vector2i(3, 0)) and lv.has(Vector2i(2, 2)) and not lv.has(Vector2i(1, 2)) and not lv.has(Vector2i.ZERO), "a cone: within its width, never the caster's tile")
	var chain := Pattern.of(&"chain", 2)
	chain.hops = 2
	var units := [Vector2i(5, 1), Vector2i(6, 1), Vector2i(9, 9)]
	ok(chain.levels(Vector2i.ZERO, Vector2i(4, 0), 1, 0.0, Callable(), -1.0, func(t: Vector2i) -> bool: return t in units).keys() == [Vector2i(4, 0), Vector2i(5, 1), Vector2i(6, 1)],
			"a chain hops to the nearest unit within its size, hops times")
	ok(Pattern.of(&"burst").label() == "Burst ??" and Pattern.new().valid() and not Pattern.of(&"blob").valid(), "an AI-made label on a plain id; an unknown kind is refused")


# A behaviour's pattern is what it lands on, not only what it draws: Solar given a burst round the cell hits a unit outside its cone.
func test_behaviour_pattern() -> void:
	var s: Skill = load("res://Skills/solar.tres").duplicate()
	var cone: Behaviour = s.behaviours[0].duplicate()
	cone.pattern = Pattern.of(&"burst", 1)
	s.behaviours = [cone] as Array[Behaviour]
	v(1).learned.append(slot(s, 1)); v(1).sync_bar()
	stage(lancin, {v(1): Vector2i(2, 3), v(3): Vector2i(3, 4)})  # v(3) beside the aimed cell, off the cone's line
	v(1).refresh()
	v(1).energy = 99
	var hp := v(3).hp
	ok(Vector2i(3, 4) in cone.footprint(_cast(s), Vector2i(3, 3)), "its footprint is its pattern's")
	b.cast_at(v(1), s, Vector2i(3, 3))
	ok(v(3).hp < hp, "and so is who it lands on (%d -> %d)" % [hp, v(3).hp])


func _cast(s: Skill) -> Behaviour.Cast:
	var c := Behaviour.Cast.new()
	c.battle = b
	c.caster = v(1)
	c.skill = s
	c.mods = v(1).mods(s)
	return c


# The forge's preview (Scripts/Builders/PatternView.gd): what it draws is the pattern's levels at the rank picked.
func test_view() -> void:
	var view := PatternView.new()
	view.pattern = Pattern.of(&"wall")
	ok(view.shown.size() == 3, "rank I: the cell and one to either side")
	view.rank = 3
	ok(view.shown == view.pattern.levels(view.caster, view.aim, 3, 3.0, func(t: Vector2i) -> bool: return t.x >= 0 and t.y >= 0 and t.x < view.cols and t.y < view.rows)
			and view.shown.size() == 7, "rank III: three to either side")
	view.free()
