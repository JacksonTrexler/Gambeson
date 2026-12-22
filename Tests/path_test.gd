extends Test

# Routes steer round what the walker knows is harmful (Battle.route()), by the one cost stride() that the
# walk, the HUD's preview and the AI all pay; and the hazard estimate (Battle.hazard(), HUD.hazard())
# counts a wound's every tick and the afflicts of ordinary known ground.

const TRAP := Vector2i(5, 4)


func walker(int_score := 10) -> void:
	stage(lancin, {v(1): Vector2i(4, 4), v(3): Vector2i(1, 1)})
	v(1).intelligence = int_score
	v(1).movement = 9
	v(1).refresh()


func test_steers_round_a_known_trap() -> void:
	walker()
	var plain: Array = b.walk(v(1), Vector2i(7, 4), true).path
	ok(plain.back() == Vector2i(7, 4) and TRAP in plain, "a trap it hasn't found: the plan goes through (%s)" % [plain])
	b.revealed[TRAP] = true
	var w := b.walk(v(1), Vector2i(7, 4), true)
	ok(w.path.back() == Vector2i(7, 4) and TRAP not in w.path and w.path.size() == 3, "a known one: round it, for the same movement (%s)" % [w.path])
	ok(w.line == w.path, "the preview's line is the route")
	var state := b.rng.state
	b.walk(v(1), Vector2i(7, 4), true)
	ok(b.rng.state == state, "planning leaves the rng alone")
	var hp := v(1).hp
	var walked := b.travel(v(1), Vector2i(7, 4))
	ok(walked == w.path and v(1).cell == Vector2i(7, 4) and v(1).hp == hp, "the walk takes the planned route and springs nothing (%s)" % [walked])


func test_the_ai_walks_round_it_too() -> void:
	walker()
	stage(nemes, {v(3): Vector2i(4, 4), v(1): Vector2i(1, 1)})
	v(3).intelligence = 10
	v(3).movement = 9
	v(3).refresh()
	b.revealed[TRAP] = true
	var hp := v(3).hp
	b.travel(v(3), Vector2i(7, 4))
	ok(v(3).cell == Vector2i(7, 4) and v(3).hp == hp, "an AI unit's travel() steers by the same route")


func test_only_what_it_knows() -> void:
	walker()
	b.snares[TRAP] = Battle.Snare.new(b.terrain(TRAP), v(3))  # laid by someone else, unseen by v(1)
	var hidden: Array = b.walk(v(1), Vector2i(7, 4), true).path
	ok(TRAP in hidden, "it can't steer by a trap it has no read on, though the map has it (%s)" % [hidden])
	b.snares[TRAP].known[v(1)] = true  # it has been told
	b._views.clear()
	ok(TRAP not in b.walk(v(1), Vector2i(7, 4), true).path, "told of it, it goes round")


func test_negative_int_plans_regardless() -> void:
	walker(8)  # -1
	b.revealed[TRAP] = true
	ok(b.foresight_allowance(v(1)) == -1 and b.walk(v(1), Vector2i(7, 4), true).path.back() == TRAP, "a negative int mod plans optimistically: through the trap, and it stops there")
	v(1).afflict(effect("foresight", 1.0), 5)
	ok(b.foresight_allowance(v(1)) == 0 and TRAP not in b.walk(v(1), Vector2i(7, 4), true).path, "a foresight bonus that lifts it to 0 steers again")


func test_fire_is_steered_round() -> void:
	walker()
	b.flames[TRAP] = Battle.Flame.new(v(3), 1)
	var w := b.walk(v(1), Vector2i(7, 4), true)
	ok(TRAP not in w.path and w.path.back() == Vector2i(7, 4), "known fire: round it (%s)" % [w.path])


func test_no_way_round_keeps_the_line() -> void:
	walker()
	b.revealed[TRAP] = true
	for y in range(2, 7):  # fire across the whole width it may wander, the trap the cheapest crossing
		if y != 4:
			b.flames[Vector2i(5, y)] = Battle.Flame.new(v(3), 1)
	var path: Array = b.walk(v(1), Vector2i(7, 4), true).path
	ok(path.back() == TRAP, "when every way costs more than the straight one, it stays on the line (%s)" % [path])


func test_a_long_way_round_isnt_worth_it() -> void:
	walker()
	b.revealed[TRAP] = true
	# known ground that drags it, either side of the trap: the way round costs more than the trap weighs
	var mud := Terrain.new()
	mud.name = "Mud ??"
	mud.drag = 12.0  # (dearer than a 1d6 trap's weight, HAZARD_TILES x 3.5 + the tile)
	for c in [Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3), Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2), Vector2i(4, 6), Vector2i(5, 6), Vector2i(6, 6)]:
		b.lay_layer(c, mud, false)
	var path: Array = b.walk(v(1), Vector2i(7, 4), true).path
	ok(path.back() == TRAP, "a detour dearer than the hazard's weight isn't taken (%s)" % [path])


func test_bleed_counts_every_tick() -> void:
	walker()
	b.revealed[TRAP] = true
	var wound := effect("bleed", 1.0)
	wound.dice = Vector2i(1, 4)
	var spike: Terrain = b.terrain(TRAP).duplicate()
	spike.wounds = [wound] as Array[Effect]
	spike.wound_turns = 3
	b.snares[TRAP] = Battle.Snare.new(spike, v(3))
	b._views.clear()
	var dice := spike.times * spike.dice.x * (spike.dice.y + 1) / 2.0 + spike.bonus
	var owed := b.hazard(v(1), TRAP, b.read(v(1), TRAP))
	ok(is_equal_approx(owed.get(&"hp", 0.0), dice + 3 * 2.5), "its dice and three ticks of 1d4 (%s)" % [owed])
	var poison := effect("poison", 0.1)
	spike.wounds = [poison] as Array[Effect]
	owed = b.hazard(v(1), TRAP, b.read(v(1), TRAP))
	ok(is_equal_approx(owed.get(&"hp", 0.0), dice + 3 * 0.1 * v(1).max_hp), "poison each turn of its length (%s)" % [owed])


func test_afflicts_of_known_ground() -> void:
	walker()
	var brier := Terrain.new()
	brier.name = "Briers ??"
	brier.turns = 2
	var sting := effect("bleed", 3.0)
	var winded := effect("winded", 1.0)
	brier.afflicts = [sting, winded] as Array[Effect]
	var c := Vector2i(5, 4)
	b.lay_layer(c, brier, false)
	var owed := b.hazard(v(1), c, b.read(v(1), c))
	ok(is_equal_approx(owed.get(&"hp", 0.0), 6.0) and owed.get(&"ap") == 1.0, "ordinary ground's afflicts: 3 a turn for 2 turns, and winded once (%s)" % [owed])
	ok(b.hazard(v(1), c, Read.new()).is_empty(), "ground it can't read owes nothing")
	var w := b.walk(v(1), Vector2i(7, 4), true)
	ok(c not in w.path and w.path.back() == Vector2i(7, 4), "and it steers round it (%s)" % [w.path])
	sting.turns = 0
	brier.turns = 3
	ok(is_equal_approx(b.hazard(v(1), c, b.read(v(1), c)).get(&"hp", 0.0), 9.0), "an effect without turns of its own takes the ground's")


# Meander passes a trap by (Unit.passes_by(), travel()): the estimate leaves it out for a tile it passes, and
# the route doesn't bend round it; further into the walk than Meander reaches, it counts and bends.
func test_meander_passes_a_trap_by() -> void:
	walker()
	b.revealed[TRAP] = true
	v(1).learned.append(slot(load("res://Skills/meander.tres"), 1)); v(1).sync_bar()
	var r := b.read(v(1), TRAP)
	ok(b.hazard(v(1), TRAP, r, 1).is_empty() and not b.hazard(v(1), TRAP, r, 2).is_empty() and not b.hazard(v(1), TRAP, r).is_empty(), "the 1st tile is passed by, the 2nd isn't, off a walk it's counted")
	var w := b.walk(v(1), Vector2i(7, 4), true)
	ok(TRAP in w.path, "the trap is its 1st tile: no detour (%s)" % [w.path])
	var hp := v(1).hp
	b.travel(v(1), Vector2i(6, 4))
	ok(v(1).hp == hp, "and it springs nothing, as foreseen")
	walker()
	b.revealed[TRAP] = true
	v(1).cell = Vector2i(3, 4)
	b.units.erase(Vector2i(4, 4))
	b.units[Vector2i(3, 4)] = v(1)
	v(1).learned.append(slot(load("res://Skills/meander.tres"), 1)); v(1).sync_bar()
	ok(TRAP not in b.walk(v(1), Vector2i(7, 4), true).path, "from a tile further back the trap is its 2nd: round it")


# What the ground puts on whoever ends its turn there (at_end) counts for the tile a walk ends on only.
func test_at_end_counts_where_it_ends() -> void:
	walker()
	var stew := Terrain.new()
	stew.name = "Stew ??"
	stew.turns = 2
	stew.at_end = [effect("bleed", 3.0)] as Array[Effect]
	var c := Vector2i(5, 4)
	b.lay_layer(c, stew, false)
	var r := b.read(v(1), c)
	ok(b.hazard(v(1), c, r, 1).is_empty() and b.hazard(v(1), c, r).is_empty(), "passing through: nothing")
	ok(is_equal_approx(b.hazard(v(1), c, r, 2, true).get(&"hp", 0.0), 6.0), "ending there: 3 a turn for 2 turns (%s)" % [b.hazard(v(1), c, r, 2, true)])
	var w := b.walk(v(1), c, true)
	ok(w.path.back() == c, "route(): nothing to bend round for a destination, it still goes (%s)" % [w.path])


# route()'s price is what the walk pays (stride()), units in the way included (pass_cost()), plus dread: the one
# cost the AI's approach weighs its cells by (AI._approach()). Suspected ground counts only for the AI (`wary`).
func test_the_approach_pays_the_walks_price() -> void:
	average_eyes()
	walker()
	var dest := Vector2i(8, 4)
	var price := {}
	b.route(v(1), dest, b.line(v(1).cell, dest, v(1).luck, v(1)), price)
	var paid := func() -> float: return b.walk(v(1), dest, true).costs.reduce(func(sum, x): return sum + x, 0.0)
	ok(is_equal_approx(price.cost, paid.call()), "plain ground: the price is the walk's movement (%s, %s)" % [price.cost, paid.call()])
	var plain: float = price.cost
	b.units[Vector2i(6, 4)] = v(3)  # a foe it can see, in the way
	v(3).cell = Vector2i(6, 4)
	price = {}
	b.route(v(1), dest, b.line(v(1).cell, dest, v(1).luck, v(1)), price)
	ok(price.cost > plain + 0.5 and is_equal_approx(price.cost, paid.call()), "a unit in the way: pass_cost() is in it, as in the walk (%s, %s)" % [price.cost, paid.call()])
	walker()
	price = {}
	b.route(v(1), dest, b.line(v(1).cell, dest, v(1).luck, v(1)), price)
	var line := b.line(v(1).cell, dest, v(1).luck, v(1))
	ok(b.read(v(1), TRAP).hint != "" and TRAP in b.route(v(1), dest, line, {}), "ground it only suspects (a hint) isn't steered round by a walk, which goes by what it knows")
	ok(TRAP not in b.route(v(1), dest, line, {&"wary": true}), "...but when it's wary (the AI choosing where to head) it counts")


# A tile it has stacks of suspicion of and still can't make out (Battle.dread()'s `doubt`: its own, or told by an ally) costs a
# wary walk SUSPECT_TILES a stack, up to SUSPECT_STACKS (a hint alone is SUSPECT_TILES); a walk that isn't wary, or a tile it makes out, doesn't.
func test_suspected_tile_costs_more() -> void:
	average_eyes()
	walker()
	var line := b.line(v(1).cell, TRAP, v(1).luck, v(1))
	var cost := func(wary: bool) -> float:
		var price := {&"wary": wary}
		b.route(v(1), TRAP, line, price)
		return price.cost
	v(1).suspicion[TRAP] = 1
	var r := b.read(v(1), TRAP)
	ok(r.net < 0 and cost.call(true) >= cost.call(false) + Battle.SUSPECT_TILES - 0.01, "suspected, unseen: a wary walk pays for it (%s v %s)" % [cost.call(true), cost.call(false)])
	var dread := func(k: int, net: int) -> float:
		r.net = net
		return b.dread({}, r, false, false, true, k)
	ok(dread.call(0, -4) == 0.0 and dread.call(1, -4) < dread.call(2, -4) and dread.call(2, -4) < dread.call(9, -4) and dread.call(9, -4) <= Battle.SUSPECT_TILES * Battle.SUSPECT_STACKS, "more stacks cost more, capped")
	ok(dread.call(2, 0) == 0.0 and b.dread({}, r, false, false, false, 2) == 0.0, "not once it's made out, nor for a walk that goes by what it knows")


func test_the_ai_heads_for_the_cheaper_cell() -> void:
	walker(8)  # blind: the walk won't bend round, so it picks where to head by the line's price
	stage(nemes, {v(3): Vector2i(4, 4), v(1): Vector2i(6, 4)})
	v(3).intelligence = 8
	v(3).refresh()
	b.revealed[TRAP] = true
	var reads := AI.reads_from({v(1): b.read(v(3), v(1))})
	ok(AI._approach(b, v(3), v(1), reads) != TRAP, "not the trap's own tile, though it's the nearest (%s)" % AI._approach(b, v(3), v(1), reads))


# w42 (F200): the AI's planning (a `price`) spends the unit's move guesses on the walks it finds hazards on, the same Prediction budget the HUD
# draws on (key [cell, dest]); with none left it takes the line as if safe. The player's walk (no price) spends none. Foresight widens it.
func test_the_ai_spends_move_guesses_on_hazard_walks() -> void:
	walker()
	b.revealed[TRAP] = true
	var u := v(1)
	u.wisdom = 10
	u.dexterity = 10
	u.refresh()
	var a := Vector2i(7, 4)
	var c := Vector2i(8, 4)
	var plan := func(dest: Vector2i, price: Variant = {}) -> Array[Vector2i]: return b.route(u, dest, b.line(u.cell, dest, u.luck, u), price)
	ok(TRAP not in plan.call(a, null) and b.prediction.spent(u, Prediction.MOVE) == 0, "the player's walk spends none")
	ok(TRAP not in plan.call(a) and b.prediction.spent(u, Prediction.MOVE) == 1, "an AI hazard walk is judged: round it, one guess spent")
	ok(TRAP in plan.call(c) and b.prediction.spent(u, Prediction.MOVE) == 1, "a second: none left (the pool is 1), it takes the line")
	ok(TRAP not in plan.call(a), "thinking the same walk over again is free")
	u.afflict(effect("foresight", 1), 9)  # Trailblazer's stat: one more
	ok(TRAP not in plan.call(c), "a foresight stat buys another")
	u.rounds += 1
	ok(b.prediction.left(u, Prediction.MOVE) == 1, "a new turn refills the pool")
