extends SceneTree

# A held-skill duel: 3v3 of one class on the open field, side A's units each also holding one skill, side B's nothing more;
# A and B swap columns (and so who moves first) each seed. Prints the share of fights A wins at each level. Not in the suite.
#   godot --headless --path . -s Tests/sims/duel.gd -- skill=humble role=warlock [n=60] [levels=1,5,10] [size=3] [rounds=30] [set=ap:6,cost:4] [first=0]
# fog=N paints N foliage and tall grass tiles (seeded) over the ground between the sides, and sights nobody at the start: hiders, scouts, forgetting.
# first= is the first seed (seeds first .. first+n-1), for a second sample beside an earlier run.
# set= overrides the held skill's own fields for this run only (a knob sweep without editing the .tres).
# skill=none is the control (both sides equal). Levels: both sides' units level_up() N-1 times before the fight.
# The w85/w86 scratch duels (S/duel84.gd, S/duel86.gd) were this harness; it lives here so a number tune can be re-run.
# temper=pious gives side A's units that temper (Bio.behaviour; Disposition), side B none; god=eros gives every unit that god; count=pray
# counts casts of that skill a fight on each side (a_count, b_count). temper_tune=lean_divine.pious:0.5,faith.pious:1 overrides temper modifier
# rows (TemperTuning.modifiers kind.temper:value) for this run only.
# Prints `DUEL skill=<id> role=<role> level=<N> n=<n> a_wins=<%> b_wins=<%> draws=<%> casts=<per fight>`.

const FIELD_SCRIPT := "res://Tests/sims/field.gd"
const FIELD := Vector2i(24, 20)
const GAP := 8


func _initialize() -> void:
	var n := 60
	var size := 3
	var rounds := 30
	var skill_id := "none"
	var role_id := "warlock"
	var levels: Array = [1, 5, 10]
	var sets := ""
	var first := 0
	var fog := 0
	var temper := ""
	var god := ""
	var count_id := ""
	var temper_tune := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("size="):
			size = int(a.substr(5))
		elif a.begins_with("rounds="):
			rounds = int(a.substr(7))
		elif a.begins_with("skill="):
			skill_id = a.substr(6)
		elif a.begins_with("role="):
			role_id = a.substr(5)
		elif a.begins_with("first="):
			first = int(a.substr(6))
		elif a.begins_with("temper="):
			temper = a.substr(7)
		elif a.begins_with("god="):
			god = a.substr(4)
		elif a.begins_with("temper_tune="):
			temper_tune = a.substr(12)
		elif a.begins_with("count="):
			count_id = a.substr(6)
		elif a.begins_with("fog="):
			fog = int(a.substr(4))
		elif a.begins_with("set="):
			sets = a.substr(4)
		elif a.begins_with("levels="):
			levels = Array(a.substr(7).split(",")).map(func(x: String) -> int: return int(x))
	var role: Resource = load("res://Roles/%s.tres" % role_id)
	var skill: Skill = null if skill_id == "none" else load("res://Skills/%s.tres" % skill_id)
	if skill and sets != "":
		for kv in sets.split(","):
			var p := kv.split(":")
			skill.set(p[0], type_convert(p[1].to_float(), typeof(skill.get(p[0]))))
	for kv in temper_tune.split(",", false):  # kind.temper:value
		var p := kv.split(":")
		var k := p[0].split(".")
		var row: Dictionary = Bio.tuning().modifiers.get_or_add(StringName(k[0]), {})
		row[StringName(k[1])] = p[1].to_float()
	var probe: Variant = load(FIELD_SCRIPT).new()
	probe.isolate()
	Stats.enabled = false
	for lv: int in levels:
		var a_wins := 0
		var b_wins := 0
		var casts := [0]  # an array: a lambda captures a local int by value
		var counted := [0, 0]  # count=: casts of that skill by side A, by side B
		for seed in range(first, first + n):
			var f: Variant = load(FIELD_SCRIPT).new()
			await f.open(self, seed, FIELD.x, FIELD.y)
			var swap := seed % 2 == 1  # A takes B's column, and moves second, on odd seeds (Lancin plays first)
			var a_side: Faction = f.nemes if swap else f.lancin
			var lay := RandomNumberGenerator.new()
			lay.seed = seed * 131 + 5
			for c in fog:
				f.b.paint(Vector2i(lay.randi_range(3, 1 + GAP), lay.randi_range(0, FIELD.y - 1)), load("res://Terrain/%s.tres" % ("foliage" if c % 3 == 0 else "tall_grass")))
			var b_side: Faction = f.lancin if swap else f.nemes
			for s in [[f.lancin, 2], [f.nemes, 2 + GAP]]:
				for i in size:
					var u: Unit = f.add(s[0], role, Vector2i(s[1], 4 + i * 4), "%s%d" % [s[0].name.left(1), i], 0)
					for k in lv - 1:
						u.level_up()
					if god != "":
						u.god = StringName(god)
					if temper != "" and s[0] == a_side:
						u.bio = Bio.new()
						u.bio.behaviour = StringName(temper)
					if skill and s[0] == a_side:
						u.learned.append(f.slot(skill))
						f.roomy(u, 1)
						u.sync_bar()
					u.refresh()
					u.hp = u.max_hp
			for u: Unit in f.b.units.values():
				u.suspicion.clear()
				for t: Unit in f.b.units.values():
					if fog == 0 and u.faction != t.faction and Perception.cover(f.b, t) == 0:
						f.b.sighted(u.faction, t, t.cell)
			if count_id != "":
				f.b.used.connect(func(who: Unit, s: Skill, _t: Variant = null, _x: Variant = null) -> void:
					if s.resource_path.get_file().get_basename() == count_id:
						counted[0 if who.faction == a_side else 1] += 1)
			if skill:
				f.b.used.connect(func(_u: Unit, s: Skill, _t: Variant = null, _x: Variant = null) -> void:
					if s == skill:
						casts[0] += 1)
			for r in rounds:
				for side: Faction in [f.lancin, f.nemes]:
					f.b.turn = side
					f.play(side)
					if f.b.phase != Battle.Phase.TURNS:
						break
				if f.b.phase != Battle.Phase.TURNS:
					break
			var a_left: int = f.b.members(a_side).size()
			var b_left: int = f.b.members(b_side).size()
			if a_left > 0 and b_left == 0:
				a_wins += 1
			elif b_left > 0 and a_left == 0:
				b_wins += 1
			f.close()
			await process_frame
		print("DUEL skill=%s%s%s%s%s role=%s level=%d n=%d a_wins=%d b_wins=%d draws=%d casts=%.1f%s" % [skill_id, (" set=" + sets) if sets != "" else "", (" fog=%d" % fog) if fog else "",
			((" temper=" + temper) if temper != "" else "") + ((" temper_tune=" + temper_tune) if temper_tune != "" else ""), (" god=" + god) if god != "" else "", role_id, lv, n,
			roundi(100.0 * a_wins / n), roundi(100.0 * b_wins / n), roundi(100.0 * (n - a_wins - b_wins) / n), float(casts[0]) / n,
			(" %s a_count=%.1f b_count=%.1f" % [count_id, float(counted[0]) / n, float(counted[1]) / n]) if count_id != "" else ""])
	probe.clean_up()
	quit()
