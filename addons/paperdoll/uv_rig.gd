class_name UvRig
extends RefCounted

# A UV figure on a rig other than the humanoid (docs/sprite-components.md section 13; Assets/rigs/<rig>.json): a body plan described in
# data. The base's pixels are texture coordinates as on the humanoid; anchors and seams were found from the drawing's letters (Util/rig.py
# bake); body types and a figure's parameters reshape it by the rig's derive ops (seams); the parts that ride its anchors (a head on the
# neck, a tail, horns on the head) are placed by their sidecar's joint, in the pose the frame names. Util/rig.py is the reference composer;
# Tests/uv_walk_test.gd holds the two pixel-equal. UvFigure hands a figure here when its base names a rig; the humanoid stays its own.

const DIR := "res://Assets/rigs/"
static var _rigs := {}
static var _bases := {}  # "<base>|<parameters>" -> [Image, sidecar]: each derived once


static func rig(name: String) -> Dictionary:
	if not _rigs.has(name):
		var r := UvFigure.json(DIR + name + ".json")
		var d := DIR + name + ".d/"  # overlays: <rig>.d/*.json merged in by name order (dicts merge, anything else replaces)
		if DirAccess.dir_exists_absolute(d):
			var fs := Array(DirAccess.get_files_at(d))
			fs.sort()
			for f: String in fs:
				if f.ends_with(".json"):
					merge(r, UvFigure.json(d + f))
		_rigs[name] = r
	return _rigs[name]


# src laid over dst in place: a dict key that is a dict in both merges, any other replaces. Util/rig.py merge().
static func merge(dst: Dictionary, src: Dictionary) -> Dictionary:
	for k: Variant in src:
		if src[k] is Dictionary and dst.get(k) is Dictionary:
			merge(dst[k], src[k])
		else:
			dst[k] = src[k]
	return dst


static func names() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	return out


# The rig a base was drawn on (its sidecar's `rig`; humanoid for the older bases).
static func of_base(base_path: String) -> String:
	if base_path == "":
		return "humanoid"
	return String(UvFigure.json(UvFigure.res(base_path).get_basename() + ".json").get("rig", "humanoid"))


static func of_fig(fig: Dictionary) -> String:
	return of_base(String(fig.get("base", ""))) if fig.get("base") else String(fig.get("rig", "humanoid"))


static func is_rig(fig: Dictionary) -> bool:
	return of_fig(fig) != "humanoid"


# The rig's body parameters for a body type with a figure's override added (all deltas), only those not 0.
static func params(name: String, body: StringName, override := {}) -> Dictionary:
	var P: Dictionary = (rig(name).get("bodies", {}) as Dictionary).get(String(body), {}).duplicate()
	for k: String in override:
		P[k] = int(P.get(k, 0)) + int(override[k])
	var out := {}
	for k: String in P:
		if int(P[k]) != 0:
			out[k] = int(P[k])
	return out


static func seam_axis(R: Dictionary, k: String) -> String:
	return "x" if (R.get("seams", {}) as Dictionary).get(k, {}).has("x") else "y"


# Util/rig.py derive_frame: pixels relative to the origin and the frame's anchors on parameters P, by the rig's derive ops.
static func derive_frame(px: Dictionary, fr: Dictionary, P: Dictionary, R: Dictionary) -> Array:
	var nf := fr.duplicate(true)
	var seams: Dictionary = nf.get("seams", {})
	for op: Dictionary in R.get("derive", []):
		var n := int(P.get(op["param"], 0))
		if n == 0 or not seams.has(op["at"]):
			continue
		var axis := String(op["axis"])
		var ix := 0 if axis == "x" else 1
		var at := int(seams[op["at"]])
		var away := int(op["away"])
		px = PartOps.seam(px, axis, at, n, away)
		for k: String in nf:
			if k in ["name", "seams", "poses"] or not nf[k] is Array:
				continue
			var a: Array = nf[k]
			if (int(a[ix]) - at) * away >= 0:
				a[ix] = int(a[ix]) + away * n
		var keys := seams.keys()
		keys.sort()
		for k: String in keys:
			if seam_axis(R, k) == axis and (int(seams[k]) - at) * away >= 0:
				seams[k] = int(seams[k]) + away * n
	return [px, nf]


# A rig base on a body type and a figure's parameters: [Image, sidecar]. As drawn when they change nothing; cached.
static func derived(base_path: String, body: StringName, override := {}) -> Array:
	var side := UvFigure.json(UvFigure.res(base_path).get_basename() + ".json")
	var name := String(side.get("rig", "humanoid"))
	var P := params(name, body, override)
	var key := base_path + "|" + JSON.stringify(P, "", true)
	if _bases.has(key):
		return _bases[key]
	var img: Image = (load(UvFigure.res(base_path)) as Texture2D).get_image()
	img.convert(Image.FORMAT_RGBA8)
	if P.is_empty():
		_bases[key] = [img, side]
		return _bases[key]
	var cell := int(side["cell"])
	var o := PartData.v2(side["origin"])
	var R := rig(name)
	var out := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	var frames: Array = []
	for f in (side["frames"] as Array).size():
		var px := {}
		for y in cell:
			for x in cell:
				var c := img.get_pixel(f * cell + x, y)
				if c.a8 != 0:
					px[Vector2i(x, y) - o] = c
		var r := derive_frame(px, side["frames"][f], P, R)
		for k: Vector2i in r[0]:
			var p: Vector2i = k + o
			if p.x >= 0 and p.y >= 0 and p.x < cell and p.y < cell:
				out.set_pixel(f * cell + p.x, p.y, r[0][k])
		frames.append(r[1])
	var s := side.duplicate()
	s["frames"] = frames
	s["body"] = String(body)
	_bases[key] = [out, s]
	return _bases[key]


# A part's drawing for a pose: <stem>-<pose>-ai.png beside it (or <stem>-<pose>.png), else the rest one (Util/rig.py pose_png).
static func pose_path(path: String, pose: String) -> String:
	if pose == "" or pose == "rest":
		return path
	var stem := path.get_basename()
	var want := (stem.trim_suffix("-ai") + "-%s-ai.png" % pose) if stem.ends_with("-ai") else stem + "-%s.png" % pose
	return want if ResourceLoader.exists(UvFigure.res(want)) else path


# What every frame of a rig figure shares: the chosen ramps, its textures dressed once, and its riding parts' poses (dressed as frames ask).
static func prepare(fig: Dictionary) -> Dictionary:
	var chosen := {}
	for m: String in fig.get("ramps", {}):
		chosen[m] = PartData.ramp(m, fig["ramps"][m])
	var texs: Array = []
	for t: String in fig.get("textures", []):
		texs.append(PartOps.image(UvFigure.dressed(t, chosen), (load(UvFigure.res(t)) as Texture2D).get_size()))
	return {"rig": of_fig(fig), "chosen": chosen, "texs": texs, "layers": {}}


# A riding part's pose, dressed: {px, info} (info: its sidecar, with joint and points).
static func _layer(ctx: Dictionary, path: String, pose: String) -> Dictionary:
	var p := pose_path(path, pose)
	var cache: Dictionary = ctx["layers"]
	if not cache.has(p):
		cache[p] = {"px": UvFigure.dressed(p, ctx["chosen"]), "info": UvFigure.part(p).info()}
	return cache[p]


# One frame f of a rig base ([Image, sidecar], derived()), dressed. `sub` moves it (the rig's animations): dx, dy the whole figure; head
# [dx, dy] the head and what rides it; poses {slot: pose} over the frame's own. `pad` widens the image by that many columns each side.
static func frame(fig: Dictionary, ctx: Dictionary, b: Array, f: int, sub := {}, pad := 0) -> Image:
	var R := rig(String(ctx["rig"]))
	var side: Dictionary = b[1]
	var cell := int(side["cell"])
	var origin := PartData.v2(side["origin"])
	var o := origin + Vector2i(int(sub.get("dx", 0)) + pad, int(sub.get("dy", 0)))
	var fr: Dictionary = side["frames"][f]
	var img := Image.create_empty(cell + 2 * pad, cell, false, Image.FORMAT_RGBA8)
	var hd := PartData.v2(sub.get("head", [0, 0]))
	var poses: Dictionary = (fr.get("poses", {}) as Dictionary).duplicate()
	poses.merge(sub.get("poses", {}), true)
	var placed := {}  # slot -> [top-left, sidecar, pose]: what parts riding it are placed by
	var ridden: Array = []
	var anchored: Dictionary = R.get("anchored", {})
	for slot: String in anchored:
		if fig.get(slot):
			ridden.append(slot)
	for slot: String in ridden:
		if anchored[slot].get("under", false):
			_place(img, fig, ctx, anchored[slot], slot, fr, o, hd, poses, placed)
	var body := PartOps.uv_lookup(b[0], Rect2i(f * cell, 0, cell, cell), ctx["texs"])
	UvFigure.put(img, body["px"], o - origin)
	for slot: String in ridden:
		if not anchored[slot].get("under", false):
			_place(img, fig, ctx, anchored[slot], slot, fr, o, hd, poses, placed)
	return img


static func _place(img: Image, fig: Dictionary, ctx: Dictionary, rule: Dictionary, slot: String, fr: Dictionary, o: Vector2i, hd: Vector2i,
		poses: Dictionary, placed: Dictionary) -> void:
	var at: Vector2i
	var pose: String
	var l: Dictionary
	var host := String(rule.get("on", ""))
	if host != "":
		if not placed.has(host):
			return
		var h: Array = placed[host]
		var pt: Variant = (h[1] as Dictionary).get("points", {}).get(String(rule.get("point", "")))
		if pt == null:
			return
		pose = String(h[2])
		l = _layer(ctx, String(fig[slot]), pose)
		var tl: Vector2i = h[0]
		at = tl + PartData.v2(pt) - PartData.v2(l["info"].get("joint", [0, 0]))
	else:
		var a: Variant = fr.get(String(rule.get("anchor", "")))
		if a == null:
			return
		pose = String(poses.get(slot, "rest"))
		l = _layer(ctx, String(fig[slot]), pose)
		var d := hd if slot == "head" else Vector2i.ZERO
		at = o + PartData.v2(a) + d - PartData.v2(l["info"].get("joint", [0, 0]))
	placed[slot] = [at, l["info"], pose]
	UvFigure.put(img, l["px"], at)


# Every frame of a rig figure's base, dressed (UvFigure.compose; Util/rig.py compose).
static func compose(fig: Dictionary) -> Array[Image]:
	var ctx := prepare(fig)
	var b := derived(String(fig["base"]), StringName(fig.get("body", "medium")), fig.get("params", {}))
	var out: Array[Image] = []
	for f in (b[1]["frames"] as Array).size():
		out.append(frame(fig, ctx, b, f))
	return out


# An animation of the rig by name, following `like`; empty if there is none.
static func animation(R: Dictionary, name: String) -> Dictionary:
	var a: Dictionary = (R.get("animations", {}) as Dictionary).get(name, {})
	if a.has("like"):
		return animation(R, String(a["like"]))
	return a


# Every animation a rig figure plays, as {name: {fps, loop, frames}} (UvDoll.tables for a humanoid): the rig's own by name, then each unit
# state's animation (anims.json unit_states) it has, then plays (attacking, heavy, agile: its attack families), then default (idle's first
# frame, still). Data only.
static func tables(name: String) -> Dictionary:
	var R := rig(name)
	var out := {}
	for t: String in R.get("animations", {}):
		if not t.begins_with("_"):
			var a := animation(R, t)
			if not a.is_empty():
				out[t] = a
	var states := PartData.unit_states()
	for s: String in states:
		if not out.has(s):
			var a := animation(R, String(states[s].get("animation", "idle")))
			if not a.is_empty():
				out[s] = a
	var plays: Dictionary = R.get("plays", {})
	for k: String in plays:
		var a := animation(R, String(plays[k]))
		if not a.is_empty():
			var c := a.duplicate()
			c["loop"] = false
			out[k] = c
	var idle := animation(R, String(states.get("default", {}).get("animation", "idle")))
	if not idle.is_empty():
		var fr: Array = idle["frames"]
		out["default"] = {"fps": idle.get("fps", 5), "loop": false, "frames": [fr[mini(int(states["default"].get("frame", 0)), fr.size() - 1)]]}
	return out


# A UvDoll's frames for a rig figure (UvDoll.frames hands it here): every animation of tables(), each unique sub-frame composed once.
static func frames(fig: Dictionary, body: StringName, pad: int) -> SpriteFrames:
	var name := of_fig(fig)
	var R := rig(name)
	var bases: Dictionary = R.get("bases", {})
	var ctx := prepare(fig)
	var all := tables(name)
	var tex := {}
	var f := SpriteFrames.new()
	for n: String in all:
		var a: Dictionary = all[n]
		if n != "default":
			f.add_animation(n)
		f.set_animation_speed(n, float(a.get("fps", 5.0)))
		f.set_animation_loop(n, bool(a.get("loop", true)) and n != "default")
		for sub: Dictionary in a["frames"]:
			var key := JSON.stringify(sub, "", true)
			if not tex.has(key):
				var b := derived(String(bases.get(sub.get("base", "stand"), fig["base"])), body, fig.get("params", {}))
				tex[key] = ImageTexture.create_from_image(frame(fig, ctx, b, UvDoll.frame_index(b, sub.get("f", 0)), sub, pad))
				UvDoll.composed += 1
			f.add_frame(n, tex[key])
	return f


# The texels (u, v) a piece in a slot may paint: its letters' texels in the rig's rest layout (all of them for "*").
static func slot_texels(name: String, slot: String) -> Dictionary:
	var R := rig(name)
	var s: Variant = (R.get("slots", {}) as Dictionary).get(slot)
	var out := {}
	if s == null:
		return out
	var keep := String(s["letters"])
	var rest: Array = R.get("rest", [])
	for v in rest.size():
		var row := String(rest[v])
		for u in row.length():
			if row[u] != "." and (keep == "*" or keep.contains(row[u])):
				out[Vector2i(u, v)] = true
	return out
