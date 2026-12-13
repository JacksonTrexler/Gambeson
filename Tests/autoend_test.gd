extends Test

# Turn flow in the HUD (w51): the turn ends by itself once no unit of the party can take another order (a short cancellable
# "Ending turn...": HUD.auto_end, HudTuning.auto_end_delay), and a unit that does nothing is no pause for the next (_act_alone()).


# Waits up to `secs` of real time for cond.
func until(cond: Callable, secs: float) -> void:
	var t := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t < secs * 1000.0:
		await tree.process_frame


func tap(u: Unit) -> void:
	u.ap = [AP.new(0.0, &"")] as Array[AP]


func test_auto_end() -> void:
	var tune := HudTuning.current()
	var delay := tune.auto_end_delay
	tune.auto_end_delay = 0.15
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	h.pace = 0.01  # watched, but the opening has been (a paced HUD opens on the initiative roll)
	ok(h.auto_end, "on by default")
	h._check_auto_end()
	ok(h._ending == 0 and h.my_turn(), "someone can still be ordered: nothing starts")
	tap(v(1))
	ok(not h.nothing_to_order(), "the ally can still be ordered")
	tap(v(2))
	ok(h.nothing_to_order(), "nobody can be ordered")
	h.auto_end = false
	h._check_auto_end()
	ok(h._ending == 0, "the setting off: nothing starts")
	h.auto_end = true
	h._check_auto_end()
	ok(h._ending != 0 and "Ending turn" in h._hint(), "the countdown shows")
	var key := InputEventKey.new()
	key.keycode = KEY_A
	key.pressed = true
	h._input(key)
	await until(func(): return false, 0.3)
	ok(h._ending == 0 and b.turn == lancin, "a key cancels it: the turn stays the player's")
	h._check_auto_end()
	await until(func(): return b.turn != lancin, 1.5)
	ok(b.turn == nemes, "left alone, the turn ends")
	tune.auto_end_delay = delay
	h.free()


func test_idle_units_do_not_wait() -> void:
	var icor: Unit = b.get_node("Units/Icor")  # not of v(3)'s kind: kin never wait on one another anyway (AI.kin())
	stage(nemes, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2), icor: Vector2i(8, 3)})
	v(3).afflict(effect("sleep", 1), 9)
	icor.afflict(effect("sleep", 1), 9)
	var h := await hud(v(1))
	h.pace = 0.15
	h.together = false
	var t := Time.get_ticks_msec()
	await h._act_alone(nemes, [v(3), icor] as Array[Unit])
	var took := (Time.get_ticks_msec() - t) / 1000.0
	ok(took < 0.25, "two sleepers show nothing: one opening pause, no pause between them or at the end (%.2f s)" % took)
	h.free()
