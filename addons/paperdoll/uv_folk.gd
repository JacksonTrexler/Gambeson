@tool
class_name UvFolk
extends RefCounted

# Folk figures (docs/sprite-components.md section 14; Assets/rigs/folk.json): people posed from a skeleton. Each frame of each animation
# is a pose (limb angles, a lean, a bob, the head's look); skin() turns a pose on a body into UV pixels on the rig's texture layout, so
# every piece, colour and body wears every animation. A live effect (a wince, a lean away from a hit) is a pose change laid over the frame
# that is playing (pose_plus), skinned on the spot: the walk goes on, the body flinches. Util/folk.py is the reference: the same skin and
# the same dressed frames, pixel for pixel (Tests/folk_test.gd). Write any float maths here as it is written there.

const RIG := "folk"
# Assets/rigs/tables/folk.json (FolkTables), shared with Util/folk.py. UPPER, SHADE, TORSO, SKIRT: flag bits over the region id in a pixel's blue
# channel (SKIRT: a robe's skirt hanging from the hips over the legs: dressed only by the piece that has one (prepare: skirt_i)); REST_W: the
# angle a weapon drawing rests at (nne): grip turns count 22.5 degree steps from it; ADD: pose numbers a live effect adds to; CAPPED: limb bones
# run half a pixel past each joint, so a bent elbow or knee stays whole.
static var UPPER: int = FolkTables.at("skin.upper")
static var SHADE: int = FolkTables.at("skin.shade")
static var TORSO: int = FolkTables.at("skin.torso")
static var SKIRT: int = FolkTables.at("skin.skirt")
static var REST_W: float = FolkTables.at("skin.rest_w")
static var ADD: Array = FolkTables.strings("skin.add")
static var LIMBS: Array = FolkTables.strings("limbs")
static var CAPPED: String = FolkTables.at("skin.capped")
static var GLEAM: Array = FolkTables.colors("skin.gleam")
# a combat style's action (anims.json uv styles) -> the folk animation that plays it
const ACT := {"thrust": "thrust", "slash": "attack", "slam": "slam", "brandish": "flourish", "triumph": "triumph", "guard": "guard",
		"off-keel": "hurt"}
const MOVES := ["walk", "run", "ready", "sneak"]  # loops with frames that lead in from standing (_in) and back to it (_out)

static var _rects := {}
static var _skins := {}  # body and pose (as text) -> skin(): a look's tags or dye changing, or another unit of the same body, skins nothing anew
const SKINS_MAX := 2048
static var _played := {}  # "style|weapon set" -> played(): the animations as they play
static var _played_rig: Variant = null  # the rig dictionary _played was built from
static var _roled := {}  # role id -> style_for()
static var _roled_rig: Variant = null  # the rig dictionary _roled was read from


static func R() -> Dictionary:
	return UvRig.rig(RIG)


static func is_folk(fig: Dictionary) -> bool:
	return String(fig.get("rig", "")) == RIG and not fig.get("base")


static func styles() -> PackedStringArray:
	return PackedStringArray((R().get("styles", {}) as Dictionary).keys())


# The style that suits a class (a style's `roles`: Roles/<id>.tres ids, folk.d/60-*.json), "" for none. Several list it: the most specific wins,
# the one furthest down its `like` chain (a fighter style `like` martial_general beats it); a tie goes to the earlier name. `rig` is the
# folk rig to read (a test's fixture); the game's own is cached by its dictionary.
static func style_for(role_id: String, rig: Dictionary = {}) -> String:
	if role_id == "":
		return ""
	var mine := rig.is_empty()
	if mine:
		rig = R()
		if _roled_rig != rig:
			_roled.clear()
			_roled_rig = rig
		if _roled.has(role_id):
			return _roled[role_id]
	var S: Dictionary = rig.get("styles", {})
	var best := ""
	var deep := -1
	for st: String in S:
		if not role_id in (S[st] as Dictionary).get("roles", []):
			continue
		var d := 0
		var at: String = st
		while S.has(at) and String((S[at] as Dictionary).get("like", "")) != "" and d < S.size():
			at = String((S[at] as Dictionary)["like"])
			d += 1
		if d > deep:
			best = st
			deep = d
	if mine:
		_roled[role_id] = best
	return best


static func style_of(fig: Dictionary) -> String:
	var s := String(fig.get("style", ""))
	return s if (R().get("styles", {}) as Dictionary).has(s) else String(R().get("default_style", "steady"))


# letter -> Rect2i: its texels' box in the rest layout.
static func rects() -> Dictionary:
	if _rects.is_empty():
		var rest: Array = R()["rest"]
		for v in rest.size():
			var row: String = rest[v]
			for u in row.length():
				var ch := row[u]
				if ch == ".":
					continue
				if not _rects.has(ch):
					_rects[ch] = Rect2i(u, v, 1, 1)
				else:
					_rects[ch] = (_rects[ch] as Rect2i).expand(Vector2i(u, v)).expand(Vector2i(u + 1, v + 1))
	return _rects


static func flags(ch: String) -> int:
	var L: Dictionary = R()["letters"][ch]
	return int(L["region"]) | (UPPER if L.get("upper", false) else 0) | (TORSO if L.get("torso", false) else 0)


static func rad(a: float) -> float:
	return a * PI / 180.0


static func rnd(x: float) -> int:
	return int(floor(x + 0.5))


# libm (sin, cos, atan2) may differ in the last bit between machines (macOS vs glibc), and a pixel edge an ulp away then floors the
# other way; +, -, *, / and sqrt are exact IEEE everywhere. So every trig result goes onto a 1e-6 grid before use (Util/folk.py snap).
const SNAP := 1e6
const INSIDE := 1e-9
static var jitter := float(OS.get_environment("FOLK_JITTER"))  # a test hook: every trig result nudged by this much first


static func snap(x: float) -> float:  # then 1e-9 toward zero: an exact 0.5 or 1 lands just inside (Util/folk.py snap)
	var q := floorf((x + jitter) * SNAP + 0.5) / SNAP
	return q - INSIDE if q > 0.0 else (q + INSIDE if q < 0.0 else q)


static func sinq(r: float) -> float:
	return snap(sin(r))


static func cosq(r: float) -> float:
	return snap(cos(r))


# ---- poses ----
static func stand(style: String) -> Dictionary:
	return (R()["styles"][style]["stand"] as Dictionary).duplicate(true)


static func full(style: String, pose: Dictionary) -> Dictionary:
	var out := stand(style)
	out.merge(pose, true)
	return out


# A live effect over a pose: numbers add (x, air, lean, turn; each limb angle; head offsets), the rest (look, eyes) replace.
static func pose_plus(pose: Dictionary, fx: Dictionary) -> Dictionary:
	var out := pose.duplicate(true)
	for k: String in fx:
		var v: Variant = fx[k]
		if k in ADD:
			out[k] = float(out.get(k, 0)) + float(v)
		elif k in LIMBS:
			var base: Array = (out.get(k, [0, 0]) as Array).duplicate()
			for i in (v as Array).size():
				if i < base.size():
					base[i] = float(base[i]) + float(v[i])
			out[k] = base
		elif k == "head":
			var h: Array = out.get("head", [0, 0])
			out[k] = [float(h[0]) + float(v[0]), float(h[1]) + float(v[1])]
		else:
			out[k] = v
	return out


# name -> {fps, loop, frames: [pose]}: the style's own, then what it takes from the style it is `like` (amp scales the motion).
static func anims(style: String) -> Dictionary:
	var S: Dictionary = R()["styles"][style]
	var out := {}
	if S.get("like"):
		var base := anims(String(S["like"]))
		var amp := float(S.get("amp", 1.0))
		var st0 := stand(String(S["like"]))
		var st1 := stand(style)
		for n: String in base:
			var a: Dictionary = (base[n] as Dictionary).duplicate()
			a["frames"] = (base[n]["frames"] as Array).map(func(p: Dictionary) -> Dictionary: return _scaled(p, st0, st1, amp))
			out[n] = a
	var own: Dictionary = S.get("anims", {})
	for n: String in own:
		out[n] = own[n]
	return FolkCompose.composed(style, out)  # the rig's composed animations after them (docs/folk/magic.md)


static func _scaled(p: Dictionary, st0: Dictionary, st1: Dictionary, amp: float) -> Dictionary:
	var out := p.duplicate(true)
	for k: String in LIMBS:
		if p.has(k):
			var s0: Array = st0.get(k, [0, 0])
			var s1: Array = st1.get(k, [0, 0])
			var v: Array = []
			for i in (p[k] as Array).size():
				v.append(float(s1[i]) + (float(p[k][i]) - float(s0[i])) * amp if i < 2 else p[k][i])
			out[k] = v
	for k: String in ["lean", "air"]:
		if p.has(k):
			out[k] = float(st1.get(k, 0)) + (float(p[k]) - float(st0.get(k, 0))) * amp
	return out


# ---- the skeleton (Util/folk.py bones) ----
# Points are [x, y] of 64-bit floats, not Vector2 (32-bit): the same numbers as the Python reference, to the last bit.
static func dv(a: float) -> Array:
	var r := rad(a)
	return [sinq(r), cosq(r)]


static func add(p: Array, q: Array, k := 1.0) -> Array:
	return [float(p[0]) + float(q[0]) * k, float(p[1]) + float(q[1]) * k]


static func _limb(spec: Array, i: int) -> float:
	return float(spec[i]) if spec.size() > i else 1.0


static func _leg(P: Array, side: float, spec: Array, up: Array, rt: Array, B: Dictionary) -> Array:
	var lw := float(B["leg"][2])
	var gap := float(B["leg"][3])
	var hip := add(add(P, up, -1.0), rt, side * (lw / 2.0 + gap / 2.0))
	var knee := add(hip, dv(float(spec[0])), float(B["leg"][0]) * _limb(spec, 2))
	var ankle := add(knee, dv(float(spec[1])), float(B["leg"][1]) * _limb(spec, 3))
	return [hip, knee, ankle]


# The pose on a body: [[letter, A, B, w0, w1, flags]] in draw order, and the anchors, in cell pixels. body: a bodies name, or a body
# dictionary (FolkBuild.body_of: a figure's build over its body).
static func bones(body: Variant, pose: Dictionary) -> Array:
	var Rg := R()
	var B: Dictionary = body if body is Dictionary else Rg["bodies"][body]
	var Ox := int(Rg["origin"][0])
	var Oy := int(Rg["origin"][1])
	var nl := float(B["neck"][0])
	var nw := float(B["neck"][1])
	var tuck := int(B["neck"][2]) if (B["neck"] as Array).size() > 2 else 0  # the head rests this many rows down over the neck
	var tl := float(B["torso"][0])
	var tw0 := float(B["torso"][1])
	var tw1 := float(B["torso"][2])
	var bl := float(B["belt"])
	var hl := float(B["hips"][0])
	var hw := float(B["hips"][1])
	var au := float(B["arm"][0])
	var af := float(B["arm"][1])
	var ah := float(B["arm"][2])
	var aw := float(B["arm"][3])
	var lw := float(B["leg"][2])
	var fl := float(B["foot"][0])
	var fh := float(B["foot"][1])
	var drop := float(B.get("shoulder_drop", 1))
	var lean := float(pose.get("lean", 0))
	var up := [sinq(rad(lean)), -cosq(rad(lean))]
	var rt := [cosq(rad(lean)), sinq(rad(lean))]
	var P0 := [0.0, 0.0]
	var lo := maxf(float(_leg(P0, -1.0, pose["ll"], up, rt, B)[2][1]), float(_leg(P0, 1.0, pose["lr"], up, rt, B)[2][1]))
	var ground := Oy - fh + 1.0
	var P := [Ox + float(pose.get("x", 0)), ground - lo - float(pose.get("air", 0))]
	var belt_top := add(P, up, bl)
	var hunch := float(pose.get("hunch", 0))  # a posture's lean of the trunk alone, above the belt (legs and hips keep the frame's lean)
	var up2: Array = [sinq(rad(lean + hunch)), -cosq(rad(lean + hunch))] if hunch != 0.0 else up
	var rt2: Array = [cosq(rad(lean + hunch)), sinq(rad(lean + hunch))] if hunch != 0.0 else rt
	var T := add(belt_top, up2, tl)
	var N := add(T, up2, nl)
	var out: Array = []
	var an := {}
	var legs := {}
	for spec: Array in [[-1.0, "ll", "i", "k", "f"], [1.0, "lr", "I", "K", "F"]]:
		var side: float = spec[0]
		var td := float(Rg.get("toes", side))  # Util/folk.py's default: each foot its own side
		var j := _leg(P, side, pose[spec[1]], up, rt, B)
		var ankle: Array = j[2]
		var heel := [float(ankle[0]) - td * 0.5, float(ankle[1]) + fh / 2.0 - 1]
		var toe := [heel[0] + td * fl, heel[1]]
		an["foot_" + ("l" if side < 0 else "r")] = [rnd(float(ankle[0]) - 0.5) - Ox, rnd(heel[1] + fh / 2.0 - 0.5) - Oy]
		var lf := SHADE if spec[1] in (pose.get("shade", []) as Array) else 0  # the far leg a step darker, so the legs read as they cross
		legs[spec[1]] = [[spec[2], j[0], j[1], lw, lw, flags(spec[2]) | lf], [spec[3], j[1], ankle, lw, lw, flags(spec[3]) | lf],
				[spec[4], heel, toe, fh, fh, flags(spec[4]) | lf]]
	var back: Array = pose.get("back", [])
	var arms := {}
	for spec: Array in [[-1.0, "al", "u", "a", "h"], [1.0, "ar", "U", "A", "H"]]:
		var side: float = spec[0]
		var k: String = spec[1]
		var limb: Array = pose[k]
		var sh := add(add(T, rt2, side * (tw0 / 2.0 + aw / 2.0 - 1)), up2, -0.5 - drop)  # the arm's root below the shoulder row
		var el := add(sh, dv(float(limb[0])), au * _limb(limb, 2))
		var wr := add(el, dv(float(limb[1])), af * _limb(limb, 3))
		var tip := add(wr, dv(float(limb[1])), ah)
		var f := SHADE if k in back or k in (pose.get("shade", []) as Array) else 0
		arms[k] = [[spec[2], sh, el, aw, aw, flags(spec[2]) | f], [spec[3], el, wr, aw, aw, flags(spec[3]) | f],
				[spec[4], wr, tip, aw, aw, flags(spec[4]) | f]]
		var mid := add(wr, dv(float(limb[1])), ah / 2.0)
		an["hand_" + ("l" if side < 0 else "r")] = [int(floor(mid[0])) - Ox, int(floor(mid[1])) - Oy, 0]
	if pose.get("w") != null:
		var g := posmod(rnd((float(pose["w"]) - REST_W) / 22.5), 16)
		an["hand_r"][2] = g
		an["hand_l"][2] = g
	for k: String in ["al", "ar"]:
		if k in back:
			out.append_array(arms[k])
	out.append_array(legs["ll"])
	out.append_array(legs["lr"])
	var sk: Array = []
	if String(pose.get("skirt", "")) in ["short", "long"]:  # a robe hangs straight down from the hips: short past the knees, long to the feet
		var lg := String(pose["skirt"]) == "long"
		var shin := lg and String(pose.get("skirt_len", "")) == "shin"  # a garb robe's middle length: halfway down the shins (FolkGarb)
		var ends: Array = []
		for k: String in ["ll", "lr"]:
			if shin:
				var kn: Array = legs[k][1][1]
				var an2: Array = legs[k][1][2]
				ends.append(add(kn, [float(an2[0]) - float(kn[0]), float(an2[1]) - float(kn[1])], 0.5))
			else:
				ends.append(legs[k][1][2] if lg else legs[k][0][2])
		var by := maxf(float(ends[0][1]), float(ends[1][1])) + (0.5 if shin else (-0.5 if lg else 1.5))
		var mx := (float(ends[0][0]) + float(ends[1][0])) / 2.0
		var spread := absf(float(ends[0][0]) - float(ends[1][0])) + lw
		var ex := float(pose.get("skirt_w", 0))  # a garb robe's flare: wider at the hem
		var w1 := minf(maxf(hw + (2.0 if lg else 1.0) + ex, spread), hw + (4.0 if lg else 3.0) + ex)
		sk = [["s", P, [mx, by], hw, w1, flags("s") | SKIRT]]
	out.append(["s", P, add(P, up, -hl), hw, hw, flags("s")])
	out.append_array(sk)
	out.append_array([["b", belt_top, P, tw1, tw1, flags("b")],
			["t", T, belt_top, tw0, tw1, flags("t")], ["n", N, T, nw, nw, flags("n") | SHADE]])
	for k: String in ["al", "ar"]:
		if not k in back:
			out.append_array(arms[k])
	var hd: Array = pose.get("head", [0, 0])
	an["neck"] = [rnd(N[0]) - Ox + int(hd[0]), rnd(N[1]) - Oy + int(hd[1]) + tuck]
	if pose.get("over", false):
		an["weapon"] = "over"
	return [out, an]


# {Vector2i: Vector3i (u, v, b)} in cell pixels, later bones over earlier ones, and the frame's anchors (Util/folk.py skin).
# skin(), kept: read only (frame() never changes what it returns). Cleared with the rig (Bioforge.forget_rig).
static func skinned(body: Variant, pose: Dictionary) -> Array:
	var key := JSON.stringify(body, "", true) + JSON.stringify(pose, "", true)
	if not _skins.has(key):
		if _skins.size() >= SKINS_MAX:
			_skins.clear()
		_skins[key] = skin(body, pose)
	return _skins[key]


static func skin(body: Variant, pose: Dictionary) -> Array:
	var rc := rects()
	var turn := int(pose.get("turn", 0))
	var out := {}
	var ba := bones(body, pose)
	var Bd: Dictionary = body if body is Dictionary else R()["bodies"][body]
	var skt: Variant = pose.get("skirt_tex")  # a garb robe's skirt cloth [w, h]: its pixels by whole rows up from the hem, columns from the middle
	var skv := Vector2i(int(skt[0]), int(skt[1])) if skt is Array else Vector2i.ZERO
	for bone: Array in ba[0]:
		var ch: String = bone[0]
		var A: Array = bone[1]
		var B: Array = bone[2]
		var w0: float = bone[3]
		var w1: float = bone[4]
		var fl: int = bone[5]
		var r: Rect2i = rc[ch]
		var axis := String(R()["letters"][ch].get("axis", "y"))
		var ax: float = A[0]
		var ay: float = A[1]
		var dx: float = float(B[0]) - ax
		var dy: float = float(B[1]) - ay
		var L := sqrt(dx * dx + dy * dy)
		var dix := dx / L if L > 1e-9 else 0.0
		var diy := dy / L if L > 1e-9 else 1.0
		var nx := diy
		var ny := -dix
		var wm := maxf(w0, w1) / 2.0 + 1
		var x0 := int(floor(minf(ax, B[0]) - wm))
		var x1 := int(ceil(maxf(ax, B[0]) + wm))
		var y0 := int(floor(minf(ay, B[1]) - wm))
		var y1 := int(ceil(maxf(ay, B[1]) + wm))
		var steep := absf(dy) >= absf(dx)
		var cap := 0.5 / L if CAPPED.contains(ch) and L > 1e-9 else 0.0
		var corner := float(Bd.get("shoulder_slope", 0)) if ch == "t" else 0.0  # the torso's top row narrower: soft shoulders
		var sg := (1.0 if nx >= 0 else -1.0) if steep else (1.0 if ny >= 0 else -1.0)
		var mine := {}
		if L <= 1e-9:
			mine[Vector2i(int(floor(ax)), int(floor(ay)))] = _texel(r, axis, fl, turn, dix, L, w0, w1, 0.0, 0.0, skv, absf(dy))
		elif steep:
			for y in range(y0, y1 + 1):
				var tt := (y + 0.5 - ay) / dy
				if tt < -cap or tt > 1 + cap:
					continue
				var cx := ax + tt * dx
				var w := w0 + (w1 - w0) * minf(tt, 0.9999)
				var lim := w / 2.0 - (corner if tt * L < 1.0 else 0.0)
				for x in range(x0, x1 + 1):
					var off := x + 0.5 - cx
					if absf(off) <= lim:
						mine[Vector2i(x, y)] = _texel(r, axis, fl, turn, dix, L, w0, w1, tt * L, off * sg, skv, absf(dy))
		else:
			for x in range(x0, x1 + 1):
				var tt := (x + 0.5 - ax) / dx
				if tt < -cap or tt > 1 + cap:
					continue
				var cy := ay + tt * dy
				var w := w0 + (w1 - w0) * minf(tt, 0.9999)
				for y in range(y0, y1 + 1):
					var off := y + 0.5 - cy
					if absf(off) <= w / 2.0:
						mine[Vector2i(x, y)] = _texel(r, axis, fl, turn, dix, L, w0, w1, tt * L, off * sg, skv, absf(dy))
		var s := 0.0
		while s < L:  # the centre line: a thin bone stays joined however it turns
			var k := Vector2i(int(floor(ax + dix * s)), int(floor(ay + diy * s)))
			if not mine.has(k):
				mine[k] = _texel(r, axis, fl, turn, dix, L, w0, w1, s, 0.0, skv, absf(dy))
			s += 0.5
		var rr := int(Bd.get("shoulder_round", 0)) if ch == "u" or ch == "U" else 0
		if rr > 0:  # a rounded shoulder: the upper arm's outer top texels left off (r on its top row, r - 1 on the next)
			for k: Vector2i in mine.keys():
				var t3: Vector3i = mine[k]
				var edge := t3.x - r.position.x if ch == "u" else r.position.x + r.size.x - 1 - t3.x
				if (t3.y == r.position.y and edge < mini(rr, r.size.x - 1)) or (t3.y == r.position.y + 1 and edge < mini(rr - 1, r.size.x - 1)):
					mine.erase(k)
		if ch == "n":  # the neck sits between the torso's back and its front: the collar (the torso's top texel row) stays over it
			var tv: int = (rc["t"] as Rect2i).position.y
			for k: Vector2i in mine.keys():
				if out.has(k):
					var o3: Vector3i = out[k]
					if letter_at(o3.x, o3.y) == "t" and o3.y == tv:
						mine.erase(k)
		if axis != "y" and (Bd["foot"] as Array).size() > 2:  # a shaped foot: its top row only over the heel and instep, the toe one row
			var keep := int(ceil(r.size.x * float(Bd["foot"][2]) / float(Bd["foot"][0])))
			for k: Vector2i in mine.keys():
				var t3: Vector3i = mine[k]
				if t3.y == r.position.y and (t3.x - r.position.x if axis == "x" else r.position.x + r.size.x - 1 - t3.x) >= keep:
					mine.erase(k)
		if (fl & SKIRT) != 0 and skt is Array and (skt as Array).size() > 2:  # a torn hem (FolkGarb skirt_cut): its torn texels left out
			for k: Vector2i in mine.keys():
				var t3: Vector3i = mine[k]
				if t3.y >= int(skt[1]) - int(skt[2 + t3.x]):
					mine.erase(k)
			var ks: Array = mine.keys()
			ks.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
			for k: Vector2i in ks:  # and no torn texel left hanging: in the hem rows each needs one above
				if (mine[k] as Vector3i).y >= int(skt[1]) - 3 and not mine.has(k + Vector2i(0, -1)):
					mine.erase(k)
		out.merge(mine, true)
	var gy := int(R()["origin"][1])  # nothing below the ground row (a capped shin past a one-row foot)
	var kept := {}
	for k: Vector2i in out:
		if k.y < gy:
			kept[k] = out[k]
	return [kept, ba[1]]


static func _texel(r: Rect2i, axis: String, fl: int, turn: int, dix: float, L: float, w0: float, w1: float, t: float, dd: float,
		skv := Vector2i.ZERO, ady := 0.0) -> Vector3i:
	var tt := minf(maxf(t / L if L > 1e-9 else 0.0, 0.0), 0.9999)
	var w := w0 + (w1 - w0) * tt
	var fr := minf(maxf((dd + w / 2.0) / w, 0.0), 0.9999)
	var u: int
	var v: int
	if axis == "y":
		u = r.position.x + int(floor(fr * r.size.x))
		v = r.position.y + int(floor(tt * r.size.y))
	else:  # a foot: along its length runs u (toe at the far end), across it v (top row first)
		var k := int(floor(tt * r.size.x))
		u = r.position.x + k if axis == "x" else r.position.x + r.size.x - 1 - k
		v = r.position.y + int(floor((1.0 - fr if dix > 0 else fr) * r.size.y * 0.9999))
	if (fl & TORSO) != 0 and turn != 0:
		u = clampi(u + turn, r.position.x, r.position.x + r.size.x - 1)
	if (fl & SKIRT) != 0 and skv.x > 0:
		u = clampi(skv.x / 2 + int(floor(dd)), 0, skv.x - 1)
		v = skv.y - 1 - mini(int(floor((1.0 - tt) * ady + 1e-6)), skv.y - 1)  # whole rows up from the hem (1e-6: 4.0 never floors to 3)
	return Vector3i(u, v, fl)


# ---- dressing ----
# What every frame of a figure shares: its ramps, its textures recoloured, its head, eyes, hair, helmet, and its weapon per grip turn.
static func prepare(fig: Dictionary) -> Dictionary:
	FolkGarb.expand(fig)  # a figure's garb: its hat or hood, robe and component tags (in place)
	var chosen := {}
	for m: String in fig.get("ramps", {}):
		chosen[m] = PartData.ramp(m, fig["ramps"][m])
	var texs: Array = []
	for t: String in fig.get("textures", []):
		texs.append(PartOps.image(UvFigure.dressed(t, chosen), UvFigure.part(t).texture.get_size()))
	var covers: String = UvFigure.part(fig["helmet"]).info().get("covers", "none") if fig.get("helmet") else "none"
	var head := UvFigure.dressed(fig["head"], chosen) if fig.get("head") and covers != "full" else {}
	var eye: Variant = fig.get("eyes") if fig.get("eyes") else PartData.tag_default(fig.get("tags", []), "eyes")
	var ctx := {"chosen": chosen, "texs": texs, "head": head, "eye": eye if not head.is_empty() else null, "lids": {},
		"hair": UvFigure.dressed(fig["hair"], chosen) if fig.get("hair") and covers == "none" else {},
		"helm": UvFigure.dressed(fig["helmet"], chosen) if fig.get("helmet") else {},
		"eye_at": PartData.v2(PartData.table("bodies")["bodies"]["medium"]["eyes"]["at"][0]), "weapon": {"hand": FolkItems.main_hand(fig)} if fig.get("weapon") else {},
		"head_at": Vector2i(-4, -8), "gap": 3, "darker": darker(fig.get("textures", []), chosen), "hair_at": Vector2i(-6, -10),
		"helm_at": Vector2i(-6, -10), "skirt": "", "skirt_i": -1}
	var ts: Array = fig.get("textures", [])
	for i in ts.size():  # a robe's skirt: the last piece that has one
		var sl := String(UvFigure.part(ts[i]).info().get("skirt", ""))
		if sl in ["short", "long"]:
			ctx["skirt"] = sl
			ctx["skirt_i"] = i
	if int(ctx["skirt_i"]) >= 0:
		FolkGarb.skirt_of(ctx, UvFigure.part(ts[int(ctx["skirt_i"])]).info())
	for pair: Array in [["hair", "hair_at"], ["helmet", "helm_at"]]:  # a hair or helmet split from a unit's head sits by the head's own joint
		if fig.get(pair[0]) and UvFigure.part(fig[pair[0]]).info().has("joint"):
			ctx[pair[1]] = -PartData.v2(UvFigure.part(fig[pair[0]]).info()["joint"])
	if not head.is_empty():  # a head harvested from unit art says where the neck meets it and where its eyes sit
		var hs := UvFigure.part(fig["head"]).info()
		if hs.has("joint"):
			ctx["head_at"] = -PartData.v2(hs["joint"])
		if hs.has("eye_at"):
			ctx["eye_at"] = PartData.v2(hs["eye_at"])
		ctx["gap"] = int(hs.get("eye_gap", 3))
		ctx["hair_mask"] = hair_mask(fig["head"])
		var still := {}
		for k: Vector2i in ctx["hair_mask"]:
			for y in k.y:
				if head.has(Vector2i(k.x, y)) and not (ctx["hair_mask"] as Dictionary).has(Vector2i(k.x, y)):
					still[k] = true
					break
		ctx["head_still"] = still
	if not head.is_empty() and not (ctx["helm"] as Dictionary).is_empty() and not UvFigure.part(fig["helmet"]).info().has("joint"):
		_seat_helm(ctx)
	if not head.is_empty() and not (ctx["hair"] as Dictionary).is_empty() and UvFigure.part(fig["hair"]).info().has("joint"):
		ctx["hair_split"] = true  # a hair split from this unit's head (split-head): it holds firm where the face is under it
		ctx["hair_still"] = held_still(ctx["hair"], head, (ctx["hair_at"] as Vector2i) - (ctx["head_at"] as Vector2i))
		ctx["hair_parts"] = hair_parts(ctx["hair"], head, (ctx["hair_at"] as Vector2i) - (ctx["head_at"] as Vector2i), (ctx["eye_at"] as Vector2i).y, -(ctx["head_at"] as Vector2i).x, ctx["hair_still"])
	FolkHair.prepare(fig, ctx)  # a generated hair's own layers, a beard (folk_hair.gd)
	UvFolkFace.prepare(fig, ctx)  # the nose and mouth shaded on the head (folk_face.gd)
	FolkGarb.sway_prepare(fig, ctx)  # a garb hat's tip swung either way (helm_sway)
	return ctx


# Hair that holds still as the rest jostles: each hair pixel with a face pixel above it in its column (a beard under the face, hair over
# the scalp). shift: the hair's place in the face's coordinates. Util/folk.py held_still.
static func held_still(hair: Dictionary, face: Dictionary, shift: Vector2i) -> Dictionary:
	var cols := {}
	for k: Vector2i in face:
		cols[k.x] = mini(int(cols.get(k.x, k.y)), k.y)
	var out := {}
	for k: Vector2i in hair:
		if cols.has(k.x + shift.x) and int(cols[k.x + shift.x]) < k.y + shift.y:
			out[k] = true
	return out


# A split hair as [core, back, front] in the hair's coordinates: the core (over the scalp, above the eyes and within the face's width, or
# held still) stays firm under the eyes; the loose strands jostle, those behind the neck's column drawn under the body, the rest over the
# eyes. Util/folk.py hair_parts.
static func hair_parts(hair: Dictionary, face: Dictionary, shift: Vector2i, eye_row: int, mid: int, still: Dictionary) -> Array:
	var lo := 1 << 30
	var hi := -(1 << 30)
	for k: Vector2i in face:
		lo = mini(lo, k.x)
		hi = maxi(hi, k.x)
	var core := {}
	var back := {}
	var front := {}
	for k: Vector2i in hair:
		var f := k + shift
		if still.has(k) or (f.y < eye_row and f.x >= lo and f.x <= hi):
			core[k] = hair[k]
		elif f.x < mid:
			back[k] = hair[k]
		else:
			front[k] = hair[k]
	return [core, back, front]


static var LEGS: String = FolkTables.at("skin.legs")
static var TRUNK: String = FolkTables.at("skin.trunk")
static var ARMS: String = FolkTables.at("skin.arms")


static func letter_at(u: int, v: int) -> String:
	var rest: Array = R()["rest"]
	return String(rest[v])[u] if v >= 0 and v < rest.size() and u >= 0 and u < String(rest[v]).length() else "."


# How near the viewer a body pixel's part is: a far arm -1, legs 0, the trunk (and a robe's skirt) 1, the belt 1.5, a near arm 2; null for none.
static func rank_of(ch: String, b: int) -> Variant:
	if LEGS.contains(ch):
		return 0
	if ch == "b" and (b & SKIRT) == 0:  # the belt sits a step out from the trunk: the piece below it takes its shadow, yet under a near
		return 1.5                      # arm, which still shades it. Util/folk.py alike.
	if TRUNK.contains(ch):
		return 1
	if ARMS.contains(ch):
		return -1 if (b & SHADE) != 0 else 2
	return null


static func dim(c: Color) -> Color:
	return Color8((c.r8 * 192) >> 8, (c.g8 * 192) >> 8, (c.b8 * 192) >> 8, c.a8)


static func _yx(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)


# Shading over the dressed body (the user, 2026-12-24: "torsos need more shading", "slight shadow shading to components right
# underneath"): the torso's edge columns a tone down, and a faint dark line under each part on the part beneath it. Util/folk.py shaded.
static func shaded(img: Image, ctx: Dictionary, rank: Dictionary, trunk: Dictionary) -> void:
	var cur := {}
	for k: Vector2i in rank:
		cur[k] = img.get_pixelv(k)
	var out := {}  # each pixel's shade reads only the frame as dressed (cur), never another's shade: any order draws alike
	for k: Vector2i in trunk:
		if not trunk.has(k - Vector2i(1, 0)) or not trunk.has(k + Vector2i(1, 0)):
			out[k] = shade(ctx, cur[k])
	for k: Vector2i in rank:
		var r := float(rank[k])
		if r < 3 and float(rank.get(k - Vector2i(0, 1), -9)) > r:
			out[k] = dim(out.get(k, cur[k]))
	for k: Vector2i in rank:  # under the chin: a gap beside the body below takes the chin's shadow, so the head sits on the torso
		var q := k + Vector2i(0, 1)
		if float(rank[k]) == 3 and not rank.has(q) and q.y < img.get_height() and (float(rank.get(q - Vector2i(1, 0), 9)) < 3 or float(rank.get(q + Vector2i(1, 0), 9)) < 3):
			out[q] = dim(dim(cur[k]))
	for k: Vector2i in out:
		img.set_pixelv(k, out[k])


# The head drawing's hair pixels: its raw colours within tolerance of its declared hair tones, and among the colours of its top two rows
# (a harvested head's hair tones also catch the jaw's outline and a collar; the hair is what crowns it). Util/folk.py hair_mask.
static func hair_mask(path: String) -> Dictionary:
	var p := UvFigure.part(path)
	var tones: Array = (p.materials().get("hair", []) as Array).filter(func(t: Variant) -> bool: return t != null)
	var tol := int(p.info().get("tolerance", PartData.table("spec").get("tolerance", 1)))
	var out := {}
	var raw := PartOps.pixels(p.image())
	var ys := {}
	for k: Vector2i in raw:
		ys[k.y] = true
	var rows: Array = ys.keys()
	rows.sort()
	var crown := {}
	for k: Vector2i in raw:
		if rows.size() > 0 and (k.y == rows[0] or (rows.size() > 1 and k.y == rows[1])):
			crown[(raw[k] as Color).to_rgba32() | 0xff] = true
	for k: Vector2i in raw:
		var c: Color = raw[k]
		if not crown.has(c.to_rgba32() | 0xff):
			continue
		for t: Color in tones:
			if maxi(maxi(absi(c.r8 - t.r8), absi(c.g8 - t.g8)), absi(c.b8 - t.b8)) <= tol:
				out[k] = true
				break
	return out


static var JOSTLE: Dictionary = FolkTables.vector_dict("skin.jostle")


# Hair pixels jostled j = [direction, 1 or 2]. Hair that hangs past the eyes (rows from eye_row down) swings from there, the lower the
# more; hair that stops above them moves at its top, the higher the more (a tuft bouncing). Each moves that way by degree x its depth
# over the furthest's, rounded; a gap left inside along the way is closed. mask: which pixels are hair (null: all). Util/folk.py jostle.
# fixed: hair that holds still (a beard under the face, hair over the scalp). A tuft never drops over the eyes.
static func jostle(px: Dictionary, mask: Variant, j: Variant, eye_row: int, fixed: Variant = null) -> Dictionary:
	if not (j is Array) or (j as Array).size() < 2 or int(j[1]) <= 0 or not JOSTLE.has(String(j[0])):
		return px
	var deg := int(j[1])
	var d: Vector2i = JOSTLE[String(j[0])]
	var hair: Array = px.keys().filter(func(k: Vector2i) -> bool: return (mask == null or (mask as Dictionary).has(k)) and not (fixed != null and (fixed as Dictionary).has(k)))
	if hair.is_empty():
		return px
	hair.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var depth := {}
	for k: Vector2i in hair:
		if k.y >= eye_row:
			depth[k] = k.y - eye_row + 1
	var hanging := not depth.is_empty()
	if depth.is_empty():
		for k: Vector2i in hair:
			depth[k] = eye_row - k.y
	var far := 1
	for k: Vector2i in depth:
		far = maxi(far, int(depth[k]))
	var out := {}
	for k: Vector2i in px:
		if not depth.has(k):
			out[k] = px[k]
	var moving: Array = hair.filter(func(k: Vector2i) -> bool: return depth.has(k))
	var moved := {}
	for k: Vector2i in moving:
		var m := floori((2 * deg * int(depth[k]) + far) / float(2 * far))
		var t := k + d * m
		if not hanging and t.y >= eye_row - 1:
			t = k  # a tuft stays off the eyes
		out[t] = px[k]
		moved[t] = true
	var fills := {}
	for k: Vector2i in moving:  # a gap closed with the hair beside it
		if not out.has(k) and out.has(k - d) and out.has(k + d):
			fills[k] = out[k + d] if moved.has(k + d) else out[k - d]
	out.merge(fills, true)
	return out


# The hair jostled with a middle that lags (Jackson, 2026-12-31: "hair still looks a little stiff, lets add intermediary between core and
# child components that has limited movement"; the live tree only, the baked frames keep jostle). Three parts along the hair's depth
# (as jostle measures it): the core (the top HAIR_MID[0] of it) holds; the middle (to HAIR_MID[1]) moves at most a pixel, the way the hair
# was thrown a key ago (lag: the last key's push), so it trails; the strands below it (the children) hang from the middle and swing on
# with this key's push, as jostle moves them. When the push keeps its way the middle goes that way too and it reads as before; when it
# turns, the tips lead and the middle follows a key later, so a strand bends instead of tilting stiff as one piece. Thrown hard (a push of
# 2) the outer ends move less (HAIR_TIP_*), and every strand keeps the cells it swung through filled (redundancy: no gap or torn piece
# behind a thrown strand; Jackson, 2027-01-01: "hair parts need more redundancy / less movement at outer extremes for high movement").
const HAIR_MID := [0.3, 0.65]
const HAIR_TIP_FROM := 0.7  # thrown hard (a push of 2), the hair from here to its ends moves up to HAIR_TIP_DAMP px less, the most at the very end
const HAIR_TIP_DAMP := 0.6


static func jostle_lag(px: Dictionary, mask: Variant, j: Variant, lag: Variant, eye_row: int, fixed: Variant = null) -> Dictionary:
	var lagging := lag is Array and (lag as Array).size() >= 2 and int(lag[1]) > 0 and JOSTLE.has(String(lag[0]))
	var thrown := j is Array and (j as Array).size() >= 2 and int(j[1]) > 0 and JOSTLE.has(String(j[0]))
	if not lagging and not thrown:
		return px
	var hair: Array = px.keys().filter(func(k: Vector2i) -> bool: return (mask == null or (mask as Dictionary).has(k)) and not (fixed != null and (fixed as Dictionary).has(k)))
	if hair.is_empty() or not hair.any(func(k: Vector2i) -> bool: return k.y >= eye_row):
		return jostle(px, mask, j, eye_row, fixed)  # (a tuft above the eyes: as the baked frames throw it)
	var dj: Vector2i = JOSTLE[String(j[0])] if thrown else Vector2i.ZERO
	var deg := int(j[1]) if thrown else 0
	var dl: Vector2i = JOSTLE[String(lag[0])] if lagging else dj
	if deg < 2 and dl == dj:
		return jostle(px, mask, j, eye_row, fixed)  # a light push that keeps its way: as the baked frames throw it
	var depth := {}
	var far := 1
	for k: Vector2i in hair:
		if k.y >= eye_row:
			depth[k] = k.y - eye_row + 1
			far = maxi(far, int(depth[k]))
	var out := {}
	for k: Vector2i in px:
		if not depth.has(k):
			out[k] = px[k]
	var moved := {}  # target -> [source, colour]
	for k: Vector2i in depth:
		var f := float(depth[k]) / float(far)
		var t := k
		if f >= float(HAIR_MID[0]) and dl != dj and dl != Vector2i.ZERO:
			t += dl  # the middle a pixel the old way (and what hangs from it)
		if deg > 0 and f >= float(HAIR_MID[0]):
			var g := clampf((f - float(HAIR_MID[0])) / (1.0 - float(HAIR_MID[0])), 0.0, 1.0)
			var eff := float(deg)
			if deg >= 2:  # thrown hard: the outer ends held back (Jackson, 2027-01-01: "less movement at outer extremes for high movement")
				eff -= HAIR_TIP_DAMP * clampf((f - float(HAIR_TIP_FROM)) / (1.0 - float(HAIR_TIP_FROM)), 0.0, 1.0)
			t += dj * roundi(eff * g)
		if not out.has(t) or not moved.has(t):
			out[t] = px[k]
			moved[t] = [k, px[k]]
	for t: Vector2i in moved.keys():  # redundancy: the path a strand swung through kept filled ("hair parts need more redundancy")
		var k: Vector2i = moved[t][0]
		var q := k
		var n := 0
		while q != t and n < 4:
			if not out.has(q):
				out[q] = moved[t][1]
			q += Vector2i(signi(t.x - q.x), signi(t.y - q.y))
			n += 1
	return out


static func _eyes(ctx: Dictionary, which: String) -> Dictionary:
	var lids: Dictionary = ctx["lids"]
	if not lids.has(which):
		lids[which] = UvFigure.dressed(UvFigure.UV + "eyes/eyes-%s-ai.png" % which, ctx["chosen"])
	return lids[which]


# colour (rgba32) -> the next tone down of its material, as the figure's textures are recoloured (deep stays deep): a far limb's shade
# stays on the palette. Util/folk.py darker is the same.
static func darker(paths: Array, chosen: Dictionary) -> Dictionary:
	var out := {}
	for t: String in paths:
		var p := UvFigure.part(t)
		var mats := p.materials()
		var mine := {}
		for m: String in chosen:
			if mats.has(m):
				mine[m] = chosen[m]
		var tol := int(p.info().get("tolerance", PartData.table("spec").get("tolerance", 1)))
		var names: Array = mats.keys()
		names.sort()
		for m: String in names:
			var px := {}
			var k := 0
			for c: Variant in mats[m]:
				if c != null:
					px[Vector2i(k, 0)] = c
					k += 1
			if k == 0:
				continue
			var got := PartOps.recolor(px, mats, mine, tol)
			for i in k:
				out[(got[Vector2i(i, 0)] as Color).to_rgba32()] = got[Vector2i(maxi(i - 1, 0), 0)]
	return out


static func shade(ctx: Dictionary, c: Color) -> Color:
	return ctx["darker"].get(c.to_rgba32(), c)


# The head's layers for a pose, bottom to top, each [pixels, top-left, owner, name]: face, its shading, a beard, then the eyes between a
# split hair's core and front strands (or under a whole hair), and the helm. frame() and FolkTreePose draw them alike.
static func head_stack(fig: Dictionary, ctx: Dictionary, pose: Dictionary, sub: Dictionary, neck: Vector2i, turn: int, hparts: Array) -> Array:
	var stack: Array = []
	var eyes_layer: Array = []
	if not (ctx["head"] as Dictionary).is_empty():
		var at: Vector2i = neck + ctx["head_at"]
		var jostled := jostle(ctx["head"], ctx.get("hair_mask", {}), FolkMaterials.hair_of(fig, ctx, pose, FolkMaterials.HEAD), (ctx["eye_at"] as Vector2i).y, ctx.get("head_still"))
		stack.append([jostled, at, FolkMaterials.HEAD, "face"])
		stack.append([UvFolkFace.pixels(ctx, pose, jostled), at, FolkMaterials.HEAD, "face_shade"])  # the face's shading (folk_face.gd)
		if ctx.has("beard"):
			stack.append(FolkHair.beard_layer(ctx, pose, neck) + ["beard"])  # a beard on the jaw, its strands swaying
		var which: Variant = sub.get("eyes") if sub.get("eyes") else (pose.get("eyes") if pose.get("eyes") else ctx["eye"])
		if which:  # the eye layer: placed on the face by the gaze and turn, its lids softened (folk_face.gd)
			var moved := UvFolkFace.eyes(ctx, String(which), pose, turn, jostled)
			eyes_layer = [moved, at + ctx["eye_at"], FolkMaterials.EYES, "eyes"]
	if not hparts.is_empty():  # the hair's core under the eyes, its loose strands in front over them
		stack.append([hparts[0], hparts[3], FolkMaterials.HAIR, "hair_core"])
		if not eyes_layer.is_empty():
			stack.append(eyes_layer)
		stack.append([hparts[2], hparts[3], FolkMaterials.HAIR, "hair_front"])
	elif not eyes_layer.is_empty():
		stack.append(eyes_layer)
	if not (ctx["hair"] as Dictionary).is_empty() and hparts.is_empty():
		var ha: Vector2i = ctx["hair_at"]
		stack.append([jostle(ctx["hair"], null, FolkMaterials.hair_of(fig, ctx, pose, FolkMaterials.HAIR), (ctx["head_at"] as Vector2i).y + (ctx["eye_at"] as Vector2i).y - ha.y, ctx.get("hair_still")), neck + ha, FolkMaterials.HAIR, "hair"])
	if not (ctx["helm"] as Dictionary).is_empty():
		var hs: Array = (ctx.get("helm_sway", {}) as Dictionary).get(FolkGarb.sway_of(fig, pose, sub), [ctx["helm"], Vector2i.ZERO])  # a garb hat's tip swings
		stack.append([hs[0], neck + (ctx["helm_at"] as Vector2i) + (hs[1] as Vector2i) + PartData.v2(pose.get("hat", [0, 0])), FolkMaterials.HELM, "helm"])  # hat: a jolt [dx, dy]
	return stack


# One pose dressed: an Image (cell + 2 pad wide). sub: look, eyes, grip (more weapon turns), gleam, weapon "over" (a sub-frame's keys).
static func frame(fig: Dictionary, ctx: Dictionary, pose: Dictionary, sub := {}, pad := 0) -> Image:
	var Rg := R()
	var cell := int(Rg["cell"])
	var O := Vector2i(int(Rg["origin"][0]), int(Rg["origin"][1]))
	if String(ctx.get("skirt", "")) != "" and not pose.get("skirt"):
		pose = pose.duplicate()
		pose["skirt"] = ctx["skirt"]  # a robe's skirt over the legs
		pose["skirt_len"] = ctx.get("skirt_len", "")
		pose["skirt_w"] = ctx.get("skirt_w", 0)
		if ctx.has("skirt_size"):
			pose["skirt_tex"] = [ctx["skirt_size"].x, ctx["skirt_size"].y] + (ctx.get("skirt_cut", []) as Array)  # + a torn hem's depth per column (FolkGarb)
	var sk := skinned(FolkBuild.body_of(fig), pose)  # its body with its build (FolkBuild)
	var px: Dictionary = sk[0]
	var fr: Dictionary = sk[1]
	var img := Image.create_empty(cell + 2 * pad, cell, false, Image.FORMAT_RGBA8)
	var o := O + Vector2i(pad, 0)
	var over: bool = pose.get("over", false) or sub.get("weapon", "") == "over"
	var grip := int(sub.get("grip", 0))
	var own: Variant = FolkMaterials.owners(fig, ctx)  # material tags (folk_materials.gd): which part drew each pixel; null untagged
	var hown := {}
	var rank := {}  # shading (shaded): how near each body pixel's part is
	var trunk := {}  # and the torso's pixels
	var look := String(sub.get("look", "")) if sub.get("look", "") else String(pose.get("look", ""))
	var neck := o + PartData.v2(fr["neck"]) + (UvFigure.look(look) if look != "" else Vector2i.ZERO)
	var tilt: Variant = pose.get("tilt")  # 0 to 15 (22.5 degrees each, 0 to screen right, counterclockwise): the head turns that way
	if tilt != null:
		neck += _tilt_offset(int(tilt))
	var turn := clampi(int(pose.get("turn", 0)), -2, 2)  # -2 to 2: the head turned toward screen left or right; at 2 the far eye is hidden
	neck.x += signi(turn)
	var hparts: Array = []  # a split hair's firm core and its loose strands, behind and in front, jostled (prepare: hair_parts)
	if not (ctx["hair"] as Dictionary).is_empty() and ctx.has("hair_parts"):
		var ha: Vector2i = ctx["hair_at"]
		var hj: Variant = FolkMaterials.hair_of(fig, ctx, pose, FolkMaterials.HAIR)
		if ctx.has("hair_side"):
			hj = FolkHair.motion(hj, ctx["hair_side"])  # its own stiffness
		var eh := (ctx["head_at"] as Vector2i).y + (ctx["eye_at"] as Vector2i).y - ha.y
		var parts: Array = ctx["hair_parts"]
		hparts = [parts[0], jostle(parts[1], null, hj, eh), jostle(parts[2], null, hj, eh), neck + ha]
		var sqb := _squashed(hparts[1], hparts[3], neck, tilt)  # the strands behind: under the body and the head
		UvFigure.put(img, sqb, Vector2i.ZERO)
		FolkMaterials.claim(own, img, sqb, FolkMaterials.HAIR, neck)
	if fig.get("weapon") and not over:
		_held(img, fig, ctx, fr, o, grip, own, pose)
	var hands := {}
	var texs: Array = ctx["texs"]
	var lut := _lut(ctx)
	var skirt_i := int(ctx.get("skirt_i", -1))
	var W := img.get_width()
	var H := img.get_height()
	for k: Vector2i in px:
		var X := k.x + pad
		var Y := k.y
		if X < 0 or Y < 0 or X >= W or Y >= H:
			continue
		var t3: Vector3i = px[k]
		var i: int
		var c: Color
		var ch: String
		if (t3.z & SKIRT) != 0:  # a robe's skirt: only its own piece, its cloth if it has one
			if skirt_i < 0 or skirt_i >= texs.size():
				continue
			var t: Image = ctx["skirt_img"] if ctx.has("skirt_img") else texs[skirt_i]
			if t3.x >= t.get_width() or t3.y >= t.get_height() or t.get_pixel(t3.x, t3.y).a8 == 0:
				continue
			i = skirt_i
			c = t.get_pixel(t3.x, t3.y)
			ch = "s"
		else:
			var hit: Variant = lut.get(Vector2i(t3.x, t3.y))
			if hit == null:
				continue
			i = hit[0]
			c = hit[1]
			ch = hit[2]
		if (t3.z & SHADE) != 0:
			c = shade(ctx, c)
		var at := Vector2i(X, Y)
		img.set_pixelv(at, c)
		var rk: Variant = rank_of(ch, t3.z)
		if rk != null:
			rank[at] = rk
			if ch == "t" or ch == "b" or ch == "s":  # the trunk: torso, and the pelvis and a skirt below it
				trunk[at] = true
			else:
				trunk.erase(at)
		if own != null:
			own[at] = Vector3i(i, t3.x, t3.y)
			hown[at] = own[at]
		if (t3.z & 15) == UvFigure.GLOVES:
			hands[at] = c
	var stack := head_stack(fig, ctx, pose, sub, neck, turn, hparts)  # the head's layers [pixels, top-left, owner, name]
	for layer: Array in stack:
		var lpx: Dictionary = layer[0]
		if ctx.has("helm_cut") and int(layer[2]) != FolkMaterials.HELM:  # under a seated helmet: the head, hair and eyes stop at its brim
			var cut: int = neck.y + int(ctx["helm_cut"])
			var kept := {}
			for k: Vector2i in lpx:
				if k.y + (layer[1] as Vector2i).y >= cut:
					kept[k] = lpx[k]
			lpx = kept
		var sq := _squashed(lpx, layer[1], neck, tilt)
		UvFigure.put(img, sq, Vector2i.ZERO)
		FolkMaterials.claim(own, img, sq, layer[2], neck)
		for k: Vector2i in sq:
			if k.x >= 0 and k.y >= 0 and k.x < img.get_width() and k.y < img.get_height():
				rank[k] = 3
				trunk.erase(k)
	var inside := {}
	for k: Vector2i in rank:
		if k.x >= 0 and k.y >= 0 and k.x < img.get_width() and k.y < img.get_height():
			inside[k] = rank[k]
	shaded(img, ctx, inside, trunk)
	if fig.get("weapon") and over:
		_held(img, fig, ctx, fr, o, grip, own, pose)
		UvFigure.put(img, hands, Vector2i.ZERO)
		if own != null:
			for k: Vector2i in hands:
				own[k] = hown[k]
	FolkGrip.offhand(img, fig, ctx, fr, o, pose, hands)  # the off-hand item in the near hand (docs/folk/weapons.md)
	if own != null:  # material tags change their parts' pixels (folk_materials.gd)
		FolkMaterials.apply(img, fig, ctx, pose, sub, own)
	if sub.get("gleam", false) or pose.get("gleam", false):
		_gleam(img, fig, ctx, fr, o, grip)
	FolkCompose.energy(img, fig, ctx, fr, o, pose, sub)  # a pose's magic energy over it (docs/folk/magic.md)
	return img


# texel -> [piece index, colour, rest letter]: the top piece of the figure's texture stack with a pixel there (frame()'s dressing, once a
# look instead of once a body pixel). Kept in ctx while its stack is the same size; whoever repaints a piece in place erases "_lut".
static func _lut(ctx: Dictionary) -> Dictionary:
	var texs: Array = ctx["texs"]
	if ctx.has("_lut") and int(ctx["_lut_n"]) == texs.size():
		return ctx["_lut"]
	var size := Vector2i.ZERO
	for t: Image in texs:
		size = size.max(t.get_size())
	var out := {}
	for v in size.y:
		for u in size.x:
			for i in range(texs.size() - 1, -1, -1):
				var t: Image = texs[i]
				if u < t.get_width() and v < t.get_height() and t.get_pixel(u, v).a8 > 0:
					out[Vector2i(u, v)] = [i, t.get_pixel(u, v), letter_at(u, v)]
					break
	ctx["_lut"] = out
	ctx["_lut_n"] = texs.size()
	return out


# A head tilt's move: 1 px toward the way it turns on the even directions (the 8 compass points); an odd one only squashes.
# A tilt's 1 px nudge of the whole head: on the 8 compass points toward that point; between two, toward the nearer of the 4 sides
# (the squash then leans it the diagonal way), so all 16 tilts draw apart.
static func _tilt_offset(d: int) -> Vector2i:
	d = posmod(d, 16)
	if d % 2 == 1:
		d = d + 1 if (d + 1) % 4 == 0 else d - 1
	var a := rad(posmod(d, 16) * 22.5)
	return Vector2i(rnd(cosq(a)), -rnd(sinq(a)))


# A head layer's pixels placed in the cell (absolute), squashed toward a tilt: turning right, the face's left half closes up a column
# (the features crowd the way it turns); left the mirror; up, the chin's rows close up; down, the brow's. Diagonals do both. No tilt:
# as drawn.
# A helmet (one not split from this head) seated on the head: its widest, lowest row (the brim) 1 row above the eyes, its middle over
# the head's, and the head under it cut off above the brim. Util/folk.py seat_helm() alike.
static func _seat_helm(ctx: Dictionary) -> void:
	var rows := {}
	for k: Vector2i in ctx["helm"]:
		if not rows.has(k.y):
			rows[k.y] = []
		(rows[k.y] as Array).append(k.x)
	var ys: Array = rows.keys()
	ys.sort()
	var brim: int = ys[0]
	for y: int in ys:
		if (rows[y] as Array).size() >= (rows[brim] as Array).size():
			brim = y
	var xs: Array = rows[brim]
	var cx: int = (int(xs.min()) + int(xs.max())) / 2
	var ey: int = (ctx["head_at"] as Vector2i).y + (ctx["eye_at"] as Vector2i).y
	ctx["helm_at"] = Vector2i(-cx, ey - 1 - brim)
	ctx["helm_cut"] = ey - 1


static func _squashed(px: Dictionary, at: Vector2i, _neck: Vector2i, _tilt: Variant) -> Dictionary:
	# A head layer's pixels placed absolutely. No longer squashed toward a tilt: folding rows together lost them and broke heads apart,
	# so a tilt only nudges the whole head 1 px (_tilt_offset). Util/folk.py squashed() alike.
	var out := {}
	for k: Vector2i in px:
		out[k + at] = px[k]
	return out


# The eyes' offsets [left, right] for the pose's gaze (0 to 15, as tilt) plus its gaze_add [dx, dy]: on the 8 compass points both eyes
# move 1 px that way; between two, the left eye takes the one before and the right eye the one after (a glance).
static func _gaze(pose: Dictionary) -> Array:
	var extra := PartData.v2(pose.get("gaze_add", [0, 0]))
	var g: Variant = pose.get("gaze")
	if g == null:
		return [extra, extra]
	var d := posmod(int(g), 16)
	var off := func(e: int) -> Vector2i:
		var a := rad(posmod(e, 16) * 22.5)
		return Vector2i(rnd(cosq(a)), -rnd(sinq(a)))
	if d % 2 == 0:
		return [off.call(d) + extra, off.call(d) + extra]
	return [off.call(d - 1) + extra, off.call(d + 1) + extra]


static func _held(img: Image, fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, more: int, own: Variant = null, pose := {}) -> void:
	var cache: Dictionary = ctx["weapon"]
	if not cache.has("hand"):
		cache["hand"] = UvFigure.weapon(fig["weapon"], 0, ctx["chosen"])[1]
	var hand: Array = fr[String(cache["hand"])]
	var g := 0 if FolkItems.upright(fig["weapon"]) else posmod(int(hand[2]) + more, 16)  # a symbol or an orb in the main hand stays upright
	if not cache.has(g):
		cache[g] = UvFigure.weapon(fig["weapon"], g, ctx["chosen"])[0]
	var hat := o + Vector2i(int(hand[0]), int(hand[1]))
	var wpx: Dictionary = FolkTreePose._moved(cache[g], hat)
	if pose.has("staff_ground") and FolkHold.staff_hand(fig) == String(cache["hand"]):  # the live tree's grounded staff (folk_hold.gd), as it draws it
		wpx = FolkHold.grounded(wpx, hat, pose["staff_ground"], fr, o)[0]
	UvFigure.put(img, wpx, Vector2i.ZERO)
	if own != null:  # material tags: the weapon's pixels (FolkMaterials)
		var placed := {}
		for k: Vector2i in wpx:
			placed[k] = true
		FolkMaterials.claim(own, img, placed, FolkMaterials.WEAPON, Vector2i.ZERO)


static func _gleam(img: Image, fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, more: int) -> void:
	var tip := o + Vector2i(int(fr["hand_r"][0]), int(fr["hand_r"][1]))
	if fig.get("weapon"):
		var hand: Array = fr[String(ctx["weapon"]["hand"])]
		var wpx: Dictionary = ctx["weapon"].get(0 if FolkItems.upright(fig["weapon"]) else posmod(int(hand[2]) + more, 16), {})
		var far := Vector2i.ZERO
		var best := -1
		for k: Vector2i in wpx:
			var l2 := k.x * k.x + k.y * k.y
			if l2 > best or (l2 == best and (k.x > far.x or (k.x == far.x and k.y > far.y))):
				best = l2
				far = k
		tip = o + Vector2i(int(hand[0]), int(hand[1])) + far
	UvFigure.put(img, {tip: GLEAM[0], tip + Vector2i.LEFT: GLEAM[1], tip + Vector2i.RIGHT: GLEAM[1], tip + Vector2i.UP: GLEAM[1],
		tip + Vector2i.DOWN: GLEAM[1]}, Vector2i.ZERO)


# Every frame of the figure's style armed for its weapon (armed), in strip order (Util/folk.py compose): a frame named in fig.fx with
# that live effect over it.
static func compose(fig: Dictionary, pad := 0) -> Array[Image]:
	var style := style_of(fig)
	var ctx := prepare(fig)
	var fx: Dictionary = fig.get("fx", {})
	var out: Array[Image] = []
	var i := 0
	var A := armed(anims(style), weapon_set(fig))
	var st := stand(style)
	for n: String in A:
		var k := 0
		for p: Dictionary in A[n]["frames"]:
			var pose := FolkBuild.posed(fig, full(style, p), st, n, k)  # its species and the response to the frame's motion (FolkBuild)
			pose = FolkGrip.gripped(fig, pose)  # both hands on a two-handed weapon, or the off-hand item held (docs/folk/weapons.md)
			pose = FolkItems.held(fig, pose, n)  # the hand items' tags on the arms (docs/folk/runtime.md)
			if fx.has(str(i)):
				pose = pose_plus(pose, fx[str(i)])
			out.append(frame(fig, ctx, pose, {"a": n, "k": k}, pad))  # a, k: the animation and frame (material tags' motion)
			k += 1
			i += 1
	return out


# A style's animations as a weapon set carries them, with the rig's routines (what tables() and pose_of() read), built once per style and
# set: pose_of() runs once a sub-frame, and building them anew each time was most of a look's cold compose. Read only. Kept while the rig
# dictionary is the same one (Bioforge.forget_rig drops it, so an edit builds anew).
static func played(style: String, wset: String) -> Dictionary:
	var Rg := R()
	if not is_same(_played_rig, Rg):
		_played.clear()
		_played_rig = Rg
	var key := style + "|" + wset
	if not _played.has(key):
		_played[key] = FolkMoves.with_moves(FolkCombat.with_jump(FolkCombat.with_combos(FolkIdiom.with_routines(armed(anims(style), wset), style)), wset), wset)  # each attack's follow-up, the jump attack (docs/folk/combat.md), the moves (docs/folk/moves.md)
	return _played[key]


# ---- animation tables: the names a unit plays (unit states, the weapon's attacks, flourished ones), as sub-frames {a, k, ...} ----
static func tables(fig: Dictionary, held: StringName) -> Dictionary:
	var style := style_of(fig)
	var A := played(style, weapon_set(fig, held))  # routines: animations built from idioms
	var out := {}
	for n: String in A:
		var subs: Array = []
		for k in (A[n]["frames"] as Array).size():
			subs.append({"a": n, "k": k})
		out[n] = {"fps": float(A[n].get("fps", 8)), "loop": bool(A[n].get("loop", false)), "frames": subs}
	FolkBuild.paced(out, fig)  # starting and stopping take effort by mass
	var states := PartData.unit_states()
	for s: String in states:
		var t: String = states[s].get("animation", "idle")
		if out.has(t) and not out.has(s):
			out[s] = out[t]
	var uv: Dictionary = PartData.table("anims").get("uv", {})
	var cstyles: Dictionary = uv.get("styles", {})
	for st: String in cstyles:
		if st.begins_with("_"):
			continue
		for act: String in cstyles[st]:
			if out.has(ACT.get(act, "")):
				out["%s.%s" % [st, act]] = out[ACT[act]]
	var wc := PartData.weapon_class(held)
	var fam: Array = wc.get("attacks", [])
	var attacks: Dictionary = uv.get("attacks", {})
	var plays := {"attacking": 0, "heavy": 1, "agile": 0}
	for n: String in plays:
		var at: Dictionary = attacks.get(fam[plays[n]] if fam.size() > plays[n] else "", {})
		var name := String(ACT.get(at.get("action", ""), ""))
		if n == "agile" and out.has("thrust"):
			name = "thrust"
		if not out.has(name):
			continue
		var a: Dictionary = (out[name] as Dictionary).duplicate()
		a["fps"] = float(a["fps"]) * float(at.get("fps", 1.0))
		a["loop"] = false
		out[n] = UvDoll._flourished(a, uv.get("flourish", {})) if at.get("flourish", false) else a
	for n: String in out.keys():
		if (n in plays or n.contains(".") or n in ["attack", "thrust", "slam"]) and not out[n].get("loop", false):
			out[n + "!"] = UvDoll._flourished(out[n], uv.get("flourish", {}))
	FolkCombat.tables(out, fig, held)  # combos and the tags' flourishes (docs/folk/combat.md)
	FolkMoves.tables(out, fig, held)  # the moves timed in phases, guard and duck_cover by what the hands hold (docs/folk/moves.md)
	if out.has("idle"):
		out["default"] = {"fps": 5.0, "loop": false, "frames": [out["idle"]["frames"][0]]}
	return out


static func pose_of(fig: Dictionary, sub: Dictionary) -> Dictionary:
	var style := style_of(fig)
	var A := played(style, weapon_set(fig, StringName(String(fig.get("held", "")))))
	var n := String(sub.get("a", "idle"))
	var a: Dictionary = A.get(n, A.get("idle", {}))
	var fr: Array = a.get("frames", [{}])
	var k := clampi(int(sub.get("k", 0)), 0, fr.size() - 1)
	var st := stand(style)
	var p := FolkBuild.posed(fig, full(style, fr[k]), st, n, k)  # its species and the response to the frame's motion (FolkBuild)
	p = FolkArms.purposeful(fig, p, A, n, k)  # a cast's support arm braces, its casting arm drives; driven strides (folk_arms.gd)
	p = FolkCombat.before_grip(fig, p, sub, n)  # a flourish's pose, the weapon held by state (docs/folk/combat.md)
	p = FolkGrip.gripped(fig, p)  # both hands on a two-handed weapon, or the off-hand item held (docs/folk/weapons.md)
	p = FolkItems.held(fig, p, n)  # the hand items' tags on the arms (docs/folk/runtime.md)
	p = FolkCombat.after(fig, modified(winded(p, fig.get("wind"), k), fig.get("modifiers", []), n, k, st), n, k)  # the off hand by state, the float
	p = FolkHold.held(fig, p, n, k)  # palm-up holds, the staff's foot on the ground (folk_hold.gd; the tree draws them)
	return FolkArms.limp(fig, p, A, n, k)  # an arm without full control hangs toward gravity and inertia (the ability table)


# A wind (up, down, left or right) over a pose: the hair blown its way, strongly and then not at all, frame by frame (rustling).
static func winded(pose: Dictionary, wind: Variant, k: int) -> Dictionary:
	if wind == null or not JOSTLE.has(String(wind)):
		return pose
	var out := pose.duplicate()
	out["hair"] = [String(wind), 2 if k % 2 == 0 else 0]
	return out


# ---- weapon arm sets (folk.json weapon_sets, weapons): how the arms carry each kind of weapon (a greatsword on the shoulder) ----
# The set a figure's weapon takes: its sidecar's folk_set, else its class's (weapon_sets), else none (the style's own arms).
static func weapon_set(fig: Dictionary, held: StringName = &"") -> String:
	return FolkCompose.casting_set(fig, _weapon_set(fig, held))  # marked unless the figure casts: only casters get the composed casts


# The set itself (weapon_set before the gate).
static func _weapon_set(fig: Dictionary, held: StringName = &"") -> String:
	if fig.get("weapon_set"):
		return String(fig["weapon_set"])
	var gs := FolkGrip.weapon_set(fig)  # the set its grip in use plays (docs/folk/weapons.md)
	if gs != "":
		return gs
	var ip: Variant = FolkItems.preset(fig)  # a catalogue item's set by its tags (docs/folk/runtime.md)
	if ip != null:
		return String(ip)
	if fig.get("weapon"):
		var info := UvFigure.part(fig["weapon"]).info()
		if info.has("folk_set"):
			return String(info["folk_set"])
		held = StringName(String(info.get("class", held)))
	return String((R().get("weapon_sets", {}) as Dictionary).get(String(held), ""))


# A style's animations with a weapon set over them: a set's animation either replaces the whole of one (frames: a bow's draw), or
# lays its arms (al, ar, w, over, back and any other key it names) over each frame of the style's, frame for frame (arms).
static func armed(A: Dictionary, wset: String) -> Dictionary:
	A = FolkCompose.tweaked(A, wset)  # composed animations fitted to the weapon without a set of their own (docs/folk/magic.md)
	wset = FolkCompose.plain_set(wset)  # the gate's mark off (FolkCompose.casting_set)
	var W: Dictionary = (R().get("weapons", {}) as Dictionary).get(wset, {}).get("anims", {})
	if W.is_empty():
		return A
	var out := A.duplicate()
	for n: String in W:
		var w: Dictionary = W[n]
		if w.has("frames"):
			out[n] = w
		elif w.has("arms") and out.has(n):
			var a: Dictionary = (out[n] as Dictionary).duplicate()
			var arms: Array = w["arms"]
			var frs: Array = []
			var i := 0
			for f: Dictionary in a["frames"]:
				var g := f.duplicate(true)
				g.merge(arms[i % arms.size() if (a["frames"] as Array).size() == arms.size() else floori(float(i * arms.size()) / float((a["frames"] as Array).size()))], true)  # a longer or shorter blow spreads the arms over its frames (Util/folk.py armed)
				frs.append(g)
				i += 1
			a["frames"] = frs
			out[n] = a
	return out


# ---- modifiers (folk.json modifiers): rules that change a pose by who the unit is (dazed, untrained, stealthy) ----
# Each rule may name the animations (anims) and frames it applies to; then add (numbers add, as a live effect), scale (each named
# number's difference from the stand pose times the factor, limbs per angle) and set (replace) in that order.
static func modified(pose: Dictionary, mods: Array, anim: String, k: int, st: Dictionary) -> Dictionary:
	var out := pose
	var M: Dictionary = R().get("modifiers", {})
	for m: Variant in mods:
		for rule: Dictionary in (M.get(String(m), {}) as Dictionary).get("rules", []):
			if rule.has("anims") and not anim in (rule["anims"] as Array):
				continue
			if rule.has("frames") and not k in (rule["frames"] as Array).map(func(x: Variant) -> int: return int(x)):
				continue
			if rule.has("add"):
				out = pose_plus(out, rule["add"])
			for key: String in rule.get("scale", {}):
				var f := float(rule["scale"][key])
				if key == "hair":
					if out.get("hair") is Array:
						out = out.duplicate()
						out["hair"] = [out["hair"][0], clampi(rnd(float(out["hair"][1]) * f), 0, 2)]
				elif key in LIMBS and out.has(key):
					var v: Array = (out[key] as Array).duplicate()
					var s0: Array = st.get(key, [0, 0])
					for i in mini(2, v.size()):
						v[i] = float(s0[i]) + (float(v[i]) - float(s0[i])) * f
					out[key] = v
				elif out.has(key):
					out[key] = float(st.get(key, 0)) + (float(out[key]) - float(st.get(key, 0))) * f
			if rule.has("set"):
				out = out.duplicate(true)
				out.merge(rule["set"], true)
	return out


# A sub-frame dressed: its pose, with a live effect over it if one is given.
static func sub_image(fig: Dictionary, ctx: Dictionary, sub: Dictionary, pad := 0, fx := {}) -> Image:
	var pose := pose_of(fig, sub)
	if not fx.is_empty():
		pose = pose_plus(pose, fx)
	return frame(fig, ctx, pose, sub, pad)


# Every animation the figure plays as SpriteFrames. first: the animations to compose now (and "default", the frame portraits show);
# given, every other frame is a blank stand-in until ensure() or finish() composes it (a look made anew at run time, a wound or a
# soaking, shows at once; the rest come as they play: DollLook.watch). Empty: all composed now. Each frame alike either way.
static func frames(fig: Dictionary, held: StringName, pad := 0, first: Array = []) -> SpriteFrames:
	var ctx := prepare(fig)
	var tex := {}
	var f := SpriteFrames.new()
	var all := tables(fig, held)
	var now := {}  # the sub-frames (as text) composed now: all of them without first
	for n: Variant in first + ["default"]:
		if all.has(String(n)):
			for sub: Dictionary in all[String(n)]["frames"]:
				now[JSON.stringify(sub, "", true)] = true
	var blank: ImageTexture = null
	var later := {}  # a sub-frame (as text) left for later -> [sub, [[animation, index]...]]
	var keys_of := {}  # an animation -> its frames' sub-frames (as text) left for later
	for n: String in all:
		var a: Dictionary = all[n]
		if n != "default":
			f.add_animation(n)
		f.set_animation_speed(n, float(a.get("fps", 8)))
		f.set_animation_loop(n, bool(a.get("loop", false)) and n != "default")
		for sub: Dictionary in a["frames"]:
			var key := JSON.stringify(sub, "", true)
			if not tex.has(key):
				if first.is_empty() or now.has(key):
					tex[key] = ImageTexture.create_from_image(sub_image(fig, ctx, sub, pad))
				else:
					if blank == null:
						blank = ImageTexture.create_from_image(Image.create_empty(int(R()["cell"]) + 2 * pad, int(R()["cell"]), false, Image.FORMAT_RGBA8))
					tex[key] = blank
					later[key] = [sub, []]
			if later.has(key):
				(later[key][1] as Array).append([n, f.get_frame_count(n)])
				if not keys_of.has(n):
					keys_of[n] = []
				(keys_of[n] as Array).append(key)
			f.add_frame(n, tex[key])
	if not later.is_empty():
		f.set_meta(&"folk_later", {"fig": fig, "ctx": ctx, "pad": pad, "later": later, "keys_of": keys_of})
	return f


# The frames of `anim` that frames() left for later, composed now (every animation sharing one gets it). Frames with none left: nothing.
static func ensure(f: SpriteFrames, anim: StringName) -> void:
	if f == null or not f.has_meta(&"folk_later"):
		return
	var m: Dictionary = f.get_meta(&"folk_later")
	var keys: Array = (m["keys_of"] as Dictionary).get(String(anim), [])
	if keys.is_empty():
		return
	var later: Dictionary = m["later"]
	for key: String in keys:
		if later.has(key):
			var t := ImageTexture.create_from_image(sub_image(m["fig"], m["ctx"], later[key][0], int(m["pad"])))
			for at: Array in later[key][1]:
				f.set_frame(StringName(at[0]), int(at[1]), t)
			later.erase(key)
	(m["keys_of"] as Dictionary).erase(String(anim))
	if later.is_empty():
		f.remove_meta(&"folk_later")


# Every frame left for later composed now: frames as frames() without `first` gives them.
static func finish(f: SpriteFrames) -> void:
	while f != null and f.has_meta(&"folk_later"):
		var keys_of: Dictionary = f.get_meta(&"folk_later")["keys_of"]
		ensure(f, StringName(keys_of.keys()[0]))


# The lead-in or lead-out between two animations, if the frames have one: walk_in from standing to walking, walk_out back.
static func lead(frames: SpriteFrames, from: StringName, to: StringName) -> StringName:
	var f := String(from)
	var t := String(to)
	if t in MOVES and frames.has_animation(t + "_in") and f != t and f != t + "_in" and not f in MOVES:
		return StringName(t + "_in")
	if f in MOVES and frames.has_animation(f + "_out") and t != f and not t in MOVES and not t.ends_with("_in"):
		return StringName(f + "_out")
	return &""


# A live effect's steps (folk.json effects): [{pose change}], and the pace they play at.
static func effect(name: String) -> Dictionary:
	var e: Dictionary = (R().get("effects", {}) as Dictionary).get(name, {})
	return e if not e.is_empty() else (R().get("emotes", {}) as Dictionary).get(name, {})  # emotes: docs/folk/face.md
