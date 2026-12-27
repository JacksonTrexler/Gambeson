@tool
class_name FolkIdiom
extends RefCounted

# Animation idioms (folk.json idioms; docs/folk/body.md; Util/folk_body.py is the reference): building blocks such as start_walk,
# mid_run, land, recover, recoil. Each changes the previous frame's pose by a strength (toward a target from the stand pose, add, scale,
# set) and carries motion data: dir, velocity, gravity (grounded, rising, falling, landing), inertia (the push loose parts feel), hair
# and flags (landing, recovering, injured, dirty). A frame's tags name the idioms it is (its own "tags", else folk.json frame_tags by
# animation and index), so its motion comes from them (motion_of). build() makes a new animation or emote from a start pose and a short
# list of idioms; folk.json routines are animations made that way at run time (with_routines).

# Assets/rigs/tables/folk.json (FolkTables), shared with Util/folk_body.py. DROP: what a built frame does not carry over from the one before.
static var LIMBS: Array = FolkTables.strings("limbs")
static var NUMS: Array = FolkTables.strings("idiom.nums")
static var MIRROR: Dictionary = FolkTables.at("idiom.mirror")
static var DROP: Array = FolkTables.strings("idiom.drop")

static var _routines := {}  # style -> its routines built (cleared with the rig: keyed on the rig dictionary too)


static func R() -> Dictionary:
	return UvFolk.R()


static func idioms() -> Dictionary:
	return R().get("idioms", {})


static func names() -> PackedStringArray:
	return PackedStringArray(idioms().keys())


# A tag as [idiom, strength]: "land" or ["land", 0.5].
static func tag(t: Variant) -> Array:
	if t is Array:
		return [String(t[0]), float(t[1]) if (t as Array).size() > 1 else 1.0]
	return [String(t), 1.0]


# The frame's tags: its own, else folk.json frame_tags for its animation and index.
static func tags_of(pose: Dictionary, anim := "", k := 0) -> Array:
	if pose.get("tags") != null:
		return pose["tags"]
	var rows: Array = (R().get("frame_tags", {}) as Dictionary).get(anim, [])
	return rows[k] if k >= 0 and k < rows.size() else []


# What the frame means for the rest of the body, from its tags' idioms, each's motion times its strength (Util/folk_body.py
# motion_of): dir (the last named), velocity (the most), gravity (the last not grounded), inertia (summed, each axis within -2..2),
# hair (the last named), flags (all). A frame's own motion {} sets any of them outright.
static func motion_of(pose: Dictionary, anim := "", k := 0) -> Dictionary:
	var I := idioms()
	var out := {"tags": [], "dir": [0, 0], "velocity": 0.0, "gravity": "grounded", "inertia": [0.0, 0.0], "hair": null, "flags": []}
	for t: Variant in tags_of(pose, anim, k):
		var ts := tag(t)
		var name: String = ts[0]
		var s: float = ts[1]
		if not I.has(name):
			continue
		(out["tags"] as Array).append(name)
		var m: Dictionary = I[name].get("motion", {})
		if m.has("dir"):
			out["dir"] = [int(m["dir"][0]), int(m["dir"][1])]
		out["velocity"] = maxf(float(out["velocity"]), float(m.get("velocity", 0)) * s)
		if String(m.get("gravity", "grounded")) != "grounded":
			out["gravity"] = String(m["gravity"])
		if m.has("inertia"):
			var iv: Array = out["inertia"]
			out["inertia"] = [float(iv[0]) + float(m["inertia"][0]) * s, float(iv[1]) + float(m["inertia"][1]) * s]
		if m.has("hair"):
			out["hair"] = [String(m["hair"][0]), float(m["hair"][1]) * s]
		for f: Variant in m.get("flags", []):
			if not String(f) in (out["flags"] as Array):
				(out["flags"] as Array).append(String(f))
	var own: Variant = pose.get("motion")
	if own is Dictionary:
		for key: String in ["dir", "velocity", "gravity", "inertia", "hair", "flags"]:
			if (own as Dictionary).has(key):
				out[key] = own[key]
		out["inertia"] = [float(out["inertia"][0]), float(out["inertia"][1])]
		out["velocity"] = float(out["velocity"])
	out["inertia"] = [clampf(float(out["inertia"][0]), -2.0, 2.0), clampf(float(out["inertia"][1]), -2.0, 2.0)]
	return out


# A step as [[[idiom, strength], ...], mirror]: "land", "land:0.5", "recoil+footfall", "mid_walk~" (left and right swapped),
# ["land", 0.5], or {"idiom" or "idioms", "strength", "mirror"}.
static func parse_step(step: Variant) -> Array:
	if step is Dictionary:
		var d: Dictionary = step
		var ns: Array = d.get("idioms", [d.get("idiom", "")])
		var s := float(d.get("strength", 1.0))
		return [ns.map(func(n: Variant) -> Array: return [tag(n)[0], float(tag(n)[1]) * s]), bool(d.get("mirror", false))]
	if step is Array:
		return [[tag(step)], false]
	var txt := String(step).strip_edges()
	var mirror := txt.ends_with("~")
	txt = txt.rstrip("~")
	var parts: Array = []
	for p in txt.split("+"):
		var bits := p.split(":")
		parts.append([bits[0].strip_edges(), float(bits[1]) if bits.size() > 1 and bits[1] != "" else 1.0])
	return [parts, mirror]


# One idiom over a pose at strength s: toward, add, scale, set, in that order (mirror: its left and right limbs swapped).
static func apply(pose: Dictionary, name: String, s: float, st: Dictionary, mirror := false) -> Dictionary:
	var I: Dictionary = idioms().get(name, {})
	var out := pose.duplicate(true)
	var tw: Dictionary = I.get("toward", {})
	for key: String in tw:
		var k: String = MIRROR.get(key, key) if mirror else key
		var tg: Variant = tw[key]
		if k in LIMBS:
			var s0: Array = st.get(k, [0, 0])
			var v: Array = (out.get(k, s0) as Array).duplicate()
			for i in mini(mini(2, v.size()), (tg as Array).size()):
				v[i] = float(v[i]) + (float(s0[i]) + float(tg[i]) - float(v[i])) * s
			out[k] = v
		elif k == "head":
			var h: Array = out.get("head", [0, 0])
			out["head"] = [float(h[0]) + (float(tg[0]) - float(h[0])) * s, float(h[1]) + (float(tg[1]) - float(h[1])) * s]
		elif k in NUMS:
			var c := float(out.get(k, st.get(k, 0)))
			out[k] = c + (float(st.get(k, 0)) + float(tg) - c) * s
	var ad: Dictionary = I.get("add", {})
	for key: String in ad:
		var k: String = MIRROR.get(key, key) if mirror else key
		var dv: Variant = ad[key]
		if k in LIMBS:
			var v: Array = (out.get(k, st.get(k, [0, 0])) as Array).duplicate()
			for i in mini(mini(2, v.size()), (dv as Array).size()):
				v[i] = float(v[i]) + float(dv[i]) * s
			out[k] = v
		elif k == "head":
			var h: Array = out.get("head", [0, 0])
			out["head"] = [float(h[0]) + float(dv[0]) * s, float(h[1]) + float(dv[1]) * s]
		elif k in NUMS:
			out[k] = float(out.get(k, 0)) + float(dv) * s
	var sc: Dictionary = I.get("scale", {})
	for key: String in sc:
		var k: String = MIRROR.get(key, key) if mirror else key
		var g := 1.0 + (float(sc[key]) - 1.0) * s
		if k in LIMBS and out.has(k):
			var s0: Array = st.get(k, [0, 0])
			var v: Array = (out[k] as Array).duplicate()
			for i in mini(2, v.size()):
				v[i] = float(s0[i]) + (float(v[i]) - float(s0[i])) * g
			out[k] = v
		elif k == "head" and out.has("head"):
			out["head"] = [float(out["head"][0]) * g, float(out["head"][1]) * g]
		elif k in NUMS and out.has(k):
			out[k] = float(st.get(k, 0)) + (float(out[k]) - float(st.get(k, 0))) * g
	var se: Dictionary = I.get("set", {})
	for k: String in se:
		out[k] = se[k]
	return out


# An animation from a start pose and idiom steps (Util/folk_body.py build): each frame is the one before with its step's idioms over it,
# tagged with them (stage: their names), so its motion comes from its tags. The head moves in whole pixels, the torso turns -1, 0 or 1.
static func build(start: Dictionary, steps: Array, st: Dictionary) -> Array:
	var prev := {}
	for k: String in start:
		if not k in DROP:
			prev[k] = start[k]
	var out: Array = []
	for step: Variant in steps:
		var ps := parse_step(step)
		var p := prev
		var tags: Array = []
		var stage: PackedStringArray = []
		for part: Array in ps[0]:
			p = apply(p, String(part[0]), float(part[1]), st, bool(ps[1]))
			tags.append(part[0] if float(part[1]) == 1.0 else [part[0], float(part[1])])
			stage.append(String(part[0]))
		if p.has("head"):
			p["head"] = [UvFolk.rnd(float(p["head"][0])), UvFolk.rnd(float(p["head"][1]))]
		if p.has("turn"):
			p["turn"] = clampi(UvFolk.rnd(float(p["turn"])), -1, 1)
		prev = p
		var f := p.duplicate(true)
		f["tags"] = tags
		f["stage"] = "+".join(stage)
		out.append(f)
	return out


# A style's animations with folk.json routines added (those it lacks): each built from its `from` animation's first frame.
static func with_routines(A: Dictionary, style: String) -> Dictionary:
	var ro: Dictionary = R().get("routines", {})
	if ro.is_empty():
		return A
	var key := "%s|%d" % [style, hash(ro)]  # a routine edited (Bioforge) builds anew
	if not _routines.has(key):
		var st := UvFolk.stand(style)
		var own := UvFolk.anims(style)
		var made := {}
		for n: String in ro:
			var r: Dictionary = ro[n]
			var from: String = r.get("from", "idle")
			var start: Dictionary = UvFolk.full(style, own[from]["frames"][0]) if own.has(from) else st
			made[n] = {"fps": float(r.get("fps", 10)), "loop": bool(r.get("loop", false)), "frames": build(start, r.get("steps", []), st)}
		_routines[key] = made
	var out := A
	var mine: Dictionary = _routines[key]
	for n: String in mine:
		if not out.has(n):
			if out == A:
				out = A.duplicate()
			out[n] = mine[n]
	return out
