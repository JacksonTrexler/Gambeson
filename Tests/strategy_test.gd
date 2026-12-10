extends Test

# Army strategies (Strategy, Generalship, Exposure; docs/plans/w41-strategies.md, F188): each strategy moves the units it commands its own way,
# exposure is the one estimate the planner and the strategies read, and an army elects its most suitable leader, who orders its leaders and they
# their reports. One rule per test.

var missile: Skill = load("res://Skills/energy_missile.tres")


func strat(id: String) -> Strategy:
	return Strategy.find(StringName(id))


# u at (3,4) with an ally behind it at (2,4) and foes at (8,4) (the near one) and (3,0) (the far one) to its north; plenty of walk.
func field_of(id: String, foe := Vector2i(8, 4), target: Variant = null) -> Dictionary:
	var u := v(1)
	u.learned.append(slot(missile))
	u.sync_bar()
	stage(lancin, {u: Vector2i(3, 4), v(2): Vector2i(2, 4), v(3): foe, v(4): Vector2i(9, 0)})
	u.directive = {}
	tiles_left(u, 5)
	Generalship.issue(b, strat(id), [u], v(2), {target = target, cell = u.cell})
	return {u = u, start = u.cell, reads = AI._reads(b, u)}


# What each strategy asks of a unit's tile, as the strategy alone (Generalship.stand()): a table, one row a strategy.
func test_each_strategy_shifts_the_choice() -> void:
	var gap := func(c: Vector2i, o: Vector2i) -> float: return Vector2(c).distance_to(Vector2(o))
	var f := field_of("survive")
	var d0: float = gap.call(f.start, Vector2i(8, 4))
	ok(Generalship.stand(b, f.u, f.reads) != f.start and gap.call(Generalship.stand(b, f.u, f.reads), Vector2i(8, 4)) > d0, "Survive backs away from its foe")
	f = field_of("turtle")
	var home: Vector2i = Generalship.stand(b, f.u, f.reads)
	ok(gap.call(home, f.start) <= 1.5, "Turtle holds to its post (%s from %s)" % [home, f.start])
	f = field_of("subjugate")
	var line: Vector2i = Generalship.stand(b, f.u, f.reads)
	ok(gap.call(line, Vector2i(8, 4)) < d0 and gap.call(line, Vector2i(2, 4)) <= 3.5, "Subjugate presses on, within 3 tiles of its line (%s)" % [line])
	f = field_of("logistics")
	var back: Vector2i = Generalship.stand(b, f.u, f.reads)
	ok(gap.call(back, Vector2i(8, 4)) > d0 - 0.01, "Logistics never closes on a foe (%s)" % [back])
	f = field_of("harass")
	var poke: Vector2i = Generalship.stand(b, f.u, f.reads)
	var reach := AI._reach(b, f.u)
	ok(gap.call(poke, Vector2i(8, 4)) <= reach + 0.01 and gap.call(poke, Vector2i(8, 4)) > 1.5, "Harass stands at its reach from the foe, not beside it (%s: %.1f of %.1f)" % [poke, gap.call(poke, Vector2i(8, 4)), reach])
	f = field_of("quash")
	var met: Vector2i = Generalship.stand(b, f.u, f.reads)
	ok(gap.call(met, Vector2i(8, 4)) < d0, "Quash meets a foe inside its radius")
	f = field_of("quash", Vector2i(9, 7))
	var held: Vector2i = Generalship.stand(b, f.u, f.reads)
	ok(gap.call(held, f.start) <= 1.5 or gap.call(held, Vector2i(9, 7)) >= gap.call(f.start, Vector2i(9, 7)) - 0.01, "...and holds for one beyond it (%s)" % [held])
	f = field_of("mission", Vector2i(8, 4), v(4))
	var sent: Vector2i = Generalship.stand(b, f.u, f.reads)
	ok(gap.call(sent, Vector2i(9, 0)) < gap.call(f.start, Vector2i(9, 0)), "Mission goes for its target, not the nearest foe (%s)" % [sent])
	ok(AI._hunted(f.u, v(4), f.reads[v(4)]) - AI._hunted(f.u, v(3), f.reads[v(3)]) >= StrategyTuning.current().mission_want - 0.01, "...and wants it more")
	f = field_of("blitz")
	ok(not strat("blitz").stations() and f.u.temper() == &"aggressive", "Blitz leaves the walk to the AI's own approach, aggressively")
	AI.act(b, f.u)
	ok(gap.call(f.u.cell, Vector2i(8, 4)) < d0, "...which closes on the foe through a full turn")
	f = field_of("survive")
	AI.act(b, f.u)
	ok(gap.call(f.u.cell, Vector2i(8, 4)) > d0, "a full turn under Survive keeps away too (%s)" % [f.u.cell])


# Exposure: the one estimate (count of foes that can strike a tile and their blows by a ply), read by the planner and by the strategies.
func test_exposure() -> void:
	var known := [[Vector2i(8, 4), 1.5, 3.0, 5.0], [Vector2i(0, 4), 1.5, 2.0, 3.0]]
	var near := Exposure.at(known, Vector2i(5, 4), 1)  # 3 tiles from the first (reach 1.5 + walk 3 = 4.5), 5 from the second (3.5)
	ok(near.count == 1 and near.damage == 5.0, "a tile one foe can strike next turn: count 1, its blow (%s)" % [near])
	var two := Exposure.at(known, Vector2i(5, 4), 2)
	ok(two.count == 2 and two.damage == 8.0, "a ply later both reach it: count 2, both blows (%s)" % [two])
	ok(Exposure.at(known, Vector2i(5, 0), 1).count == 0, "a tile out of both's reach: none")
	var f := field_of("turtle")
	var ctx := {foes = [Vector2i(8, 4)], goal = null, anchor = null, known = known, reach = 1.5}
	var s := strat("turtle")
	ok(s.price(f.u, f.u.directive, Vector2i(5, 4), ctx) > s.price(f.u, f.u.directive, Vector2i(5, 0), ctx), "Turtle prices the exposed tile above the safe one")
	ok(is_equal_approx(strat("blitz").price(f.u, f.u.directive, Vector2i(5, 4), ctx), strat("blitz").price(f.u, f.u.directive, Vector2i(5, 0), ctx) + StrategyTuning.current().step * (Command.tiles(f.u.cell, Vector2i(5, 4)) - Command.tiles(f.u.cell, Vector2i(5, 0)))), "Blitz heeds none of it")
	var t := AnticipationTuning.current()
	f.u.intelligence = 14
	ok(is_equal_approx(Anticipation.replies(f.u, Vector2i(5, 4), known), (minf(5.0, float(f.u.hp)) + minf(8.0, float(f.u.hp)) * t.reply_discount) * t.reply_weight), "the planner reads the same estimate")


# The election and the chain of orders: the most suitable leader is general (a fallen one hands on), and the strategy it picks reaches its
# leaders and their reports, but never over a person's own order.
func test_election_and_orders() -> void:
	stage(lancin, {v(1): Vector2i(1, 1), v(2): Vector2i(1, 3), v(3): Vector2i(1, 5), v(4): Vector2i(1, 7)})
	for u in [v(1), v(2), v(3), v(4)]:
		u.faction = lancin
		u.army = &"test"
		u.directive = {}
		u.charisma = 10
		u.level = 1
		u.tags.clear()
	v(1).tags.append(&"commander"); v(2).tags.append(&"general"); v(3).charisma = 20
	ok(Generalship.elect([v(1), v(2), v(3), v(4)], b) == v(2), "a general beats a commander, and a high charisma that holds no rank")
	v(2).afflict(load("res://Effects/stunned.tres"), 3)  # cc'd: it cannot command (AI._commands())
	ok(Generalship.elect([v(1), v(2), v(3), v(4)], b) == v(1), "a general who cannot command hands the army to the next leader")
	v(2).timed.clear()
	v(1).level = 9
	ok(Generalship.suitability(v(1)) > Generalship.suitability(v(4)) + 8.0, "rank counts in suitability")
	v(1).level = 1
	var fld := {ratio = 4.0, shares = {}, temper = &""}
	ok(Generalship.choose(Strategy.tops(), fld) == strat("blitz"), "far the stronger: Blitz")
	fld.ratio = 0.3
	ok(Generalship.choose(Strategy.tops(), fld) == strat("survive"), "far the weaker: Survive")
	for u in [v(1), v(3), v(4)]:
		u.squad = &"alpha" if u != v(4) else &"beta"
	v(2).squad = &"alpha"
	v(1).tags.clear(); v(2).tags.clear(); v(3).tags.clear(); v(1).tags.append(&"general")
	v(3).charisma = 16  # alpha's leader (v(1) is the general); beta is v(4) alone
	Generalship.plan(b, v(1))
	var chosen: Strategy = v(1).directive.chosen
	ok(v(1).directive.by == v(1) and is_equal_approx(v(1).directive.weight, StrategyTuning.current().general_weight), "the general orders itself, at its own share")
	ok(not v(3).directive.is_empty() and v(3).directive.by == v(1) and not v(4).directive.is_empty(), "and each squad's leader")
	ok(v(2).directive.by == v(3) and v(2).directive.strategy == v(3).directive.strategy, "a leader's report has the leader's strategy")
	ok(chosen.subs().is_empty() or v(3).directive.parent == chosen, "a Tactical order gives each leader a part of it (%s)" % [v(3).directive.strategy.name])
	v(2).directive = {strategy = strat("survive"), by = v(2), ai = false, weight = 1.0, cell = v(2).cell, lead = &"", lent = []}
	b.turns_begun += 1
	Generalship.plan(b, v(1))
	ok(v(2).directive.strategy == strat("survive") and not v(2).directive.ai, "a person's order is left alone by the general's next plan")
