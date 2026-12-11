extends Test

# Transmit (Skills/transmit.tres, the Scanner's; Effect stat `transmit`, Battle.synergized()): its holder shares all it makes out with the units of
# its side within rank tiles, one way, while it holds; the AI casts it after its turn's looking.

var transmit: Skill = load("res://Skills/transmit.tres")


func test_transmit_shares_within_rank() -> void:
	var a := v(1)
	a.learned.append(slot(transmit, 2)); a.sync_bar()
	roomy(a)
	a.ap[0].amount = 99.0
	stage(lancin, {a: Vector2i(1, 4), v(2): Vector2i(3, 4), v(3): Vector2i(5, 4), v(4): Vector2i(8, 4)})
	for u: Unit in [a, v(2), v(3)]:
		u.faction = lancin
	v(4).faction = nemes
	ok(b.synergized(v(2)).is_empty(), "before it: nothing shared")
	ok(b.cast(a, transmit, a), "it casts on itself")
	ok(a.stat(&"transmit") == 2.0, "rank 2 reaches 2 tiles (%s)" % a.stat(&"transmit"))
	ok(a in b.synergized(v(2)), "an ally 2 tiles off has its reads")
	ok(a not in b.synergized(v(3)), "one 4 tiles off does not")
	ok(v(2) not in b.synergized(a), "one way: it learns nothing from them")
	ok(a not in b.synergized(v(4)), "never a foe")
	var ai := v(3)  # the AI: a foe in sight, an ally within 4 tiles, nothing transmitting yet
	ai.learned.append(slot(transmit, 4)); ai.sync_bar()
	roomy(ai)
	ai.refresh()
	ai.ap[0].amount = 99.0
	b.move(v(4), Vector2i(6, 4))
	ok(AI._transmit(b, ai, AI._reads(b, ai), []), "it casts after looking (%s)" % ai.stat(&"transmit"))
	ok(ai.stat(&"transmit") == 4.0 and not AI._transmit(b, ai, AI._reads(b, ai), []), "and not again while it holds")
