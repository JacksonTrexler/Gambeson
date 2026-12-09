extends Test

# Evade (Battle.evasion_for(), plan_evasion(), evade_moving(); docs/plans/w28-evade-core.md) through Evasive Technique
# (Skills/evasive_technique.tres): a unit moves out of an area for a dex check, rungs easier by rank and harder by tile,
# and the walk is paid in AP (no cap on tiles, nothing owed: docs/plans/w37-movement-ap.md).

var evasive_technique: Skill = load("res://Skills/evasive_technique.tres")


func danger() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(3, 6):
		for y in range(2, 5):
			out.append(Vector2i(x, y))
	return out


func ready(r: int) -> void:
	v(1).learned.clear()
	if r > 0:
		v(1).learned.append(slot(evasive_technique, r)); v(1).sync_bar()
	v(1).dexterity = 18
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(9, 3)})
	v(1).refresh()


func test_rungs() -> void:
	ok(Difficulty.shifted(&"difficult", 3, 0) == Difficulty.dc(&"difficult", 3), "no shift: the rung's DC")
	ok(Difficulty.shifted(&"difficult", 3, 1) == Difficulty.dc(&"standard", 3), "a rung easier: the rung below")
	ok(Difficulty.shifted(&"standard", 3, -1) == Difficulty.dc(&"difficult", 3), "a rung harder: the rung above")
	ok(Difficulty.shifted(&"impossible", 3, -2) == Difficulty.dc(&"impossible", 3) + 2, "past impossible: 1 more DC a rung")


func test_evade() -> void:
	ready(0)
	ok(b.evade_moving(b.evasion_for(v(1), danger()), &"trivial", 1) < 0.0, "no passive, no Evade: the area's own check")
	ready(2)
	var ev := b.evasion_for(v(1), danger())
	ok(ev.reach == 2 and ev.ease == 2, "rank II: 2 tiles, 2 rungs easier (%d, %d)" % [ev.reach, ev.ease])
	ok(b.plan_evasion(ev) and ev.tiles == 2 and ev.cell not in danger(), "the nearest tile outside is 2 away: %s" % ev.cell)
	ok(ev.rungs() == 0, "2 rungs eased, 2 tiles: level (%d)" % ev.rungs())
	var from := v(1).cell
	var share := b.evade_moving(ev, &"trivial", 1)
	ok(share >= 0.0 and (v(1).cell == ev.cell or share == 1.0), "it ends on that tile unless it was caught (%s)" % share)
	ok(v(1).cell == from or not (v(1).cell in danger()), "and never in the area")
	ok(is_equal_approx(v(1).moved, ev.cost) and ev.cost > 1.0, "walking 2 tiles: the walk's price is spent as movement, and paid in AP (%s)" % v(1).moved)
	v(1).refresh()
	ok(is_zero_approx(v(1).moved), "and nothing is owed: the next turn starts unspent (%s)" % v(1).moved)
	ready(1)
	ev = b.evasion_for(v(1), danger())
	ok(not b.plan_evasion(ev), "rank I reaches 1 tile: still in the area, no Evade")
	ready(2)
	v(1).ap.clear()
	ok(not b.plan_evasion(b.evasion_for(v(1), danger())), "no move AP left: no Evade")


func test_in_a_cone() -> void:
	var wildfire: Skill = load("res://Skills/wildfire.tres")
	stage(lancin, {v(1): Vector2i(1, 3), v(3): Vector2i(3, 3)})
	v(1).learned.append(slot(wildfire)); v(1).sync_bar()
	v(1).refresh()
	v(3).learned.append(slot(evasive_technique, 3)); v(3).sync_bar()
	v(3).dexterity = 90  # clears any DC
	v(3).refresh()
	var moves := []
	b.evasion_moved.connect(func(_u, from, to): moves.append([from, to]))
	var dcs := []
	b.evaded.connect(func(_u, _t, dc, _s): dcs.append(dc))
	var hp := v(3).hp
	b.cast_at(v(1), wildfire, Vector2i(4, 3))
	ok(v(3).hp == hp and moves.size() == 1 and dcs.size() == 1, "it steps out of the cone and takes none of it (%s)" % [moves])
	ok(dcs[0] == Difficulty.shifted(wildfire.difficulty, 1, 3 - Command.tiles(moves[0][0], moves[0][1])), "its dex check: rank 3 rungs easier, a rung harder a tile (DC %s)" % dcs[0])
