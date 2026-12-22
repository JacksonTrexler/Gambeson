class_name BuildSim
extends Node

# The Library's battle sim (F286: "run configurable battle simulations with saved builds against collected bestiary entries"): N units of a saved
# build (Builds) against foes from the bestiary (Bestiary: their unit scenes, M of each as asked), fought by the AI on open grass, one seed a
# fight, and the tally: wins, the build side's hit points left, rounds. Each fight is a Battle in a SubViewport nobody draws, played a side's turn a
# frame (so the screen stays live) and stopped at LibraryTuning.sim_ms. Nothing of the player's changes: no Stats written, no roster touched, the
# statics it switches (Exhaustion, Stats) put back. Awaited: `var r: Dictionary = await sim.run()`.

signal progress(done: int, total: int)  # a fight finished

const MUSEUM := "res://Scenes/museum.tscn"  # its tile set and rules; emptied and relaid as grass

var build := {}  # the Builds entry the units are made from
var mates := 1  # how many of it
var foes: Array = []  # [{scene: a unit scene's path, count: n}]: the bestiary entries and how many of each
var seeds := 6  # fights, seeded first_seed, +1...
var first_seed := 1
var fights: Array[Dictionary] = []  # each finished fight: {seed, won, hp (the build side's share of its max left), rounds}
var capped := false  # the run stopped at the time cap
var stopped := false  # stop() was called
var _held := {}  # the statics a run switched, as they were: {calm, stats} (put back when it ends, or this is freed mid-run)


func stop() -> void:
	stopped = true


# A battle's units cleared and its ground laid as a w x h field of grass, the sides as given, sight on: what the sims fight on (Tests/sims/field.gd too).
static func empty(b: Battle, w: int, h: int, sides: Array) -> void:
	for u: Unit in b.get_node("Units").get_children():
		b.units.erase(u.cell)
		b.get_node("Units").remove_child(u)
		u.free()
	b.sightings.clear()  # (the museum's start put its units down, now freed)
	b.sighted_when.clear()
	b.swept.clear()
	b.attacks.clear()
	b.map.clear()
	for x in w:
		for y in h:
			b.map.set_cell(Vector2i(x, y), 0, Vector2i(0, 0), 0)
	b.order.assign(sides)
	b.turn = sides[0]
	b.sight = true


# A unit of build b on side f: its class at its level holding its learned skills, ranks, purchases, trees, picks and bar, in the class's starting outfit.
static func fielded(b: Dictionary, f: Faction, nick: String) -> Unit:
	var role: Role = load(b.role)
	var u := Battle.from_role(f, role, nick)
	var outfit: Dictionary = role.outfit()
	for s in outfit:
		u.set(s, outfit[s])
	var d := {level = int(b.get("level", 1))}
	for k in Builds.KEYS:
		if b.has(k):
			d[k] = b[k]
	u.from_dict(d)
	u.player_unit = false  # (an NPC to the battle: nothing of a roster member's follows it in)
	return u


# Runs every fight (a coroutine) and returns the tally: {fights, wins, rate (0 to 1), hp (mean share left), rounds (mean), capped, wanted}.
func run() -> Dictionary:
	var t := LibraryTuning.current()
	var cap := Time.get_ticks_msec() + t.sim_ms
	_held = {calm = Exhaustion.on, stats = Stats.enabled}  # (the statics a sim switches)
	Exhaustion.on = false
	Stats.enabled = false
	fights.clear()
	capped = false
	stopped = false
	for i in seeds:
		if stopped or Time.get_ticks_msec() > cap:
			capped = not stopped
			break
		var got: Variant = await _fight(first_seed + i, cap)
		if got == null:
			capped = not stopped
			break
		fights.append(got)
		progress.emit(fights.size(), seeds)
	_restore()
	return tally()


func _restore() -> void:
	if not _held.is_empty():
		Exhaustion.on = _held.calm
		Stats.enabled = _held.stats
		_held = {}


func _exit_tree() -> void:
	_restore()


func tally() -> Dictionary:
	var n := fights.size()
	var won := 0
	var hp := 0.0
	var rounds := 0
	for f in fights:
		won += 1 if f.won else 0
		hp += f.hp
		rounds += f.rounds
	return {fights = n, wins = won, rate = float(won) / maxi(n, 1), hp = hp / maxi(n, 1), rounds = float(rounds) / maxi(n, 1), capped = capped, wanted = seeds}


# One fight of a seed, a side's turn a frame: its record, or null if the time cap came first.
func _fight(seed: int, cap: int) -> Variant:
	var t := LibraryTuning.current()
	var mine: Faction = load("res://Factions/lancin.tres")
	var theirs: Faction = load("res://Factions/nemes.tres")
	var view := SubViewport.new()  # nobody draws it
	view.size = Vector2i(64, 64)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	var scene: Node = (load(MUSEUM) as PackedScene).instantiate()
	var b: Battle = scene.get_node("Battle")
	b.rng.seed = seed
	b.lay_locales = false
	view.add_child(scene)
	await get_tree().process_frame
	empty(b, t.sim_field.x, t.sim_field.y, [mine, theirs])
	var ours: Array[Unit] = []
	var left := (t.sim_field.x - t.sim_gap) / 2
	for i in clampi(mates, 1, t.sim_side_max):
		var u := fielded(build, mine, "%s %d" % [build.get("name", "Build"), i + 1])
		b.bring(u, mine, Vector2i(left, _row(i, t)))
		ours.append(u)
	var k := 0
	for e in foes:
		for _i in int(e.count):
			if k >= t.sim_side_max:
				break
			var u: Unit = (load(e.scene) as PackedScene).instantiate()
			b.bring(u, theirs, Vector2i(left + t.sim_gap, _row(k, t)))
			k += 1
	for u: Unit in b.units.values():
		u.suspicion.clear()
		for o: Unit in b.units.values():
			if u.faction != o.faction and Perception.cover(b, o) == 0:
				b.sighted(u.faction, o, o.cell)
	var rounds := 0
	while rounds < t.sim_rounds and b.phase == Battle.Phase.TURNS:
		for side: Faction in [mine, theirs]:
			b.turn = side
			for u: Unit in b.members(side):
				AI.act(b, u)
			b.end_turn()
			await get_tree().process_frame
			if b.phase != Battle.Phase.TURNS:
				break
		rounds += 1
		if Time.get_ticks_msec() > cap and b.phase == Battle.Phase.TURNS:
			view.free()
			return null
	var left_hp := 0.0
	for u in ours:
		if is_instance_valid(u) and u.hp > 0:
			left_hp += float(u.hp) / u.max_hp
	var out := {seed = seed, won = b.won(mine), hp = left_hp / ours.size(), rounds = rounds}
	view.free()  # (with the battle in it)
	return out


# Row i of a side's line, centred on the field's middle row, two tiles apart.
func _row(i: int, t: LibraryTuning) -> int:
	return t.sim_field.y / 2 + (i + 1) / 2 * 2 * (1 if i % 2 else -1)
