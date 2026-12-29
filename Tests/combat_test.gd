extends Test

# Full battles on the museum map played by the game AI (Scripts/AI.gd), checking invariants after
# every unit's turn. Each invariant is one ok() per battle: it fails with the first seed, turn and unit
# that broke it. 8 seeds by default; `soak` on the runner's command line fights 100. (The check count
# is far lower than when every evaluation was an ok(); the invariants and the battles are the same.)

const MAX_TURNS := 100
const SEEDS := 8
const SOAK_SEEDS := 100
const REPLAY_TURNS := 5
const INVARIANTS: Array[String] = ["hp/energy in range", "a walk costs AP", "AP never negative",
		"on the board iff alive", "board and positions agree", "over exactly when one faction is left",
		"only the turn's faction moves"]


func test_battles() -> void:
	var wins := {}
	var turns_taken: Array[int] = []
	var digest := 0  # every battle's log, hashed: a change that should move no decision (a speed-up) leaves it as it was
	var seeds := SOAK_SEEDS if "soak" in OS.get_cmdline_user_args() else SEEDS
	for seed in seeds:
		var result: Dictionary = await fight(seed)
		ok(result.over, "seed %d: battle ends within %d turns" % [seed, MAX_TURNS])
		for what in INVARIANTS:
			ok(not result.broke.has(what), "seed %d: %s (first broken: %s)" % [seed, what, result.broke.get(what, "")])
		wins[result.winner] = wins.get(result.winner, 0) + 1
		turns_taken.append(result.turns)
		digest = hash([digest, result.log, result.turns, result.winner])
	print("  %d battles: " % seeds, ", ".join(wins.keys().map(func(k): return "%s %d" % [k, wins[k]])),
			" | turns %d-%d | digest %d" % [turns_taken.min(), turns_taken.max(), digest])


func test_replay() -> void:
	var seven: Array = (await fight(7, REPLAY_TURNS)).log
	ok(seven == (await fight(7, REPLAY_TURNS)).log, "same seed, same battle")
	ok(seven != (await fight(8, REPLAY_TURNS)).log, "different seed, different battle")


# Paced turns and turn ends (AI.act_paced(), Battle.end_turn_paced(): over frames, as the HUD plays them; Pace) decide exactly as whole ones:
# here a frame at every point they may let one go.
func test_paced_turns_decide_alike() -> void:
	var whole: Dictionary = await fight(7, REPLAY_TURNS)
	Pace.slice_ms = 0.0
	var paced: Dictionary = await fight(7, REPLAY_TURNS, true)
	Pace.slice_ms = Pace.SLICE_MS
	ok(paced.frames > 0, "paced: its turns ran over frames (%d)" % paced.frames)
	ok(paced.log == whole.log and paced.states == whole.states, "paced: the same battle as whole turns")



# A paced AI turn's planning budget (AI._out_of_time()) is its work time (Pace.work_ms()): a slow frame let by meanwhile (drawing, a weak
# device) spends none of it, so the paced turn plans as the whole one does (w80-cast-c-fix: on wall time render_fight's Necromancer raised
# its host in some runs and not in others).
func test_paced_budget_is_work_time() -> void:
	var u := v(1)
	var t := AiTuning.current()
	var was := [t.leader_ms, t.unit_ms]
	t.leader_ms = 50  # (the suite runs with no budget: Tests/run.gd)
	t.unit_ms = 50
	var slow := 80
	tree.process_frame.connect(func() -> void: OS.delay_msec(slow), CONNECT_ONE_SHOT)  # the frame let by takes longer than any budget
	Pace.slice_ms = 0.0
	var at := Time.get_ticks_msec()
	var spent: bool = await Pace.paced(b, func() -> bool:
		u.set_meta(&"plan_began", Pace.work_ms())
		await Pace.breathe()
		return AI._out_of_time(u))
	Pace.slice_ms = Pace.SLICE_MS
	t.leader_ms = was[0]
	t.unit_ms = was[1]
	ok(Time.get_ticks_msec() - at >= slow and not spent, "a %d ms frame let by: none of its budget spent (%d ms passed)" % [slow, Time.get_ticks_msec() - at])

# Plays a battle (up to `max_turns`); result.broke maps each INVARIANTS entry that failed to the
# "turn N, unit" where it first did.
# paced: its units' turns are AI.act_paced() and its sides' turn ends Battle.end_turn_paced(); result.frames counts the frames they took.
func fight(seed: int, max_turns := MAX_TURNS, paced := false) -> Dictionary:
	var scene: Node = load("res://Scenes/museum.tscn").instantiate()
	scene.get_node("Battle").rng.seed = seed
	tree.root.add_child(scene)
	b = scene.get_node("Battle")
	Exhaustion.on = true  # a whole battle, as it's played (Test.calm() turns it off for staged tests)
	var log: Array[String] = []
	var broke := {}
	var turns := 0
	var frames := 0
	var states: Array[String] = []
	while b.phase == Battle.Phase.TURNS and turns < max_turns:
		for other in b.units.values():
			if other.faction != b.turn:
				if not b.travel(other, other.cell + Vector2i.RIGHT).is_empty():
					broke[INVARIANTS[6]] = broke.get(INVARIANTS[6], "turn %d, %s" % [turns + 1, other.name])
				break
		for u in b.members(b.turn):
			var from := Engine.get_process_frames()
			log.append_array(await AI.act_paced(b, u) if paced else AI.act(b, u))
			frames += Engine.get_process_frames() - from
			check(broke, turns + 1)
			if b.phase != Battle.Phase.TURNS:
				break
		var at := Engine.get_process_frames()
		if paced:
			await b.end_turn_paced()
		else:
			b.end_turn()
		frames += Engine.get_process_frames() - at
		for u: Unit in b.get_node("Units").get_children():  # where each stands after the turn end: HP, cell, timed effects
			states.append("%s %d %s %s" % [u.name, u.hp, u.cell, u.timed.keys().map(func(e: Effect): return "%s:%d" % [e.resource_path.get_file(), u.timed[e].turns])])
		turns += 1
	var alive := b.units.values().map(func(u): return u.faction.name)
	var result := {over = b.phase == Battle.Phase.OVER, turns = turns, log = log, broke = broke, frames = frames, states = states,
			winner = alive[0] if alive else "nobody"}
	scene.free()
	return result


# Notes into `broke` the first time each invariant fails ("turn N, who").
func check(broke: Dictionary, turn: int) -> void:
	for u: Unit in b.get_node("Units").get_children():
		# Walking is paid in AP alone (MoveTuning), no tile cap: what it has walked this turn took AP off its pools (Unit.walked()'s
		# own tally, not AP left against full_ap(): that moves with its stats mid-turn, as a Siren leaving water or a Stoneskin's slow;
		# w-walk-ap-invariant). A forced walk with no move AP left goes unpaid (pay_move()).
		_note(broke, 0, turn, u.name, u.hp >= 0 and u.hp <= u.max_hp and u.energy >= 0 and u.energy <= u.max_energy)
		_note(broke, 1, turn, u.name, u.moved < 0.0001 or u._walk_ap.reduce(func(a: float, x: float): return a + x, 0.0) > 0.0001
				or u.ap_for(&"move") < 0.0001)
		_note(broke, 2, turn, u.name, u.ap.all(func(p: AP): return p.amount >= -0.0001))
		_note(broke, 3, turn, u.name, u.is_alive() == (b.unit_at(u.cell) == u))
	for c in b.units:
		_note(broke, 4, turn, b.units[c].name, b.units[c].cell == c and b.units[c].position == b.map.map_to_local(c))
	var sides := {}
	for u in b.units.values():
		sides[u.faction] = true
	_note(broke, 5, turn, "the board", (sides.size() < 2) == (b.phase == Battle.Phase.OVER))


func _note(broke: Dictionary, which: int, turn: int, who: String, good: bool) -> void:
	if not good and not broke.has(INVARIANTS[which]):
		broke[INVARIANTS[which]] = "turn %d, %s" % [turn, who]
