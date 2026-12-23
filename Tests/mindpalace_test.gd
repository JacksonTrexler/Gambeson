extends Test

# Mindpalace (Skills/mindpalace.tres, Scripts/Mindpalace.gd, docs/plans/w79-mindpalace.md): the skill and the undo key take the holder's last
# step back; uses = min(rank, wis mod, int mod); the clock gets back rank x int mod % of the step's time; wis checks a rung harder per
# undo for the turn; only the holder's own last steps; no snapshot for anyone else.

var mindpalace: Skill = load("res://Skills/mindpalace.tres")


# v(1) holds it at rank r, with wisdom wis and intelligence int; the villagers placed, the player's turn.
func hold(r := 3, wis := 16, intel := 16) -> Unit:
	var a := v(1)
	a.wisdom = wis
	a.intelligence = intel
	a.learned.append(slot(mindpalace, r))
	a.sync_bar()
	stage(lancin, {a: Vector2i(4, 3), v(2): Vector2i(1, 1), v(3): Vector2i(5, 5), v(4): Vector2i(8, 6)})
	a.refresh()
	return a


func step(a: Unit) -> void:
	b.travel(a, a.cell + Vector2i.UP)


# Uses a battle: the least of rank, wis mod and int mod, at least 0.
func test_uses() -> void:
	var a := hold(3, 16, 14)  # +3, +2
	ok(Mindpalace.uses(a) == 2 and b.mind.left(a) == 2, "rank 3, wis +3, int +2: 2 (%d)" % Mindpalace.uses(a))
	a.wisdom = 12
	ok(Mindpalace.uses(a) == 1, "wis +1: 1")
	a.wisdom = 16
	a.intelligence = 18
	a.learned.clear()
	a.learned.append(slot(mindpalace, 2))
	a.sync_bar()
	a.refresh()
	ok(Mindpalace.uses(a) == 2, "rank 2, mods +3 and +4: 2")
	a.wisdom = 8
	ok(Mindpalace.uses(a) == 0, "a negative mod: none, not below 0")
	ok(Mindpalace.uses(v(3)) == 0 and not b.mind.keeps(v(3)), "a unit without it: none")


# The skill takes the step back with its dice; each undo spends a use; the use isn't given back by the next undo's restore.
func test_skill_undoes() -> void:
	var a := hold(3, 16, 14)  # 2 uses
	var t := v(3)
	b.move(t, a.cell + Vector2i.RIGHT)
	var hp := t.hp
	ok(b.cast(a, strike, t), "struck")
	var first := [t.hp, b.rng.state]
	ok(b.cast(a, mindpalace, a), "Mindpalace used")
	ok(t.hp == hp and a.ap_left() == a.full_ap() and b.mind.left(a) == 1, "the blow is back (HP %d of %d, AP %.1f), a use spent (%d left)" % [t.hp, hp, a.ap_left(), b.mind.left(a)])
	b.cast(a, strike, t)
	ok([t.hp, b.rng.state] == first, "the retry rolls the same")
	step(a)
	ok(b.cast(a, mindpalace, a) and b.mind.left(a) == 0, "the second use")
	var cell := a.cell
	step(a)
	ok(not b.cast(a, mindpalace, a) and a.cell == cell + Vector2i.UP, "none left: nothing taken back")
	ok(b.journal.entries.filter(func(e): return e.k == "undo" and e.get("mind", false)).size() == 2, "two logged as Mindpalace's")


# Another unit's action seals it; a unit that isn't a holder, or has none left, keeps no snapshot.
func test_refused_and_free() -> void:
	var a := hold(1, 16, 16)  # 1 use
	var shots := b.journal.snapshots
	b.travel(v(3), v(3).cell + Vector2i.UP)
	ok(b.journal.snapshots == shots, "a non-holder's action takes no snapshot")
	step(a)
	ok(b.journal.snapshots == shots + 1, "the holder's does")
	b.travel(v(3), v(3).cell + Vector2i.DOWN)
	ok(not b.mind.rewind(a) and b.mind.left(a) == 1, "refused once another unit acted, and no use spent")
	step(a)
	ok(b.mind.rewind(a) and b.mind.left(a) == 0, "its own last step, yes")
	shots = b.journal.snapshots
	step(a)
	ok(b.journal.snapshots == shots and not b.mind.rewind(a), "no uses left: no snapshot, no undo")


# Every wis check the unit makes for the rest of the turn is a rung harder per undo (Certain Death's balk check is one: battle.check()).
func test_wis_rungs() -> void:
	var a := hold(3, 16, 16)
	var rung := CheckTuning.rung()
	var wis := a.check_mod(&"wisdom", &"defensive")
	var odds := Battle.odds(a, &"wisdom", null, 15, {role = &"defensive"})
	step(a)
	ok(b.mind.rewind(a), "undone")
	ok(a.check_mod(&"wisdom", &"defensive") == wis - rung and a.check_mod(&"intelligence", &"defensive") == a.mod(&"intelligence"), "a rung harder, wisdom alone (%d -> %d)" % [wis, a.check_mod(&"wisdom", &"defensive")])
	ok(Battle.odds(a, &"wisdom", null, 15, {role = &"defensive"}) < odds, "so are the odds of a check")
	step(a)
	b.mind.rewind(a)
	ok(a.check_mod(&"wisdom", &"offensive") == wis - 2 * rung, "two undos, two rungs (the strain isn't lost with the restore)")
	b.end_turn()
	b.turn = a.faction
	ok(a.check_mod(&"wisdom", &"defensive") == wis, "the turn over, the strain is gone")


# The AI doesn't use it (F289 (5): its foresight plays that part, at 20/80).
func test_ai_leaves_it() -> void:
	var a := hold(3, 16, 16)
	b.move(v(3), a.cell + Vector2i(2, 0))
	AI.act(b, a)
	ok(b.mind.spent.get(a, 0) == 0 and not b.journal.entries.any(func(e): return e.k == "undo"), "its turn made no undo")


# The clock gets back rank x int mod % of the time the undone step took; the key does it too; the HUD draws the restored board.
func test_clock_and_key() -> void:
	var a := hold(3, 16, 18)  # int +4: 12%
	var h := await hud(a)
	ok(is_equal_approx(Mindpalace.share(a), 0.12), "rank 3 x int +4 = 12%% (%s)" % Mindpalace.share(a))
	h.clock_on = true
	h._clock_at = 24.0
	h.clock = 4.0  # the player thought for 20 s of the turn's 25
	step(a)
	ok(is_equal_approx(b.journal.entries.back().took, 20.0), "the step took 20 s of the clock (%s)" % b.journal.entries.back().get("took"))
	h.clock = 2.0
	var cell := a.cell
	var key := InputEventKey.new()
	key.keycode = KEY_BACKSPACE
	key.physical_keycode = KEY_BACKSPACE
	key.pressed = true
	ok(InputMap.event_is_action(key, &"undo"), "Backspace is the undo action")
	h._unhandled_input(key)
	ok(a.cell == cell + Vector2i.DOWN and b.mind.left(a) == 2, "the key took the step back (a use spent)")
	ok(is_equal_approx(h.clock, 2.0 + 20.0 * 0.12), "the clock got 12%% of 20 s back (%s)" % h.clock)
	h._clock_at = 524.0  # a step that took 500 s: never more back than a turn's worth
	h.clock = 24.0
	step(a)
	b.mind.rewind(a)
	ok(is_equal_approx(h.clock, h.turn_seconds()), "no more than a turn's seconds (%s of %s)" % [h.clock, h.turn_seconds()])
	h.free()
