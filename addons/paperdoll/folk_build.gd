@tool
class_name FolkBuild
extends RefCounted

# What a folk figure is built as, apart from how it moves (docs/folk/body.md; Util/folk_body.py is the reference, number for number):
# its build (fig "build": arm_w, leg_w, torso_w pixels added to its body's widths; arm_len, leg_len, torso_len scaling its bone lengths),
# its species (folk.json species: a default body and build, body-type transforms over every frame of any style, and its parts' weights),
# and the secondary response: on a figure with a species (or a weight) each frame's push (FolkIdiom.motion_of) moves the loose parts a
# little. A figure with none of these draws exactly as before.

# The tables below are Assets/rigs/tables/folk.json (FolkTables), shared with Util/folk_body.py.
static var BUILD: Dictionary = FolkTables.build()  # broad -1: its body's shoulders
static var WEIGHTS: Array = FolkTables.strings("build.weights")
static var LIMBS: Array = FolkTables.strings("limbs")


static func R() -> Dictionary:
	return UvFolk.R()


static func rnd(x: float) -> int:
	return int(floor(x + 0.5))


static func species_names() -> PackedStringArray:
	return PackedStringArray((R().get("species", {}) as Dictionary).keys())


# The figure's species entry ({} for none).
static func species_of(fig: Dictionary) -> Dictionary:
	var n: Variant = fig.get("species")
	return (R().get("species", {}) as Dictionary).get(String(n) if n else "", {})


# The build overrides it takes: its species' own, then its own over them, key by key.
static func build_of(fig: Dictionary) -> Dictionary:
	var out := {}
	var sb: Dictionary = species_of(fig).get("build", {})
	var own: Variant = fig.get("build")
	for src: Dictionary in [sb, own if own is Dictionary else {}]:
		for k: String in src:
			if BUILD.has(k):
				out[k] = src[k]
	return out


static func body_name(fig: Dictionary) -> String:
	if fig.get("body"):
		return String(fig["body"])
	var S := species_of(fig)
	return String(S["body"]) if S.get("body") else "medium"


# A body's numbers with build overrides b: widths plus pixels (at least 1), lengths times scales (rounded, at least 1); the hips stay as
# wide as the legs (Util/folk_body.py built).
static func built(B: Dictionary, b: Dictionary) -> Dictionary:
	var out := B.duplicate(true)
	var a_len := float(b.get("arm_len", 1.0))
	var l_len := float(b.get("leg_len", 1.0))
	var t_len := float(b.get("torso_len", 1.0))
	var lw := int(B["leg"][2])
	var aw2 := maxi(1, int(B["arm"][3]) + int(b.get("arm_w", 0)))
	var lw2 := maxi(1, lw + int(b.get("leg_w", 0)))
	var tw := int(b.get("torso_w", 0))
	out["arm"] = [maxi(1, rnd(float(B["arm"][0]) * a_len)), maxi(1, rnd(float(B["arm"][1]) * a_len)), int(B["arm"][2]), aw2]
	out["leg"] = [maxi(1, rnd(float(B["leg"][0]) * l_len)), maxi(1, rnd(float(B["leg"][1]) * l_len)), lw2, int(B["leg"][3])]
	out["torso"] = [maxi(1, rnd(float(B["torso"][0]) * t_len)), maxi(2, int(B["torso"][1]) + tw), maxi(2, int(B["torso"][2]) + tw)]
	out["hips"] = [int(B["hips"][0]), int(B["hips"][1]) + 2 * (lw2 - lw)]
	out["arm"][2] = maxi(1, int(B["arm"][2]) + int(b.get("hand", 0)))  # hand and foot sizes: pixels added to their length
	if int(b.get("foot", 0)) != 0:
		var ft: Array = (B["foot"] as Array).duplicate()
		ft[0] = maxi(2, int(ft[0]) + int(b["foot"]))
		out["foot"] = ft
	if int(b.get("broad", -1)) >= 0:  # how round its shoulders are (0 to 2)
		out["shoulder_round"] = clampi(int(b["broad"]), 0, 2)
	return out


# The body UvFolk.bones takes for the figure: its body's entry, or that with its build over it (the same dict when it has none).
static func body_of(fig: Dictionary) -> Dictionary:
	var B: Dictionary = R()["bodies"][body_name(fig)]
	var b := build_of(fig)
	return built(B, b) if not b.is_empty() else B


# Each part's weight (torso, head, arms, hair) and its mass: its species', then its own (fig weight). Empty: neither (no response).
static func weights_of(fig: Dictionary) -> Dictionary:
	var S := species_of(fig)
	var w: Variant = fig.get("weight")
	if S.is_empty() and not w is Dictionary:
		return {}
	var out := {}
	for k: String in WEIGHTS:
		out[k] = 1.0
	for src: Dictionary in [S.get("weight", {}), w if w is Dictionary else {}]:
		for k: String in WEIGHTS:
			if src.has(k):
				out[k] = float(src[k])
	return out


# A species' body-type transforms over a pose of any style (Util/folk_body.py shaped): stride and swing scale the legs' and arms'
# difference from the style's stand; stance spreads the legs; posture leans; bob scales the air; head moves the head.
static func shaped(S: Dictionary, pose: Dictionary, st: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	for k: String in LIMBS:
		var f := float(S.get("stride", 1.0)) if k in ["ll", "lr"] else float(S.get("swing", 1.0))
		if out.has(k) and f != 1.0:
			var s0: Array = st.get(k, [0, 0])
			var v: Array = (out[k] as Array).duplicate()
			for i in mini(2, v.size()):
				v[i] = float(s0[i]) + (float(v[i]) - float(s0[i])) * f
			out[k] = v
	var sp := float(S.get("stance", 0))
	if sp != 0 and out.has("ll") and out.has("lr"):
		var ll: Array = (out["ll"] as Array).duplicate()
		var lr: Array = (out["lr"] as Array).duplicate()
		var sg := 1.0 if float(lr[0]) >= float(ll[0]) else -1.0  # the leg further toward screen right goes further that way
		var h := sp / 2.0
		ll[0] = float(ll[0]) - sg * h
		ll[1] = float(ll[1]) - sg * h
		lr[0] = float(lr[0]) + sg * h
		lr[1] = float(lr[1]) + sg * h
		out["ll"] = ll
		out["lr"] = lr
	if float(S.get("posture", 0)) != 0:
		out["lean"] = float(out.get("lean", 0)) + float(S["posture"])
	if float(S.get("bob", 1.0)) != 1.0 and out.has("air"):
		out["air"] = float(out["air"]) * float(S["bob"])
	var hd: Array = S.get("head", [0, 0])
	if int(hd[0]) != 0 or int(hd[1]) != 0:
		var h: Array = out.get("head", [0, 0])
		out["head"] = [float(h[0]) + int(hd[0]), float(h[1]) + int(hd[1])]
	return out


# The loose parts answering the frame's push (inertia [x, y]) by their weights (Util/folk_body.py responded): the torso leans 2 degrees
# a unit, the head moves 3/4 px a unit (rounded), the arms swing 6 and 10 degrees a unit of sideways push, and hair the frame leaves
# still jostles as its idioms say, else trailing a sideways push.
static func responded(pose: Dictionary, M: Dictionary, W: Dictionary) -> Dictionary:
	var ix := float(M["inertia"][0])
	var iy := float(M["inertia"][1])
	var out := pose
	if ix != 0 or iy != 0:
		out = pose.duplicate()
		out["lean"] = float(out.get("lean", 0)) + ix * float(W["torso"]) * 2.0
		var dx := rnd(ix * float(W["head"]) * 0.75)
		var dy := rnd(iy * float(W["head"]) * 0.75)
		if dx != 0 or dy != 0:
			var h: Array = out.get("head", [0, 0])
			out["head"] = [float(h[0]) + dx, float(h[1]) + dy]
		if ix != 0:
			for k: String in ["al", "ar"]:
				if out.has(k):
					var v: Array = (out[k] as Array).duplicate()
					v[0] = float(v[0]) + ix * float(W["arms"]) * 6.0
					v[1] = float(v[1]) + ix * float(W["arms"]) * 10.0
					out[k] = v
	var hv: Variant = out.get("hair")
	if not (hv is Array and not (hv as Array).is_empty()):
		var d := ""
		var deg := 0
		if M.get("hair") is Array and (M["hair"] as Array).size() > 1:
			d = String(M["hair"][0])
			deg = clampi(rnd(float(M["hair"][1]) * float(W["hair"])), 0, 2)
		elif ix != 0:
			d = "right" if ix > 0 else "left"
			deg = clampi(rnd(absf(ix) * float(W["hair"]) * 1.5), 0, 2)
		if deg > 0:
			if out == pose:
				out = pose.duplicate()
			out["hair"] = [d, deg]
	return out


const POSTURE_LEAN := 4  # degrees of lean per posture step
const KNEE_STEP := 12  # degrees each knee step (build "knee") turns the thighs forward and the shins back
const KNEE_POSTURE := 10  # and each posture step past the usual hunch (a hunched figure bends its knees: docs/folk/combat.md)


# The figure's posture (build "posture": -1 a little too far back, 0 upright, 1 the usual 1 px forward hunch, 2 and 3 more): each step from 1
# leans the trunk and puts the head 1 px forward or back. Util/folk_body.py postured().
static func postured(fig: Dictionary, pose: Dictionary) -> Dictionary:
	var dp := int(build_of(fig).get("posture", 1)) - 1
	pose = kneed(pose, int(build_of(fig).get("knee", 0)) * KNEE_STEP + maxi(0, dp) * KNEE_POSTURE)
	if dp == 0:
		return pose
	var out := pose.duplicate()
	out["hunch"] = float(pose.get("hunch", 0)) + dp * POSTURE_LEAN  # the trunk alone (review-7 F4)
	var h: Array = pose.get("head", [0, 0])
	var hx := int(h[0]) + dp
	if dp < 0:  # back: never past 1 px behind the neck (the frames' own furthest), or a head leaning away from a hit floats off it
		hx = maxi(hx, mini(int(h[0]), -1))
	out["head"] = [hx, int(h[1])]
	return out


# Both knees bent by b degrees (Util/folk_body.py kneed): each thigh turned forward and each shin back, so the knee comes forward and
# the foot stays under it; the body sinks as the legs shorten (UvFolk.bones stands the lower foot on the ground).
static func kneed(pose: Dictionary, b: int) -> Dictionary:
	if b == 0:
		return pose
	var out := pose.duplicate()
	for k: String in ["ll", "lr"]:
		if out.has(k):
			var v: Array = (out[k] as Array).duplicate()
			v[0] = float(v[0]) + b
			v[1] = float(v[1]) - b
			out[k] = v
	return out


# A frame of the figure's style as its body moves it: its posture, its species' transforms, then the response to the frame's motion
# (Util/folk_body.py posed). A figure with no species and no weight: the pose as it is.
static func posed(fig: Dictionary, pose: Dictionary, st: Dictionary, anim := "", k := 0) -> Dictionary:
	pose = postured(fig, pose)
	var S := species_of(fig)
	var W := weights_of(fig)
	if S.is_empty() and W.is_empty():
		return pose
	var out := shaped(S, pose, st) if not S.is_empty() else pose
	if not W.is_empty():
		out = responded(out, FolkIdiom.motion_of(out, anim, k), W)
	return out


# Starting and stopping take effort by mass (Godot only, at run time): lead-in and lead-out frames (walk_in, run_out ...) play slower
# on a heavy body, quicker on a light one.
static func paced(out: Dictionary, fig: Dictionary) -> void:
	var W := weights_of(fig)
	if W.is_empty() or float(W["mass"]) == 1.0:
		return
	for n: String in out.keys():
		if n.ends_with("_in") or n.ends_with("_out"):
			var a: Dictionary = (out[n] as Dictionary).duplicate()
			a["fps"] = float(a["fps"]) / maxf(0.25, float(W["mass"]))
			out[n] = a
