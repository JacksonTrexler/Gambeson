class_name PartOps
extends RefCounted

# Pixel work on parts, kept as plain {Vector2i: Color} dictionaries of opaque pixels (a part's own canvas coordinates, or relative to the
# figure's origin once placed): the lossless moves a pose is made of (flip, transpose about a pivot pixel, rows removed at a seam),
# the weapon orientations and arm poses they make, and the ramp recolor.

const NAMES := ["e", "ene", "ne", "nne", "n", "nnw", "nw", "wnw", "w", "wsw", "sw", "ssw", "s", "sse", "se", "ese"]  # compass, 22.5 degrees apart from east, counter-clockwise
const OPS := [[], ["h"], ["v"], ["rot"], ["t"], ["t", "h"], ["t", "v"], ["t", "rot"]]  # the eight orientations of a drawing


static func pixels(img: Image) -> Dictionary:
	var out := {}
	if not img:
		return out
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				out[Vector2i(x, y)] = c
	return out


static func move(px: Dictionary, d: Vector2i) -> Dictionary:
	var out := {}
	for k: Vector2i in px:
		out[k + d] = px[k]
	return out


# Flip ("h": left-right, "v": up-down, "rot": both) or transpose ("t": x and y swap) about a pivot pixel, which stays where it is.
static func turn(px: Dictionary, op: String, pivot: Vector2i) -> Dictionary:
	var out := {}
	for k: Vector2i in px:
		var r: Vector2i = k - pivot
		var n: Vector2i
		match op:
			"h": n = Vector2i(-r.x, r.y)
			"v": n = Vector2i(r.x, -r.y)
			"rot": n = Vector2i(-r.x, -r.y)
			"t": n = Vector2i(r.y, r.x)
			_: n = r
		out[pivot + n] = px[k]
	return out


static func turns(px: Dictionary, ops: Array, pivot: Vector2i) -> Dictionary:
	for op: String in ops:
		px = turn(px, op, pivot)
	return px


static func mirror(px: Dictionary, width: int) -> Dictionary:
	var out := {}
	for k: Vector2i in px:
		out[Vector2i(width - 1 - k.x, k.y)] = px[k]
	return out


static func image(px: Dictionary, size: Vector2i) -> Image:
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for k: Vector2i in px:
		if k.x >= 0 and k.y >= 0 and k.x < size.x and k.y < size.y:
			img.set_pixelv(k, px[k])
	return img


# A raised leg: n rows removed at the knee seam (a canvas row), so the foot comes up and the hip stays put.
static func lift(px: Dictionary, n: int, knee: int) -> Dictionary:
	if n <= 0:
		return px
	var out := {}
	for k: Vector2i in px:
		if k.y < knee:
			out[k] = px[k]
		elif k.y >= knee + n:
			out[k - Vector2i(0, n)] = px[k]
	return out


# ---- body types: seams, never scaling (docs/sprite-components.md section 5) ----
const FIT := [&"torso", &"leg_l", &"leg_r", &"arm_l", &"arm_r"]  # the slots a body type reshapes; the rest ride the rig's points


# |n| lines repeated (n > 0) or removed (n < 0) at line `at` of an axis ("x" or "y"); the lines on the `away` side move by away * n.
static func seam(px: Dictionary, axis: String, at: int, n: int, away: int) -> Dictionary:
	var out := {}
	for k: Vector2i in px:
		var v: int = k.x if axis == "x" else k.y
		var rel := (v - at) * away
		if rel < 0:
			out[k] = px[k]
		elif n >= 0 or rel >= -n:
			out[k + (Vector2i(away * n, 0) if axis == "x" else Vector2i(0, away * n))] = px[k]
	for k: Vector2i in px:
		if (k.x if axis == "x" else k.y) == at:
			for i in maxi(0, n):
				out[Vector2i(at + away * i, k.y) if axis == "x" else Vector2i(k.x, at + away * i)] = px[k]
	return out


# A part's pixels (its medium canvas coordinates) on another body type: rows and columns repeated or removed at its seams. The result is in
# coordinates for the body's attach point (the torso's and legs' canvases grow upward, which the rig's neck and hips already allow for), so
# `x` may leave the canvas on the left. `seams`: PartData.seams(slot), with the sidecar's own knee for a leg.
static func fit(px: Dictionary, slot: StringName, d: Dictionary, seams: Dictionary) -> Dictionary:
	if px.is_empty() or not slot in FIT:
		return px
	var tw := int(d.get("torso_w", 0))
	var wl := floori(tw / 2.0)
	var wr := tw - wl
	var lw := int(d.get("limb_w", 0))
	match slot:
		&"torso":
			px = seam(px, "y", int(seams.get("h", 4)), int(d.get("torso_h", 0)), -1)
			px = seam(px, "x", int(seams.get("wl", 3)), wl, -1)
			px = seam(px, "x", int(seams.get("wr", 8)), wr, 1)
			return move(px, Vector2i(0, int(d.get("torso_h", 0))))
		&"leg_l", &"leg_r":
			var lh := int(d.get("leg_h", 0))
			px = seam(px, "y", int(seams.get("h", 3)), lh, -1)
			if lw != 0:
				var lo := 999
				var hi := -999
				for k: Vector2i in px:
					lo = mini(lo, k.x)
					hi = maxi(hi, k.x)
				px = seam(px, "x", floori((lo + hi) / 2.0), lw, -1 if slot == &"leg_l" else 1)
			return move(px, Vector2i(0, lh))
		_:
			px = seam(px, "y", int(seams.get("h", 3)), int(d.get("arm_h", 0)), 1)
			if lw != 0:
				px = seam(px, "x", int(seams.get("w", 2)), lw, -1 if slot == &"arm_l" else 1)
	return px


# A single point of a part (its hand, its pivot) where fit() puts it.
static func fit_point(p: Vector2i, slot: StringName, d: Dictionary, seams: Dictionary) -> Vector2i:
	var r := fit({p: Color.WHITE}, slot, d, seams)
	var best := p
	var first := true
	for k: Vector2i in r:
		if first or k.y < best.y:  # the first copy of a repeated line
			best = k
			first = false
	return best


# A leg's knee row (where lift() cuts) after fit(): inside the repeated rows, or just under them.
static func fit_knee(knee: int, d: Dictionary) -> int:
	return knee + maxi(0, int(d.get("leg_h", 0)))


# ---- weapons: the eight orientations of one drawing, named by where the tip points ----
static func angle_of(name: String) -> float:
	return NAMES.find(name) * 22.5


# What the ops do to a direction (degrees counter-clockwise from east).
static func _after(a: float, op: String) -> float:
	match op:
		"h": return fposmod(180.0 - a, 360.0)
		"v": return fposmod(-a, 360.0)
		"rot": return fposmod(a + 180.0, 360.0)
		"t": return fposmod(-90.0 - a, 360.0)
	return a


# orientation name -> the ops that turn a drawing whose tip points at `rest` to it (the first of any that agree).
static func orient_ops(rest: String) -> Dictionary:
	var out := {}
	for ops: Array in OPS:
		var a := angle_of(rest)
		for op: String in ops:
			a = _after(a, op)
		var n: String = NAMES[int(roundf(a / 22.5)) % 16]
		if not out.has(n):
			out[n] = ops
	return out


# ---- arms: poses made losslessly from the drawing, the hand point carried along ----
# down: as drawn. up: flipped about the shoulder row, then lifted a row. out: transposed (the arm points away from the body; the
# left arm mirrors that about its shoulder). fwd (foreshortened) is hand-drawn: a part that has no such frame stays down.
# Returns {px, hand} in the arm canvas's coordinates (they may leave it); `side` is "l" or "r".
static func arm_pose(px: Dictionary, hand: Vector2i, pose: String, side: String, shoulder: Vector2i) -> Dictionary:
	var ops: Array = []
	var lift_up := Vector2i.ZERO
	match pose:
		"up":
			ops = ["v"]
			lift_up = Vector2i(0, -1)
		"out":
			ops = ["t"] if side == "r" else ["t", "h"]
	var h := hand
	var one := {hand: Color.WHITE}
	h = turns(one, ops, shoulder).keys()[0] + lift_up
	return {"px": move(turns(px, ops, shoulder), lift_up), "hand": h}


# ---- ramps ----
# The tone index a part's tone i (of n declared) takes in a ramp of m tones: the same place when the counts agree, else spread.
static func tone(i: int, n: int, m: int) -> int:
	if n == m:
		return i
	if n <= 1:
		return m / 2
	return clampi(roundi(i * (m - 1.0) / (n - 1.0)), 0, m - 1)


# Part pixels with the chosen ramps swapped in. `tones`: material -> its declared tones dark to light (Color or null for a tone this
# part doesn't use; a part's own colours); `chosen`: material -> ramp (Array[Color]); a material not chosen keeps its colours.
# A pixel is the nearest declared tone within `tol` (of 0..255, the part's brush noise), and takes the same tone index in the new ramp.
static func recolor(px: Dictionary, tones: Dictionary, chosen: Dictionary, tol: int = 1) -> Dictionary:
	if chosen.is_empty():
		return px
	var memo := {}
	var out := {}
	for k: Vector2i in px:
		var c: Color = px[k]
		var key := c.to_rgba32()
		if not memo.has(key):
			memo[key] = _find(c, tones, chosen, tol)
		out[k] = memo[key]
	return out


static func _find(c: Color, tones: Dictionary, chosen: Dictionary, tol: int) -> Color:
	var best := 999.0
	var hit := [&"", -1, 0]
	for m: String in tones:
		var ts: Array = tones[m]
		for i in ts.size():
			if ts[i] == null:
				continue
			var t: Color = ts[i]
			var d := maxf(maxf(absf(c.r - t.r), absf(c.g - t.g)), absf(c.b - t.b)) * 255.0
			if d < best:
				best = d
				hit = [m, i, ts.size()]
	if best > tol or not chosen.has(hit[0]):
		return c
	var ramp: Array = chosen[hit[0]]
	if ramp.is_empty():
		return c
	var out: Color = ramp[tone(hit[1], hit[2], ramp.size())]
	out.a = c.a
	return out


# ---- drawn orientations: a weapon may draw more than its rest (a class asks for them: blade "ne", the 45° slash), and every other
# orientation comes from flips of whichever drawing reaches it ----
# The drawing and flips that make `want`: [base name, ops]. `bases`: the drawn orientations, rest first. One no flip reaches takes the
# nearest that one does (a weapon that lacks its class's diagonal still swings).
static func orient_source(bases: Array, want: String) -> Array:
	for b: String in bases:
		var ops := orient_ops(b)
		if ops.has(want):
			return [b, ops[want]]
	var best: Array = [bases[0], []]
	var gap := 999.0
	for b: String in bases:
		var ops := orient_ops(b)
		for n: String in ops:
			var d := absf(angle_difference(deg_to_rad(angle_of(n)), deg_to_rad(angle_of(want))))
			if d < gap - 0.001:
				gap = d
				best = [b, ops[n]]
	return best


# ---- head poses: a head (or its hair or helmet) may draw a pose ("back", "down") and a face ("mouth_open"), alone or together
# ("back-mouth_open"); one it lacks falls back toward its rest drawing ----
# Which drawing to use from those a part has: [key ("" for the rest drawing), whether the pose still needs its derived offset (the
# drawing isn't of that pose)]. Tried: pose-face, pose, face, rest.
static func pose_key(have: Array, pose: String, face: String) -> Array:
	if pose != "" and face != "" and (pose + "-" + face) in have:
		return [pose + "-" + face, false]
	if pose != "" and pose in have:
		return [pose, false]
	if face != "" and face in have:
		return [face, pose != ""]
	return ["", pose != ""]


# ---- UV-mapped bases (docs/sprite-components.md section 10): a base frame's pixels name texels, not colours ----
# R is u, G is v and B the region (Util/uv.py REGIONS). Each opaque pixel of `frame` takes the texel of the topmost texture opaque there
# (an overlay such as boots lies over the outfit). Returns {px: {Vector2i: Color}, region: {Vector2i: int}} in the frame's coordinates.
static func uv_lookup(base: Image, frame: Rect2i, textures: Array) -> Dictionary:
	var px := {}
	var region := {}
	for y in frame.size.y:
		for x in frame.size.x:
			var c := base.get_pixel(frame.position.x + x, frame.position.y + y)
			if c.a8 == 0:
				continue
			for i in range(textures.size() - 1, -1, -1):
				var t: Image = textures[i]
				if c.r8 < t.get_width() and c.g8 < t.get_height() and t.get_pixel(c.r8, c.g8).a8 > 0:
					px[Vector2i(x, y)] = t.get_pixel(c.r8, c.g8)
					region[Vector2i(x, y)] = c.b8
					break
	return {"px": px, "region": region}


# ---- dye (docs/sprite-components.md section 11): any colour, live, as a ramp ----
const DYE_STEP := 0.07  # dV between a dye's tones (section 2: .04 to .10; 3 steps span .21 <= .25)
const DYE_FLOOR := 0.04  # the deep tone's least V: a dye never makes pure black (eyes and slits only)
const DYE_LEAN := [8.0, 4.0, 0.0, 4.0]  # degrees each tone's hue leans: deep and shadow cool (to 240), light warm (to 60), base as picked
const DYE_TO := [240.0, 240.0, 0.0, 60.0]


# A 4-tone ramp (deep, shadow, base, light) from one colour: the picked colour is the base (its V held between 2 steps above DYE_FLOOR
# and 1 below white), the others step DYE_STEP in V and lean their hue. Util/recolor.py dye_ramp is the same, pixel for pixel (it works
# in 64-bit floats from the 8-bit channels, as colorsys does). A skill or item can dye its effects the same way.
static func dye_ramp(c: Color) -> Array[Color]:
	var hsv := _rgb_to_hsv(c.r8 / 255.0, c.g8 / 255.0, c.b8 / 255.0)
	var v := minf(maxf(hsv[2], 2 * DYE_STEP + DYE_FLOOR), 1.0 - DYE_STEP)
	var out: Array[Color] = []
	for k in 4:
		var h: float = hsv[0]
		if hsv[1] > 0 and DYE_LEAN[k] > 0:
			h = fposmod(_lean(h * 360.0, DYE_TO[k], DYE_LEAN[k]), 360.0) / 360.0
		var rgb := _hsv_to_rgb(h, hsv[1], v + (k - 2) * DYE_STEP)
		out.append(Color8(int(rgb[0] * 255.0 + 0.5), int(rgb[1] * 255.0 + 0.5), int(rgb[2] * 255.0 + 0.5)))
	return out


static func _lean(h: float, target: float, deg: float) -> float:
	var d := fposmod(target - h + 180.0, 360.0) - 180.0
	if absf(d) <= deg:
		return target
	return h + (deg if d > 0 else -deg)


# Python's colorsys, step for step, so the two runtimes round alike.
static func _rgb_to_hsv(r: float, g: float, b: float) -> Array:
	var mx := maxf(r, maxf(g, b))
	var mn := minf(r, minf(g, b))
	if mx == mn:
		return [0.0, 0.0, mx]
	var rng := mx - mn
	var rc := (mx - r) / rng
	var gc := (mx - g) / rng
	var bc := (mx - b) / rng
	var h: float
	if r == mx:
		h = bc - gc
	elif g == mx:
		h = 2.0 + rc - bc
	else:
		h = 4.0 + gc - rc
	return [fposmod(h / 6.0, 1.0), rng / mx, mx]


static func _hsv_to_rgb(h: float, s: float, v: float) -> Array:
	if s == 0.0:
		return [v, v, v]
	var i := int(h * 6.0)
	var f := h * 6.0 - i
	var p := v * (1.0 - s)
	var q := v * (1.0 - s * f)
	var t := v * (1.0 - s * (1.0 - f))
	match i % 6:
		0: return [v, t, p]
		1: return [q, v, p]
		2: return [p, v, t]
		3: return [p, q, v]
		4: return [t, p, v]
	return [v, p, q]
