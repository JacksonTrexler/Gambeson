extends Test

# Feedback (w89): cues made of parts (Cue, CueSound, CueHaptic), fired by name; the turn clock's countdown cues and panel tint
# (ClockFeedback); volumes from Prefs; the music's tension layers. Headless runs a dummy audio driver: these test what a cue decides,
# not what it sounds like.


# A sound picks its stream by a ctx key (turn_start: the side), else at random but never the same twice running.
func test_pick() -> void:
	var s: CueSound = Feedback.find(&"turn_start").components[0]
	ok(s.pick({side = &"ally"}) == 0 and s.pick({side = &"foe"}) == 1, "turn_start: one stinger a side")
	var r := CueSound.new()
	r.streams = [AudioStreamWAV.new(), AudioStreamWAV.new(), AudioStreamWAV.new()] as Array[AudioStream]
	var repeats := 0
	for i in 60:
		var was := r._last_pick
		r._last_pick = r.pick({})
		repeats += int(r._last_pick == was)
	ok(repeats == 0, "random picks never repeat the last (%d repeats)" % repeats)


# A sound under its cooldown is dropped; past it, it plays.
func test_cooldown() -> void:
	var s := CueSound.new()
	s.cooldown = 0.3
	ok(s.take(10.0) and not s.take(10.2) and s.take(10.31), "0.3 s cooldown: dropped at 0.2 s, played at 0.31 s")


# A ctx value sets the pitch over the sound's range, clamped: confirm by the skill's stat, the clock's tick by the seconds left.
func test_pitch() -> void:
	var confirm: CueSound = Feedback.find(&"confirm").components[0]
	ok(is_equal_approx(confirm.pitch({stat = &"strength"}), 0.8) and is_equal_approx(confirm.pitch({stat = &"charisma"}), 1.4)
			and confirm.pitch({stat = &"wisdom"}) > confirm.pitch({stat = &"intelligence"}), "confirm: six stats, six pitches, low to high")
	var tick: CueSound = Feedback.find(&"tick").components[0]
	ok(is_equal_approx(tick.pitch({left = 7.0}), 0.9) and is_equal_approx(tick.pitch({left = 1.0}), 1.3) and is_equal_approx(tick.pitch({left = 0.0}), 1.3),
			"tick: rising as time runs out, clamped past the last")
	ok(is_equal_approx(tick.pitch({}), 0.9), "no value: the low end")


# A part plays only inside its gate and with its toggle on: the tick's buzz in the last three seconds, behind Haptics.
func test_gate() -> void:
	var buzz: CueHaptic = Feedback.find(&"tick").components[1]
	Feedback._flags.erase("haptics")
	ok(buzz.open({left = 3.0}) and not buzz.open({left = 7.0}) and not buzz.open({}), "only the last three ticks buzz")
	Feedback.pref_changed("haptics", false)
	ok(not buzz.open({left = 2.0}), "Haptics off: none")
	Feedback._flags.erase("haptics")


# The clock's countdown (ClockFeedback.due()): a tick at 7 s, a tick and a heartbeat each second from 3, a low tone at 0; none as time is given back.
func test_tick_schedule() -> void:
	var got: Array[String] = []
	var left := 10.0
	while left > 0.0:
		var now := maxf(left - 0.25, 0.0)
		for c: Array in ClockFeedback.due(left, now):
			got.append("%s%s" % [c[0], "@%d" % c[1].left if c[1].has("left") else ""])
		left = now
	ok(got == ["tick@7", "tick@3", "heartbeat@3", "tick@2", "heartbeat@2", "tick@1", "heartbeat@1", "out_of_time"], "the schedule: %s" % [got])
	ok(ClockFeedback.due(2.5, 6.0).is_empty() and ClockFeedback.due(NAN, 1.0).is_empty(), "time given back, or the clock just started: nothing")


# The tint by time left: plain, amber from 7 s, the clock's red from 3 s; the pulse brightens it, Reduce motion holds it steady.
func test_tint() -> void:
	var t := FeedbackTuning.current()
	ok(ClockFeedback.level(7.5) == &"plain" and ClockFeedback.level(7.0) == &"amber" and ClockFeedback.level(3.0) == &"red", "7 s amber, 3 s red")
	ok(ClockFeedback.tint(&"plain", 1.0) == null, "plain: the theme's own border")
	var rest: Color = ClockFeedback.tint(&"red", 0.0)
	var peak: Color = ClockFeedback.tint(&"amber", 1.0)
	ok(is_equal_approx(rest.r, t.red.r) and is_equal_approx(rest.a, t.tint_rest) and is_equal_approx(peak.g, t.amber.g) and is_equal_approx(peak.a, t.tint_peak),
			"the clock's own red and amber, at rest and at a pulse's height")
	ok(ClockFeedback.pulse(5.99, false) == 1.0 and ClockFeedback.pulse(5.2, false) == 0.0 and ClockFeedback.pulse(5.99, true) == 0.0,
			"a pulse as each second passes, fading; none under Reduce motion")


# Through the HUD: the clock running down tints the shared Panel stylebox and fires its ticks; Settings open, plain; the turn's end, plain again.
func test_clock_wiring() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	b.player = v(1)
	var h := await hud(null, 0.45)
	h._end_intro()
	var panel := Ui.theme().get_stylebox(&"panel", &"PanelContainer") as StyleBoxFlat
	var plain := panel.border_color
	h.clock = 8.0
	h._tick_clock(0.0)
	h._tick_clock(1.5)
	ok(Feedback.fired.back().cue == &"tick" and is_equal_approx(panel.border_color.r, FeedbackTuning.current().amber.r), "6.5 s: the 7 s tick, the panels amber")
	ok(h.clock_label.get_theme_color(&"font_color") == FeedbackTuning.current().amber, "...and the clock's numbers")
	h.settings.show()
	h._tick_clock(0.0)
	ok(panel.border_color == plain, "Settings open: plain")
	h.settings.hide()
	h.end_turn()
	h._tick_clock(0.0)
	ok(panel.border_color == plain and Feedback.fired.any(func(f: Dictionary) -> bool: return f.cue == &"turn_end"), "ended: plain, and the turn_end cue")
	h.free()
	ok(panel.border_color == plain, "the HUD gone: plain")


# A volume slider's percent becomes its bus's dB on the curve, silent at 0; a change reaches the bus.
func test_volume() -> void:
	ok(is_equal_approx(Feedback.volume_db(100), 0.0) and Feedback.volume_db(0) <= -80.0, "100%: 0 dB; 0: silent")
	ok(absf(Feedback.volume_db(50) - linear_to_db(0.25)) < 0.01, "50% on the squared curve: a quarter (-12 dB)")
	var i := AudioServer.get_bus_index(&"SFX")
	ok(i > 0 and AudioServer.get_bus_send(i) == &"Master", "the SFX bus, into Master (default_bus_layout.tres)")
	Feedback.pref_changed("vol_sfx", 50)
	ok(absf(AudioServer.get_bus_volume_db(i) - Feedback.volume_db(50)) < 0.01, "a slider's change reaches its bus")
	Feedback.set_volume(&"SFX", 100)


# The music's layers come in as tension rises: the calm one always, the others past their layer_in.
func test_layers() -> void:
	ok(MusicLayers.gain(0, 0.0) == 1.0 and MusicLayers.gain(1, 0.0) == 0.0 and MusicLayers.gain(2, 1.0) == 1.0, "calm always; tense ones by tension")
	ok(MusicLayers.gain(1, 0.35 + FeedbackTuning.current().layer_ramp / 2.0) > 0.4, "...faded in over the ramp")
	ok(is_equal_approx(ClockFeedback.tension(0.0), 1.0) and ClockFeedback.tension(30.0) == 0.0, "tension from the clock: 0 with time to spare, 1 at none")


# The Audio tab and its neighbours: each control saved under the pref the game reads, Reset puts it back.
func test_settings() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(5, 3)})
	var h := await hud(v(1))
	var s: SettingsPanel = h.settings
	s.volume_sliders[&"Music"].value = 20
	s.lock_picker.select(1)
	s.lock_picker.item_selected.emit(1)
	ok(int(Prefs.get_pref("vol_music", -1)) == 20 and is_equal_approx(float(Prefs.get_pref("lock_speed", 0.0)), 2.0), "Music 20%, Relaxed: lock_speed 2.0")
	s.reset_settings(&"Audio")
	s.reset_settings(&"Gameplay")
	ok(int(Prefs.get_pref("vol_music", -1)) == Feedback.volume_default(&"Music") and is_equal_approx(float(Prefs.get_pref("lock_speed", 0.0)), 1.0), "Reset: back")
	(s.get_node("%ReduceMotion") as CheckButton).button_pressed = true
	ok(h.clock_fx.reduce_motion and Prefs.get_pref("reduce_motion", false), "Reduce motion: the pref, and the clock holds steady")
	s.reset_settings(&"Display")
	h.free()
