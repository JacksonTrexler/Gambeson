extends SceneTree

# Bedlam's unit-turn timing (Scenes/bedlam.tscn, docs/plans/w39-bedlam.md). Not in the suite. Run:
#   godot --headless --path . -s Tests/sims/bedlam.gd -- [n=2] [rounds=8]
# Each seed lays Bedlam (every side's leader, generals and reports), then every side plays by the AI (AI.act per unit, then end_turn).
# Prints the head count and the time of every unit's AI turn (ms: mean / p95 / max) against busy_fight's budget, at TARGET speed
# (this machine x SLOWDOWN: the user's call, tests may assume a device 4x stronger than a consumer one).

const SLOWDOWN := 4.0
const TURN_BUDGET_MS := 200.0  # as busy_fight.TURN_BUDGET_MS
const SCENE := "res://Scenes/bedlam.tscn"
const FIELD_SCRIPT := "res://Tests/sims/field.gd"  # loaded at run time (see busy_fight.gd)

var _first: Test = null  # named first: scripts load in the order Test gives them


func _describe(u: Unit) -> String:
	var gear := "%s/%s/%s" % [u.weapon.name if u.weapon else "-", u.armor.name if u.armor else "-", u.trinket.name if u.trinket else "-"]
	return "%s L%d (%s)" % [u.nick if u.nick else String(u.name), u.level, gear]


func _initialize() -> void:
	var n := 2
	var rounds := 8
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("rounds="):
			rounds = int(a.substr(7))
	var probe: Variant = load(FIELD_SCRIPT).new()
	probe.isolate()
	var acts: Array[float] = []
	var ends: Array[float] = []
	for seed in n:
		Game.starter = {}
		Game.difficulty = 0.0
		Game.dungeon = null
		Unit.auto_equip = true
		Exhaustion.on = false
		var scene: Node = (load(SCENE) as PackedScene).instantiate()
		scene.get_node("Battle/Bedlam").seed = seed + 1
		root.add_child(scene)
		await process_frame
		var b: Battle = scene.get_node("Battle")
		b.sight = true
		var heads := b.units.size()
		var by := {}
		for u: Unit in b.units.values():
			by[u.faction.name] = by.get(u.faction.name, 0) + 1
		print("SIM bedlam seed %d: %d units %s" % [seed + 1, heads, by])
		var bed: Bedlam = scene.get_node("Battle/Bedlam")
		for f in bed.parties:
			var p: Array = bed.parties[f]
			print("SIM   %s: %s" % [f.name, ", ".join(p.map(_describe))])
		for r in rounds:
			for side: Faction in b.order.duplicate():
				if b.phase != Battle.Phase.TURNS:
					break
				b.turn = side
				for u: Unit in b.members(side):
					var t0 := Time.get_ticks_usec()
					var log: Array[String] = AI.act(b, u)
					var ms := (Time.get_ticks_usec() - t0) / 1000.0
					acts.append(ms)
					if ms > 400.0 / SLOWDOWN * 2.0:
						print("SIM   slow: round %d %s %.0f ms: %s" % [r + 1, u.name, ms, log])
				var t1 := Time.get_ticks_usec()
				b.end_turn()
				ends.append((Time.get_ticks_usec() - t1) / 1000.0)
			if b.phase != Battle.Phase.TURNS:
				break
		print("SIM   after %d rounds: %d of %d standing" % [rounds, b.units.values().filter(func(u: Unit) -> bool: return u.is_alive()).size(), heads])
		scene.free()
	acts.sort()
	var mean := 0.0
	for a in acts:
		mean += a
	mean /= maxf(acts.size(), 1.0)
	var p95: float = acts[mini(int(acts.size() * 0.95), acts.size() - 1)] if not acts.is_empty() else 0.0
	var worst: float = acts[-1] if not acts.is_empty() else 0.0
	print("SIM bedlam unit turns %d: here mean %.1f / p95 %.1f / max %.1f ms; target (x%.0f) %.1f / %.1f / %.1f against %.0f ms%s" % [acts.size(), mean, p95, worst, SLOWDOWN, mean * SLOWDOWN, p95 * SLOWDOWN, worst * SLOWDOWN, TURN_BUDGET_MS, "" if mean * SLOWDOWN <= TURN_BUDGET_MS else " (mean OVER)"])
	var perf: Dictionary = Engine.get_meta(&"perf", {})  # filled by temporary #PERF wrappers (the profiling-godot note), empty otherwise
	var keys := perf.keys().filter(func(k: String): return not k.ends_with("#"))
	keys.sort_custom(func(a: String, b: String): return perf[a] > perf[b])
	for k in keys:
		print("PERF %-24s %9.1f ms %7d calls %8.3f ms each" % [k, perf[k] / 1000.0, perf[k + "#"], perf[k] / 1000.0 / perf[k + "#"]])
	probe.clean_up()
	quit()
