extends SceneTree

# The balance statistics tool, and a meta before any player data exists: seeded AI-vs-AI fights between mixed classes, every battle's
# Stats table summed, written as a shipped meta (Tuning/meta.json: a bucket, source "sim") that Stats.shipped() reads.
#   godot --headless --path . -s Tests/sims/meta_sim.gd -- [n=40] [size=5] [skills=4] [rounds=30] [out=res://Tuning/meta.json] [dry]
# Prints each kind's win rates (the user, F183: skills and spells should sit near the same baseline WR%): the spread is the thing to watch.

const FIELD_SCRIPT := "res://Tests/sims/field.gd"
const ROLES := ["fighter", "ranger", "mage", "cleric", "rogue", "bard", "berserker", "paladin", "druid", "warlock", "wizard", "sorcerer"]
const KINDS := ["role", "skill", "item", "behaviour"]
const FIELD := Vector2i(24, 20)
const GAP := 8

var _first: Test = null  # as busy_fight: the load order of Test


func _initialize() -> void:
	var n := 40
	var size := 5
	var skills := 4
	var rounds := 30
	var out := "res://Tuning/meta.json"
	var dry := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("size="):
			size = int(a.substr(5))
		elif a.begins_with("skills="):
			skills = int(a.substr(7))
		elif a.begins_with("rounds="):
			rounds = int(a.substr(7))
		elif a.begins_with("out="):
			out = a.substr(4)
		elif a == "dry":
			dry = true
	var probe: Variant = load(FIELD_SCRIPT).new()
	probe.isolate()
	var sum := {games = 0, rows = {}}
	Stats.sink = func(t: Dictionary, games: int) -> void:
		sum.games += games
		Stats.merge(sum.rows, t)
	var picker := RandomNumberGenerator.new()
	for seed in n:
		picker.seed = seed * 31 + 7
		var f: Variant = load(FIELD_SCRIPT).new()
		await f.open(self, seed, FIELD.x, FIELD.y)
		for s in [[f.lancin, 2], [f.nemes, 2 + GAP]]:
			for i in size:
				var role: Resource = load("res://Roles/%s.tres" % ROLES[picker.randi() % ROLES.size()])
				f.add(s[0], role, Vector2i(s[1] + i / 5, 3 + (i % 5) * 3), "%s%d" % [s[0].name.left(1), i], skills)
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
		var st: Variant = f.b.get_node_or_null("Stats")
		if st:
			st.finish()  # a fight that ran out of rounds counts as fielded, no win
		f.close()
		await process_frame
	Stats.sink = Callable()
	var m := Stats.meta(sum, 1)
	print("META %d fights, %d rows, %d decided results" % [sum.games, sum.rows.size(), m.size()])
	for kind in KINDS:
		var top := Stats.top(sum, kind, "rate", 99, 10)
		if top.is_empty():
			continue
		var rates := top.map(func(r: Array): return r[1] as float)
		print("META %-9s %3d rows with 10+ games, win rate %.0f%% to %.0f%%; top %s; bottom %s" % [kind, top.size(), 100.0 * rates.min(), 100.0 * rates.max(),
				", ".join(top.slice(0, 3).map(func(r: Array): return "%s %.0f%%" % [r[0], 100.0 * r[1]])), ", ".join(top.slice(-3).map(func(r: Array): return "%s %.0f%%" % [r[0], 100.0 * r[1]]))])
	if not dry:
		Stats.save_bucket(out, sum, {source = "sim", patch = Stats.patch(), fights = n})
		print("META wrote ", out)
	probe.clean_up()
	quit()
