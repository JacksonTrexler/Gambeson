extends Test

# `rest` skills (w35-gossip-rest, the user's word): usable only while the unit could still rest this turn (no AP spent, no walking beyond
# still()), tapped once it has done otherwise (Unit.rest_tapped(), refused by Battle.rest_allows()); the rest_move stat loosens "not moving"
# by that many tiles; using one commits the unit to resting (no walking past that allowance, no skill that isn't a rest one).

var observe: Skill = load("res://Skills/observe.tres")


func test_tapped() -> void:
	var u := v(1)
	u.learned.append(slot(observe, 1)); u.sync_bar()
	stage(lancin, {u: Vector2i(2, 3), v(2): Vector2i(8, 6), v(3): Vector2i(3, 3)})
	u.refresh()
	ok(&"rest" in observe.tags and u.rest_eligible() and not u.rest_tapped(observe) and not u.rest_tapped(strike), "fresh: eligible, Observe open; a skill without the tag never is tapped")
	b.travel(u, Vector2i(3, 4))
	ok(not u.rest_eligible() and u.rest_tapped(observe) and not b.cast_at(u, observe, Vector2i(4, 4)), "it walked: Observe is tapped, and refused")
	u.refresh()
	ok(b.cast_at(u, observe, Vector2i(4, 4)) and u.resting, "a new turn: Observe works, and commits it to resting")
	ok(not b.cast(u, strike, v(3)), "committed: a skill that isn't a rest one is refused")
	u.refresh()
	ok(not u.resting and b.cast(u, strike, v(3)) and u.rest_tapped(observe) and not b.cast_at(u, observe, Vector2i(4, 4)), "attacking taps it too")


func test_rest_move() -> void:
	var u := v(1)
	u.learned.append(slot(observe, 1)); u.sync_bar()
	stage(lancin, {u: Vector2i(1, 3), v(2): Vector2i(8, 6), v(3): Vector2i(9, 1)})
	u.refresh()
	u.afflict(effect("rest_move", 2), 9)
	ok(u.rest_move() == 2 and u.still(2) and not u.still(3) and u.meander() == 0, "rest_move 2: two tiles still count as resting, Meander untouched")
	b.travel(u, Vector2i(3, 3))
	ok(u.steps == 2 and u.rest_eligible() and u.activity() == &"rest" and not u.rest_tapped(observe), "two tiles: still resting, rest skills open")
	u.resting = true
	var at := u.cell
	b.travel(u, at + Vector2i(1, 0))
	ok(u.cell == at, "committed to resting, it has no walk left past what rest_move allows")
	u.resting = false
	b.travel(u, at + Vector2i(1, 0))
	ok(not u.rest_eligible() and u.rest_tapped(observe), "a third tile: it has moved, and the rest skills are tapped")


# The preparation uses a skill grants (Surveyor...) are `rest` skills too: in battle they are spent while the unit could rest, and commit it;
# Study, and a Gossip (Tea Talk's own cast), are not among them.
func test_uses_in_battle() -> void:
	var u := v(1)
	u.learned.append(slot(load("res://Skills/surveyor.tres"), 2)); u.sync_bar()
	stage(lancin, {u: Vector2i(2, 3), v(2): Vector2i(3, 3), v(3): Vector2i(8, 5)})
	u.wisdom = 14; u.charisma = 14
	b.begin()
	u.refresh()
	ok(b.prep_use(u, v(2)) == &"" and b.prep_use(u, Vector2i(6, 3)) == &"survey", "in battle: a Survey of a tile, not a Study of an ally")
	ok(b.prepare(u, Vector2i(6, 3)) == &"survey" and u.resting and b.uses_left(u, &"survey") == 1, "it spends one and commits it to resting")
	u.refresh()
	b.travel(u, Vector2i(2, 5))
	ok(b.prep_use(u, Vector2i(6, 4)) == &"" and b.uses_left(u, &"survey") == 1, "once it has moved the use is tapped")


# The Skills bar: a rest skill with charges shows them in the card's badge while the unit could rest, and a tapped one is not usable.
func test_bar_badge() -> void:
	var tea: Skill = load("res://Skills/tea_talk.tres")
	stage(lancin, {v(1): Vector2i(2, 3), v(2): Vector2i(3, 3), v(3): Vector2i(8, 5)})
	v(1).learned.append(slot(tea, 2)); v(1).sync_bar()
	v(1).charisma = 16
	var h := await hud(v(1))
	h._refresh()
	var card: SkillSlot = h.bar.get_children().filter(func(s: SkillSlot): return s.skill == tea)[0]
	ok(card.badge == 2 and card.usable, "Tea Talk's card shows its two Gossips left while it could rest")
	b.cast(v(1), tea, v(2))
	h._refresh()
	ok(card.badge == 1, "one left after a Gossip")
	v(1).resting = false
	b.travel(v(1), Vector2i(2, 5))
	h._refresh()
	ok(card.badge == 0 and not card.usable, "once it has moved: no badge, and the card is tapped")
	h.free()
