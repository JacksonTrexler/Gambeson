@tool
class_name FolkRate
extends RefCounted

# How many drawings a second the live tree makes (docs/folk/runtime.md, "Draw rate"; Jackson, 2026-12-27: "the jitter may be tied to
# unlimited frame rate, throttle it to 10 per second / adjust based on how fine grained the animation data is / configurable by animation
# via slider or write in within bioforge. / key poses should get frame priority").
#
# - The rate: the project setting gambeson/folk/draw_rate (8, was 10 before 2026-12-28; "auto" or 0 for keys only also taken) unless the rig's draw_rate table
#   (Assets/rigs/folk.d/80-rate.json: per animation, per style and animation) or the figure's own "draw_rate" (a number or "auto" for
#   every animation, or {animation: rate}) says otherwise. A name is looked up as a unit plays it, then its stems ("attack!" > "attack",
#   "staff.cast" > "staff"), then the animation its key frames come from (a unit state "attacking" plays "attack").
# - auto(): from the keys themselves: every whole-pixel step the joints take between two keys (FolkTreePose.walk, the most of any joint),
#   over the animation's time, clamped to the rig's auto bounds (5..20). A sparse idle redraws seldom, a swing often.
# - steps(): key priority. Each key is drawn at its own time; the drawings between two keys split their time evenly; the drawings a
#   second come out at the rate over the whole animation (a running count, so 10 a second over keys at 8 a second gives 1, 2, 1, 1, 1, 2, 1, 1),
#   never fewer than one per key (a key is never skipped: keys faster than the rate are drawn at their own rate, keys only). The
#   animation's length of time is the keys' own whatever the rate.

const SETTING := "gambeson/folk/draw_rate"
const DEFAULT := 8.0
const AUTO_MIN := 5.0
const AUTO_MAX := 20.0
const MOST := 60.0
static var _auto := {}


# The project's draw rate: a number (drawings a second; 0 keys only) or "auto".
static func project() -> Variant:
	return _norm(ProjectSettings.get_setting(SETTING, DEFAULT))


# The rig's draw_rate table (folk.json overlays): {auto: {min, max}, anims: {name: rate}, styles: {style: {name: rate}}}.
static func table() -> Dictionary:
	var t: Variant = UvFolk.R().get("draw_rate", {})
	return t if t is Dictionary else {}


static func bounds() -> Vector2:
	var a: Variant = table().get("auto", {})
	var lo := float((a as Dictionary).get("min", AUTO_MIN)) if a is Dictionary else AUTO_MIN
	var hi := float((a as Dictionary).get("max", AUTO_MAX)) if a is Dictionary else AUTO_MAX
	return Vector2(maxf(1.0, lo), maxf(maxf(1.0, lo), hi))


# A rate as written: a number (clamped 0..60), "auto", or null (unset).
static func _norm(v: Variant) -> Variant:
	if v == null:
		return null
	if v is String or v is StringName:
		var s := String(v).strip_edges().to_lower()
		if s == "auto":
			return "auto"
		if s.is_valid_float():
			return clampf(s.to_float(), 0.0, MOST)
		return null
	if v is float or v is int:
		return clampf(float(v), 0.0, MOST)
	return null


# The names an animation is looked up by: as played, then its stems, then the animation its keys come from (frames[0].a).
static func chain(name: String, K := {}) -> Array:
	var out: Array = [name]
	var n := name
	if n.ends_with("!"):
		n = n.trim_suffix("!")
		out.append(n)
	while n.contains("."):
		n = n.substr(0, n.rfind("."))
		out.append(n)
	var keys: Array = K.get("keys", [])
	var k0 := 0
	while k0 < keys.size() - 1 and (keys[k0][1] as Dictionary).get("lead", false):
		k0 += 1  # an attack's lead from the idle (FolkCombat.phased) isn't where its keys come from
	if not keys.is_empty():
		var a := String((keys[k0][1] as Dictionary).get("a", ""))
		if a != "" and not out.has(a):
			out.append(a)
	return out


# The rate written for an animation, before auto is worked out: a number or "auto" (the figure's, the rig's style's, the rig's, the project's).
static func spec(fig: Dictionary, name: String, K := {}) -> Variant:
	var names := chain(name, K)
	var own: Variant = fig.get("draw_rate")
	if own is Dictionary:
		for n: String in names:
			var v: Variant = _norm((own as Dictionary).get(n))
			if v != null:
				return v
	elif _norm(own) != null:
		return _norm(own)
	var T := table()
	var st: Variant = (T.get("styles", {}) as Dictionary).get(UvFolk.style_of(fig), {}) if T.get("styles") is Dictionary else {}
	for n: String in names:
		if st is Dictionary:
			var v: Variant = _norm((st as Dictionary).get(n))
			if v != null:
				return v
		var w: Variant = _norm((T.get("anims", {}) as Dictionary).get(n)) if T.get("anims") is Dictionary else null
		if w != null:
			return w
	var d: Variant = _norm(T.get("default"))
	if d != null:
		return d
	var p: Variant = project()
	return p if p != null else DEFAULT


# The draw rate of an animation a figure plays (a number: drawings a second; 0 keys only). K: its table_keys, if at hand.
static func rate_of(fig: Dictionary, name: String, K := {}) -> float:
	if K.is_empty():
		K = FolkTreePose.table_keys(fig, name)
	var s: Variant = spec(fig, name, K)
	return auto(fig, K) if s is String else float(s)


# The rate from the keys: every whole-pixel step the joints take between neighbouring keys (the most of any joint, a move at a time),
# over the animation's time, clamped to the auto bounds and whole. Held stretches count nothing.
static func auto(fig: Dictionary, K: Dictionary, lo := -1.0, hi := -1.0) -> float:
	var b := bounds()
	if lo < 0.0:
		lo = b.x
	if hi < 0.0:
		hi = b.y
	var P: Array = K.get("keys", [])
	var N := P.size()
	var kfps := maxf(float(K.get("fps", 8)), 0.01)
	if N <= 1:
		return lo
	var key := [fig.hash(), P.hash(), kfps, bool(K.get("loop", false))].hash()
	var steps := 0
	if _auto.has(key):
		steps = _auto[key]
	else:
		var span := N if bool(K.get("loop", false)) else N - 1
		for i in span:
			var a: Array = P[i]
			var c: Array = P[(i + 1) % N]
			if a[0] != c[0]:
				steps += pixel_steps(fig, a[0], c[0], a[1], c[1])
		if _auto.size() >= 4096:
			_auto.clear()
		_auto[key] = steps
	var span2 := N if bool(K.get("loop", false)) else N - 1
	var secs := 0.0  # the moves' time (keys of their own lengths: sub "dur")
	for i in span2:
		secs += float(((P[i] as Array)[1] as Dictionary).get("dur", 1.0)) / kfps
	var r := float(steps) / maxf(secs, 1e-6)
	return clampf(roundf(r), lo, hi)


# How many drawings a move from key a to key b takes to show each whole-pixel step of the joint that steps most: the samples along its
# walked path (FolkTreePose.walk) where it reaches a new pixel on either axis.
static func pixel_steps(fig: Dictionary, a: Dictionary, b: Dictionary, sa := {}, sb := {}) -> int:
	var W := FolkTreePose.walk(fig, a, b, sa, sb)
	var most := 0
	for n: String in W:
		var at := {}
		for ax: Array in W[n]:
			for e: Array in ax.slice(1):
				at[int(e[1])] = true
		most = maxi(most, at.size())
	return most


# Key priority: the drawings each key gets (itself and the in-betweens after it), from each key's length of time (seconds), at rate
# drawings a second. A running count gives the drawings a second over the whole animation; every key gets one at least (never skipped);
# one that doesn't loop holds its last key (one drawing). 0: keys only.
static func steps(durs: Array, loop: bool, rate: float, mins: Array = []) -> Array:
	var n := durs.size()
	var out: Array = []
	if n == 0:
		return out
	var moves := n if loop else n - 1
	var t := 0.0
	var drawn := 0
	for i in n:
		if i >= moves or rate <= 0.0:
			out.append(1)
			continue
		t += float(durs[i])
		var want := floori(t * rate + 0.5 + 1e-9)
		var s := maxi(maxi(1, int(mins[i]) if i < mins.size() else 1), want - drawn)  # a key's own fewest (sub "draw": a slow phase's in-betweens)
		out.append(s)
		drawn += s
	return out


# steps() for keys of one length (a table's: n keys at fps).
static func even(n: int, fps: float, loop: bool, rate: float) -> Array:
	var durs: Array = []
	durs.resize(n)
	durs.fill(1.0 / maxf(fps, 0.01))
	return steps(durs, loop, rate)


static func forget() -> void:
	_auto.clear()
