extends SceneTree

# The AI's use of each skill, in mock battles (Scripts/Analytics.gd, Util/ANALYTICS.md; the nightly's "AI skill use" section reads it).
#   godot --headless --path . -s Tests/sims/skill_use.gd -- [n=12] [size=5] [skills=8] [rounds=25] [tag=local] [out=reports/analytics/<today>]
# Seeded fights between two sides of random classes (every Roles/*.tres but the monster): each unit learns `skills` random actives
# from its class's whole tree (not only the open ones), all played by AI.act. Per seed and skill one `ai_skill_use` JSON line goes to
# <out>/ai_skill_use.<tag>.jsonl (replaced each run). Not in the suite.

const FIELD_SCRIPT := "res://Tests/sims/field.gd"
const FIELD := Vector2i(24, 20)
const GAP := 8
const SKIP_ROLES := ["monster"]


func _initialize() -> void:
	var n := 12
	var size := 5
	var skills := 8
	var rounds := 25
	var tag := "local"
	var out := "reports/analytics/" + Time.get_date_string_from_system()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("size="):
			size = int(a.substr(5))
		elif a.begins_with("skills="):
			skills = int(a.substr(7))
		elif a.begins_with("rounds="):
			rounds = int(a.substr(7))
		elif a.begins_with("tag="):
			tag = a.substr(4)
		elif a.begins_with("out="):
			out = a.substr(4)
	var roles: Array[Resource] = []
	for fn in DirAccess.get_files_at("res://Roles"):
		if fn.ends_with(".tres") and fn.get_basename() not in SKIP_ROLES:
			roles.append(load("res://Roles/" + fn))
	var probe: Variant = load(FIELD_SCRIPT).new()
	probe.isolate()
	Stats.enabled = false
	Analytics.rec = Analytics.new()
	var lines: Array[String] = []
	var picker := RandomNumberGenerator.new()
	for seed in n:
		picker.seed = seed * 31 + 7
		var f: Variant = load(FIELD_SCRIPT).new()
		await f.open(self, seed, FIELD.x, FIELD.y)
		for s in [[f.lancin, 2], [f.nemes, 2 + GAP]]:
			for i in size:
				var role: Resource = roles[picker.randi() % roles.size()]
				var u: Unit = f.add(s[0], role, Vector2i(s[1] + i / 5, 3 + (i % 5) * 3), "%s%d" % [s[0].name.left(1), i], 0)
				_learn(f, u, role, skills, picker)
		for u: Unit in f.b.units.values():
			u.suspicion.clear()
			for t: Unit in f.b.units.values():
				if u.faction != t.faction and Perception.cover(f.b, t) == 0:
					f.b.sighted(u.faction, t, t.cell)
		for r in rounds:
			for side: Faction in [f.lancin, f.nemes]:
				f.b.turn = side
				f.play(side)
				if f.b.phase != Battle.Phase.TURNS:
					break
			if f.b.phase != Battle.Phase.TURNS:
				break
		lines.append_array(Analytics.rec.flush(seed))
		f.close()
		await process_frame
	Analytics.rec = null
	var dir := ProjectSettings.globalize_path("res://" + out)
	DirAccess.make_dir_recursive_absolute(dir)
	var file := FileAccess.open("%s/ai_skill_use.%s.jsonl" % [dir, tag], FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("ANALYTICS ai_skill_use: %d seeds, %d rows -> %s/ai_skill_use.%s.jsonl" % [n, lines.size(), out, tag])
	probe.clean_up()
	quit()


# Up to `count` random actives from anywhere in the role's tree (a skill's prerequisites are not asked: a held skill is the question).
# One nothing it holds could ever pay for (no funding at full pools: a Power skill without the star lattice) is drawn but not learned:
# never cast for want of a pool is the harness's doing, not the AI's (docs/plans/w79-ai-unused.md). The draws stay as they were.
func _learn(f: Variant, u: Unit, role: Resource, count: int, picker: RandomNumberGenerator) -> void:
	var pool: Array[Skill] = []
	for s in role.offered():
		if s and not s.passive and not s.stub and (s.ap > 0.0 or s.hostile) and s not in pool and not u.learned.any(func(x: Slot): return x.skill == s):
			pool.append(s)
	var got := 0
	var kept := 0
	while got < count and not pool.is_empty():
		var s: Skill = pool.pop_at(picker.randi() % pool.size())
		got += 1
		if u.funding(s) != null:
			u.learned.append(f.slot(s))
			kept += 1
	if kept > 0:
		f.roomy(u, kept)
	u.sync_bar()
	u.refresh()
