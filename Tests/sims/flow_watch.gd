extends SceneTree

# Flow watcher (docs/plans/w50-battle-flow.md): a level-1 Fighter/Cleric/Ranger/Mage party on auto against a scenario's squad on a 30 x 16 field,
# AI against AI, for N seeds. Not in the suite. Run:
#   godot --headless --path . -s Tests/sims/flow_watch.gd -- [wolves|dogs|sirens|mirror|envoy] [n=4] [seed=1] [rounds=40] [debug]
# Per seed and as a mean, for each side (L the party, N its foes): acts that did nothing (no AP spent, no step: idle), acts that walked away
# from the nearest foe without using a skill (kite), and for the fight the rounds it took, the rounds with no damage after the first contact
# (stalls), and how it ended (cap: still going at the round cap). `debug` logs every act with its AP and cell.
# Repeatable flow audits: a scenario's numbers before and after a rule change (docs/plans/w54-ai-and-rules.md has the w53 baseline).

const FIELD_SCRIPT := "res://Tests/sims/field.gd"  # loaded at run time (no class_name: a sim names no other sim as a type)
const PARTY: Array[String] = ["fighter", "cleric", "ranger", "mage"]
const ENVOY := "res://Scenes/astral_envoy.tscn"  # the astral_envoy fight with its Olent camp (F244): a whole scene, every side by the AI
const SCENARIOS := {
	"wolves": "res://Formations/wolf_pack.tres",
	"dogs": "res://Formations/dog_pack.tres",
	"sirens": "res://Formations/undine_and_sirens.tres",
}
const CONTACT := 2.5  # tiles: units this close have met
const FOES_AT := 24  # the x the foes' squad forms at

var _debug := false


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	_debug = "debug" in args
	var scenario := "dogs"
	var n := 4
	var first := 1
	var cap := 40
	for a in args:
		if a in SCENARIOS or a in ["mirror", "envoy"]:
			scenario = a
		elif a.begins_with("n="):
			n = int(a.substr(2))
		elif a.begins_with("seed="):
			first = int(a.substr(5))
		elif a.begins_with("rounds="):
			cap = int(a.substr(7))
	var runs: Array[Dictionary] = []
	for i in n:
		var r: Dictionary = (await _envoy(first + i, cap)) if scenario == "envoy" else (await _fight(scenario, first + i, cap))
		runs.append(r)
		print("SEED %s %d: rounds %d, stalls %d, %s | L idle %d kite %d, left %d | N idle %d kite %d, left %d" % [scenario, first + i, r.rounds, r.stalls, r.end, r.idle.L, r.kite.L, r.left.L, r.idle.N, r.kite.N, r.left.N])
	var sum := func(k: String, side := "") -> float:
		var t := 0.0
		for r in runs:
			t += float(r[k][side]) if side != "" else float(r[k])
		return t / maxf(runs.size(), 1)
	var rs: Array = runs.map(func(r: Dictionary): return r.rounds)
	rs.sort()
	print("SPREAD %s: rounds median %d, p90 %d, max %d" % [scenario, rs[rs.size() / 2], rs[mini(rs.size() - 1, int(ceil(rs.size() * 0.9)) - 1)], rs[-1]])
	print("MEAN %s over %d: rounds %.1f, stalls %.1f | L idle %.1f kite %.1f | N idle %.1f kite %.1f | caps %d" % [scenario, n, sum.call("rounds"), sum.call("stalls"), sum.call("idle", "L"), sum.call("kite", "L"), sum.call("idle", "N"), sum.call("kite", "N"), runs.filter(func(r: Dictionary): return r.end == "cap").size()])
	quit()


func _fight(scenario: String, seed_: int, cap: int) -> Dictionary:
	var f: Variant = load(FIELD_SCRIPT).new()
	f.isolate()
	await f.open(self, seed_, 30, 16)
	var b: Battle = f.b
	var mine: Array[Unit] = []
	for i in PARTY.size():
		mine.append(f.add(f.lancin, load("res://Roles/%s.tres" % PARTY[i]), Vector2i(2, 4 + i * 2), PARTY[i], 4))
	var foes: Array[Unit] = []
	if scenario == "mirror":
		for i in PARTY.size():
			foes.append(f.add(f.nemes, load("res://Roles/%s.tres" % PARTY[(i + 1) % PARTY.size()]), Vector2i(26, 4 + i * 2), "foe" + PARTY[(i + 1) % PARTY.size()], 4))
	else:
		var roster: Array = (load(SCENARIOS[scenario]) as Formation).roster(1.0, 0)
		for i in roster.size():
			foes.append(b.summon(roster[i], f.nemes, Vector2i(FOES_AT + i / 3, 4 + (i % 3) * 3)))
	for u in foes:
		if u:
			for p in mine:
				b.sighted(f.nemes, p, p.cell)
				b.sighted(f.lancin, u, u.cell)
	var cmd := Command.new(b, mine[0])
	cmd.auto_party = true
	var idle := {L = 0, N = 0}
	var kite := {L = 0, N = 0}
	var rounds := 0
	var stalls := 0
	var met := false
	while rounds < cap and b.phase == Battle.Phase.TURNS and not b.members(f.nemes).is_empty() and not b.members(f.lancin).is_empty():
		var hp0 := _hp(b)
		for side: Faction in [f.lancin, f.nemes]:
			var key := "L" if side == f.lancin else "N"
			b.turn = side
			var acting: Array = []
			if side == f.lancin:
				cmd.new_turn()
				acting.append(mine[0])
				acting.append_array(cmd.idle())
			else:
				acting = b.members(f.nemes)
			for u: Unit in acting:
				if not u.is_alive():
					continue
				var c0: Vector2i = u.cell
				var ap0: float = u.ap_left()
				var near0 := _nearest(b, u, c0)
				var log: Array = AI.act(b, u)
				var spent: bool = u.ap_left() < ap0 - 0.001
				var moved: bool = u.cell != c0
				var near1 := _nearest(b, u, u.cell)
				if near1 <= CONTACT:
					met = true
				if not spent and not moved:
					idle[key] += 1
				elif moved and not " ".join(PackedStringArray(log)).contains(" uses ") and near1 > near0 and near0 < INF:
					kite[key] += 1
				if _debug:
					print("R%d %s %s %s -> %s ap %.1f->%.1f %s" % [rounds, key, u.name, c0, u.cell, ap0, u.ap_left(), "|".join(PackedStringArray(log)).substr(0, 90)])
			if b.phase != Battle.Phase.TURNS:
				break
			b.end_turn()
			if b.members(f.nemes).is_empty() or b.members(f.lancin).is_empty():
				break
		rounds += 1
		if met and _hp(b) == hp0:
			stalls += 1
	var left := {L = b.members(f.lancin).size(), N = b.members(f.nemes).size()}
	var end := "cap" if left.L > 0 and left.N > 0 else ("party won" if left.N == 0 else "party lost")
	f.close()
	f.clean_up()
	return {rounds = rounds, stalls = stalls, idle = idle, kite = kite, left = left, end = end}


# The astral_envoy scene (Tests/astral_test.gd test_envoy) seeded, every unit by the AI: L the player's side and its friends, N the rest. A round
# is one turn of each side in the order. The scene's own camp and rng take the seed.
func _envoy(seed_: int, cap: int) -> Dictionary:
	var f: Variant = load(FIELD_SCRIPT).new()
	f.isolate()
	f.reset(self)
	Game.starter = {faction = f.nemes, role = load("res://Roles/warlock.tres"), name = "Vex"}
	var scene: Node = (load(ENVOY) as PackedScene).instantiate()
	scene.get_node("Battle").rng.seed = seed_
	scene.get_node("Battle/Camp").seed = seed_
	root.add_child(scene)
	await process_frame
	var b: Battle = scene.get_node("Battle")
	var mine: Faction = b.player.faction
	var idle := {L = 0, N = 0}
	var kite := {L = 0, N = 0}
	var turns := 0
	var stalls := 0
	var met := false
	var hp0 := _hp(b)
	var sides := b.order.size()
	while turns < cap * sides and b.phase == Battle.Phase.TURNS:
		for u: Unit in b.members(b.turn):
			if not u.is_alive():
				continue
			var key := "L" if Faction.friends(u.faction, mine) else "N"
			var c0: Vector2i = u.cell
			var ap0: float = u.ap_left()
			var near0 := _nearest(b, u, c0)
			var log: Array = AI.act(b, u)
			var spent: bool = u.ap_left() < ap0 - 0.001
			var moved: bool = u.cell != c0
			var near1 := _nearest(b, u, u.cell)
			if near1 <= CONTACT:
				met = true
			if not spent and not moved:
				idle[key] += 1
			elif moved and not " ".join(PackedStringArray(log)).contains(" uses ") and near1 > near0 and near0 < INF:
				kite[key] += 1
			if _debug:
				print("T%d %s %s %s %s -> %s ap %.1f->%.1f %s" % [turns / sides, key, b.turn.name, u.name, c0, u.cell, ap0, u.ap_left(), "|".join(PackedStringArray(log)).substr(0, 90)])
			if b.phase != Battle.Phase.TURNS:
				break
		if b.phase != Battle.Phase.TURNS:
			break
		b.end_turn()
		turns += 1
		if turns % sides == 0:
			if met and _hp(b) == hp0:
				stalls += 1
			hp0 = _hp(b)
	var left := {L = 0, N = 0}
	var names := {}
	for u: Unit in b.units.values():
		if u.is_alive():
			left["L" if Faction.friends(u.faction, mine) else "N"] += 1
			names[u.faction.name] = int(names.get(u.faction.name, 0)) + 1
	var end := "cap" if b.phase == Battle.Phase.TURNS else ("over, %s left" % [names])
	scene.free()
	f.clean_up()
	return {rounds = turns / sides, stalls = stalls, idle = idle, kite = kite, left = left, end = end}


# The living units' HP, both sides: a round that leaves it unchanged dealt no damage.
func _hp(b: Battle) -> int:
	var t := 0
	for u: Unit in b.units.values():
		if u.is_alive():
			t += u.hp
	return t


# The tiles from c to the nearest living foe of u (INF with none).
func _nearest(b: Battle, u: Unit, c: Vector2i) -> float:
	var best := INF
	for o: Unit in b.units.values():
		if o.is_alive() and not Faction.friends(o.faction, u.faction):
			best = minf(best, Vector2(o.cell).distance_to(Vector2(c)))
	return best
