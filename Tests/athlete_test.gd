extends Test

# The athlete tree (Trees/athlete.tres): Constitution AP (Con AP: a pool that takes AP penalties first, Unit.dock_ap()), Endurance Runner
# (Con AP walks), Sprint (rank dex AP now, the same AP off next turn, through the penalty path) and Load Bearing (Con AP takes allies'
# penalties within rank tiles).

var con_ap: Skill = load("res://Skills/constitution_ap.tres")
var runner: Skill = load("res://Skills/endurance_runner.tres")
var sprint: Skill = load("res://Skills/sprint.tres")
var bearing: Skill = load("res://Skills/load_bearing.tres")


# u learns the athlete skills `given` (skill -> rank), with a con mod of 2: Con AP is rank x (1 + 0.5 x 2) = 2 x rank.
func athlete(u: Unit, given: Dictionary) -> Unit:
	u.constitution = 14
	for s: Skill in given:
		u.learned.append(slot(s, given[s]))
	roomy(u)
	u.sync_bar()
	return u


func con_of(u: Unit) -> float:
	var sum := 0.0
	for p in u.ap:
		if p.only == AP.CON:
			sum += p.amount
	return sum


# Every AP penalty comes off Con AP first: a direct dock, the winded stat and a base_ap below 0 as the turn opens; Con AP is no spendable AP.
func test_con_ap_absorbs_first() -> void:
	var u := athlete(v(1), {con_ap: 2})
	stage(lancin, {u: Vector2i(4, 3)})
	u.refresh()
	ok(is_equal_approx(con_of(u), 4.0), "rank II, con mod 2: 4 Con AP (%s)" % con_of(u))
	ok(is_equal_approx(u.ap_left(), u.ap_for(&"move") + u.ap_for(&"skill") - u.ap_for(&"")) and is_equal_approx(u.ap_left(), u.full_ap()), "Con AP is no spendable AP: ap_left == full_ap (%s, %s)" % [u.ap_left(), u.full_ap()])
	var base := u.ap_for(&"")
	ok(u.dock_ap(3.0) == 0.0 and is_equal_approx(con_of(u), 1.0) and is_equal_approx(u.ap_for(&""), base), "a penalty of 3 comes off Con AP, none off base")
	ok(is_equal_approx(u.dock_ap(3.0), 2.0) and con_of(u) == 0.0 and is_equal_approx(u.ap_for(&""), base - 2.0), "the next takes the last Con AP and 2 from base")
	u.timed[effect("winded", 3.0)] = Unit.Applied.new(2, 1)
	u.refresh()
	ok(is_equal_approx(con_of(u), 1.0) and is_equal_approx(u.ap_for(&""), 10.0), "Winded 3 as a turn opens: Con AP 4 -> 1, base whole (%s, %s)" % [con_of(u), u.ap_for(&"")])
	u.timed.clear()
	u.timed[effect("base_ap", -2.0)] = Unit.Applied.new(2, 1)
	u.refresh()
	ok(is_equal_approx(con_of(u), 2.0) and is_equal_approx(u.ap_for(&""), 10.0), "base_ap -2 (Interdict) is the same penalty: Con AP 4 -> 2, base whole (%s, %s)" % [con_of(u), u.ap_for(&"")])
	ok(is_equal_approx(u._pools()[0].amount, 10.0) and is_equal_approx(u._pools()[3].amount, 2.0), "the pure pools say the same")


# Endurance Runner: Con AP is a pool a walk may spend (MoveTuning's price for it), and not otherwise.
func test_endurance_runner() -> void:
	var u := athlete(v(1), {con_ap: 2})
	stage(lancin, {u: Vector2i(4, 3)})
	u.refresh()
	var before := u.move_left()
	ok(not u.move_draw(before + 1.0).has(AP.CON), "without Endurance Runner a walk never draws on Con AP")
	u.learned.append(slot(runner, 1))
	u.sync_bar()
	var after := u.move_left()
	ok(is_equal_approx(after - before, 4.0 * u.move_rate() / MoveTuning.current().efficiency[AP.CON]), "with it Con AP buys tiles at its price (%s -> %s)" % [before, after])
	u.pay_move(after)
	ok(con_of(u) == 0.0 and u.move_left() == 0.0, "a long walk spends it, after dex and base")


# Sprint: rank dex AP now, no AP; the same comes off next turn; with Con AP the debt lands there.
func test_sprint_debt() -> void:
	var u := athlete(v(1), {sprint: 3})
	stage(lancin, {u: Vector2i(4, 3)})
	u.refresh()
	u.energy = u.max_energy
	var ap_was := u.ap_left()
	var dex_was := u.ap_for(&"move")
	ok(&"exhausting" in sprint.tags and sprint.ap == 0.0, "Sprint: exhausting, no AP of its own")
	ok(b.cast(u, sprint, u), "cast")
	ok(is_equal_approx(u.ap_for(&"move") - dex_was, 3.0) and is_equal_approx(u.ap_left() - ap_was, 3.0), "rank III: 3 dex AP, none paid")
	b.end_turn()
	b.end_turn()
	ok(b.turn == lancin and is_equal_approx(u.ap_left(), u.full_ap() - 3.0), "next turn it is 3 AP short (%s of %s)" % [u.ap_left(), u.full_ap()])
	b.end_turn()
	b.end_turn()
	ok(is_equal_approx(u.ap_left(), u.full_ap()), "and the turn after it is whole again (%s of %s)" % [u.ap_left(), u.full_ap()])
	var k := athlete(v(2), {sprint: 3, con_ap: 3})
	stage(lancin, {k: Vector2i(4, 3), u: Vector2i(1, 1)})
	k.refresh()
	k.energy = k.max_energy
	ok(b.cast(k, sprint, k), "a unit with Con AP sprints too")
	b.end_turn()
	b.end_turn()
	ok(is_equal_approx(k.ap_left(), k.full_ap()) and is_equal_approx(con_of(k), 6.0 - 3.0), "its Con AP (6) pays the debt: AP whole, Con 3 left (%s, %s)" % [k.ap_left(), con_of(k)])


# Load Bearing: an ally within rank tiles has its AP penalty taken into the holder's Con AP, after its own; a foe, or one beyond, loses it all.
func test_load_bearing_range() -> void:
	var bearer := athlete(v(1), {con_ap: 2, bearing: 2})
	stage(lancin, {bearer: Vector2i(4, 3), v(2): Vector2i(6, 3), v(3): Vector2i(5, 3)})
	for u: Unit in [bearer, v(2), v(3)]:
		u.refresh()
	var base := v(2).ap_for(&"")
	ok(v(2).dock_ap(3.0) == 0.0 and is_equal_approx(con_of(bearer), 1.0) and is_equal_approx(v(2).ap_for(&""), base), "an ally 2 tiles off (rank II): its 3 AP penalty goes to the bearer's Con AP")
	b.move(v(2), Vector2i(7, 3))
	ok(is_equal_approx(v(2).dock_ap(1.0), 1.0) and is_equal_approx(con_of(bearer), 1.0), "3 tiles off: out of range, it loses it")
	ok(is_equal_approx(v(3).dock_ap(1.0), 1.0) and is_equal_approx(con_of(bearer), 1.0), "a foe beside it: no help")
	b.move(v(2), Vector2i(5, 4))
	var own := athlete(v(2), {con_ap: 1})
	own.refresh()
	ok(is_equal_approx(own.dock_ap(3.0), 0.0) and is_equal_approx(con_of(own), 0.0) and is_equal_approx(con_of(bearer), 1.0 - 1.0), "its own Con AP (2) first, then the bearer's (1) takes the rest")
