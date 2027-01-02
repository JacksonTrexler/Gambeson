class_name FolkFaceKit
extends RefCounted

# The anchored face (docs/folk/face.md "The face kit", facing.md; Jackson, 2026-12-27: "face is mostly blank skin color with face shape
# shading / contours, configurable anchor points for eye distance, mouth nose ear position / players / agents can pick interchangeable
# options for eyes, nose, ears, facial accessories etc. / these components are anchored to their corresponding facial positions: if face
# is turned they will appear closer or further from one another. the face handles the anchor point shift / translation when it rotates
# and transforms. / eyes should probably have consistent width and height except at extremes: if anchor is out of view when face turns,
# eye is no longer visible after all. / the child components need to transform / expand or contract along with the face to avoid
# dissonance. / mouth nose ears, base hair should be fully coupled to face movement, rotate with it near seamlessly"; earlier: "keep eyes
# two pixels high for the most part", "keep nose / mouth components subtle, too opaque and it'll be uncanny").
#
# A head the kit draws (a figure's "face", or a head drawing on face_kit.auto_heads) is a skin surface made for each facing from its
# shape (Assets/rigs/folk.d/81-face-kit.json face_kit.shapes: per row the half width across and the depths to the face's front and the
# skull's back): the silhouette is that solid turned by the facing's yaw, each pixel lit by its surface's normal against a fixed world
# light (never mirrored with a left facing), in the head drawing's own skin tones, plus a few contours (the nose's bridge, the jaw). Its
# anchors (eyes, brows, nose, mouth, cheeks, ears) sit on the face in 3D and are projected by the same yaw: near ones spread, far ones
# compress, one turned away hides, and an anchor's local scale (how square-on its patch of face is) narrows an eye only at the extremes.
# The face owns the translation: each component (eyes in several shapes, brows, the nose and mouth kinds, ears, accessories, jewelry)
# draws only at its anchor. The rest of the head (lids and emotes, bags, dirt, blood, the hair's and a hat's column remaps) reads the view
# as it reads FolkFacing.view's.
#
# Runtime only (the live tree, FolkFacing.enabled). FolkFaceKit.enabled off: the head drawing as before.

static var enabled := true
const ROW_EYE := 3


static func conf() -> Dictionary:
	return UvFolk.R().get("face_kit", {})


# Whether the kit draws this figure's head: its "face" (unless {"off": true}), else a head drawing on auto_heads.
static func on(fig: Dictionary, ctx: Dictionary) -> bool:
	if not enabled or (ctx.get("head", {}) as Dictionary).is_empty() or (ctx.get("face", {}) as Dictionary).is_empty():
		return false
	var own: Variant = fig.get("face")
	if own is Dictionary:
		return not bool((own as Dictionary).get("off", false))
	if not fig.get("head"):
		return false
	return (conf().get("auto_heads", []) as Array).has(String(fig["head"]).get_file().get_basename())


# The figure's face: the defaults with its own "face" over them, numbers clamped to their ranges, unknown names their defaults.
static func spec(fig: Dictionary) -> Dictionary:
	var C := conf()
	var s: Dictionary = (C.get("defaults", {}) as Dictionary).duplicate(true)
	var own: Variant = fig.get("face")
	if own is Dictionary:
		s.merge((own as Dictionary).duplicate(true), true)
	var R: Dictionary = C.get("ranges", {})
	for k: String in R:
		s[k] = clampi(int(s.get(k, 0)), int(R[k][0]), int(R[k][1]))
	if not (C.get("shapes", {}) as Dictionary).has(String(s.get("shape", ""))):
		s["shape"] = "oval"
	if not _eye_shapes().has(String(s.get("eyes", ""))):
		s["eyes"] = "round"
	if not (C.get("brows", {}) as Dictionary).has(String(s.get("brows", ""))):
		s["brows"] = "none"
	if not (s.get("accessories") is Array):
		s["accessories"] = []
	if not (s.get("jewelry") is Dictionary):
		s["jewelry"] = {}
	return s


static func _eye_shapes() -> Dictionary:
	var out := {}
	var E: Dictionary = conf().get("eyes", {})
	for k: String in E:
		if E[k] is Dictionary:
			out[k] = E[k]
	return out


# Pickers' lists (sorted names).
static func names(group: String) -> PackedStringArray:
	var src: Dictionary = _eye_shapes() if group == "eyes" else (conf().get(group, {}) as Dictionary)
	var a: Array = []
	for k: String in src:
		if src[k] is Dictionary:
			a.append(k)
	a.sort()
	return PackedStringArray(a)


static func title(group: String, name: String) -> String:
	var src: Dictionary = _eye_shapes() if group == "eyes" else (conf().get(group, {}) as Dictionary)
	var d: Variant = src.get(name)
	return String((d as Dictionary).get("title", name)) if d is Dictionary else name


# ---- the solid and its projection ----

# sin and cos of facing af's yaw, on a 1e-6 grid (libm may differ in the last bit between machines: UvFolk.rnd's note).
static func trig(af: int) -> Vector2:
	var yaw: Array = conf().get("yaw", [0, 15, 28, 50, 90])
	var a := deg_to_rad(float(yaw[clampi(af, 0, yaw.size() - 1)]))
	return Vector2(snappedf(sin(a), 1e-6), snappedf(cos(a), 1e-6))


# Round half away from the axis: a front view's left and right are mirror images.
static func rnd(v: float) -> int:
	return signi(int(signf(v))) * int(floor(absf(v) + 0.5))


# Toward the axis (the nose and mouth: a hair's turn moves them only once it is a whole pixel).
static func trunc_(v: float) -> int:
	return signi(int(signf(v))) * int(floor(absf(v) + 1e-6))


# The shape's rows [a, cf, cb] keyed by head row (the eye row at ey).
static func rows_of(shape: String, ey: int) -> Dictionary:
	var S: Dictionary = (conf().get("shapes", {}) as Dictionary).get(shape, {})
	var rs: Array = S.get("rows", [])
	var er := int(conf().get("shape_eye_row", ROW_EYE))
	var out := {}
	for i in rs.size():
		out[ey + i - er] = [float(rs[i][0]), float(rs[i][1]), float(rs[i][2])]
	return out


# A row's screen extent [left, right] (relative to the head's axis) at yaw (s, c): the row's half-ellipses (front cf, back cb) turned.
static func span(r: Array, t: Vector2) -> Vector2:
	var a: float = r[0]
	var cf: float = r[1]
	var cb: float = r[2]
	return Vector2(-sqrt(a * a * t.y * t.y + cb * cb * t.x * t.x), sqrt(a * a * t.y * t.y + cf * cf * t.x * t.x))


# The surface's depth to the front at x across a row (0 off the row).
static func front_z(r: Array, x: float) -> float:
	var a: float = r[0]
	var u := clampf(x / a, -1.0, 1.0)
	return float(r[1]) * sqrt(1.0 - u * u)


# A point on the face (x across, z toward the front) on screen at yaw t: [screen x, depth toward the viewer].
static func project(x: float, z: float, t: Vector2) -> Vector2:
	return Vector2(x * t.y + z * t.x, -x * t.x + z * t.y)


# How square-on to the viewer a point x across a row is (1 facing it, 0 edge-on, < 0 turned away): cos of its angle on the head plus
# the yaw.
static func facing_of(r: Array, x: float, t: Vector2) -> float:
	var a: float = r[0]
	var u := clampf(x / a, -1.0, 1.0)
	var su := u
	var cu := sqrt(1.0 - u * u)
	return cu * t.y - su * t.x


# ---- the face for a facing ----

# The head's skin tones from its drawing (as the figure's ramps recoloured it): [deep, shade, base, light].
static func tones(ctx: Dictionary) -> Array:
	if ctx.has("_kit_tones"):
		return ctx["_kit_tones"]
	var F: Dictionary = ctx["face"]
	var head: Dictionary = ctx["head"]
	var base := FolkFacing._base_skin(F, head)
	var lb := UvFolkFace.luma(base)
	var seen := {}
	var keys: Array = (F["mask"] as Dictionary).keys()
	keys.sort()
	for k: Vector2i in keys:
		if head.has(k):
			var c: Color = head[k]
			seen[c.to_rgba32()] = c
	var light: Variant = null
	var shade: Variant = null
	var ks: Array = seen.keys()
	ks.sort()
	for key: int in ks:  # the nearest lighter tone and the nearest darker one (not an eye's near-black)
		var c: Color = seen[key]
		var l := UvFolkFace.luma(c)
		if l > lb and (light == null or l < UvFolkFace.luma(light)):
			light = c
		if l < lb and l * 10 >= lb * 7 and (shade == null or l > UvFolkFace.luma(shade)):
			shade = c
	if light == null:
		light = UvFolkFace.shaded(base, -1)
	if shade == null:
		shade = UvFolkFace.shaded(base, 1)
	var out: Array = [UvFolkFace.shaded(shade, 1), shade, base, light]
	ctx["_kit_tones"] = out
	return out


# The view of the head for facing af (0..4) as FolkFacing.view gives it (head, masks, face, eye_at, gap, near_x, far_x, far_mode, knots,
# lo, hi, m), drawn by the kit; flip: lit for the mirror (a left facing is drawn as its right one and mirrored whole, so its light comes
# from the other side here and lands where the world's light is). V["kit"]: the projected anchors.
static func view(fig: Dictionary, ctx: Dictionary, af: int, flip: bool) -> Dictionary:
	if not ctx.has("_kit"):
		ctx["_kit"] = {}
	var cache: Dictionary = ctx["_kit"]
	var key := af * 2 + (1 if flip else 0)
	if cache.has(key):
		return cache[key]
	var V := ctx.duplicate()
	V.erase("_kit")
	V.erase("_facing")
	var S := spec(fig)
	var A: Dictionary = conf().get("anchor", {})
	var m := -(ctx["head_at"] as Vector2i).x
	var ey := (ctx["eye_at"] as Vector2i).y + int(S["eye_height"])
	var rows := rows_of(String(S["shape"]), (ctx["eye_at"] as Vector2i).y)
	var t := trig(af)
	var T := tones(ctx)
	# the silhouette: a pixel whose column's middle lies within the turned row
	var cols := {}  # row -> [lo, hi] (relative to the axis)
	var ys: Array = rows.keys()
	ys.sort()
	for y: int in ys:
		var sp := span(rows[y], t)
		cols[y] = [int(ceil(sp.x - 1e-6)), int(floor(sp.y + 1e-6))]
	_smooth(cols, ys)
	var an := anchors(S, rows, ey, af, cols)
	_glance_anchors(an, S, rows, ey, af, cols)
	# the nose past the face's front in profile: skin out to it on the nose's row
	var nose: Vector2i = an["nose"]
	if cols.has(nose.y) and nose.x > int(cols[nose.y][1]):
		cols[nose.y] = [cols[nose.y][0], nose.x]
	var L: Array = conf().get("light", [0.55, -0.55, 0.63])
	var lv := Vector3(-float(L[0]) if flip else float(L[0]), float(L[1]), float(L[2])).normalized()
	var lev: Array = conf().get("levels", [0.86, 0.5, 0.16])
	var head := {}
	var level := {}
	for y: int in ys:
		var r: Array = rows[y]
		var up: Array = rows.get(y - 1, [0.0, 0.0, 0.0])
		var dn: Array = rows.get(y + 1, [0.0, 0.0, 0.0])
		var ny := (float(up[0]) - float(dn[0])) * 0.45
		for c in range(int(cols[y][0]), int(cols[y][1]) + 1):
			var n := _normal(r, float(c), t)
			var nv := Vector3(n.x, ny, n.y).normalized()
			var d := nv.dot(lv)
			var lvl := 3 if d >= float(lev[0]) else (2 if d >= float(lev[1]) else (1 if d >= float(lev[2]) else 0))
			level[Vector2i(c, y)] = lvl
	_contours(level, cols, an, ys, flip)
	for k: Vector2i in level:
		head[Vector2i(m + k.x, k.y)] = T[clampi(int(level[k]), 0, 3)]
	var mask := {}
	for k: Vector2i in head:
		mask[k] = true
	V["head"] = head
	V["hair_mask"] = {}
	V["head_still"] = {}
	V["m"] = m
	var lo := 1 << 20
	var hi := -(1 << 20)
	for k: Vector2i in head:
		lo = mini(lo, k.x - m)
		hi = maxi(hi, k.x - m)
	V["lo"] = lo
	V["hi"] = hi
	# where the eyes and the nose are, for the old readers (lids, bags, blood, the circlet's front)
	var en: Dictionary = an["eye_near"]
	var ef: Dictionary = an["eye_far"]
	var near_x := m + int(en["front"]) if en["shown"] else m + int(an["nose"].x) - 2
	var far_x := m + int(ef["front"]) if ef["shown"] else near_x + 2
	V["near_x"] = near_x
	V["far_x"] = far_x
	V["far_mode"] = "hidden" if not ef["shown"] else ("narrow" if int(ef["w"]) < int(ef["w0"]) or ef.get("top_only", false) else "full")
	V["nose_x"] = m + nose.x
	V["front_x"] = m + nose.x
	V["eye_at"] = Vector2i(near_x, ey)
	V["gap"] = far_x - near_x
	V["ear_y"] = ey + int(S["ear_y"])
	V["knots"] = knots(S, rows, ey, af, cols)
	var F: Dictionary = (ctx["face"] as Dictionary).duplicate()
	F["px"] = head
	F["mask"] = mask
	F["ghost"] = {}
	F["covered"] = {}
	F["lids"] = {}
	F["nose_at"] = Vector2i(m + nose.x, nose.y)
	F["mouth_at"] = Vector2i(m + (an["mouth"] as Vector2i).x, (an["mouth"] as Vector2i).y)
	if S.get("nose"):
		F["nose"] = String(S["nose"])
	elif fig.get("nose"):
		F["nose"] = String(fig["nose"])
	if S.get("mouth"):
		F["mouth"] = String(S["mouth"])
	elif fig.get("mouth"):
		F["mouth"] = String(fig["mouth"])
	V["face"] = F
	an["m"] = m
	an["ey"] = ey
	an["spec"] = S
	an["tones"] = T
	an["flip"] = flip
	an["cols"] = cols
	V["kit"] = an
	cache[key] = V
	return V


# The facing whose eye anchors facing af keeps (face_kit.glance.eye_facing: slight left and right keep the front's).
static func eye_facing(af: int) -> int:
	var M: Dictionary = (conf().get("glance", {}) as Dictionary).get("eye_facing", {})
	return int(M.get(str(af), af))


# A small turn (Jackson, 2026-12-29: "distance between should stay the same while looking for slight right, center, slight left"): the
# eyes (and the brows on them) keep the anchors of the facing they glance from, kept on this facing's face; the rest of the face turns.
static func _glance_anchors(an: Dictionary, S: Dictionary, rows: Dictionary, ey: int, af: int, cols: Dictionary) -> void:
	var ea := eye_facing(af)
	if ea == af:
		return
	var ce := {}
	var te := trig(ea)
	var ys: Array = rows.keys()
	ys.sort()
	for y: int in ys:
		var sp := span(rows[y], te)
		ce[y] = [int(ceil(sp.x - 1e-6)), int(floor(sp.y + 1e-6))]
	_smooth(ce, ys)
	var ae := anchors(S, rows, ey, ea, ce)
	var lo: int = cols.get(ey, [-3, 3])[0]
	var hi: int = cols.get(ey, [-3, 3])[1]
	for nm: String in ["eye_near", "eye_far"]:
		var e: Dictionary = (ae[nm] as Dictionary).duplicate()
		var kept: Array = (e["cols"] as Array).filter(func(c: int) -> bool: return c >= lo and c <= hi)
		if kept.size() == (e["cols"] as Array).size():  # whole on this facing's face, or the facing's own
			an[nm] = e
	an["glance_from"] = ea


# No row a lone column past both its neighbours (a pixel jutting from a round head).
static func _smooth(cols: Dictionary, ys: Array) -> void:
	for i in range(1, ys.size() - 1):
		var a: Array = cols[ys[i - 1]]
		var b: Array = cols[ys[i]]
		var c: Array = cols[ys[i + 1]]
		if int(b[1]) > maxi(int(a[1]), int(c[1])):
			b[1] = maxi(int(a[1]), int(c[1]))
		if int(b[0]) < mini(int(a[0]), int(c[0])):
			b[0] = mini(int(a[0]), int(c[0]))


# The surface normal (screen x, toward the viewer) under column c of a row at yaw t: the visible point of the turned row whose screen x
# is nearest c.
static func _normal(r: Array, c: float, t: Vector2) -> Vector2:
	var a: float = r[0]
	var best := Vector2(0, 1)
	var bd := 1e9
	for i in 72:
		var th := deg_to_rad(float(i) * 5.0 - 180.0)
		var st := snappedf(sin(th), 1e-6)
		var ct := snappedf(cos(th), 1e-6)
		var cz: float = r[1] if ct >= 0.0 else r[2]
		var x := a * st
		var z := cz * ct
		var g := Vector2(st / maxf(a, 0.1), ct / maxf(cz, 0.1)).normalized()  # the row's normal (across, front)
		var gv := Vector2(g.x * t.y + g.y * t.x, -g.x * t.x + g.y * t.y)
		if gv.y < -1e-6:
			continue
		var sx := x * t.y + z * t.x
		var dd := absf(sx - c)
		if dd < bd - 1e-6:
			bd = dd
			best = gv
	return best


# Contours over the lighting (levels 0 deep .. 3 light): the nose's bridge a touch lighter between the eyes, the jaw's underside and the
# chin a touch darker, and nothing harsher than a level per pixel.
static func _contours(level: Dictionary, cols: Dictionary, an: Dictionary, ys: Array, flip: bool) -> void:
	var nose: Vector2i = an["nose"]
	var ey: int = an["ey_row"]
	for y in range(ey - 1, ey + 1):  # the bridge
		var k := Vector2i(nose.x, y)
		if level.has(k) and int(level[k]) == 2:
			level[k] = 3
	var bottom: int = ys[-1]
	for k: Vector2i in level.keys():
		if level.has(k + Vector2i.DOWN):
			continue
		if k.y >= ey + 2 and int(level[k]) >= 2 and not (k.y == bottom and k.x == nose.x):
			level[k] = int(level[k]) - 1  # under the jaw
	for k: Vector2i in level.keys():  # no lone pixel two levels off both its row's neighbours
		var a: Variant = level.get(k + Vector2i.LEFT)
		var b: Variant = level.get(k + Vector2i.RIGHT)
		if a != null and b != null and int(a) == int(b) and absi(int(level[k]) - int(a)) >= 2:
			level[k] = int(a)


# The anchors for facing af, relative to the head's axis (columns) and in head rows: eye_near / eye_far {shown, cols (the eye's columns,
# back to front), front, w, w0, scale}, brow row, nose, mouth, cheeks [near, far] (or null), ear rows; ey_row.
static func anchors(S: Dictionary, rows: Dictionary, ey: int, af: int, cols: Dictionary) -> Dictionary:
	var A: Dictionary = conf().get("anchor", {})
	var t := trig(af)
	var er: Array = rows.get(ey, rows.values()[rows.size() / 2])
	var ex := float(A.get("eye_x", 1.75)) + float(A.get("eye_step", 0.25)) * float(int(S["eye_distance"]))
	ex = clampf(ex, 0.75, float(er[0]) - 0.5)
	var ez := front_z(er, ex) - float(A.get("eye_inset", 1.35))
	var shape: Dictionary = _eye_shapes().get(String(S["eyes"]), {"rows": ["WT", "WB"]})
	var w0: int = String((shape["rows"] as Array)[0]).length()
	var ny := clampi(ey + 1 + int(S["nose_y"]), ey + 1, ey + 2)
	var nr: Array = rows.get(ny, er)
	var nz := float(nr[1]) + float(A.get("nose_out", 0.7))
	var nose := Vector2i(trunc_(project(0.0, nz, t).x), ny)
	var my := ey + 2 + int(S["mouth_y"])
	var bottom := -(1 << 20)
	for y: int in rows:
		bottom = maxi(bottom, y)
	my = clampi(my, ny + 1, bottom)
	var mr: Array = rows.get(my, er)
	var mz := float(mr[1]) - float(A.get("mouth_inset", 0.6))
	var mouth := Vector2i(trunc_(project(0.0, mz, t).x), my)
	var narrow := float(A.get("narrow", 0.55))
	var hide := float(A.get("hide", 0.1))
	var out := {"nose": nose, "mouth": mouth, "ey_row": ey, "brow": ey - int(A.get("brow_gap", 1)), "w0": w0}
	var eye_lo: int = cols.get(ey, [-3, 3])[0]
	var eye_hi: int = cols.get(ey, [-3, 3])[1]
	for side: int in [0, 1]:
		var x := -ex if side == 0 else ex
		var sc := facing_of(er, x, t)
		var p := project(x, ez, t)
		var e := {"shown": sc >= hide, "w0": w0, "scale": sc, "x": p.x}
		var w := w0 if sc >= narrow else maxi(1, w0 - 1)
		var c0 := rnd(p.x - float(w - 1) / 2.0) if w > 1 else rnd(p.x)
		var cs: Array = []
		for i in w:
			cs.append(c0 + i)
		if side == 1:  # the far eye stays past the nose's bridge (in front of it it would be behind it), or hides
			while not cs.is_empty() and int(cs[0]) <= nose.x and af >= 2:
				if w == 1:
					cs[0] = int(cs[0]) + 1
				else:
					cs.pop_front()
			if cs.size() < w:
				w = cs.size()
		var kept: Array = cs.filter(func(c: int) -> bool: return c >= eye_lo and c <= eye_hi)  # on the face
		e["top_only"] = false
		if kept.is_empty() and e["shown"] and side == 1 and nose.x >= eye_hi and af >= 2:
			kept = [eye_hi]  # past the nose's bridge there is no face left: its top pixel over the bridge, the rest behind it
			e["top_only"] = true
		if kept.is_empty():
			e["shown"] = false
		e["cols"] = kept
		e["w"] = kept.size()
		e["front"] = int(kept[-1]) if not kept.is_empty() else nose.x
		out["eye_near" if side == 0 else "eye_far"] = e
	# the cheeks: below each eye's outer half
	var cheeks: Array = []
	var cy := ey + 2
	var cr: Array = rows.get(cy, er)
	for side: int in [0, 1]:
		var x := -(ex + 0.4) if side == 0 else ex + 0.4
		var sc := facing_of(cr, x, t)
		if sc < 0.3:
			cheeks.append(null)
			continue
		var p := project(x, front_z(cr, x) - 0.4, t)
		cheeks.append(Vector2i(rnd(p.x), cy))
	out["cheeks"] = cheeks
	return out


# Knots for the hair's, a beard's and a hat's column remaps (FolkFacing.remap_free): where the kit's facing 2 puts the head's back edge,
# the near eye, the nose, the far eye and the front edge, and where facing af puts them.
static func knots(S: Dictionary, rows: Dictionary, ey: int, af: int, cols: Dictionary) -> Array:
	var c2 := {}
	var t2 := trig(2)
	var ys: Array = rows.keys()
	ys.sort()
	for y: int in ys:
		var sp := span(rows[y], t2)
		c2[y] = [int(ceil(sp.x - 1e-6)), int(floor(sp.y + 1e-6))]
	_smooth(c2, ys)
	var a2 := anchors(S, rows, ey, 2, c2)
	var aa := anchors(S, rows, ey, af, cols)
	var src: Array = [int(c2[ey][0]), _mid(a2["eye_near"]), (a2["nose"] as Vector2i).x]
	var dst: Array = [int(cols[ey][0]), _mid(aa["eye_near"]), (aa["nose"] as Vector2i).x]
	if aa["eye_far"]["shown"] and a2["eye_far"]["shown"]:
		src.append(int(a2["eye_far"]["front"]))
		dst.append(int(aa["eye_far"]["front"]))
	src.append(int(c2[ey][1]))
	dst.append(int(cols[ey][1]))
	var pairs: Array = []
	for i in src.size():
		pairs.append([src[i], dst[i]])
	return FolkFacing.knots_of(pairs)


static func _mid(e: Dictionary) -> int:
	var cs: Array = e.get("cols", [])
	if cs.is_empty():
		return int(e.get("front", 0))
	return int(cs[(cs.size() - 1) / 2])


# ---- components: eyes ----

# The eye layer {head place: colour} for the kit's view: each eye's shape drawn on its anchor's columns, as wide as its patch of face
# allows (a far eye one narrower in a strong facing, gone round the head); the gaze glances by shading, never moving an eye pixel
# (glance: never against a strong facing, not with a narrowed far eye); lids (lid 0..4, squint, the old eye names) close it as shading
# of the skin; an eye under the hair is covered where it is.
static func eyes(V: Dictionary, which: String, pose: Dictionary, hp: Dictionary, f: int) -> Dictionary:
	var K: Dictionary = V["kit"]
	var S: Dictionary = K["spec"]
	var F: Dictionary = V["face"]
	var covered: Dictionary = F.get("covered", {})
	var px: Dictionary = F["px"]
	var m: int = K["m"]
	var ey: int = K["ey"]
	var shape: Dictionary = _eye_shapes().get(String(S["eyes"]), {"rows": ["WT", "WB"]})
	var rows: Array = shape["rows"]
	var w0: int = String(rows[0]).length()
	var lid := FolkFaces.lid_of(pose, which)
	if lid < 0:
		lid = int(FolkFaces.NAMED.get(which, [0, 0])[0])
	var sq := clampi(int(pose["squint"]) if pose.get("squint") != null else int(FolkFaces.NAMED.get(which, [0, 0])[1]), 0, 2)
	if sq > 0:
		lid = maxi(lid, sq)
	var col := _eye_colours(V, which)
	var white := _white(K)
	var g := UvFolk._gaze(pose)
	var fe := int(K.get("glance_from", absi(f)))  # a small turn draws the eyes it glances from, shaded toward the turn
	var turn := signi(absi(f) - fe)
	var out := {}
	for side: int in [0, 1]:
		var e: Dictionary = K["eye_near" if side == 0 else "eye_far"]
		if not e["shown"]:
			continue
		var cs: Array = e["cols"]
		var w: int = cs.size()
		var gg: Vector2i = g[side]
		var gx := clampi(gg.x, -1, 1)
		var gy := clampi(gg.y, -1, 1)
		if gx == 0:
			gx = turn  # the small turn's own glance
		if absi(f) >= 3 and gx != 0 and signi(gx) != signi(f) and not pose.get("gaze_free", false):
			gx = 0  # no glance against a strong facing
		if w < int(e["w0"]) or e.get("top_only", false):
			gx = 0  # a narrowed far eye doesn't glance
		if e.get("top_only", false):
			gy = 0
		# the eye's grid (back to front), as wide as shown: a narrowed eye keeps its front columns
		var grid: Array = []
		for r in 2:
			var row := String(rows[r])
			grid.append(row.substr(w0 - w, w))
		var cells := {}  # Vector2i(col index, row) -> token
		for r in (1 if e.get("top_only", false) else 2):
			var row := String(grid[r])
			for i in row.length():
				cells[Vector2i(i, r)] = row[i]
		_lidded(cells, w, lid, sq, which, shape)
		if fe == 0 and side == 1:  # a front view: the far eye the near one's mirror (pupils in on the viewer, a flick at the outer corner)
			var mc := {}
			for k: Vector2i in cells:
				mc[Vector2i(w - 1 - k.x, k.y)] = cells[k]
			cells = mc
		var ks: Array = cells.keys()
		ks.sort()
		var own := {}  # the eye's own pixels (not its lids): place -> token
		for k: Vector2i in ks:
			var tok: String = cells[k]
			if tok == "." or e.get("top_only", false) and k.y > 0:
				continue
			var P := Vector2i(m + int(cs[0]) + k.x, ey + k.y)
			if covered.has(P) or not hp.has(P) or not UvFolkFace._same(hp.get(P), px.get(P)):
				continue  # under the hair (it covers the eye where it is) or off the face
			var under: Variant = UvFolkFace.skin_at(F, P)
			if "TBWtb".contains(tok) and k.y >= 0 and k.y <= 1:
				own[P] = tok
			match tok:
				"T": out[P] = col[0]
				"B": out[P] = col[1]
				"W": out[P] = white
				"t": out[P] = FolkFaces.mix(col[0], UvFolkFace.shaded(under, 2) if under != null else col[0], 128)
				"b": out[P] = FolkFaces.mix(col[1], UvFolkFace.shaded(under, 2) if under != null else col[1], 128)
				"L":
					if under != null: out[P] = UvFolkFace.shaded(under, 2)
				"l":
					if under != null: out[P] = UvFolkFace.shaded(under, 1)
				"s":
					if under != null: out[P] = under
				"c":
					if under != null: out[P] = UvFolkFace.shaded(under, -1)
		glance(out, own, gx, gy, F, covered, hp, px)
	return out


# A glance by shading (face_kit.glance; Jackson, 2026-12-29: "eye changes should be more subtle (use shading / light shadow / make
# existing eye pixels more transparent if not looking in a direction"): one eye's own pixels (own: place -> token, T/B/t/b the eye's
# colour, W its white) stay where they are; looking across (gx), the column away from the look fades toward its socket's shade, or, where
# the pupil is on that side, half of it crosses into the white beside it (the white shadowed, the pupil paled); a dot eye (one column) gets a half-tone socket pixel on its away side instead; looking
# up (gy < 0) fades the eye's bottom row, looking down its top row and shades the lid above it (an eye one row high under a drawn lid:
# the lid lifts toward the skin looking up, the eye half fades under it looking down). out: the eye layer, changed in place.
static func glance(out: Dictionary, own: Dictionary, gx: int, gy: int, F: Dictionary, covered: Dictionary, hp: Dictionary, px: Dictionary) -> void:
	if own.is_empty() or gx == 0 and gy == 0:
		return
	var G: Dictionary = conf().get("glance", {})
	var fade := int(G.get("fade", 112))
	var drift := int(G.get("drift", 64))
	var cross := int(G.get("cross", 72))
	var dot := int(G.get("dot", 88))
	var lid := int(G.get("lid", 128))
	var ks: Array = own.keys()
	ks.sort()
	var x0 := 1 << 20
	var x1 := -(1 << 20)
	var y0 := 1 << 20
	var y1 := -(1 << 20)
	for k: Vector2i in ks:
		x0 = mini(x0, k.x)
		x1 = maxi(x1, k.x)
		y0 = mini(y0, k.y)
		y1 = maxi(y1, k.y)
	var was := {}
	for k: Vector2i in ks:
		was[k] = out[k]
	var free := func(P: Vector2i) -> bool:  # bare skin of the face (not the hair over it, not another mark)
		return not out.has(P) and not covered.has(P) and hp.has(P) and UvFolkFace.skin_at(F, P) != null and UvFolkFace._same(hp.get(P), px.get(P))
	var socket := func(P: Vector2i, c: Color) -> Color:
		var sk: Variant = UvFolkFace.skin_at(F, P)
		return UvFolkFace.shaded(sk, 1) if sk != null else c
	if gx != 0 and x1 > x0:
		var away := x0 if gx > 0 else x1
		for k: Vector2i in ks:
			if k.x != away:
				continue
			var to := Vector2i(k.x + gx, k.y)
			if "TBtb".contains(String(own[k])) and String(own.get(to, "")) == "W":  # the pupil away from the look: half of it crosses
				out[to] = FolkFaces.mix(was[to], was[k], drift)
				out[k] = FolkFaces.mix(was[k], was[to], cross)
			else:
				out[k] = FolkFaces.mix(was[k], socket.call(k, was[k]), fade)
	elif gx != 0:
		for k: Vector2i in ks:
			var n := Vector2i(k.x - gx, k.y)
			if free.call(n):
				out[n] = FolkFaces.mix(UvFolkFace.skin_at(F, n), was[k], dot)
	if gy != 0 and y1 == y0:  # an eye one row high under a drawn lid: the lid lifts looking up, comes over it looking down
		for x in range(x0, x1 + 1):
			var A := Vector2i(x, y0 - 1)
			var sk: Variant = UvFolkFace.skin_at(F, A)
			if gy < 0 and out.has(A) and not own.has(A) and sk != null:
				out[A] = FolkFaces.mix(out[A], sk, fade)
		if gy > 0:
			for k: Vector2i in ks:
				out[k] = FolkFaces.mix(out[k], socket.call(k, out[k]), fade / 2)
	if gy != 0 and y1 > y0:
		var row := y1 if gy < 0 else y0
		for k: Vector2i in ks:
			if k.y == row:
				out[k] = FolkFaces.mix(out[k], socket.call(k, out[k]), fade)
		if gy > 0:
			for x in range(x0, x1 + 1):
				var A := Vector2i(x, y0 - 1)
				if free.call(A):
					var sk: Color = UvFolkFace.skin_at(F, A)
					out[A] = FolkFaces.mix(sk, UvFolkFace.shaded(sk, 1), lid)


# The lids, a squint and a shape's extras on an eye's cells (columns 0..w-1 back to front, rows 0 and 1; -1 above, 2 below): tokens T/B
# (the eye), W (white), L (lash: skin 2 down), l (lid: 1 down), s (the skin itself), c (lifted), t/b (the eye half under a lid).
static func _lidded(cells: Dictionary, w: int, lid: int, sq: int, which: String, shape: Dictionary) -> void:
	match lid:
		1:  # slight: the lid's edge half over the top
			for i in w:
				var k := Vector2i(i, 0)
				var c0 := String(cells.get(k, ""))
				if c0 != "":
					cells[k] = "l" if c0 == "W" else ("t" if c0 == "T" or c0 == "B" else c0)
		2:  # half: the lid's dark edge where the top was
			for i in w:
				cells[Vector2i(i, 0)] = "L"
		3:  # severe: the lid the skin itself, a sliver under it
			for i in w:
				cells[Vector2i(i, 0)] = "s"
				var k := Vector2i(i, 1)
				var c1 := String(cells.get(k, ""))  # a one-row eye (a dot, at a far facing) has no second row
				if c1 != "":
					cells[k] = "l" if c1 == "W" else ("b" if c1 == "B" or c1 == "T" else c1)
			cells[Vector2i(-1, 1)] = "l"
		4:  # closed: the eye's spot skin, a soft lash line along its bottom (two long at least)
			for i in w:
				cells[Vector2i(i, 0)] = "s"
				cells[Vector2i(i, 1)] = "L"
			if w < 2:
				cells[Vector2i(-1, 1)] = "L"
	if sq >= 1:
		for i in w:
			cells[Vector2i(i, -1)] = "l"
	if sq >= 2:
		cells[Vector2i(-1, -1)] = "l"
	if lid == 0 and sq == 0:
		var above := String(shape.get("above", ""))
		if which == "wide" and above == "":
			above = "c".repeat(w)
		for i in mini(above.length(), w):
			if above[above.length() - w + i] != ".":
				cells[Vector2i(i, -1)] = above[above.length() - w + i]
		var below := String(shape.get("below", ""))
		for i in mini(below.length(), w):
			if below[below.length() - w + i] != ".":
				cells[Vector2i(i, 2)] = below[below.length() - w + i]
		if shape.get("flick", false) and w >= 2:
			cells[Vector2i(-1, 0)] = "L"
		for i in w:  # an open eye's white blinks shut with "droopy" as before
			if which == "droopy" and cells.get(Vector2i(i, 0)) == "W":
				cells[Vector2i(i, 0)] = "l"


# The figure's eye colours [top, bottom] from its own eye set (UvFolk._eyes; a lid variant reads "open").
static func _eye_colours(V: Dictionary, which: String) -> Array:
	var base_name := "open"
	var dflt := String(V["eye"]) if V.get("eye") else ""
	if dflt != "" and not FolkFaces.NAMED.has(dflt):
		base_name = dflt
	if not FolkFaces.NAMED.has(which) and ResourceLoader.exists(UvFigure.UV + "eyes/eyes-%s-ai.png" % which):
		base_name = which
	var e := UvFolk._eyes(V, base_name)
	var top: Color = e.get(Vector2i(0, 0), e.get(Vector2i(0, 1), Color.BLACK))
	var bot: Color = e.get(Vector2i(0, 1), top)
	return [top, bot]


# An eye's white: the face's light skin most of the way to the kit's white (never a glaring white on a small face).
static func _white(K: Dictionary) -> Color:
	var T: Array = K["tones"]
	return FolkFaces.mix(T[3], Color(String(conf().get("white", "#ece6dc"))), int(conf().get("white_mix", 150)))


# ---- components: brows ----

# The brows {head place: colour}: the shape's marks from each shown eye's back column on the brow row, as shading of the skin (or the
# hair's dark tone), only over the part of the eye that shows; under the hair's core it is the hair.
static func brows(V: Dictionary, hair_dark: Variant) -> Dictionary:
	var K: Dictionary = V["kit"]
	var S: Dictionary = K["spec"]
	var B: Dictionary = (conf().get("brows", {}) as Dictionary).get(String(S["brows"]), {})
	var marks: Array = B.get("marks", [])
	if marks.is_empty():
		return {}
	var F: Dictionary = V["face"]
	var covered: Dictionary = F.get("covered", {})
	var m: int = K["m"]
	var by: int = K["brow"]
	var out := {}
	for side: int in [0, 1]:
		var e: Dictionary = K["eye_near" if side == 0 else "eye_far"]
		if not e["shown"]:
			continue
		var cs: Array = e["cols"]
		var back := int(cs[-1]) - (int(e["w0"]) - 1)  # where its back column would be, whole
		var all: Array = marks + (B.get("front", []) as Array)
		for mk: Array in all:
			var c := back + int(mk[0])
			if c < int(cs[0]) - (1 if int(mk[0]) < 0 else 0):
				continue  # over the part turned away
			var P := Vector2i(m + c, by + int(mk[1]))
			if covered.has(P):
				continue
			var under: Variant = UvFolkFace.skin_at(F, P)
			if under == null:
				continue
			if String(B.get("tone", "")) == "hair" and hair_dark != null and int(mk[2]) >= 2:
				out[P] = hair_dark
			else:
				out[P] = UvFolkFace.shaded(under, int(mk[2]))
	return out


# ---- components: accessories ----

# The accessories under the eyes ("marks": freckles, a scar, a beauty mark, lipstick) {place: colour}, over them (glasses, an eyepatch,
# studs, a monocle) as a second dict, and make-up drawn under the brows (eyeshadow) as a third: [under, over, first]. shade: the face's
# nose and mouth shading this drawing (UvFolkFace.pixels), so lipstick darkens where the mouth's line is (its state shows through).
static func accessories(V: Dictionary, ears: Dictionary, shade: Dictionary = {}) -> Array:
	var K: Dictionary = V["kit"]
	var S: Dictionary = K["spec"]
	var F: Dictionary = V["face"]
	var covered: Dictionary = F.get("covered", {})
	var m: int = K["m"]
	var ey: int = K["ey"]
	var under := {}
	var over := {}
	var first := {}
	var AC: Dictionary = conf().get("accessories", {})
	var metals: Dictionary = conf().get("metals", {})
	for nm: Variant in S["accessories"]:
		var a: Dictionary = AC.get(String(nm), {})
		match String(a.get("kind", "")):
			"marks":
				var ats: Array = []
				match String(a.get("at", "")):
					"cheeks":
						for c: Variant in K["cheeks"]:
							if c != null:
								ats.append(c)
					"eye_near":  # the same eye of the head whichever way it faces (a left facing is drawn mirrored)
						var e: Dictionary = K["eye_far" if K["flip"] else "eye_near"]
						if e["shown"]:
							ats.append(Vector2i(int(e["cols"][0]) if not K["flip"] else int(e["cols"][-1]), ey))
					"mouth":
						ats.append(K["mouth"])
				for at: Vector2i in ats:
					for mk: Array in a.get("marks", []):
						var P := Vector2i(m + at.x + int(mk[0]), at.y + int(mk[1]))
						var sk: Variant = UvFolkFace.skin_at(F, P)
						if sk != null and not covered.has(P):
							under[P] = mark(sk, int(mk[2]))
			"lipstick":  # the lips tinted: the mouth's line (the shading under this drawing) a tone down, the rest of the lips in the colour
				var lc := Color(String(a.get("color", "#a8323e")))
				var dk := UvFolkFace.shaded(lc, 1)
				var mo: Vector2i = K["mouth"]
				for mk: Array in a.get("marks", [[0, 0], [1, 0]]):
					var P := Vector2i(m + mo.x + int(mk[0]), mo.y + int(mk[1]))
					var sk: Variant = UvFolkFace.skin_at(F, P)
					if sk != null and not covered.has(P):
						under[P] = dk if shade.has(P) else FolkFaces.mix(sk, lc, int(a.get("mix", 200)))
				for dx: int in [-1, 0, 1, 2]:  # the mouth's own line wherever this state draws it
					var P := Vector2i(m + mo.x + dx, mo.y)
					if shade.has(P) and UvFolkFace.skin_at(F, P) != null and not covered.has(P):
						under[P] = dk
			"eyeshadow":  # the lid tinted: the brow row over each shown eye where no brow is drawn, and the outer corner beside the eye
				var ec := Color(String(a.get("color", "#6e4a8e")))
				var k := int(a.get("mix", 150))
				for side: int in [0, 1]:
					var e: Dictionary = K["eye_near" if side == 0 else "eye_far"]
					if not e["shown"]:
						continue
					var cs: Array = e["cols"]
					var outer := int(cs[0]) - 1 if side == 0 else int(cs[-1]) + 1
					var places: Array = []
					for c: Variant in cs:
						places.append(Vector2i(m + int(c), ey - 1))
					places.append(Vector2i(m + outer, ey))
					for P: Vector2i in places:
						var sk: Variant = UvFolkFace.skin_at(F, P)
						if sk != null and not covered.has(P):
							first[P] = FolkFaces.mix(sk, ec, k)
			"monocle":  # one lens over the near eye's white, a rim round it, and a fine chain down the cheek from its lower rim
				var M: Array = (metals.get(String(a.get("metal", "gold")), {}) as Dictionary).get("tones", ["#6a4a12", "#a8791e", "#dcb042", "#fff0a0"])
				var e: Dictionary = K["eye_far" if K["flip"] else "eye_near"]
				if e["shown"]:
					var cs: Array = e["cols"]
					var glass := FolkFaces.mix(Color(String(conf().get("white", "#ece6dc"))), Color(String(a.get("lens", "#cfe6f4"))), 160)
					var back := int(cs[0]) if not K["flip"] else int(cs[-1])
					over[Vector2i(m + back, ey)] = glass
					var head: Dictionary = V["head"]
					var rim: Array = [Vector2i(int(cs[0]) - 1, ey), Vector2i(int(cs[-1]) + 1, ey), Vector2i(int(cs[0]) - 1, ey + 1)]
					for c: Variant in cs:
						rim.append(Vector2i(int(c), ey + 2))
					for r: Vector2i in rim:
						var P := Vector2i(m + r.x, r.y)
						if head.has(P) and not covered.has(P):
							over[P] = Color(String(M[2]))
					var q := Vector2i(int(cs[0]) - 1, ey + 3)  # the chain: down and back, a link a row, alternating tones
					var n := 0
					while n < int(a.get("chain", 4)) and head.has(Vector2i(m + q.x, q.y)):
						over[Vector2i(m + q.x, q.y)] = Color(String(M[1 + (n % 2)]))
						q += Vector2i(-1 if n % 2 == 1 else 0, 1)
						n += 1
			"glasses":  # lenses catching the light over the eyes' whites, a bridge over the nose, the near temple back to the ear
				var M: Array = (metals.get(String(a.get("metal", "iron")), {}) as Dictionary).get("tones", ["#2c2c34", "#4a4a54", "#7a7a86", "#b0b0bc"])
				var dark := Color(String(M[1]))
				var glass := FolkFaces.mix(Color(String(conf().get("white", "#ece6dc"))), Color(String(a.get("lens", "#cfe6f4"))), 160)
				var shown: Array = []
				for side: int in [0, 1]:
					var e: Dictionary = K["eye_near" if side == 0 else "eye_far"]
					if e["shown"]:
						shown.append(e)
				for e: Dictionary in shown:  # the lens: the eye's top back pixel (its white) catching the light
					var cs: Array = e["cols"]
					if cs.size() >= 2:
						over[Vector2i(m + int(cs[0]), ey)] = glass
				var ef: Dictionary = K["eye_far"]
				if ef["shown"] and int(K["cols"][ey][1]) > int(ef["cols"][-1]):  # the far temple, where the face shows past the far eye
					over[Vector2i(m + int(ef["cols"][-1]) + 1, ey)] = dark
				if shown.size() == 2:  # the bridge across the nose
					var a0: int = int(shown[0]["cols"][-1]) + 1
					var a1: int = int(shown[1]["cols"][0]) - 1
					for c in range(a0, a1 + 1):
						over[Vector2i(m + c, ey)] = dark
				if K["eye_near"]["shown"]:  # the near temple back toward the ear
					var c0: int = int(K["eye_near"]["cols"][0]) - 1
					var stop: int = int(K["cols"][ey][0])
					for c in range(c0, stop - 1, -1):
						var P := Vector2i(m + c, ey)
						if V["head"].has(P) and not covered.has(P):
							over[P] = dark
			"patch":  # a cloth over one eye (the same eye whichever way the head faces), its strap out and up over the head, and up across the brow
				var far: bool = K["flip"]
				var e: Dictionary = K["eye_far" if far else "eye_near"]
				var cloth := Color(String(a.get("color", "#2a2420")))
				var lit := UvFolkFace.shaded(cloth, -1)
				var back: int = int(K["cols"][ey][0])
				var front: int = int(K["cols"][ey][1])
				var out := 1 if far else -1  # away from the nose
				var cs: Array = e["cols"] if e["shown"] else []
				var inner: int = (int(cs[0]) if far else int(cs[-1])) if not cs.is_empty() else (front if far else back)
				var outer: int = (int(cs[-1]) if far else int(cs[0])) if not cs.is_empty() else (front if far else back)
				if not cs.is_empty():
					for r in 2:
						for c in cs:
							over[Vector2i(m + int(c), ey + r)] = cloth
					over[Vector2i(m + inner, ey)] = lit
				var head: Dictionary = V["head"]
				var p := Vector2i(outer + out, ey - 1)  # the strap: up and out to the head's edge, and up and in across the brow
				while head.has(Vector2i(m + p.x, p.y)):
					over[Vector2i(m + p.x, p.y)] = cloth
					p += Vector2i(out, -1)
				var q := Vector2i(inner - out, ey - 1)
				while head.has(Vector2i(m + q.x, q.y)):
					over[Vector2i(m + q.x, q.y)] = cloth
					q += Vector2i(-out, -1)
			"studs":
				var M: Array = (metals.get(String(a.get("metal", "silver")), {}) as Dictionary).get("tones", ["#5a6068", "#9aa2ac", "#d4dae0", "#ffffff"])
				for where: Variant in a.get("at", []):
					match String(where):
						"lobe":
							for lb: Vector2i in lobes(ears, m):
								over[lb] = Color(String(M[3]))
						"nose":
							var n: Vector2i = K["nose"]
							var P := Vector2i(m + n.x + (1 if not K["flip"] else 1), n.y)
							if UvFolkFace.skin_at(F, P) != null:
								over[P] = Color(String(M[2]))
						"brow":
							var e: Dictionary = K["eye_near"]
							if e["shown"]:
								var P := Vector2i(m + int(e["cols"][0]), K["brow"])  # the brow's outer end
								if UvFolkFace.skin_at(F, P) != null and not covered.has(P):
									over[P] = Color(String(M[3]))
	return [under, over, first]


# A mark's colour on skin: depth 1, 2 shading (UvFolkFace.shaded), 3 a mole (two steps of 2), -1 lifted, -2 a scar's pale (the skin toward
# face_kit.scar).
static func mark(sk: Color, depth: int) -> Color:
	match depth:
		3:
			return UvFolkFace.shaded(UvFolkFace.shaded(sk, 2), 2)
		-2:
			return FolkFaces.mix(sk, Color(String(conf().get("scar", "#f0c8b8"))), 150)
	return UvFolkFace.shaded(sk, depth)


# The ear lobes (the lowest pixel of each shown ear), in head places, near ear first.
static func lobes(ears: Dictionary, m: int = 0) -> Array:
	var all := {}
	for part: String in ["back", "near"]:
		for k: Vector2i in ears.get(part, {}):
			all[k] = true
	if all.is_empty():
		return []
	var xs := {}
	for k: Vector2i in all:  # split by which side of the head (columns that touch belong to one ear)
		xs[k.x] = true
	var sorted: Array = xs.keys()
	sorted.sort()
	var groups: Array = [[sorted[0]]]
	for i in range(1, sorted.size()):
		if int(sorted[i]) - int(groups[-1][-1]) <= 1:
			groups[-1].append(sorted[i])
		else:
			groups.append([sorted[i]])
	var out: Array = []
	for gp: Array in groups:
		var best := Vector2i(0, -(1 << 20))
		for k: Vector2i in all:  # the lowest, the outermost on a tie (the lobe hangs past the head)
			if gp.has(k.x) and (k.y > best.y or (k.y == best.y and absi(k.x - m) > absi(best.x - m))):
				best = k
		out.append(best)
	return out
