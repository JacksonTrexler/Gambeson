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
