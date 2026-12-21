extends Test

# Command skills (Behaviours/command.gd; docs/plans/w41-command-skills.md, F188): Order, Compel, Release, Marshal and a ranger's Heel are one
# behaviour with different numbers, all through Generalship.issue(). One rule per test.

const SKELETON: PackedScene = preload("res://Scenes/skeleton.tscn")


# v(1) knows `id` at `rank`, with charisma 14 (mod 2), strength and wisdom as given, on its own at (1,1) with `n` skeletons of its side around it.
func caster(id: String, rank: int, n: int, wis := 10, str_ := 10) -> Unit:
	var s: Skill = load("res://Skills/%s.tres" % id)
	var u := v(1)
	u.learned.clear()
	u.sync_bar()
	u.learned.append(slot(s, rank))
	u.sync_bar()
	u.charisma = 14
	u.intelligence = 14
	u.wisdom = wis
	u.strength = str_
	stage(lancin, {u: Vector2i(1, 1), v(3): Vector2i(8, 4)})
	sharp(u)
	for x in [v(2), v(4)]:
		x.army = &"other"
	for i in n:
		var m: Unit = b.summon(SKELETON, lancin, Vector2i(2 + i % 4, 2 + i / 4))
		m.raised_by = u
		m.keeper = u
		m.directive = {}
	u.refresh()
	return u


func ordered(u: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for m: Unit in b.units.values():
		if m.raised_by == u and not m.directive.is_empty() and m.directive.by == u:
			out.append(m)
	return out


# Order: rank + cha mod units, as many different strategies as its rank, each unit the one that suits it; a picked leader brings its squad's reports.
func test_order_commands_rank_plus_charisma() -> void:
	var u := caster("order", 2, 7)
	for m: Unit in b.units.values():
		if m.raised_by == u:
			m.raised_by = null  # an army, not summons: Order commands its own army (no army key: the caster's own)
	ok(b.cast(u, load("res://Skills/order.tres"), u, false, [], "turtle,survive,blitz"), "Order casts")
	var got: Array[Unit] = []
	for m: Unit in b.units.values():
		if m != u and not m.directive.is_empty() and m.directive.by == u:
			got.append(m)
	ok(got.size() == 4, "rank 2 + cha mod 2 = 4 units ordered (%d)" % got.size())
	ok(got.all(func(m: Unit) -> bool: return m.directive.strategy.id() in [&"turtle", &"survive"]), "...each to one of the first 2 strategies chosen (up to rank): %s" % [got.map(func(m: Unit): return m.directive.strategy.id())])
	ok(got.all(func(m: Unit) -> bool: return is_equal_approx(m.directive.weight, 1.0 + 0.1 * 2.0)), "...at the order's weight (1 + 0.1 a rank)")
	# a picked leader brings its squad's reports against the count
	u = caster("order", 1, 6)
	var squad: Array[Unit] = []
	for m: Unit in b.units.values():
		m.raised_by = null
		if m != u and m.army == u.army and squad.size() < 4:
			m.squad = &"alpha"
			squad.append(m)
	squad[0].tags.append(&"leader")
	b.cast(u, load("res://Skills/order.tres"), u, false, [squad[0]], "")
	var n := squad.filter(func(m: Unit) -> bool: return not m.directive.is_empty()).size()
	ok(n == 3, "rank 1 + cha mod 2 = 3: a picked leader and 2 of its 3 reports (%d)" % n)


# Unleash: summons sent in a direction accept no further command but Release, which sends them off the field.
func test_unleash_locks_until_released() -> void:
	var u := caster("compel", 2, 3)
	ok(b.cast(u, load("res://Skills/compel.tres"), u, false, [], "unleash"), "Compel casts Unleash")
	var sent := ordered(u)
	ok(sent.size() == 3 and sent.all(func(m: Unit) -> bool: return m.directive.strategy.id() == &"unleash" and m.directive.locked), "its summons are unleashed (%d)" % sent.size())
	var far: Vector2i = sent[0].directive.target
	ok(Command.tiles(far, u.cell) > 8, "...toward a cell along the ray to the foe, far off (%s)" % [far])
	ok(Generalship.issue(b, Strategy.find(&"blitz"), sent, u) == 0 and sent.all(func(m: Unit) -> bool: return m.directive.strategy.id() == &"unleash"), "a later order does not take")
	u.refresh()
	var rel: Skill = load("res://Skills/release.tres")
	u.learned.append(slot(rel, 1))
	u.sync_bar()
	ok(b.cast(u, rel, u), "Release casts")
	ok(ordered(u).is_empty() and b.units.values().all(func(m: Unit) -> bool: return m.raised_by != u), "...and they are gone")


# Marshal's reports are free and its units uneasy; a ranger's Heel counts rank only, its weight growing with wisdom, cha and str.
func test_marshal_and_heel() -> void:
	var u := caster("marshal", 1, 0)
	var crew: Array[Unit] = []
	for i in 6:
		var m: Unit = b.summon(SKELETON, lancin, Vector2i(2 + i % 4, 2 + i / 4))
		m.army = u.army
		m.squad = &"band"
		crew.append(m)
	crew[0].tags.append(&"leader")
	u.refresh()
	ok(b.cast(u, load("res://Skills/marshal.tres"), u, false, [crew[0]], ""), "Marshal casts")
	ok(crew.all(func(m: Unit) -> bool: return not m.directive.is_empty() and m.directive.strategy.groups.has(&"aggressive")), "a leader's whole squad, past the count, is given an aggressive strategy")
	ok(crew.all(func(m: Unit) -> bool: return m.unease > 0.0), "...and they are uneasy")
	var heel: Skill = load("res://Skills/heel.tres")
	u = caster("heel", 2, 5, 10)
	ok(b.cast(u, heel, u), "Heel casts")
	var weak := ordered(u)
	var w0: float = weak[0].directive.weight
	ok(weak.size() == 2, "rank 2 companions, no stat added (%d)" % weak.size())
	u = caster("heel", 2, 5, 18, 14)
	b.cast(u, heel, u)
	ok(ordered(u)[0].directive.weight > w0 + 0.1, "a wiser, stronger keeper's word weighs more (%.2f over %.2f)" % [ordered(u)[0].directive.weight, w0])


# The summon strategies' pulls, one row each: Wrangle closes on whoever ordered it, Roam spreads from its mates and its post, Stay holds its post,
# Haunt goes for its target.
func test_summon_strategies_move() -> void:
	var gap := func(a: Vector2i, c: Vector2i) -> float: return Vector2(a).distance_to(Vector2(c))
	var u := v(1)
	var m := v(2)  # the one under orders, at (7,4) with a mate beside it at (8,4); the orderer at (1,4), a foe at (7,0)
	var rows := {&"wrangle": [Vector2i(1, 4), true], &"roam": [Vector2i(8, 4), false], &"stay": [Vector2i(7, 4), null], &"haunt": [Vector2i(7, 0), true]}
	for id: StringName in rows:
		stage(lancin, {u: Vector2i(1, 4), m: Vector2i(7, 4), v(4): Vector2i(8, 4), v(3): Vector2i(7, 0)})
		tiles_left(m, 5)
		sharp(m)
		var s := Strategy.find(id)
		var foe: Variant = v(3) if s.mission else null
		Generalship.issue(b, s, [m, v(4)], u, {target = foe, cell = m.cell})
		var at := Generalship.stand(b, m, AI._reads(b, m))
		var from: Vector2i = rows[id][0]
		match id:
			&"wrangle":
				ok(gap.call(at, from) < gap.call(m.cell, from), "Wrangle closes on whoever ordered it (%s)" % [at])
			&"roam":
				ok(gap.call(at, from) > gap.call(m.cell, from) + 2.0 and gap.call(at, m.cell) >= 3.0, "Roam spreads away from its mate and its post (%s)" % [at])
			&"stay":
				ok(gap.call(at, m.cell) <= 1.01, "Stay holds its post (%s)" % [at])
			&"haunt":
				ok(gap.call(at, from) < gap.call(m.cell, from), "Haunt goes for its target (%s)" % [at])


# An AI unit commands on purpose (F222): an attacker with Marshal that sees a foe casts it, aggressive, on its healthy army; with Order and a hurt
# army it commands defensive; with no foe in sight, or no one new to order, it does not.
func test_ai_commands_by_what_it_means_to_do() -> void:
	var crew := func(u: Unit, hp: int) -> Array[Unit]:
		var out: Array[Unit] = []
		for m: Unit in b.units.values():
			if m != u and m.raised_by == u:
				m.raised_by = null
				m.army = u.army
				m.hp = hp
				out.append(m)
		return out
	var u := caster("marshal", 1, 3)
	var army: Array[Unit] = crew.call(u, 6)
	b.move(v(3), Vector2i(4, 1))  # a foe in reach of its look
	var log := AI.act(b, u)
	ok(army.all(func(m: Unit) -> bool: return not m.directive.is_empty() and m.directive.strategy.stance() == &"aggressive"), "an attacker commands its army aggressive: %s" % [log])
	for m in army:
		m.directive = {}
	u = caster("order", 1, 3)
	army = crew.call(u, 2)
	b.move(v(3), Vector2i(4, 1))
	AI.act(b, u)
	ok(army.any(func(m: Unit) -> bool: return not m.directive.is_empty()) and army.all(func(m: Unit) -> bool: return m.directive.is_empty() or m.directive.strategy.stance() == &"defensive"), "a hurt army is commanded defensive: %s" % [army.map(func(m: Unit): return m.directive.get("strategy"))])
	u = caster("marshal", 1, 3)
	army = crew.call(u, 6)
	stage(lancin, {u: Vector2i(1, 1)})
	AI.act(b, u)
	ok(army.all(func(m: Unit) -> bool: return m.directive.is_empty()), "no foe in sight: no command")


# Every command skill costs the units it orders a little: unease (Anxiety.unsettle) and exhaustion (Exhaustion.strain), StrategyTuning's knobs;
# a leader counts less against Marshal's cap (leader_cost, F225).
func test_orders_cost_the_ordered() -> void:
	var t := StrategyTuning.current()
	var u := caster("order", 1, 3)
	Exhaustion.on = true
	ok(b.cast(u, load("res://Skills/order.tres"), u, false, [], ""), "Order casts")
	var got := ordered(u)
	ok(not got.is_empty() and got.all(func(m: Unit) -> bool: return m.unease >= t.order_unease - 0.001 and m.exhaustion.total() >= t.order_strain - 0.001), "each ordered unit gains unease %.2f and exhaustion %.2f" % [t.order_unease, t.order_strain])
	var idle := b.units.values().filter(func(m: Unit) -> bool: return m.raised_by == u and m.directive.is_empty())
	Exhaustion.on = false
	ok(idle.all(func(m: Unit) -> bool: return m.unease == 0.0 and m.exhaustion.total() == 0.0), "...and those not ordered gain none")
	u = caster("marshal", 1, 0)
	var crew: Array[Unit] = []
	for i in 8:
		var m: Unit = b.summon(SKELETON, lancin, Vector2i(2 + i % 4, 2 + i / 4))
		m.army = u.army
		m.tags.append(&"leader")
		crew.append(m)
	u.refresh()
	b.cast(u, load("res://Skills/marshal.tres"), u, false, crew, "")
	ok(crew.filter(func(m: Unit) -> bool: return not m.directive.is_empty()).size() == 6, "Marshal's count of 3 reaches 6 party leaders at half cost each")


# Marching Orders and Command (the user, 2026-12-21): the basic commands to many at once, by Command rank - Marching Orders up to rank +
# Command rank units, Command up to Command rank alone - within Command range (Command.reach_of()).
func test_marching_orders_by_command_rank() -> void:
	var mo: Skill = load("res://Skills/marching_orders.tres")
	var u := caster("marching_orders", 2, 7)  # cha +2: Command rank 2, range 2
	for m: Unit in b.units.values():
		m.raised_by = null
	b.cast(u, mo, u, false, [], "hold")
	var got := ordered_by(u)
	var far := b.units.values().filter(func(m: Unit) -> bool: return m != u and m.faction == u.faction and m.is_alive() and Command.tiles(m.cell, u.cell) > 2)
	ok(not got.is_empty() and not far.is_empty() and got.all(func(m: Unit) -> bool: return m not in far),
			"Command range 2: only those within 2 tiles (%d)" % got.size())
	u = caster("marching_orders", 2, 7)
	for m: Unit in b.units.values():
		m.raised_by = null
	u.afflict(effect("command", 10), 9)  # range 12: all seven in reach
	ok(b.cast(u, mo, u, false, [], "hold") and ordered_by(u).size() == 4, "rank 2 + Command rank 2: 4 of 7 ordered (%d)" % ordered_by(u).size())
	ok(ordered_by(u).all(func(m: Unit) -> bool: return m.directive.strategy.id() == &"hold"), "each to Hold")
	u = caster("command", 1, 7)
	for m: Unit in b.units.values():
		m.raised_by = null
	b.cast(u, load("res://Skills/command.tres"), u, false, [], "hold")
	ok(ordered_by(u).size() == 2, "Command: Command rank alone, 2 (%d)" % ordered_by(u).size())
	ok(mo.tagged(&"commands") and &"commands" not in mo.tags, "an implied tag (Behaviour.implies()): asked, never shown")


# Core (Marching Orders): it can't be disabled, and no slot-based effect reaches it. Routine: its rank divides its wear.
func test_core_and_routine() -> void:
	var mo: Skill = load("res://Skills/marching_orders.tres")
	var u := caster("marching_orders", 2, 2)
	u.disable(mo, 3)
	ok(not u.disabled.has(mo) and u.disable_order().all(func(g: Array) -> bool: return mo not in g), "Core: not disabled, nor in line to be")
	var i := u.hotbar.find(mo)
	ok(i >= 0 and u.bonus_why(i) == "", "Core: no slot's terms")
	Exhaustion.on = true
	b.cast(u, mo, u, false, [], "hold")
	ok(is_equal_approx(u.exhaustion.uses.get(mo, 0.0), 1.0 / 3.0), "Routine rank 2: a use wears a third (%.2f)" % u.exhaustion.uses.get(mo, 0.0))
	Exhaustion.on = false


func ordered_by(u: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for m: Unit in b.units.values():
		if m != u and not m.directive.is_empty() and m.directive.by == u:
			out.append(m)
	return out
