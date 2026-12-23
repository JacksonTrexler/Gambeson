class_name Reticle

# The targeting reticle: a light diamond on the target's tile that fills as the lock does (docs/plans/cast-fill-feedback.md,
# docs/plans/w89-reticle.md). Pure geometry: parts() turns one reticle {cell, fill 0..1, colors, state} into the lines to
# draw, around the origin, and Overlay paints them at the tile's centre. Looks and timings: ReticleTuning (Tuning/reticle.tres).
#   hover    thin white diamond at 60%, short ticks near the centre
#   filling  the outline traces clockwise from the top corner in the stat colour, the inner lines grow to the corners
#   held     as filling, brighter outline (an early click waiting on the fill)
#   locked   full, in the stat colour, one flash, then a gentle pulse
#   invalid  dashed grey, no fill
# burst_parts() plays a commit (swell and fade) or a cancel (shrink, fade grey). Two colours (a two-stat skill) run as a gradient
# across the diamond, left to right, as a skill summary's {g:} runs along its word (Glossary). Reduce motion: no scale, no pulse.

const HOVER := &"hover"
const FILLING := &"filling"
const HELD := &"held"
const LOCKED := &"locked"
const INVALID := &"invalid"
const COMMIT := &"commit"
const CANCEL := &"cancel"


# A reticle's lines: each {a: Vector2, b: Vector2, color: Color, width: float}. age: s since it locked (flash, pulse); below 0, steady (no flash, no pulse).
static func parts(r: Dictionary, age: float, high: bool, reduce: bool, t: ReticleTuning = null) -> Array[Dictionary]:
	t = t if t else ReticleTuning.current()
	var h := t.diamond / 2.0
	var w := t.line_high if high else t.line
	var cols := _colors(r)
	var halo := halo_for(cols, r.get("ground"), t)
	var fill := clampf(float(r.get("fill", 0.0)), 0.0, 1.0)
	var out: Array[Dictionary] = []
	match StringName(r.get("state", HOVER)):
		INVALID:
			var c := Color(t.invalid_color, t.invalid_alpha)
			for i in 4:
				_dashed(out, _corner(i, h), _corner(i + 1, h), c, w, t)
		LOCKED:
			var glow := 0.0
			var dim := 0.0
			var s := 1.0
			if age < 0.0:
				pass
			elif age < t.flash_time:
				glow = t.flash_lighten * (1.0 - age / t.flash_time)
			elif not reduce:
				var wave := 0.5 + 0.5 * sin((age - t.flash_time) * t.pulse_rate * TAU)
				dim = t.pulse_alpha * (1.0 - wave)
				s = 1.0 + t.pulse_scale * wave
			_outline(out, h, 1.0, cols, 1.0 - dim, glow, w, t, halo)
			_inner(out, h, 1.0, cols, 1.0 - dim, glow, w, t)
			_scale(out, s)
		HOVER:
			_outline(out, h, 1.0, [Color.WHITE], t.hover_alpha, 0.0, w, t, halo_for([Color.WHITE], r.get("ground"), t))
			_inner(out, h, 0.0, [Color.WHITE], t.hover_alpha, 0.0, w, t)
		_:  # filling, held
			var held := StringName(r.get("state")) == HELD
			_outline(out, h, 1.0, [Color.WHITE], t.base_alpha_held if held else t.base_alpha, 0.0, w, t, halo_for([Color.WHITE], r.get("ground"), t))
			_outline(out, h, fill, cols, 1.0, t.held_lighten if held else 0.0, w, t, halo)
			_inner(out, h, fill, cols if fill >= 1.0 else [Color.WHITE], 1.0 if fill >= 1.0 else t.inner_alpha, 0.0, w, t)
	return out


# What a commit (swell and fade, in the stat colours) or a cancel (shrink and fade to grey, at the fill it had) leaves of
# the reticle `age` s in: empty once it's over (life()).
static func burst_parts(r: Dictionary, kind: StringName, age: float, high: bool, reduce: bool, t: ReticleTuning = null) -> Array[Dictionary]:
	t = t if t else ReticleTuning.current()
	var life := life_of(kind, t)
	if age >= life:
		return []
	var k := clampf(age / life, 0.0, 1.0)
	var look: Dictionary = r.duplicate()
	if kind == COMMIT:
		look.state = LOCKED
	elif look.get("state", HOVER) == INVALID:
		look.state = HOVER
	var out := parts(look, -1.0, high, reduce, t)  # steady: no flash or pulse as it goes
	var to := t.burst_scale if kind == COMMIT else t.cancel_scale
	if not reduce:
		_scale(out, lerpf(1.0, to, k))
	for p in out:
		var c: Color = p.color
		if kind == CANCEL:
			c = c.lerp(Color(t.cancel_grey, c.a), k)
		p.color = Color(c, c.a * (1.0 - k))
	return out


static func life_of(kind: StringName, t: ReticleTuning = null) -> float:
	t = t if t else ReticleTuning.current()
	return t.burst_time if kind == COMMIT else t.cancel_time


# The colour along a run of colours at u (0..1): the one colour as is, several as a gradient.
static func tint(cols: Array, u: float) -> Color:
	if cols.is_empty():
		return Color.WHITE
	if cols.size() == 1:
		return cols[0]
	var x := clampf(u, 0.0, 1.0) * (cols.size() - 1)
	var i := mini(int(x), cols.size() - 2)
	return (cols[i] as Color).lerp(cols[i + 1], x - i)


# The line under a reticle so it holds on any ground: black, or white under lines darker than halo_flip (relative luminance),
# as strong as the lines are close in luminance to the ground (halo_max at no contrast,
# `shadow` at halo_ok or more). No ground known: the plain dark `shadow`. Alpha 0 = none.
static func halo_for(cols: Array, ground: Variant, t: ReticleTuning) -> Color:
	if not ground is Color:
		return Color(0, 0, 0, t.shadow)
	var lg := luma(ground)
	var gap := 1.0  # the smallest luminance gap between a line colour and the ground
	for c: Color in cols:
		gap = minf(gap, absf(luma(c) - lg))
	var lo := 1.0  # the darkest line colour
	for c: Color in cols:
		lo = minf(lo, luma(c))
	var best := Color.BLACK if lo >= t.halo_flip else Color.WHITE
	var need := 1.0 - clampf(gap / maxf(t.halo_ok, 0.01), 0.0, 1.0)
	return Color(best, lerpf(t.shadow, t.halo_max, need))


# Relative luminance (sRGB, linearised), 0 black to 1 white.
static func luma(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


static func _colors(r: Dictionary) -> Array:
	var cols: Array = r.get("colors", [])
	return cols if not cols.is_empty() else [Color.WHITE]


# Corner i, clockwise from the top: top, right, bottom, left.
static func _corner(i: int, h: float) -> Vector2:
	return [Vector2(0, -h), Vector2(h, 0), Vector2(0, h), Vector2(-h, 0)][i % 4]


# The colour at a point, by how far across the diamond (left to right) it lies.
static func _at(cols: Array, p: Vector2, h: float, glow: float, alpha: float) -> Color:
	var c := tint(cols, (p.x + h) / (2.0 * h))
	return Color(c.lerp(Color.WHITE, glow), c.a * alpha)


static func _line(out: Array[Dictionary], a: Vector2, b: Vector2, col: Color, w: float) -> void:
	out.append({a = a, b = b, color = col, width = w})


# The outline traced clockwise from the top corner as far as fill goes, in pieces so a gradient shows. halo: a line under it (halo_for), none if its alpha is 0.
static func _outline(out: Array[Dictionary], h: float, fill: float, cols: Array, alpha: float, glow: float, w: float, t: ReticleTuning, halo: Color) -> void:
	for i in 4:
		var share := clampf(fill * 4.0 - i, 0.0, 1.0)
		if share <= 0.0:
			break
		var a := _corner(i, h)
		var b := _corner(i + 1, h)
		var n := maxi(t.trace_steps, 1)
		for k in n:
			var p0 := a.lerp(b, share * k / n)
			var p1 := a.lerp(b, share * (k + 1) / n)
			if halo.a > 0.0:
				_line(out, p0, p1, Color(halo, halo.a * alpha), w + t.halo_extra)
			_line(out, p0, p1, _at(cols, (p0 + p1) / 2.0, h, glow, alpha), w)


# The lines from near the centre toward the corners: a short tick at fill 0, reaching the corners at 1. A diamond's corners
# are its top, right, bottom and left.
static func _inner(out: Array[Dictionary], h: float, fill: float, cols: Array, alpha: float, glow: float, w: float, t: ReticleTuning = null) -> void:
	t = t if t else ReticleTuning.current()
	var from := t.tick_from
	var to := lerpf(minf(t.tick_from + t.tick_len, 1.0), 1.0, fill)
	for i in 4:
		var dir := _corner(i, h) / h
		var end := dir * h * to
		_line(out, dir * h * from, end, _at(cols, end, h, glow, alpha), w)


static func _dashed(out: Array[Dictionary], a: Vector2, b: Vector2, col: Color, w: float, t: ReticleTuning) -> void:
	var len := a.distance_to(b)
	var d := maxf(t.dash, 0.5)
	var at := 0.0
	while at < len:
		_line(out, a.lerp(b, at / len), a.lerp(b, minf(at + d, len) / len), col, w)
		at += d + t.dash_gap


static func _scale(out: Array[Dictionary], s: float) -> void:
	if is_equal_approx(s, 1.0):
		return
	for p in out:
		p.a = p.a * s
		p.b = p.b * s
