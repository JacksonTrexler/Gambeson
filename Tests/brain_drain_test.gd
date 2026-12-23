extends Test

# Brain Drain (Skills/brain_drain.tres, Behaviours/save_status.gd): a Hard int check; failing, the target is Forgotten
# (Unit.forgotten()) for 1..rank turns, nearer a pass the fewer, and Battle._on_forgetting() sets its memories aside
# (what it noticed; the side's explored ground, sightings and trails once no member of the side remembers) and gives
# them back as it recalls, under what was learned meanwhile.

var brain_drain: Skill = load("res://Skills/brain_drain.tres")
var drain: Behaviour = brain_drain.behaviours[0]  # save_status.gd


func test_brain_drain() -> void:
	v(1).learned.append(slot(brain_drain, 3)); v(1).sync_bar()
	roomy(v(1))
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(2): Vector2i(1, 5), v(4): Vector2i(4, 4)})
	soak(v(3)).intelligence = 10
	v(1).refresh()
	var bar: int = drain.dc(Behaviour.Cast.at(3))
	ok(bar == Difficulty.dc(&"hard", 3), "a Hard check at its rank")
	ok(drain.blurred(3, -bar, bar) == 3 and drain.blurred(3, -1, bar) < 3 and drain.blurred(1, -bar, bar) == 1, "1 to rank turns: the nearer a pass the fewer")
	v(3).intelligence = 10 + 2 * bar  # sure to pass
	ok(b.cast(v(1), brain_drain, v(3)) and not v(3).forgotten(), "passed: nothing lost")
	v(3).intelligence = -40  # sure to fail, far off: rank turns
	b.noticed[v(3)] = {v(1): 2}
	b.explored[v(3).faction] = {Vector2i(1, 1): true}
	b.sightings[v(3).faction] = {v(2): Vector2i(2, 2)}
	v(1).refresh()
	ok(b.cast(v(1), brain_drain, v(3)) and v(3).forgotten(), "failed: forgotten")
	ok(not drain.fits(b, v(1), v(3)) and drain.fits(b, v(1), v(4)), "not on one already forgetting")
	ok(not b.noticed.has(v(3)), "what it noticed is let go")
	ok(not b.explored[v(3).faction].is_empty(), "its side keeps what a member that remembers holds")
	for o in b.members(v(3).faction):
		o.afflict(drain.status, 3)
	ok(b.explored[v(3).faction].is_empty() and b.sightings[v(3).faction].is_empty(), "with none of the side left to remember, its pooled memories go too")
	b.noticed[v(3)] = {v(2): 1}  # learned while forgetful
	var n := 0
	while v(3).forgotten() and n < 20:
		b.end_turn()
		n += 1
	ok(n == 6, "back after rank (3) of its own turns: %d turn changes" % n)
	ok(b.noticed[v(3)].get(v(1)) == 2 and b.noticed[v(3)].get(v(2)) == 1 and b.explored[v(3).faction].has(Vector2i(1, 1)) and b.sightings[v(3).faction].has(v(2)), "they return, with what it learned meanwhile")
	ok(brain_drain.describe(2) != "", "it says what it does: %s" % brain_drain.describe(2))
	# Blurry: the nearer a pass, the fewer turns lost (1..rank by the margin), a far miss the full rank.
	var c := b.cast_of(v(1), brain_drain, v(3), 3, true)
	v(3).intelligence = 10 + 2 * (bar - 11)  # fails about half the time, mostly narrowly
	var lost := {}
	for k in 200:
		v(3).timed.clear()
		drain.apply(c)
		if v(3).timed.has(drain.status):
			lost[v(3).timed[drain.status].total] = true
	ok(lost.size() >= 2 and lost.has(3), "turns lost by the margin: %s" % [lost.keys()])
