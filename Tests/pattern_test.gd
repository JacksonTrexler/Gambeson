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
			if not beh.has_method("footprint") or not (beh.get_script().resource_path.get_file().get_basename() in ["layer", "zone", "cone", "fireball", "flamewall"]):
				continue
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
					var lv: Dictionary = beh.levels(c, at) if beh.has_method("levels") else (b.zone_levels(c.impact_rank(), at) if &"kind" in beh else {})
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
