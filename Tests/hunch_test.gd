extends Test

# Hunches (Scripts/Hunch.gd; the user, 2026-12-28): a situational skill (a contingency, a bane, wounds to clear, an opening-only use, or a
# behaviour overriding a hook that reads the moment) is read as a good or bad idea now, the good one's preferred unit named; a unit's smarts
# decide how often it reads it right (a misread flips it); an order to use one it reads as bad makes the leader convince it, or the order is
# wasted (Command.convince()); trust follows a pair of companions; and Certain Death's check counts an order's trust (CertainDeath.ordered()).

var poach: Skill = load("res://Skills/poach.tres")
var resuscitate: Skill = load("res://Skills/resuscitate.tres")
var first_aid: Skill = load("res://Skills/first_aid.tres")


func after() -> void:
	HunchTuning.current().right = 0.7
	HunchTuning.current().least = 0.35
	HunchTuning.current().most = 0.97
	HunchTuning.current().dc = 10


func sure(right := true) -> void:  # every read right (or every read wrong)
	var t := HunchTuning.current()
	t.right = 1.0 if right else 0.0
	t.least = 1.0 if right else 0.0
	t.most = 1.0 if right else 0.0


func test_situational() -> void:
	ok(Hunch.situational(poach) and Hunch.situational(resuscitate) and Hunch.situational(first_aid), "Poach (edge, rebate), Resuscitate (fits), First Aid (per wound)")
	ok(not Hunch.situational(strike) and not Hunch.situational(hex), "Strike and Hex hang on nothing: not situational")


func test_truth() -> void:
	v(1).learned.append(slot(poach)); v(1).sync_bar()
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(4): Vector2i(4, 4)})
	var h := Hunch.truth(b, v(1), poach)
	ok(h.verdict == &"", "two healthy foes: Poach has nothing to say (%s)" % h.verdict)
	v(4).hp = 2
	h = Hunch.truth(b, v(1), poach)
	ok(h.verdict == Hunch.GOOD and h.target == v(4), "a bloodied foe in reach: a good moment, on it (%s, %s)" % [h.verdict, h.target])
	sure()
	ok(Hunch.of(b, v(1), poach).verdict == Hunch.GOOD, "read right: good")
	sure(false)
	ok(Hunch.of(b, v(1), poach).verdict == Hunch.BAD and not Hunch.of(b, v(1), poach).right, "misread: bad")
	after()


func test_bad() -> void:
	v(1).learned.append(slot(resuscitate)); v(1).sync_bar()
	stage(lancin, {v(1): Vector2i(4, 3), v(2): Vector2i(4, 4), v(3): Vector2i(8, 3)})
	var h := Hunch.truth(b, v(1), resuscitate)
	ok(h.verdict == Hunch.BAD, "nobody Downed to bring back: a bad idea (%s)" % h.verdict)


func test_odds() -> void:
	stage(lancin, {v(1): Vector2i(4, 3)})
	v(1).intelligence = 18
	v(1).wisdom = 18
	var sharp := Hunch.odds(v(1))
	v(1).intelligence = 4
	v(1).wisdom = 4
	var dense := Hunch.odds(v(1))
	ok(sharp > 0.9 and dense < 0.5 and dense >= HunchTuning.current().least, "sharp minds read it right more often (%s), dense ones less (%s)" % [sharp, dense])


func test_convince() -> void:
	v(2).learned.append(slot(resuscitate)); v(2).sync_bar()
	stage(lancin, {v(1): Vector2i(4, 3), v(2): Vector2i(4, 4), v(3): Vector2i(8, 3)})
	var c := Command.new(b, v(1))
	sure()
	ok(Hunch.doubts(b, v(2), resuscitate, v(1)), "told to bring back one who isn't down, it doubts the order")
	var told := []
	b.unconvinced.connect(func(u: Unit, _l: Unit, _s: Skill, won: bool): told.append([u, won]))
	HunchTuning.current().dc = 99
	ok(not c.convince(v(2), resuscitate, v(1)) and c.locked.has(v(2)), "not convinced: the order is wasted, it takes no more this turn")
	ok(told == [[v(2), false]], "and says so (Battle.unconvinced: the head shake)")
	c.locked.clear()
	HunchTuning.current().dc = -99
	ok(c.convince(v(2), resuscitate, v(1)) and not c.locked.has(v(2)), "convinced: it goes ahead")
	ok(c.convince(v(2), strike, v(3)), "an order it has no doubt about needs no convincing")
	after()


func test_trust() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(2): Vector2i(4, 4)})
	var c := Command.new(b, v(1))
	var plain := c.trust(v(2))
	v(2).bio = Bio.new()
	v(2).bio.behaviour = &"loyal"
	ok(c.trust(v(2)) > plain, "a loyal one trusts more (%d > %d)" % [c.trust(v(2)), plain])
	v(2).bio.behaviour = &"defiant"
	ok(c.trust(v(2)) < plain, "a defiant one less")
	v(2).bio = null
	c.party.append(v(2))
	ok(c.trust(v(2)) == plain + HunchTuning.current().party, "a party member, its party's trust")
	c.carrying = v(2)
	ok(b.death.ordered(v(2)) == c.trust(v(2)) + c.bond(v(1), v(2)) - HunchTuning.current().leap, "carrying out an order, its trust less the leap counts on a Certain Death check")
	c.carrying = null
	ok(b.death.ordered(v(2)) == 0, "acting on its own: nothing")
