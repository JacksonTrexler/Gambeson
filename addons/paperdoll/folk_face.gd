class_name UvFolkFace
extends RefCounted

# Faces on folk heads (docs/folk/face.md): face accessories (a nose and a mouth) drawn as shading on the head's own skin, a pixel or two
# each, a tone down from the skin under them, and the eye layer placed on the face with its lids softened into shading. Kinds are data
# (Assets/rigs/folk.d/40-face.json "face": noses, mouths); a figure's "nose" and "mouth" pick them, a head sidecar's (or the overlay's
# "heads") "nose" / "mouth" {"at", "kind", "state"} place them. A harvested face's old eye pixels (ghosts) are painted with the skin
# beside them so a moved eye leaves no trace. Util/folk_face.py is the same, pixel for pixel.

# Assets/rigs/tables/folk.json (FolkTables), shared with Util/folk_face.py: DEPTH and LIFT are fallbacks for 40-face.json's depth and lift
static var DEPTH: Dictionary = FolkTables.int_keys("face.depth")
static var LIFT: int = FolkTables.at("face.lift")
static var STATES: Array = FolkTables.strings("face.mouths")


static func conf() -> Dictionary:
	return UvFolk.R().get("face", {})


# c darkened by depth 1 or 2 (channels x depth / 256), kept (0), or lifted toward white (-1). table: a feature's own depths (nose_depth,
# mouth_depth: the nose varies little and stays faint, the mouth from faint to a scream's 3), else depth.
static func shaded(c: Color, depth: int, table := "") -> Color:
	var C := conf()
	if table != "" and depth > 0 and C.has(table):
		var tb: Dictionary = C[table]
		var kk := int(tb.get(str(depth), tb.get(str(tb.size()), 188)))
		return Color8(c.r8 * kk / 256, c.g8 * kk / 256, c.b8 * kk / 256, c.a8)
	if depth == 0:
		return Color8(c.r8, c.g8, c.b8, c.a8)
	if depth < 0:
		var l := int(C.get("lift", LIFT))
		return Color8(c.r8 + (255 - c.r8) * l / 256, c.g8 + (255 - c.g8) * l / 256, c.b8 + (255 - c.b8) * l / 256, c.a8)
	var dp: Dictionary = C.get("depth", {})
	var k: int = int(dp.get(str(depth), dp.get("2", DEPTH[2]))) if not dp.is_empty() else int(DEPTH.get(depth, DEPTH[2]))
	return Color8(c.r8 * k / 256, c.g8 * k / 256, c.b8 * k / 256, c.a8)


static func luma(c: Color) -> int:
	return (c.r8 * 299 + c.g8 * 587 + c.b8 * 114) / 1000


static func _near(c: Color, tones: Array, tol: int) -> int:
	for i in tones.size():
		var t: Color = tones[i]
		if maxi(maxi(absi(c.r8 - t.r8), absi(c.g8 - t.g8)), absi(c.b8 - t.b8)) <= tol:
			return i
	return -1


static func _tones(p: SpritePart) -> Array:
	return (p.materials().get("skin", []) as Array).filter(func(t: Variant) -> bool: return t != null)


static func _same(a: Variant, b: Variant) -> bool:
	return a != null and b != null and (a as Color).to_rgba32() == (b as Color).to_rgba32()


# The head drawing's skin pixels: raw colours within tolerance of its declared skin tones.
static func skin_mask(path: String) -> Dictionary:
	var p := UvFigure.part(path)
	var tones := _tones(p)
	var tol := int(p.info().get("tolerance", PartData.table("spec").get("tolerance", 1)))
	var out := {}
	var raw := PartOps.pixels(p.image())
	for k: Vector2i in raw:
		if _near(raw[k], tones, tol) >= 0:
			out[k] = true
	return out


# {place: the place whose colour covers it}: a head drawing's own eye pixels under the eye layer (the eye's columns, from the row above
# to the row below): pixels in its "eye" tones, and on a harvested face (sidecar eye_at) pixels darker than its skin by the "ghost" luma
# (in the row above, only between light skin), each painted with the skin beside it (toward the other eye, then away, above, below).
static func ghosts(path: String, mask: Dictionary, eye_at: Vector2i) -> Dictionary:
	var p := UvFigure.part(path)
	var side := p.info()
	var skins := _tones(p)
	var eyes_c: Array = (p.materials().get("eye", []) as Array).filter(func(t: Variant) -> bool: return t != null)
	if skins.is_empty():
		return {}
	var px := PartOps.pixels(p.image())
	var e := PartData.v2(side["eye_at"]) if side.get("eye_at") else eye_at
	var gap := int(side.get("eye_gap", 3))
	var tol := int(side.get("tolerance", PartData.table("spec").get("tolerance", 1)))
	var base: Color = Color(String(side["skin"])) if side.get("skin") else skins[0]
	if not side.get("skin"):
		for t: Color in skins:
			if luma(t) > luma(base):
				base = t
	var lim := luma(base) - int(conf().get("ghost", 28))
	var found := {}
	for x: int in [e.x, e.x + gap]:
		for y: int in [e.y - 1, e.y, e.y + 1]:
			var k := Vector2i(x, y)
			if not px.has(k):
				continue
			if _near(px[k], eyes_c, tol) >= 0:  # a drawn eye
				found[k] = true
			elif side.get("eye_at") and luma(px[k]) <= lim and px.has(k + Vector2i.UP):
				var fine := y >= e.y
				if not fine:  # in the row above, only between light skin
					fine = true
					for q: Vector2i in [k + Vector2i.LEFT, k + Vector2i.RIGHT]:
						if not (mask.has(q) and luma(px[q]) > lim):
							fine = false
				if fine:
					found[k] = true
	var keys: Array = found.keys()
	keys.sort()
	var out := {}
	for k: Vector2i in keys:
		var inward := 1 if k.x == e.x else -1
		var first: Variant = null
		var light: Variant = null
		for q: Vector2i in [k + Vector2i(inward, 0), k - Vector2i(inward, 0), k + Vector2i.UP, k + Vector2i.DOWN]:
			if mask.has(q) and not found.has(q):
				if first == null:
					first = q
				if light == null and luma(px[q]) > lim:  # light skin first: an outline beside it is no cover
					light = q
		if light != null or first != null:
			out[k] = light if light != null else first
	return out


# ctx["face"]: where the nose and mouth sit on the head, what kinds they are, its skin and its old eye pixels ({}: no head, or no skin).
static func prepare(fig: Dictionary, ctx: Dictionary) -> void:
	ctx["face"] = {}
	if (ctx["head"] as Dictionary).is_empty() or not fig.get("head"):
		return
	var mask := skin_mask(fig["head"])
	if mask.is_empty():
		return
	var C := conf()
	var side := UvFigure.part(fig["head"]).info()
	var over: Dictionary = (C.get("heads", {}) as Dictionary).get(String(fig["head"]).get_file().get_basename(), {})
	var nose: Dictionary = (over.get("nose", {}) as Dictionary).duplicate() if over.get("nose") is Dictionary else {}
	var mouth: Dictionary = (over.get("mouth", {}) as Dictionary).duplicate() if over.get("mouth") is Dictionary else {}
	if side.get("nose") is Dictionary:
		nose.merge(side["nose"], true)
	if side.get("mouth") is Dictionary:
		mouth.merge(side["mouth"], true)
	var e: Vector2i = ctx["eye_at"]
	var nx := e.x + (int(ctx["gap"]) + 1) / 2
	var covered := {}
	if ctx.get("hair_parts"):  # the hair's core (it holds still) in the head's own coordinates: no eye goes under it
		var s: Vector2i = (ctx["hair_at"] as Vector2i) - (ctx["head_at"] as Vector2i)
		for k: Vector2i in ctx["hair_parts"][0]:
			covered[k + s] = true
	ctx["face"] = {"mask": mask, "px": ctx["head"], "ghost": ghosts(fig["head"], mask, e), "covered": covered, "lids": {},
		"nose_at": PartData.v2(nose.get("at", [nx, e.y + 1])), "mouth_at": PartData.v2(mouth.get("at", [nx - 1, e.y + 2])),
		"nose": String(fig["nose"]) if fig.get("nose") else String(nose.get("kind", C.get("nose", "button"))),
		"mouth": String(fig["mouth"]) if fig.get("mouth") else String(mouth.get("kind", C.get("mouth", "line"))),
		"state": String(mouth.get("state", C.get("state", "closed")))}


# The skin colour at a place of the head drawing: its own, an old eye pixel's cover, or null (not skin).
static func skin_at(f: Dictionary, k: Vector2i) -> Variant:
	if (f["ghost"] as Dictionary).has(k):
		return f["px"][f["ghost"][k]]
	if (f["mask"] as Dictionary).has(k):
		return f["px"][k]
	return null


# [{place: depth} of the nose's and the mouth's marks for this pose, {the mouth's places}].
static func marks(f: Dictionary, pose: Dictionary) -> Array:
	var C := conf()
	var ns: Dictionary = C.get("noses", {})
	var ms: Dictionary = C.get("mouths", {})
	var state := String(pose["mouth"]) if pose.get("mouth") else String(f["state"])
	var kind: Dictionary = ns.get(f["nose"], ns.get("button", {}))
	var nstate := String(pose["nose"]) if pose.get("nose") else ("wrinkle" if state in kind.get("lively", []) else "rest")
	var mk: Dictionary = ms.get(f["mouth"], ms.get("line", {}))
	var sh := signi(clampi(int(pose.get("turn", 0)), -2, 2))  # turned: the face's features 1 px that way, as the eyes go
	var depth := {}
	var mouth := {}
	for pair: Array in [[f["nose_at"], kind.get(nstate, kind.get("rest", [])), false], [f["mouth_at"], [] if state == "none" else mk.get(state, mk.get("closed", [])), true]]:
		for m: Array in pair[1]:
			var k: Vector2i = (pair[0] as Vector2i) + Vector2i(int(m[0]) + sh, int(m[1]))
			depth[k] = maxi(int(depth.get(k, -9)), int(m[2]))
			if pair[2]:
				mouth[k] = true
	return [depth, mouth]


# The face's pixels {Vector2i: Color} in the head drawing's own coordinates, for this pose: old eye pixels painted over, then the nose
# and mouth. head_px: the head as drawn this frame (jostled hair): a spot whose pixel moved keeps it.
static func pixels(ctx: Dictionary, pose: Dictionary, head_px: Dictionary) -> Dictionary:
	var f: Dictionary = ctx.get("face", {})
	if f.is_empty():
		return {}
	var px: Dictionary = f["px"]
	var out := {}
	for k: Vector2i in f["ghost"]:
		if _same(head_px.get(k), px[k]):
			out[k] = px[f["ghost"][k]]
	var mm := marks(f, pose)
	var depth: Dictionary = mm[0]
	for k: Vector2i in depth:
		var c: Variant = skin_at(f, k)
		if c == null or not _same(head_px.get(k), px.get(k)):
			continue
		if (mm[1] as Dictionary).has(k) and not (px.has(k + Vector2i.LEFT) and px.has(k + Vector2i.RIGHT)):
			continue  # a mouth stays off the cheeks' outline
		out[k] = shaded(c, int(depth[k]), "mouth_depth" if (mm[1] as Dictionary).has(k) else "nose_depth")
	return out


# {Vector2i in the eye set: depth} for its lid pixels (one of the set's skin tones): soften[tone index].
static func lid_depths(ctx: Dictionary, which: String) -> Dictionary:
	var f: Dictionary = ctx["face"]
	if (f["lids"] as Dictionary).has(which):
		return f["lids"][which]
	var p := UvFigure.part(UvFigure.UV + "eyes/eyes-%s-ai.png" % which)
	var tones := _tones(p)
	var tol := int(p.info().get("tolerance", PartData.table("spec").get("tolerance", 1)))
	var soft: Dictionary = (conf().get("eyes", {}) as Dictionary).get("soften", {})
	var raw := PartOps.pixels(p.image())
	var out := {}
	for k: Vector2i in raw:
		var i := _near(raw[k], tones, tol)
		if i >= 0 and soft.has(str(i)):
			out[k] = int(soft[str(i)])
	f["lids"][which] = out
	return out


# An eye set's height in rows, read once (per cut it read the texture back: slow on a GPU, and null on the dummy renderer after a while).
static var _rows := {}
static func _set_rows(which: String) -> int:
	if not _rows.has(which):
		var img := UvFigure.part(UvFigure.UV + "eyes/eyes-%s-ai.png" % which).image()
		_rows[which] = img.get_height() if img else 2
	return _rows[which]


# The eye layer {Vector2i: Color} from the eyes' spot (eye_at): the set's two eyes, the right one moved to the head's own gap, both by
# the gaze, and 1 px the way the head is turned (at 2 the far eye is round the head). hp: the head as drawn this frame.
static func eyes(ctx: Dictionary, which: String, pose: Dictionary, turn: int, hp: Dictionary) -> Dictionary:
	var made: Dictionary = FolkFaces.eye_set(ctx, which, pose) if not (ctx.get("face", {}) as Dictionary).is_empty() else {}  # eyes from parameters (lid, squint: folk_faces.gd)
	var e: Dictionary = made["e"] if not made.is_empty() else UvFolk._eyes(ctx, which)
	var g := UvFolk._gaze(pose)
	var ea: Vector2i = ctx["eye_at"]
	var gap := int(ctx["gap"])
	var f: Dictionary = ctx.get("face", {})
	var sh := signi(turn)
	if f.is_empty():  # no face to keep them on: as they ever were
		var moved := {}
		for s: int in [sh, 0]:  # turned: the eyes 1 px that way, or where they are if that leaves the face
			for k: Vector2i in e:
				if absi(turn) == 2 and (k.x >= 2) == (turn > 0):
					continue  # turned far: the eye on that side is round the head, out of sight
				var q: Vector2i = k + Vector2i((gap - 3 if k.x >= 2 else 0) + s, 0) + (g[1] if k.x >= 2 else g[0])
				if hp.has(q + ea):  # an eye stays on its face
					moved[q] = e[k]
			if not moved.is_empty():
				break
		return moved
	var lid: Dictionary = made["lid"] if not made.is_empty() else lid_depths(ctx, which)
	var eh := 2 if not made.is_empty() else _set_rows(which)  # the set's own rows
	var rows: Array = (conf().get("eyes", {}) as Dictionary).get("rows", [-1, 1])
	var lo := int(rows[0])
	var hi := int(rows[1])
	var tries: Array = []  # [turn shift, keep the gaze's x, keep its y]: the gaze whole, then less of it, then at rest
	for s: int in ([sh, 0] if sh != 0 else [0]):
		tries.append([s, true, true])
		tries.append([s, true, false])
		tries.append([s, false, true])
	tries.append(null)
	var px: Dictionary = f["px"]
	var covered: Dictionary = f["covered"]
	for t: Variant in tries:
		var placed := {}
		var fine := true
		for k: Vector2i in e:
			if absi(turn) == 2 and (k.x >= 2) == (turn > 0):
				continue
			var gg: Vector2i = g[1] if k.x >= 2 else g[0]
			var o := Vector2i.ZERO if t == null else Vector2i((gg.x if t[1] else 0) + int(t[0]), gg.y if t[2] else 0)
			var q: Vector2i = k + Vector2i(gap - 3 if k.x >= 2 else 0, 0) + o
			if not made.is_empty() and (lid.has(k) or made["still_y"]):  # a made lid stays on the face while the eye looks: only the turn moves it
				q = Vector2i(q.x, k.y) if not lid.has(k) else k + Vector2i(gap - 3 if k.x >= 2 else 0, 0) + Vector2i(0 if t == null else int(t[0]), 0)
			if q.y < lo or q.y > hi:
				continue  # past its own rows: under the brow, or a lowered lid
			var P := q + ea
			if lid.has(k) and int(lid[k]) == FolkFaces.UNDER:  # an eye half under its lid: its colour mixed with the lid's dark edge
				var under: Variant = skin_at(f, P)
				if under != null and _same(hp.get(P), px.get(P)) and not covered.has(P):
					placed[q] = FolkFaces.mix(e[k], shaded(under, 2), 128)
				continue
			if lid.has(k) and not made.is_empty() and (made["alt"] as Dictionary).has(k) and skin_at(f, P) == null:
				P += (made["alt"][k] as Vector2i) - k  # a lash line off the face's edge runs the other way
				q += (made["alt"][k] as Vector2i) - k
			if lid.has(k):  # a lid or crease: shading of the skin under it
				var base: Variant = skin_at(f, P)
				if base != null and _same(hp.get(P), px.get(P)) and not covered.has(P):
					placed[q] = shaded(base, int(lid[k]))
				continue
			if not hp.has(P) or covered.has(P):
				if q.y >= 0 and q.y < eh:
					fine = false  # an eye stays on its face, out from under the hair: try nearer rest
					break
				continue  # glancing up or down past the face or under the hair: that pixel hides
			placed[q] = e[k]
		if fine and not placed.is_empty():
			return placed
	return {}


# The face's kinds and a pose's mouth states, for the editor's pickers.
static func mouths() -> PackedStringArray:
	return PackedStringArray(STATES)


static func mouth_kinds() -> PackedStringArray:
	var a: Array = (conf().get("mouths", {}) as Dictionary).keys()
	a.sort()
	return PackedStringArray(a)


static func noses() -> PackedStringArray:
	var a: Array = (conf().get("noses", {}) as Dictionary).keys()
	a.sort()
	return PackedStringArray(a)
