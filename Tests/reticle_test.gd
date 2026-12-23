extends Test

# The targeting reticle (Reticle.gd, Overlay.reticles; docs/plans/w89-reticle.md): driven state by state, with no lock fill behind it.

const RED := Color("#e8305a")
const BLUE := Color("#3a7bd5")

var t := ReticleTuning.new()  # a fresh copy: the shipped numbers, whatever a run tuned


func _init() -> void:
	t.shadow = 0.0  # the dark line under the outline would be every second piece


func reticle(state: StringName, fill := 0.0, colors: Array = [RED], cell := Vector2i(2, 2)) -> Dictionary:
	return {cell = cell, fill = fill, colors = colors, state = state}


func length(parts: Array, pick: Callable) -> float:
	var sum := 0.0
	for p: Dictionary in parts:
		if pick.call(p):
			sum += p.a.distance_to(p.b)
	return sum


func coloured(p: Dictionary) -> bool:  # a piece of the traced outline: opaque, not the faint base under it nor an inner line
	return p.color.a > 0.99 and p.a.length() > t.diamond * 0.2


func test_fill_traces_outline_and_grows_lines() -> void:
	var edge := t.diamond / 2.0 * sqrt(2.0)
	var half := length(Reticle.parts(reticle(Reticle.FILLING, 0.5), 0.0, false, false, t), coloured)
	ok(absf(half - 2.0 * edge) < 0.5, "fill 0.5 traces half the outline: %.1f of %.1f" % [half, 2.0 * edge])
	ok(length(Reticle.parts(reticle(Reticle.FILLING, 0.0), 0.0, false, false, t), coloured) == 0.0, "fill 0 traces nothing")
	var top := Reticle.parts(reticle(Reticle.FILLING, 0.25), 0.0, false, false, t).filter(coloured)
	ok(top.size() > 0 and top.all(func(p: Dictionary) -> bool: return p.a.y <= 0.01 and p.b.y <= 0.01), "a quarter fill runs from the top corner to the right one, clockwise (%d pieces)" % top.size())
	var reach := func(fill: float) -> float:  # how far the inner lines reach
		var far := 0.0
		for p: Dictionary in Reticle.parts(reticle(Reticle.FILLING, fill), 0.0, false, false, t):
			if p.a.length() < t.diamond * 0.2:
				far = maxf(far, p.b.length())
		return far
	ok(reach.call(0.0) < reach.call(0.5) and reach.call(0.5) < reach.call(1.0), "inner lines grow with the fill: %.1f, %.1f, %.1f" % [reach.call(0.0), reach.call(0.5), reach.call(1.0)])
	ok(absf(reach.call(1.0) - t.diamond / 2.0) < 0.01, "and reach the corners at full")
	var inner_cols := Reticle.parts(reticle(Reticle.FILLING, 1.0), 0.0, false, false, t).filter(func(p: Dictionary) -> bool: return p.a.length() < t.diamond * 0.2)
	ok(inner_cols.all(func(p: Dictionary) -> bool: return p.color == RED), "they take the stat colour at full")
	var early := Reticle.parts(reticle(Reticle.FILLING, 0.5), 0.0, false, false, t).filter(func(p: Dictionary) -> bool: return p.a.length() < t.diamond * 0.2)
	ok(early.all(func(p: Dictionary) -> bool: return p.color.r > 0.9 and p.color.g > 0.9), "and are white before")


func test_states_look() -> void:
	var hover := Reticle.parts(reticle(Reticle.HOVER), 0.0, false, false, t)
	ok(hover.all(func(p: Dictionary) -> bool: return p.color.r == 1.0 or p.color.a < 0.5) and absf(hover.filter(func(p: Dictionary) -> bool: return p.color.r > 0.9)[0].color.a - t.hover_alpha) < 0.01, "hover: white at 60%")
	var base := func(state: StringName) -> float:  # the alpha of the unfilled outline
		return Reticle.parts(reticle(state, 0.5), 0.0, false, false, t).filter(func(p: Dictionary) -> bool: return p.color.r > 0.9 and p.color.g > 0.9 and p.a.length() > t.diamond * 0.2 and p.color.a < 0.9).map(func(p: Dictionary) -> float: return p.color.a).max()
	ok(base.call(Reticle.HELD) > base.call(Reticle.FILLING), "a held click's outline is brighter")
	var held := Reticle.parts(reticle(Reticle.HELD, 0.5), 0.0, false, false, t).filter(coloured)
	var fill := Reticle.parts(reticle(Reticle.FILLING, 0.5), 0.0, false, false, t).filter(coloured)
	ok(held.is_empty() == false and fill.size() > 0 and held[0].color.g > fill[0].color.g, "and its trace is lightened")
	var locked := Reticle.parts(reticle(Reticle.LOCKED, 1.0), 99.0, false, false, t).filter(func(p: Dictionary) -> bool: return p.color.a > 0.0 and p.width >= 1.0 and p.color.a > 0.5)
	ok(locked.size() > 0 and locked.all(func(p: Dictionary) -> bool: return p.color.r == RED.r or p.color.a < 1.0), "locked: all in the stat colour")
	var flash: Color = Reticle.parts(reticle(Reticle.LOCKED, 1.0), 0.0, false, false, t)[0].color
	var later: Color = Reticle.parts(reticle(Reticle.LOCKED, 1.0), t.flash_time + 0.01, false, false, t)[0].color
	ok(flash.g > later.g + 0.3, "one flash as it locks: whiter at the start (%.2f, then %.2f)" % [flash.g, later.g])


func test_invalid_dashed_grey_unfilled() -> void:
	var inv := Reticle.parts(reticle(Reticle.INVALID, 1.0), 0.0, false, false, t)  # even at fill 1
	ok(inv.size() > 4 and inv.all(func(p: Dictionary) -> bool: return absf(p.color.r - p.color.b) < 0.1 and p.color.r < 0.8), "invalid: grey pieces only, no stat colour")
	ok(inv.all(func(p: Dictionary) -> bool: return p.a.length() > t.diamond * 0.2), "no inner lines")
	ok(length(inv, func(_p: Dictionary) -> bool: return true) < 0.8 * 4.0 * t.diamond / 2.0 * sqrt(2.0), "dashed: gaps in the outline")


func test_two_colours_and_contrast() -> void:
	var both := Reticle.parts(reticle(Reticle.LOCKED, 1.0, [RED, BLUE]), 99.0, false, false, t)
	var left := both.filter(func(p: Dictionary) -> bool: return p.a.x < -5.0 and p.b.x < -5.0 and p.color.a > 0.5)
	var right := both.filter(func(p: Dictionary) -> bool: return p.a.x > 5.0 and p.b.x > 5.0 and p.color.a > 0.5)
	ok(left.size() > 0 and right.size() > 0 and left[0].color.r > left[0].color.b and right[0].color.b > right[0].color.r, "two colours: the stats' split left to right, the first on the left")
	ok(Reticle.tint([RED, BLUE], 0.5).is_equal_approx(RED.lerp(BLUE, 0.5)) and Reticle.tint([RED], 0.9) == RED, "a gradient between them, one colour as is")
	var widths := func(high: bool) -> Array: return Reticle.parts(reticle(Reticle.HOVER), 0.0, high, false, t).map(func(p: Dictionary) -> float: return p.width)
	ok(widths.call(false).all(func(w: float) -> bool: return w == 1.0 or w == 2.0) and widths.call(false).has(1.0) and widths.call(true).has(2.0) and not widths.call(true).has(1.0), "1 px lines, 2 px with High contrast")


func test_reduce_motion() -> void:
	var scale := func(age: float, reduce: bool) -> float:
		return Reticle.parts(reticle(Reticle.LOCKED, 1.0), age, false, reduce, t).map(func(p: Dictionary) -> float: return p.a.length()).max()
	var seen := []
	for i in 12:
		seen.append(snappedf(scale.call(t.flash_time + i * 0.07, false), 0.001))
	ok(seen.min() != seen.max(), "locked pulses (swells and dims)")
	var steady := []
	for i in 12:
		steady.append(snappedf(scale.call(t.flash_time + i * 0.07, true), 0.001))
	ok(steady.min() == steady.max(), "Reduce motion: no scale in the pulse")
	var c1: Color = Reticle.parts(reticle(Reticle.LOCKED, 1.0), 0.5, false, true, t)[0].color
	var c2: Color = Reticle.parts(reticle(Reticle.LOCKED, 1.0), 0.9, false, true, t)[0].color
	ok(c1 == c2, "nor in its alpha")
	var sc := func(kind: StringName, reduce: bool) -> float:
		return Reticle.burst_parts(reticle(Reticle.LOCKED, 1.0), kind, 0.05, false, reduce, t).map(func(p: Dictionary) -> float: return p.a.length()).max()
	ok(sc.call(Reticle.COMMIT, false) > t.diamond / 2.0 and sc.call(Reticle.CANCEL, false) < t.diamond / 2.0, "commit swells, cancel shrinks")
	ok(is_equal_approx(sc.call(Reticle.COMMIT, true), t.diamond / 2.0) and is_equal_approx(sc.call(Reticle.CANCEL, true), t.diamond / 2.0), "Reduce motion: neither moves, they fade")
	var grey: Color = Reticle.burst_parts(reticle(Reticle.LOCKED, 1.0), Reticle.CANCEL, 0.08, false, true, t)[0].color
	ok(grey.r < RED.r and grey.g > RED.g, "a cancel turns grey")


func test_overlay_plays_bursts_once() -> void:
	stage(lancin, {v(1): Vector2i(4, 3)})
	var h := await hud(v(1))
	var o: Overlay = h.overlay
	var cell := Vector2i(5, 3)
	o.reticles = [reticle(Reticle.FILLING, 0.6, [RED], cell)]
	o.reticle_cancel(cell)
	ok(o._bursts.size() == 1 and o._bursts[0].reticle.fill == 0.6, "a cancel shrinks the reticle as filled as it was")
	o.reticle_burst(Vector2i(6, 3), [RED])
	o._process(t.cancel_time + 0.01)
	ok(o._bursts.size() == 1 and o._bursts[0].kind == Reticle.COMMIT, "the shorter cancel is gone after its time, the commit still plays")
	o._process(t.burst_time)
	ok(o._bursts.is_empty(), "and the commit clears itself")
	o.reticles = []
	o.reticle_cancel(cell)  # a reticle already gone from the list still cancels (progress kept)
	ok(o._bursts.size() == 1 and o._bursts[0].reticle.fill == 0.6, "the pointer left: the list no longer has it, the cancel remembers it")
	o._bursts.clear()
	o.reticles = [reticle(Reticle.LOCKED, 1.0)]
	var first: float = o._locked_at[Vector2i(2, 2)]
	o._process(0.5)
	o.reticles = [reticle(Reticle.LOCKED, 1.0)]
	ok(o._locked_at[Vector2i(2, 2)] == first, "a reticle that stays locked doesn't flash again")
	o.reticles = []
	ok(o._locked_at.is_empty(), "and one that leaves forgets it")
	Prefs.put("reduce_motion", true)
	o._pref_in = 0.0
	o._process(0.0)
	ok(o.reduce_motion, "the Reduce motion pref reaches it")
	Prefs.put("reduce_motion", false)
	h.free()


func test_halo_holds_on_any_ground() -> void:
	var tt := ReticleTuning.new()
	var green := Color("#58c26a")
	var on_grass := Reticle.halo_for([green], green, tt)
	var on_dark := Reticle.halo_for([green], Color("#101018"), tt)  # far from it
	ok(on_grass.a > on_dark.a, "the halo is stronger where line and ground are alike: %.2f on grass, %.2f on dark" % [on_grass.a, on_dark.a])
	ok(is_equal_approx(on_grass.a, tt.halo_max) and is_equal_approx(on_dark.a, tt.shadow), "from halo_max down to the shadow floor")
	ok(on_grass.r == 0.0, "a bright line gets a dark halo")
	ok(Reticle.halo_for([Color("#101040")], Color("#202030"), tt).r == 1.0, "a very dark line gets a light one")
	var lines := Reticle.parts({cell = Vector2i.ZERO, fill = 1.0, colors = [green], state = Reticle.LOCKED, ground = green}, -1.0, false, false, tt)
	ok(lines.any(func(p: Dictionary) -> bool: return p.color.r == 0.0 and p.width > tt.line), "the locked outline sits on a halo wider than it")
