extends Test

# Numbing (Skills/numbing.tres, Behaviours/save_status.gd): an easy blow; landing, a very difficult (unfair) con save, blurry:
# failing, the foe is Numbed for 1..rank turns, its `information` down by rank (Unit.information()), and what it reads of its
# own HP is cruder by that much (Perception.felt(), the HUD's own-HP readouts).

var numbing: Skill = load("res://Skills/numbing.tres")
var numb: Behaviour = numbing.behaviours[0]  # save_status.gd


func test_numbing() -> void:
	v(1).learned.append(slot(numbing, 3))
	v(1).sync_bar()
	roomy(v(1))
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(2): Vector2i(1, 5), v(4): Vector2i(4, 4)})
	v(1).refresh()
	var bar: int = numb.dc(Behaviour.Cast.at(3))
	ok(bar == Difficulty.dc(&"unfair", 3), "an unfair check at its rank")
	ok(numb.blurred(3, -bar, bar) == 3 and numb.blurred(3, -1, bar) < 3 and numb.blurred(1, -bar, bar) == 1, "1 to rank turns: the nearer a pass the fewer")
	var before := v(3).information()
	v(3).constitution = 10 + 2 * bar  # sure to pass
	b.cast(v(1), numbing, v(3))
	ok(v(3).stat(&"information") == 0.0 and v(3).information() == before, "passed: not numbed")
	v(3).constitution = -40  # sure to fail, far off
	v(3).refresh()
	b.cast(v(1), numbing, v(3))
	ok(v(3).stat(&"information") < 0.0, "failed: numbed")
	ok(is_equal_approx(v(3).information(), maxf(before - 3.0, 0.0)), "its information is down by rank: %s to %s" % [before, v(3).information()])
	ok(Perception.blur_of(v(3)) >= 1 and Perception.blur_of(v(2)) == 0, "only the numbed read themselves blurrily")
	var hp := 17
	ok(Perception.felt(v(2), hp) == hp, "a clear unit reads its HP exactly")
	ok(Perception.felt(v(3), hp) != hp and absi(Perception.felt(v(3), hp) - hp) <= 1 + Perception.blur_of(v(3)), "a numbed one's is rounded by its penalty")
	ok(numbing.describe(2) != "", "it says what it does: %s" % numbing.describe(2))


func test_numbed_is_a_named_status() -> void:
	var e: Effect = load("res://Effects/numbed.tres")
	ok("{k:numbed|Numbed}" in e.markup(3) and "{k:information|" in e.markup(3) and e.describe(3).begins_with("Numbed"), "the status reads as Numbed, linked to its term: %s" % e.describe(3))
