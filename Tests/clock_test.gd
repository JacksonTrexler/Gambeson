extends Test

# The turn clock (HUD.turn_clock): the player gets wisdom + half its intelligence in seconds to act,
# shown top middle; it pauses while Settings is open and ends the turn when it runs out. It runs on real time, an input counted at its own
# time (TurnClock); what the HUD draws plays from a queue (HUD._show()). And units
# acting on their own move together (HUD.together): no pause between them.


func test_seconds() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	b.player = v(1)
	v(1).wisdom = 12
	v(1).intelligence = 11
	var h := await hud(null, 0.0)
	ok(is_equal_approx(h.turn_seconds(), 17.0), "wis 12 + int 11 / 2 (5): 17 s (%s)" % h.turn_seconds())
	h._tick_clock(1.0)
	ok(not h.clock_label.visible, "unwatched (pace 0): no clock")
	h.free()


func test_runs_out() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	b.player = v(1)
	var h := await hud(null, 0.45)
	h._end_intro()
	ok(h.clock_on and h.clock > 10.0, "the player's turn arms its clock")
	h.clock_on = false
	h.clock = 0.0
	h._tick_clock(1.0)
	ok(h.my_turn(), "a turn the clock wasn't set for (the turn changes deferred): it doesn't end on 0")
	h.clock = 3.0
	h.clock_on = true
	ok(h.my_turn(), "the player's turn")
	h.settings.show()
	h._tick_clock(5.0)
	ok(is_equal_approx(h.clock, 3.0) and h.clock_label.visible, "Settings open: it holds")
	h.settings.hide()
	h._tick_clock(1.0)
	ok(h.clock_label.text == "2s", "ticking: %s" % h.clock_label.text)
	h._tick_clock(2.5)
	ok(not h.my_turn(), "out of time: the turn ends")
	h.free()


func test_together() -> void:
	stage(lancin, {v(1): Vector2i(1, 2)})
	var h := await hud(null, 0.45)
	ok(h.together, "on by default")
	h.overlay.walk(v(3), v(3).cell, [v(3).cell + Vector2i(1, 0), v(3).cell + Vector2i(2, 0)] as Array[Vector2i])
	ok(h.overlay.walking_left() > 0.0 and h.overlay.walking_left() <= 2 * Overlay.STEP_TIME + 0.01, "a walk under way: the turn waits it out")
	h.free()


const MS := 1000  # usec


# An input counts at its own time (TurnClock; the user, F281: "if player clicks at 1 second mark, they did something at 1 second mark"):
# a click read late, in a slow frame, is charged as when it was made, and the cast it gives - resolving, then the frame drawing it - is
# none of the player's seconds. Through the HUD: the logged step (Journal.logged -> _stamp()) is what charges it.
func test_input_time() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(2, 2)})
	b.player = v(1)
	var h := await hud(null, 0.45)
	h._end_intro()
	h.clock = 10.0
	h._clock_at = 10.0
	h.clock_on = true
	var t := h.turn_timer
	t.restart()
	h._tick_clock(t.tick(0))
	h._tick_clock(t.tick(1000 * MS))  # a second of thought
	t.stamp(1250 * MS)  # the click, read in a frame that came 250 ms late (a slow device): made as the last frame began, at the 1 s mark
	ok(b.cast(v(1), strike, v(3)), "the order: a cast")
	ok(is_equal_approx(h.clock, 9.0), "charged to the click's own time, 1 s, not to when it was read (%s)" % h.clock)
	h._tick_clock(t.tick(1450 * MS))  # the cast resolved: 200 ms
	h._tick_clock(t.tick(1650 * MS))  # the frame drawing it: 200 ms
	ok(is_equal_approx(h.clock, 9.0), "resolving and drawing it charge nothing (%s)" % h.clock)
	h._tick_clock(t.tick(2650 * MS))
	ok(is_equal_approx(h.clock, 8.0), "thinking again charges again (%s)" % h.clock)
	h.free()


# Out of time is out of time: with no order given, the clock runs down by real time whatever the frames cost, and ends the turn on
# schedule; an order holds it two frames, no longer.
func test_on_schedule() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	b.player = v(1)
	var h := await hud(null, 0.45)
	h._end_intro()
	h.clock = 3.0
	h.clock_on = true
	var t := h.turn_timer
	t.restart()
	var at := 0
	h._tick_clock(t.tick(at))
	for frame: int in [16, 400, 16, 700, 16, 16]:  # slow frames among quick ones: 1164 ms
		at += frame * MS
		h._tick_clock(t.tick(at))
	ok(is_equal_approx(h.clock, 3.0 - 1.164), "real time, slow frames and all (%s)" % h.clock)
	t.stamp(at + 5 * MS)
	t.order()
	for i in 4:
		at += 500 * MS
		h._tick_clock(t.tick(at))
	ok(is_equal_approx(h.clock, 3.0 - 1.164 - 1.0), "an order holds two frames, then the clock runs (%s)" % h.clock)
	ok(h.my_turn(), "time left: still the player's turn")
	at += 900 * MS
	h._tick_clock(t.tick(at))
	ok(not h.my_turn(), "out of time on schedule: the turn ends (%s)" % h.clock)
	h.free()


# Drawing never holds the battle up (HUD._show()): watched, what a cast shows is held until the whole cast has applied
# (Battle.cast_applied), then plays a share of a frame at a time; the next order is taken at once, with the last one's show still waiting.
func test_show_queue() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(2, 2)})
	b.player = v(1)
	var h := await hud(null, 0.45)
	h._end_intro()
	var waiting := []
	b.used.connect(func(_c, _s, _a, _d): waiting.append([h.play_shows(INF), h._shows.size()]))
	h.play_shows(INF)  # the turn's opening lines
	var lines := h.log_box.get_parsed_text()
	ok(b.cast(v(1), strike, v(3)), "a cast")
	ok(not waiting.is_empty() and waiting[0][0] == 0, "mid-cast, nothing of it plays: held until it has applied (%s)" % [waiting])
	ok(h.log_box.get_parsed_text() == lines and not h._shows.is_empty(), "applied: its show waits for the frames (%d pieces)" % h._shows.size())
	ok(h.my_turn() and not h.busy, "the next order is taken meanwhile: nothing waits on drawing")
	var n := h._shows.size()
	while h.play_shows(0.0) > 0:
		pass
	ok(h.log_box.get_parsed_text().length() > lines.length() and h._shows.is_empty(), "it caught up: %d pieces played, the log has its line" % n)
	h.free()


# An order's cast resolving over frames (HUD._order_cast(): Battle.cast_paced()) is no one's seconds and takes no other order: the clock
# charges nothing meanwhile, a press is held, and it is given again once the cast is done.
func test_paced_order() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(2, 2)})
	b.player = v(1)
	var h := await hud(null, 0.45)
	h._end_intro()
	h.clock_on = true
	h.clock = 30.0
	Pace.slice_ms = 0.0
	var took := [null]
	var order := func() -> void: took[0] = await h._order_cast(v(1), strike, v(3))
	order.call()
	ok(h.resolving and took[0] == null, "mid-cast: resolving over frames")
	var press := InputEventKey.new()
	press.keycode = KEY_ESCAPE
	press.pressed = true
	h._input(press)
	h._tick_clock(5.0)
	ok(h._held == [press] and is_equal_approx(h.clock, 30.0), "a press held, no seconds charged (%.1f)" % h.clock)
	while h.resolving:
		await tree.process_frame
	Pace.slice_ms = Pace.SLICE_MS
	ok(took[0] == true and h._held.is_empty(), "done: it took, and the press was given again")
	h.free()
