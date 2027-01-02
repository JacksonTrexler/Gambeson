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
	return chain_subs(name, (K.get("keys", []) as Array).map(func(k: Array) -> Dictionary: return k[1]))


# chain() from a table's sub-frames (its "frames") rather than its keys.
static func chain_subs(name: String, subs: Array) -> Array:
	var out: Array = [name]
	var n := name
	if n.ends_with("!"):
		n = n.trim_suffix("!")
		out.append(n)
	while n.contains("."):
		n = n.substr(0, n.rfind("."))
		out.append(n)
	var k0 := 0
	while k0 < subs.size() - 1 and (subs[k0] as Dictionary).get("lead", false):
		k0 += 1  # an attack's lead from the idle (FolkCombat.phased) isn't where its keys come from
	if not subs.is_empty():
		var a := String((subs[k0] as Dictionary).get("a", ""))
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
	if N <= 1:
		return lo
	var key := [fig.hash(), P.hash(), bool(K.get("loop", false))].hash()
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
	var secs := 0.0  # the moves' time (keys of their own lengths: sub "dur", the tempo and the attack's density: timed())
	var D := FolkTreePose.key_durs(K)
	for i in span2:
		secs += float(D[i])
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
# most: above 0, the most drawings a second over the whole animation (an attack's density, timed()): in-betweens are taken away, the
# biggest share first (the earliest of equals), the spared keys' last (spare: the slow ends', spared()), never a key; the keys themselves
# may come faster (timed() makes room for them and the slow ends' in-betweens).
static func steps(durs: Array, loop: bool, rate: float, mins: Array = [], most := 0.0, spare: Array = []) -> Array:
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
	if most > 0.0:
		var total := 0.0
		for d: Variant in durs:
			total += float(d)
		var budget := maxi(n, floori(total * most + 1e-6))
		var extra := 0
		for s: int in out:
			extra += s
		extra -= budget
		while extra > 0:
			var at := -1
			for pass_ in 2:
				for i in n:
					var kept := i < spare.size() and bool(spare[i])
					if kept == (pass_ == 1) and int(out[i]) > 1 and (at < 0 or int(out[i]) > int(out[at])):
						at = i
				if at >= 0:
					break
			if at < 0:
				break
			out[at] = int(out[at]) - 1
			extra -= 1
	return out


# steps() for keys of one length (a table's: n keys at fps).
static func even(n: int, fps: float, loop: bool, rate: float) -> Array:
	var durs: Array = []
	durs.resize(n)
	durs.fill(1.0 / maxf(fps, 0.01))
	return steps(durs, loop, rate)


static func forget() -> void:
	_auto.clear()


# ---- tempo (docs/folk/runtime.md "Tempo") ----
# Jackson, 2026-12-28: "in general, lower fps somewhat without dropping frames per animation" and "Keep every key". The tempo scales
# every animation's key timing (1 as the tables are written; 0.75 the keys three quarters as fast, each drawing held a third longer):
# every key and every drawing is kept, the animation lasts longer. Looked up as the rate is: the figure's own "tempo" (a number for all its
# animations, or {anim: tempo}), the rig's tempo.styles[style][anim], tempo.anims[anim], tempo.default (80-rate.json), the project
# setting gambeson/folk/tempo (0.75). The timing track (FolkRuntime.clock) and the tree (FolkTreePose.table_keys) both read timed(), so
# battle and the tree agree.

const TEMPO_SETTING := "gambeson/folk/tempo"
const TEMPO_DEFAULT := 0.75
const TEMPO_MIN := 0.1
const TEMPO_MAX := 4.0
const QUICK := ["strike", "launch", "fast", "quick"]  # the phases the density cap never draws out: a blow's strike, a jump's take-off (docs/folk/combat.md), a move's fast keys smeared or not (docs/folk/moves.md)
const ATTACK_MOST := 16.0  # an attack's drawings a second at most (draw_rate.attack_most): its in-betweens thinned, its slow phases eased out for its keys


static func _tnorm(v: Variant) -> Variant:
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		return clampf(s.to_float(), TEMPO_MIN, TEMPO_MAX) if s.is_valid_float() else null
	if v is float or v is int:
		return clampf(float(v), TEMPO_MIN, TEMPO_MAX)
	return null


# The project's tempo.
static func project_tempo() -> float:
	var v: Variant = _tnorm(ProjectSettings.get_setting(TEMPO_SETTING, TEMPO_DEFAULT))
	return float(v) if v != null else TEMPO_DEFAULT


# The rig's tempo table (80-rate.json): {default, anims: {name: tempo}, styles: {style: {name: tempo}}}.
static func tempo_table() -> Dictionary:
	var t: Variant = UvFolk.R().get("tempo", {})
	return t if t is Dictionary else {}


# The tempo written for an animation a figure plays, by its names (chain_subs) or null: the figure's, the rig's style's, the rig's.
static func tempo_spec(fig: Dictionary, name: String, subs: Array = []) -> Variant:
	var names := chain_subs(name, subs)
	var own: Variant = fig.get("tempo")
	if own is Dictionary:
		for n: String in names:
			var v: Variant = _tnorm((own as Dictionary).get(n))
			if v != null:
				return v
	elif _tnorm(own) != null:
		return _tnorm(own)
	var T := tempo_table()
	var st: Variant = (T.get("styles", {}) as Dictionary).get(UvFolk.style_of(fig), {}) if T.get("styles") is Dictionary else {}
	for n: String in names:
		if st is Dictionary:
			var v: Variant = _tnorm((st as Dictionary).get(n))
			if v != null:
				return v
		var w: Variant = _tnorm((T.get("anims", {}) as Dictionary).get(n)) if T.get("anims") is Dictionary else null
		if w != null:
			return w
	return _tnorm(T.get("default"))


# The tempo of an animation a figure plays (subs: its table's sub-frames, for the name its keys come from).
static func tempo_of(fig: Dictionary, name: String, subs: Array = []) -> float:
	var v: Variant = tempo_spec(fig, name, subs)
	var t := float(v) if v != null else project_tempo()
	if name.begins_with("walk") and not (fig.get("tempo") is Dictionary and (fig["tempo"] as Dictionary).has(name)):
		var s := FolkHold.support_of(fig) if FolkHold.staff_hand(fig) != "" else 0
		if s > 0:  # leaning on a staff, cane or spear: a slower walk (holds.staff.support.walk_tempo)
			t *= float(FolkHold._sup("walk_tempo", s, 1.0))
	return t


# Whether a table is timed by attack phases (FolkCombat.phased: its keys carry "phase").
static func phased(subs: Array) -> bool:
	for sub: Variant in subs:
		if sub is Dictionary and (sub as Dictionary).has("phase"):
			return true
	return false


# The most drawings a second of an animation (0: no cap): an attack's (a phased table) draw_rate.attack_most (16), or the figure's own
# "attack_most".
static func most_of(fig: Dictionary, subs: Array) -> float:
	if not phased(subs):
		return 0.0
	var v: Variant = fig.get("attack_most", table().get("attack_most", ATTACK_MOST))
	return maxf(0.0, float(v)) if (v is float or v is int) else ATTACK_MOST


# A table animation ({fps, loop, frames}) as it plays: {fps (keys a second, times the tempo), loop, frames, durs (each key's length in
# keys: sub "dur", 1 when unset), most (most_of), tempo}. An attack whose keys and slow ends' in-betweens would come faster than its most
# has its slow phases (every key but the strike's) drawn out until they fit, so the strike stays fast against the wind-up and the settle
# and no key is lost.
static func timed(fig: Dictionary, name: String, a: Dictionary) -> Dictionary:
	var subs: Array = a.get("frames", [])
	var t := tempo_of(fig, name, subs)
	var fps := maxf(float(a.get("fps", 8)), 0.01) * t
	var durs: Array = []
	var total := 0.0
	var quick := 0.0
	for sub: Variant in subs:
		var d := float((sub as Dictionary).get("dur", 1.0)) if sub is Dictionary else 1.0
		durs.append(d)
		total += d
		if sub is Dictionary and String((sub as Dictionary).get("phase", "")) in QUICK:
			quick += d
	var most := most_of(fig, subs)
	if most > 0.0 and total > 0.0:
		var want := subs.size()  # the keys and the slow ends' own in-betweens (sub "draw" of the spared keys: the wind-up's, the settle's)
		var sp := spared(subs)
		for i in subs.size():
			if bool(sp[i]):
				want += maxi(0, int((subs[i] as Dictionary).get("draw", 1)) - 1)
		var need := float(want) / most * fps  # their least length (in keys) at the most drawings a second
		if total < need - 1e-6 and total - quick > 1e-6:
			var f := (need - quick) / (total - quick)
			for i in subs.size():
				if not String((subs[i] as Dictionary).get("phase", "")) in QUICK:
					durs[i] = float(durs[i]) * f
	return {"fps": fps, "loop": bool(a.get("loop", false)), "frames": subs, "durs": durs, "most": most, "tempo": t}


# The keys whose in-betweens an attack's density cap takes last (steps' spare): the slow ends, the wind-up's (phase "in": its small first
# steps) and the settle's (the way back to the end pose, drawn by its distance); the follow-through's go first.
static func spared(subs: Array) -> Array:
	return subs.map(func(sub: Variant) -> bool: return sub is Dictionary and String((sub as Dictionary).get("phase", "")) in ["in", "settle"])


# How long an animation lasts (seconds) as timed() plays it.
static func length_of(T: Dictionary) -> float:
	var s := 0.0
	for d: Variant in T.get("durs", []):
		s += float(d)
	return s / maxf(float(T.get("fps", 8)), 0.01)


# The key a blow lands on (an attack's contact: the last key of its first strike run; else the first key whose stage is one of
# HIT_STAGES; -1 none): A, the figure's played animations (UvFolk.played), for the stages.
const HIT_STAGES := ["strike", "impact", "contact", "release", "full release", "slam", "flash", "chop", "hack", "jab", "cut", "thrust", "plunge", "crack"]


static func hit_key(subs: Array, A := {}) -> int:
	var at := -1
	for i in subs.size():
		if String((subs[i] as Dictionary).get("phase", "")) == "strike":
			at = i
		elif at >= 0:
			return at
	if at >= 0:
		return at
	if A.is_empty():
		return -1
	for i in subs.size():
		var sub: Dictionary = subs[i]
		var fr: Array = (A.get(String(sub.get("a", "")), {}) as Dictionary).get("frames", [])
		var k := int(sub.get("k", 0))
		if k >= 0 and k < fr.size() and String((fr[k] as Dictionary).get("stage", "")) in HIT_STAGES:
			return i
	return -1
