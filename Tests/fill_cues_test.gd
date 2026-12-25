extends Test

# The cast fill's cues (FillCues, HUD.fill_event; docs/plans/w90-cast-cues.md) and the reticle's layer (Overlay draws it on `top`, above the
# units). Headless plays no sound: these test what the wiring fires and with what.


func key(n: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = n
	e.pressed = true
	return e


func cues_after(was: int) -> Array:
	return Feedback.fired.slice(was).map(func(f: Dictionary) -> StringName: return f.cue)


# Each fill_event kind fires its cue (the table is data: FeedbackTuning.fill_cues); a kind with none fires nothing.
func test_kind_fires_cue() -> void:
	var fc := FillCues.new()
	for kind: StringName in FeedbackTuning.current().fill_cues:
		Feedback.fired.clear()
		fc.on_event(kind, {stat = &"wisdom"})
		ok(Feedback.fired.size() == 1 and Feedback.fired[0].cue == FeedbackTuning.current().fill_cues[kind], "%s -> %s" % [kind, FeedbackTuning.current().fill_cues[kind]])
	Feedback.fired.clear()
	fc.on_event(&"started", {})
	ok(Feedback.fired.is_empty(), "started has no cue of its own")
	var ready: Cue = Feedback.find(&"lock_ready")
	var buzz: CueHaptic = ready.components.filter(func(c: CueComponent) -> bool: return c is CueHaptic)[0]
	Feedback._flags.erase("haptics")
	ok(buzz.ms == 20 and buzz.open({}), "lock_ready buzzes 20 ms")
	Feedback.pref_changed("haptics", false)
	ok(not buzz.open({}), "...unless Haptics is off")
	Feedback._flags.erase("haptics")


# The rising tone starts 0.08 s into a fill (not before, not once full), no more often than lock_fill_every, its pitch following progress.
func test_lock_fill_gate_and_pitch() -> void:
	stage(lancin, {v(1): Vector2i(4, 3)})
	var rate := CastFill.rate(v(1), strike, 1)
	var t := FeedbackTuning.current()
	var fc := FillCues.new()
	var ctx := func(secs: float, n := 1) -> Dictionary: return {unit = v(1), skill = strike, progress = secs * CastFill.rate(v(1), strike, n), n = n}
	Feedback.fired.clear()
	fc.on_event(&"progress", ctx.call(t.lock_fill_after - 0.01), 10.0)
	ok(Feedback.fired.is_empty(), "0.07 s in: silent (a quick pass)")
	fc.on_event(&"progress", ctx.call(t.lock_fill_after + 0.01), 10.0)
	ok(Feedback.fired.size() == 1 and Feedback.fired[0].cue == &"lock_fill", "0.09 s in: the tone")
	fc.on_event(&"progress", ctx.call(0.2), 10.0 + t.lock_fill_every * 0.5)
	ok(Feedback.fired.size() == 1, "the next frame: not again")
	fc.on_event(&"progress", ctx.call(0.2), 10.0 + t.lock_fill_every * 1.1)
	ok(Feedback.fired.size() == 2, "after lock_fill_every: again")
	fc.on_event(&"progress", {unit = v(1), skill = strike, progress = 1.0, n = 1}, 20.0)
	ok(Feedback.fired.size() == 2, "full: the chime's, not the tone's")
	var same := 0.07 * rate  # the same charge: 0.07 s in alone, but longer with three filling at once (each fills slower)
	fc.on_event(&"progress", {unit = v(1), skill = strike, progress = same, n = 1}, 30.0)
	ok(Feedback.fired.size() == 2, "0.07 s of charge, one target: silent")
	fc.on_event(&"progress", {unit = v(1), skill = strike, progress = same, n = 3}, 31.0)
	ok(Feedback.fired.size() == 3, "the same charge with three targets took longer: the tone (the gate is seconds, not charge)")
	var tone: CueSound = Feedback.find(&"lock_fill").components[0]
	ok(is_equal_approx(tone.pitch({progress = 0.0}), 0.9) and is_equal_approx(tone.pitch({progress = 1.0}), 1.3) and tone.pitch({progress = 0.5}) > tone.pitch({progress = 0.2}), "pitch 0.9 to 1.3 with progress")


# Through the HUD: select, fill, hold the recast, fill again: the chime, the held tick, the stat-pitched confirm (and a cancel's swoop).
func test_hud_events_reach_cues() -> void:
	CastFillTuning.current().instant = false
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(4): Vector2i(4, 4), v(2): Vector2i(1, 1)})
	soak(v(3), 999)
	soak(v(4), 999)
	sharp(v(1))
	var h := await hud(v(1))
	var was := Feedback.fired.size()
	h._unhandled_input(key(KEY_1))
	h.tick_fill(CastFill.seconds(v(1), strike) * 0.5)
	ok(&"lock_fill" in cues_after(was), "filling: the tone")
	h.right_click(Vector2i(0, 0))
	ok(&"cancel" in cues_after(was), "right-click disarm: the swoop")
	was = Feedback.fired.size()
	h._unhandled_input(key(KEY_1))
	h._unhandled_input(key(KEY_1))
	ok(cues_after(was).has(&"held"), "the recast before full: held")
	h.tick_fill(1.0)
	var got := cues_after(was)
	ok(got.has(&"lock_ready") and got.has(&"confirm") and got.find(&"lock_ready") < got.find(&"confirm"), "full: the chime, then the confirm (%s)" % [got])
	var confirm: Dictionary = Feedback.fired.filter(func(f: Dictionary) -> bool: return f.cue == &"confirm").back()
	var snd: CueSound = Feedback.find(&"confirm").components[0]
	ok(confirm.ctx.stat == strike.stat() and is_equal_approx(snd.pitch(confirm.ctx), snd.pitch({stat = strike.stat()})), "the confirm carries the skill's stat")
	ok(snd.pitch({stat = &"strength"}) != snd.pitch({stat = &"charisma"}) and snd.pitch({stat = &"strength"}) < snd.pitch({stat = &"wisdom"}), "...and its pitch follows the stat")
	h.free()


# The reticle draws on `top` (z above the units, below the HUD's panels), not under the sprites on the overlay itself.
func test_reticle_above_units() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	var h := await hud(v(1))
	var o: Overlay = h.overlay
	o.reticles = [{cell = v(3).cell, fill = 0.5, colors = [Color.RED] as Array[Color], state = Reticle.FILLING}]
	for i in 3:
		await tree.process_frame
	ok(o.top.z_index > v(3).z_index and o.top.get_index() > v(3).get_index(), "top sits above the units (z %d over %d)" % [o.top.z_index, v(3).z_index])
	ok(o.reticles_on == o.top, "the reticle is drawn on it (drawn on %s)" % [o.reticles_on])
	h.free()
