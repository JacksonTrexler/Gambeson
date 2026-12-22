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
# Scenarios (docs/plans/w80-sim-maps.md): where a skill the open field can't use has a reasonable use. `focus`: skills a unit whose class
# offers them draws first (with chance `bias` a unit's class is one that does); `hurt`: units start at 40-80% HP; `hidden`: nobody sighted at
# the start; `rounds`; `skills`: draws a unit gets; `power`: units are Powerful (Energy is Power) and full of it; `xs`: the two sides' columns; a unit holding Pray gets a god.
const SCENARIOS := {
	"open": {},
	"choke": {"focus": ["snare", "flamewall", "fogbank", "shields_up", "gank"], "xs": [3, 20], "rounds": 20},
	"water": {"focus": ["well_up", "flamewall", "fogbank", "beastshape", "snare"], "xs": [3, 20], "rounds": 30},
	"long": {"focus": ["pray", "humble", "beastshape", "shields_up"], "hurt": true, "rounds": 40, "bias": 0.7},
	"fog": {"focus": ["clairvoyance", "brain_drain", "darkstone", "gank", "snare"], "hidden": true, "rounds": 30},
	"stars": {"focus": ["starbridge", "starpanel", "starnest", "generator", "startile", "starway"], "xs": [3, 20], "rounds": 30, "bias": 0.9, "power": true, "skills": 6},
}


func _initialize() -> void:
	var n := 12
	var size := 5
	var skills := 8
	var rounds := 0
	var tag := "local"
	var names: Array = ["open"]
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
		elif a.begins_with("scenarios="):
			names = Array(a.substr(10).split(",")) if a.substr(10) != "all" else SCENARIOS.keys()
	var roles: Array[Resource] = []
	for fn in DirAccess.get_files_at("res://Roles"):
		if fn.ends_with(".tres") and fn.get_basename() not in SKIP_ROLES:
			roles.append(load("res://Roles/" + fn))
	var probe: Variant = load(FIELD_SCRIPT).new()
	probe.isolate()
	Stats.enabled = false
	Analytics.rec = Analytics.new()
	var dir := ProjectSettings.globalize_path("res://" + out)
	DirAccess.make_dir_recursive_absolute(dir)
	for sc_name: String in names:
		var sc: Dictionary = SCENARIOS[sc_name]
		var t0 := Time.get_ticks_msec()
		var lines: Array[String] = []
		var focus: Array = sc.get("focus", [])
		var aimed: Array[Resource] = roles.filter(func(r: Resource) -> bool: return r.offered().any(func(s: Skill) -> bool: return s and _id(s) in focus))
		var picker := RandomNumberGenerator.new()
		for seed in n:
			picker.seed = seed * 31 + 7
			var f: Variant = load(FIELD_SCRIPT).new()
			await f.open(self, seed, FIELD.x, FIELD.y)
			_ground(f, sc_name, seed)
			var xs: Array = sc.get("xs", [2, 2 + GAP])
			for s in [[f.lancin, xs[0]], [f.nemes, xs[1]]]:
				for i in size:
					var role: Resource = roles[picker.randi() % roles.size()]
					if not focus.is_empty() and picker.randf() < sc.get("bias", 0.5):
						role = aimed[picker.randi() % aimed.size()]
					var u: Unit = f.add(s[0], role, Vector2i(s[1] + i / 5, 3 + (i % 5) * 3), "%s%d" % [s[0].name.left(1), i], 0)
					_learn(f, u, role, sc.get("skills", skills), picker, focus, sc)
					if sc.get("hurt", false):
						u.hp = maxi(1, int(u.max_hp * (0.4 + 0.4 * picker.randf())))
			if not sc.get("hidden", false):
				for u: Unit in f.b.units.values():
					u.suspicion.clear()
					for t: Unit in f.b.units.values():
						if u.faction != t.faction and Perception.cover(f.b, t) == 0:
							f.b.sighted(u.faction, t, t.cell)
			for r in (rounds if rounds > 0 else sc.get("rounds", 25)):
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
		var file := FileAccess.open("%s/ai_skill_use.%s.%s.jsonl" % [dir, tag, sc_name], FileAccess.WRITE)
		file.store_string("\n".join(lines) + "\n")
		file.close()
		print("ANALYTICS ai_skill_use[%s]: %d seeds, %d rows, %.1f s -> %s/ai_skill_use.%s.%s.jsonl" % [sc_name, n, lines.size(), (Time.get_ticks_msec() - t0) / 1000.0, out, tag, sc_name])
	Analytics.rec = null
	probe.clean_up()
	quit()


func _id(s: Skill) -> String:
	return s.resource_path.get_file().get_basename()


# The scenario's ground, laid on the open grass before anyone stands on it (a cell left out of the map is void: nobody walks it).
func _ground(f: Variant, sc_name: String, seed: int) -> void:
	var m: TileMapLayer = f.b.map
	var r := RandomNumberGenerator.new()
	r.seed = seed * 131 + 5
	match sc_name:
		"choke":  # a wall across the middle with a two-wide gap: melee funnels, a trap or a wall of fire in the gap pays
			for y in FIELD.y:
				if y != 9 and y != 10:
					for x in [11, 12]:
						m.erase_cell(Vector2i(x, y))
		"water":  # a deep pond between the sides, a shallow ford, tall grass on both banks: ranged duels and water shaping
			for x in range(9, 15):
				for y in range(2, 18):
					f.b.paint(Vector2i(x, y), load("res://Terrain/%s.tres" % ("shallows" if y in [9, 10] or x in [9, 14] else "water")))
			for c in 40:
				f.b.paint(Vector2i(r.randi_range(4, 8) if c % 2 == 0 else r.randi_range(15, 19), r.randi_range(1, 18)), load("res://Terrain/tall_grass.tres"))
		"fog":  # cover everywhere and nobody sighted: scouts, hiders, ambushes, darkness
			for c in 150:
				f.b.paint(Vector2i(r.randi_range(3, 20), r.randi_range(0, 19)), load("res://Terrain/%s.tres" % ("foliage" if c % 3 == 0 else "tall_grass")))
		"stars":  # two islands over a void gap, a lit startile on each with panes about it: Power skills can be paid for and laid
			for x in range(10, 14):
				for y in FIELD.y:
					f.b.paint(Vector2i(x, y), load("res://Terrain/astral_void.tres"))
			for src: Vector2i in [Vector2i(5, 9), Vector2i(18, 9)]:
				f.b.lay_layer(src, Battle.STARTILE)
				f.b.starpower[src] = 1.0
				f.b.charge[src] = Battle.STAR_CAPACITY
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					f.b.lay_layer(src + d, Battle.STARPANE)


# Up to `count` random actives from anywhere in the role's tree (a skill's prerequisites are not asked: a held skill is the question).
# One nothing it holds could ever pay for (no funding at full pools: a Power skill without the star lattice) is drawn but not learned:
# never cast for want of a pool is the harness's doing, not the AI's (docs/plans/w79-ai-unused.md). The draws stay as they were.
func _learn(f: Variant, u: Unit, role: Resource, count: int, picker: RandomNumberGenerator, focus: Array = [], sc: Dictionary = {}) -> void:
	var pool: Array[Skill] = []
	for s in role.offered():
		if s and not s.passive and not s.stub and (s.ap > 0.0 or s.hostile) and s not in pool and not u.learned.any(func(x: Slot): return x.skill == s):
			pool.append(s)
	var got := 0
	var kept := 0
	if sc.get("power", false):  # the Powerful passive: its Energy is Power, what a Power skill is paid from (Unit.power_pool)
		u.learned.append(f.slot(load("res://Skills/powerful.tres")))
		kept += 1
		u.sync_bar()
		u.refresh()
		u.energy = u.max_energy  # the lattice refills Power only for what stands on it
	var first: Array[Skill] = pool.filter(func(s: Skill) -> bool: return _id(s) in focus)
	while got < count and not pool.is_empty():
		var s: Skill
		if not first.is_empty():
			s = first.pop_front()
			pool.erase(s)
		else:
			s = pool.pop_at(picker.randi() % pool.size())
		got += 1
		if u.funding(s) != null:
			u.learned.append(f.slot(s))
			kept += 1
			if s.prays and not sc.is_empty() and u.deity() == &"":
				var gods := God.pantheon()  # one of the pantheon by its name, not the rng (draws unchanged): Eros alone had nothing to pray for (w80-ai-zones)
				u.god = gods[absi(hash(u.name)) % gods.size()].id
	if kept > 0:
		f.roomy(u, kept)
	u.sync_bar()
	u.refresh()
	u.energy = u.max_energy if sc.get("power", false) else u.energy
