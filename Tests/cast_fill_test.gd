extends Test

# Cast time (CastFill, HUD's fill, Battle.cast()'s charge; docs/plans/w89-cast-fill.md): a fill by stat, slower per extra target, kept for the
# turn; selecting sticks the unit's own pick, a click on the last target or the skill again commits, held until full; the turn's end half-bakes
# (impact by charge, under the threshold a fizzle); the half_bake stat commits early at the charge. The suite runs with the fill off
# (CastFillTuning.instant): these turn it on.

var slapdash: Skill = load("res://Skills/slapdash.tres")


func key(n: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = n
	e.pressed = true
	return e


# quickcast_test's field: v(1) with Strike, v(4) bare (its own pick), v(3) armoured and first in line; the fill on.
func pair() -> void:
	CastFillTuning.current().instant = false
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(4): Vector2i(4, 4), v(2): Vector2i(1, 1)})
	soak(v(3), 999)
	soak(v(4), 999)
	v(3).armor = bulwark()
	v(3).refresh()
	sharp(v(1))


func with_mod(u: Unit, m: int) -> Unit:
	u.strength = 10 + 2 * m
	u.refresh()
	return u


# fill = clamp(base x decay^m, floor, cap) on the skill's stat mod: 0.45 s at mod 0, faster with it, the floor and cap holding.
func test_fill_time_by_stat() -> void:
	var t := CastFillTuning.current()
	ok(is_equal_approx(CastFill.seconds(with_mod(v(1), 0), strike), t.base), "mod 0: base (%.3f)" % CastFill.seconds(v(1), strike))
	var two := CastFill.seconds(with_mod(v(1), 2), strike)
	ok(is_equal_approx(two, t.base * t.decay * t.decay), "mod +2: base x decay^2 (%.3f)" % two)
	ok(is_equal_approx(CastFill.seconds(with_mod(v(1), 12), strike), t.floor_seconds), "a high mod stops at the floor")
	ok(is_equal_approx(CastFill.seconds(with_mod(v(1), -4), strike), t.cap_seconds), "a low one at the cap")


# Each extra target slows each: three fill at half the speed of one (extra_slow 0.5).
func test_extra_targets_slow() -> void:
	ok(is_equal_approx(CastFill.rate(v(1), strike, 1), 2.0 * CastFill.rate(v(1), strike, 3)), "three targets: half speed each")


# Impact: whole when full, cap x ((c - t)/(1 - t))^p between, nothing under the threshold; rank doesn't lift it.
func test_half_bake_curve() -> void:
	ok(CastFill.impact(1.0) == 1.0, "full: whole")
	ok(absf(CastFill.impact(0.99) - 0.776) < 0.01, "99%%: about 78%% (%.3f)" % CastFill.impact(0.99))
	ok(absf(CastFill.impact(0.75) - 0.283) < 0.01, "75%: about 28%")
	ok(CastFill.impact(0.49) == 0.0, "under the threshold: fails")
	ok(CastFill.impact(0.99, 10) == CastFill.impact(0.99), "proficiency doesn't lift the cap")


# Selecting sticks its own pick and fills; the skill again before full is held, and fires once full; charge is kept per target for the turn
# (a slot switch, a right-click unstick then disarm cost none of it).
func test_held_recast_fires_when_full() -> void:
	pair()
	var h := await hud(v(1))
	var kinds: Array[StringName] = []
	h.fill_event.connect(func(k: StringName, _c: Dictionary) -> void: kinds.append(k))
	h._unhandled_input(key(KEY_1))
	ok(h.fill.targets() == [v(4)], "the first press sticks its own pick")
	var need := CastFill.seconds(v(1), strike)
	h.tick_fill(need * 0.5)
	var half := h.fill.charge(v(4))
	ok(absf(half - 0.5) < 0.02 and &"started" in kinds, "half the time: half full (%.2f)" % half)
	h.right_click(Vector2i(0, 0))
	ok(not h.fill.active() and h.overlay.reticles.is_empty(), "a right-click lets go and disarms")
	ok(is_equal_approx(h.fill.charge_of(v(1), v(4)), half), "its charge is kept")
	h._unhandled_input(key(KEY_1))
	h._unhandled_input(key(KEY_1))
	ok(v(4).hp == 999 and h.fill.held and &"held" in kinds, "pressed again before full: held, nothing cast")
	h.tick_fill(need * 0.6)
	ok(v(4).hp < 999 and &"committed" in kinds and &"ready" in kinds, "once full the held press fires at its pick (%d)" % v(4).hp)
	h.free()


# A click on another valid target of a one-target skill replaces the pick and commits (held until that one fills).
func test_last_target_click_commits() -> void:
	pair()
	var h := await hud(v(1))
	h._unhandled_input(key(KEY_1))
	h.click(v(3).cell)
	ok(h.fill.held and h.fill.targets() == [v(3)] and v(3).hp == 999, "the click stuck it in the pick's place, held")
	h.tick_fill(1.0)
	ok(v(1) in h.command.ordered and not h.fill.held and v(4).hp == 999, "full: cast at the clicked foe, the pick untouched")
	h.free()


# Battle.cast()'s charge: each target's damage lands x its impact (the AI's casts, with none, land whole).
func test_charge_scales_payoff() -> void:
	var dealt := []
	for charge in [[], [[v(4), 0.25]]]:
		pair()
		b.rng.seed = 7
		b.cast(v(1), strike, v(4), false, [], "", charge)
		dealt.append(999 - v(4).hp)
	ok(dealt[0] > 0 and dealt[1] == Battle.baked(dealt[0], 0.25), "a quarter impact: %d of %d" % [dealt[1], dealt[0]])


# The turn ends under a part-filled cast: it resolves at its charge (past the threshold), or fizzles and spends nothing (under it).
func test_turn_end_half_bakes() -> void:
	for c in [0.9, 0.3]:
		pair()
		var h := await hud(v(1))
		var kinds: Array[StringName] = []
		h.fill_event.connect(func(k: StringName, _c: Dictionary) -> void: kinds.append(k))
		var was := b.journal.entries.size()
		h._unhandled_input(key(KEY_1))
		h.tick_fill(CastFill.seconds(v(1), strike) * c)
		h.end_turn()
		var cast := b.journal.entries.slice(was).filter(func(e: Dictionary) -> bool: return e.k == "cast" and e.a.size() == 7)  # (cast()'s charge: half-baked)
		if c > 0.5:
			ok(cast.size() == 1 and &"half_baked" in kinds and &"committed" in kinds, "%.0f%%: cast half-baked as the turn ends" % [c * 100])
		else:
			ok(cast.is_empty() and &"fizzled" in kinds and &"committed" not in kinds, "%.0f%%: fizzled, nothing cast (nothing paid)" % [c * 100])
		h.free()


# The half_bake stat (Slapdash ??): the skill again before full resolves at once at its charge, no wait.
func test_half_bake_commits_early() -> void:
	pair()
	v(1).learned.append(slot(slapdash))
	v(1).sync_bar()
	v(1).refresh()
	ok(v(1).stat(&"half_bake") > 0.0, "Slapdash grants it")
	var h := await hud(v(1))
	h._unhandled_input(key(KEY_1))
	h.tick_fill(CastFill.seconds(v(1), strike) * 0.8)
	h._unhandled_input(key(KEY_1))
	ok(v(4).hp < 999 and not h.fill.held, "committed at 80%%: cast at once (%d)" % v(4).hp)
	h.free()
