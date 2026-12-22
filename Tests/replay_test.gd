extends Test

# The action log, snapshots and replays (Scripts/Journal.gd, Scripts/Snapshot.gd; docs/plans/w79-replay.md), by seam.

const TURNS := 4
const MEDDLE_FROM := 2  # from this turn on, every unit's turn is played, taken back and played again


# Snapshot round trip, the whole state: a fight in which every unit's turn from MEDDLE_FROM is played, restored and
# played again comes out exactly as one where each was played once. Anything a restore missed (a unit's pool, a
# timed effect, the ground, a side's memory of a sighting, the rng) would steer a later turn apart. Snapshot's own
# reading of the state must match too (diff()).
func test_round_trip() -> void:
	var plain: Dictionary = await _fight(7, false)
	var meddled: Dictionary = await _fight(7, true)
	ok(meddled.restores > 0 and meddled.missed.is_empty(), "every restore matches its snapshot (%d): %s" % [meddled.restores, "\n".join(meddled.missed)])
	ok(meddled.log == plain.log and meddled.digests == plain.digests, "a restored turn replayed comes out as the plain fight (%d lines)" % plain.log.size())
	print("  snapshot %.2f ms mean over %d (%d objects)" % [meddled.ms / maxi(meddled.restores, 1), meddled.restores, meddled.objects])


# Undo keeps the roll (F289 (1)): an attack taken back and made again lands the same, from the same rng.
func test_undo_same_roll() -> void:
	b.undo_for = func(_u: Unit) -> bool: return true
	var a := v(1)
	var t := v(3)
	b.turn = a.faction
	b.move(t, a.cell + Vector2i.RIGHT)
	var hp := t.hp
	ok(b.cast(a, strike, t), "struck")
	var first := [t.hp, b.rng.state, a.ap_left()]
	ok(b.undo_last(a), "taken back")
	ok(t.hp == hp and a.ap_left() == a.full_ap(), "as before: HP %d (was %d), AP %.1f" % [t.hp, hp, a.ap_left()])
	b.cast(a, strike, t)
	ok([t.hp, b.rng.state, a.ap_left()] == first, "the retry lands the same: %s vs %s" % [[t.hp, b.rng.state, a.ap_left()], first])
	ok(b.journal.entries.map(func(e): return e.k) == ["cast", "undo", "cast"] and b.journal.entries[0].undone, "logged: cast, undo, cast")


# Undo is the unit's own last step, and nothing after another acted (F289 (4)).
func test_undo_refused() -> void:
	b.undo_for = func(_u: Unit) -> bool: return true
	var a := v(1)
	b.turn = a.faction
	b.travel(a, a.cell + Vector2i.UP)
	ok(not b.undo_last(v(2)), "not another unit's")
	b.travel(v(2), v(2).cell + Vector2i.UP)
	ok(not b.undo_last(a), "refused once another unit acted")
	ok(b.undo_last(v(2)), "that one's own, yes")
	ok(not b.undo_last(a), "and the step before it stays sealed")
	var e := b.journal.open(&"travel", [a, a.cell])  # another unit's reaction inside an action seals it
	b.reacted.emit(v(3), wary, Behaviour.Reaction.new())
	b.journal.close(e)
	ok(e.get("sealed", false) and e.sub[0][0] == "Villager3" and not b.undo_last(a), "sealed by another's reaction inside it")
	b.travel(a, a.cell + Vector2i.UP)
	b.end_turn()
	ok(not b.undo_last(), "refused after the turn ended")
	b.undo_for = Callable()
	b.turn = a.faction
	b.travel(a, a.cell + Vector2i.DOWN)
	ok(not b.undo_last(a), "nothing kept for a unit undo_for doesn't name")


# Undoing a summon takes the raised units off cleanly: nodes freed, tiles and turn order free, the tether (Dazed on the summoner's
# earlier ones) and raised_by back as they were, and the retry raises the same (same rolls).
func test_undo_summon() -> void:
	b.undo_for = func(_u: Unit) -> bool: return true
	var skeleton: Skill = load("res://Skills/skeleton.tres")
	var caster := v(1)
	caster.learned.append(slot(skeleton, 1))
	caster.sync_bar()
	roomy(caster)
	caster.intelligence = 8  # a small soft cap: the second batch dazes the first through the tether
	stage(lancin, {caster: Vector2i(4, 3), v(3): Vector2i(30, 3)})
	caster.ap[0].amount = 99.0
	ok(b.cast_at(caster, skeleton, Vector2i(6, 3)), "a first batch raised")
	var first: Array[Unit] = b.members(lancin).filter(func(u: Unit): return u.raised_by == caster)
	var dazed := first.map(func(u: Unit): return u.timed.size())
	var units := b.get_node("Units").get_child_count()
	var rng := b.rng.state
	ok(b.cast_at(caster, skeleton, Vector2i(6, 5)), "a second batch")
	var second: Array[Unit] = b.members(lancin).filter(func(u: Unit): return u.raised_by == caster and u not in first)
	ok(second.size() == first.size() and not second.is_empty(), "%d more" % second.size())
	var cells := second.map(func(u: Unit): return u.cell)
	ok(b.undo_last(caster), "taken back")
	ok(second.all(func(u: Unit): return u.get_parent() == null and u.is_queued_for_deletion()), "the new units are out of the tree and queued for freeing")
	var refs: Array = second.map(func(u: Unit): return weakref(u))
	second.clear()
	await tree.process_frame
	ok(refs.all(func(w: WeakRef): return w.get_ref() == null), "and freed")
	ok(b.get_node("Units").get_child_count() == units and b.members(lancin).filter(func(u: Unit): return u.raised_by == caster) == first, "no more on the field than before (%d)" % b.get_node("Units").get_child_count())
	ok(cells.all(func(c: Vector2i): return b.unit_at(c) == null), "their tiles are free")
	ok(first.map(func(u: Unit): return u.timed.size()) == dazed and b.rng.state == rng, "the first batch's tether and the rng as they were")
	ok(b.cast_at(caster, skeleton, Vector2i(6, 5)) and b.members(lancin).filter(func(u: Unit): return u.raised_by == caster and u not in first).map(func(u: Unit): return u.cell) == cells, "the retry raises them on the same tiles")


# Undoing the blow that ended the battle: the phase, winner and the fallen foe come back, and the battle goes on (it is not
# refused: the HUD redraws from journal.undone, its victory screen is the HUD's).
func test_undo_battle_end() -> void:
	b.undo_for = func(_u: Unit) -> bool: return true
	var a := v(1)
	var t := v(3)
	stage(lancin, {a: Vector2i(4, 3), t: Vector2i(5, 3)})
	for u: Unit in b.get_node("Units").get_children():
		if u != a and u != t and u.is_alive():
			u.hp = 0  # the rest of both sides fall first: t is the last foe
	t.hp = 1
	a.ap[0].amount = 99.0
	var left := b.sides_left()
	for i in 12:  # (a miss leaves it standing: strike till it falls)
		if not t.is_alive():
			break
		t.hp = 1
		a.ap[0].amount = 99.0
		b.cast(a, strike, t)
	ok(not t.is_alive() and b.phase == Battle.Phase.OVER and b.victor() == lancin, "the last foe fell: the battle is over (%s)" % [Battle.Phase.keys()[b.phase]])
	ok(b.journal.can_undo(a) and b.undo_last(a), "the blow is taken back")
	ok(t.is_alive() and b.phase == Battle.Phase.TURNS and b.victor() == null and b.sides_left() == left, "the foe lives and the battle goes on")
	t.hp = 1
	for i in 12:
		if not t.is_alive():
			break
		b.cast(a, strike, t)
	ok(not t.is_alive() and b.phase == Battle.Phase.OVER, "and played on, it ends again")


# Undo brings Command's orders and locks back with the board (Battle.commands); its auto toggles are the player's setting and stay.
func test_undo_orders() -> void:
	b.undo_for = func(_u: Unit) -> bool: return true
	var a := v(1)
	var t := v(3)
	stage(lancin, {a: Vector2i(4, 3), t: Vector2i(5, 3)})
	var cmd := Command.new(b, a)
	cmd.new_turn()
	cmd.order(a)
	var before: int = cmd.ordered[a]
	a.ap[0].amount = 99.0
	b.cast(a, strike, t)
	cmd.order(a)
	cmd.lock(a)
	cmd.auto_party = true
	cmd.auto_units[t] = true
	ok(cmd.ordered[a] > before and a in cmd.locked, "orders given, a lock set after the blow (%s %s)" % [cmd.ordered, cmd.locked])
	ok(b.undo_last(a), "the blow is taken back")
	ok(cmd.ordered.get(a, 0) == before and a not in cmd.locked, "its orders and locks are as they were (%s)" % [cmd.ordered])
	ok(cmd.auto_party and cmd.auto_units.has(t), "the auto toggles are left as set")


# Saves `fought` (a museum battle under `scene`), frees it and plays the file: {want, got, drift, kinds}.
func _replay_of(scene: Node, fought: Battle, dress := Callable()) -> Dictionary:
	var path := "user://replay_test_%d.json" % OS.get_process_id()
	fought.journal.save(path)
	var want := Journal.digest(fought)
	var kinds: Array = fought.journal.entries.map(func(e): return e.k)
	scene.free()
	var replayed := Journal.play(Journal.read(path), tree.root, dress)
	DirAccess.remove_absolute(path)
	var out := {want = want, got = Journal.digest(replayed), drift = replayed.journal.drift, kinds = kinds, same_kinds = replayed.journal.entries.map(func(e): return e.k) == kinds}
	replayed.get_parent().free()
	return out


func _museum(seed: int) -> Node:
	var scene: Node = load("res://Scenes/museum.tscn").instantiate()
	scene.get_node("Battle").rng.seed = seed
	tree.root.add_child(scene)
	Exhaustion.on = true
	return scene


# A replay holding a Mindpalace undo ends where the battle did: the undo is re-run as Mindpalace's (strain, use), the
# retry after it rolls as it did.
func test_replay_mindpalace() -> void:
	var scene := _museum(5)
	var fought: Battle = scene.get_node("Battle")
	var name: StringName = fought.members(fought.turn)[0].name
	var dress := func(f: Battle) -> void:  # (the file holds no unit edits: the replay is dressed alike)
		var h: Unit = f.get_node("Units").get_node(NodePath(name))
		h.wisdom = 18
		h.intelligence = 18
		h.learned.append(slot(load("res://Skills/mindpalace.tres"), 3))
		h.sync_bar()
		h.refresh()
	dress.call(fought)
	var u: Unit = fought.get_node("Units").get_node(NodePath(name))
	ok(fought.mind.left(u) > 0 and fought.mind.keeps(u), "it holds a use")
	fought.travel(u, u.cell + Vector2i.LEFT)
	ok(fought.cast(u, load("res://Skills/mindpalace.tres"), u), "a step taken back by the skill")
	fought.travel(u, u.cell + Vector2i.UP)
	AI.act(fought, u)
	for o in fought.members(fought.turn):
		if o != u:
			AI.act(fought, o)
	ok(fought.journal.entries.any(func(e): return e.k == "undo" and e.get("mind", false)), "logged as Mindpalace's undo")
	ok(u.timed.keys().any(func(e: Effect): return e.resource_path.ends_with("strained.tres")), "and Strained is on (the digest reads it: the turn is not ended)")
	var r := _replay_of(scene, fought, dress)
	ok(r.got == r.want and r.same_kinds, "the replay ends as the battle did (%d, %d)" % [r.got, r.want])
	ok(r.drift == 0, "drift %d" % r.drift)


# A player's orders (Command: join, order, lock, basic commands, a new turn) are entries too: a replay with no HUD gives the same
# standing orders, party and caps, and the allies' turns that follow them end where the battle did.
func test_replay_orders() -> void:
	var scene := _museum(9)
	var fought: Battle = scene.get_node("Battle")
	var side := fought.turn
	var names: Array = fought.members(side).map(func(u: Unit): return u.name)
	var dress := func(f: Battle) -> void:
		f.get_node("Units").get_node(NodePath(names[0])).charisma = 18  # room for orders and a party
	dress.call(fought)
	var units: Array[Unit] = []
	for n in names:
		units.append(fought.get_node("Units").get_node(NodePath(n)))
	var cmd := Command.new(fought, units[0])
	cmd.new_turn()
	ok(units.size() >= 3, "a side of %d" % units.size())
	ok(cmd.join(units[1]), "an ally joins the party")
	ok(cmd.basic(units[2], Command.BASIC[1], units[2].cell), "another is told to hold")
	ok(cmd.basic(units[1], Command.BASIC[0], units[1].cell + Vector2i(3, 0)), "the first is told to attack toward a cell")
	cmd.lock(units[0])
	ok(units[2].directive.get("strategy") != null and units[1].directive.get("strategy") != null, "both stand under orders")
	for i in 3:
		for u in fought.members(fought.turn):
			AI.act(fought, u)
		fought.end_turn()
		if fought.turn == side:
			cmd.new_turn()
	ok(fought.journal.entries.filter(func(e): return e.k == "cmd").size() >= 5, "the orders are entries")
	var r := _replay_of(scene, fought, dress)
	ok(r.got == r.want and r.same_kinds and r.drift == 0, "the replay ends as the battle did: orders, party, directives (%d, %d, drift %d)" % [r.got, r.want, r.drift])


# Replays: a battle saved to a file and played from it comes out the same (digest), every entry's rng where it was.
func test_replay_from_file() -> void:
	var path := "user://replay_test_%d.json" % OS.get_process_id()
	var scene: Node = load("res://Scenes/museum.tscn").instantiate()
	scene.get_node("Battle").rng.seed = 11
	tree.root.add_child(scene)
	var fought: Battle = scene.get_node("Battle")
	Exhaustion.on = true
	fought.undo_for = func(_u: Unit) -> bool: return true
	for turn in TURNS:
		for u in fought.members(fought.turn):
			AI.act(fought, u)
			if turn == 1:
				fought.undo_last(u)  # time travel is part of the record
				AI.act(fought, u)
			if fought.phase != Battle.Phase.TURNS:
				break
		fought.end_turn()
	ok(fought.journal.save(path) == path, "saved")
	var want := Journal.digest(fought)
	var kinds: Array = fought.journal.entries.map(func(e): return e.k)
	scene.free()
	var data := Journal.read(path)
	ok(not data.is_empty() and data.entries.size() == kinds.size(), "read back: %d entries" % data.get("entries", []).size())
	var replayed := Journal.play(data, tree.root)
	ok(replayed != null and Journal.digest(replayed) == want, "the replay ends as the battle did")
	ok(replayed and replayed.journal.drift == 0, "every entry began from its recorded rng (drift %d)" % (replayed.journal.drift if replayed else -1))
	ok(replayed and replayed.journal.entries.map(func(e): return e.k) == kinds, "and logs the same actions")
	if replayed:
		replayed.get_parent().free()
	DirAccess.remove_absolute(path)


# A museum fight by the AI, TURNS sides' turns. meddle: from MEDDLE_FROM, each unit's turn is played, restored
# (checked against its snapshot) and played again.
func _fight(seed: int, meddle: bool) -> Dictionary:
	var scene: Node = load("res://Scenes/museum.tscn").instantiate()
	scene.get_node("Battle").rng.seed = seed
	tree.root.add_child(scene)
	var f: Battle = scene.get_node("Battle")
	Exhaustion.on = true
	var out := {log = [], digests = [], restores = 0, missed = [], ms = 0.0, objects = 0}
	for turn in TURNS * 2:
		for u in f.members(f.turn):
			if meddle and turn >= MEDDLE_FROM:
				var s := Snapshot.capture(f)
				out.ms += s.ms
				out.objects = s.objs.size()
				AI.act(f, u)
				s.restore(f)
				out.restores += 1
				var miss := s.diff(Snapshot.capture(f), 4)
				if not miss.is_empty() and out.missed.is_empty():
					out.missed = ["turn %d, %s:" % [turn, u.name]] + miss
			out.log.append_array(AI.act(f, u))
			if f.phase != Battle.Phase.TURNS:
				break
		f.end_turn()
		out.digests.append(Journal.digest(f))
		if f.phase != Battle.Phase.TURNS:
			break
	scene.free()
	return out
