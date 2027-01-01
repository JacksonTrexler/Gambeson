class_name FolkFacing
extends RefCounted

# The head's facing on the live part tree (docs/folk/facing.md; Jackson, 2026-12-27: "eye anchor too loose, they should largely stay in
# the same face location / not slide around too much unless face profile direction shifts", "right now unit faces aren't cohesive in
# rotation adjustments: when a unit looks left, to front, to right, to side profile, where is unit eye positioned? how much of face is
# visible? is hair / facial accessories rotating and transforming (expanding and contracting, not just translating?)", "subtle ears").
#
# One model for the whole head. A facing runs -4 (left profile) .. 0 (front) .. 4 (right profile); 2 is the 3/4 view the head is drawn
# in (a pose's old turn t reads as facing 2 + t, so old animations keep their look). Per facing (Assets/rigs/folk.d/79-facing.json
# facing.steps) the face has a layout: the near eye's and the far eye's sockets (the far eye narrowing behind the nose's bridge, then
# round the head), the nose and the mouth. Everything on the face moves with that layout and nothing else: eyes, lids, brows, the
# nose and mouth, bags, dirt and blood, a wrapped circlet's front. The gaze glances by shading and moves no eye pixel (never against a
# strong facing); a drawn head's slight turn draws its front's eyes, glancing; an eye under the hair stays put and the hair covers it.
# The head drawing, the hair (core, front, back), a beard and a helmet or hat are column-remapped per facing about the head's middle:
# the far side compresses, the near side widens, whole columns, the face drawing keeping each row's outline (a head is round) while
# its shading and features move round it; a profile adds the skull's back column and the nose's bump. A negative facing is the mirror
# of its positive one (gaze, tilt, look and the hair's push mirrored first, so they stay on screen as asked).
# Ears (figure "ears": a type or {type, length}; species defaults): round, small, large, pointy (elves), long (fairies), each from the
# skin's own tones, rooted in the head with an overlap column. At the 3/4 view the near ear is on the head's back side and the far one
# a squished pixel behind the face and the hair; front shows both out at the sides; a profile shows the near ear whole.
#
# Runtime only (the tree's cut, enabled): the baked renderers and the Python reference draw the old head (FolkFacing.enabled false gives
# the tree that head too: the parity tests).

static var enabled := true
const DEFAULT := 2
const STEP0 := {"near": 0, "far": 0, "nose": 0, "mouth": 0, "far_mode": "full", "back": 0, "front": 0}


static func conf() -> Dictionary:
	return UvFolk.R().get("facing", {})


# A pose's facing -4..4: its own "facing", else 2 + its turn.
static func of(pose: Dictionary) -> int:
	if pose.get("facing") != null:
		return clampi(int(pose["facing"]), -4, 4)
	return clampi(int(conf().get("default", DEFAULT)) + clampi(int(pose.get("turn", 0)), -2, 2), -4, 4)


static func step(f: int) -> Dictionary:
	var S: Dictionary = (conf().get("steps", {}) as Dictionary).get(str(absi(f)), {})
	var out := STEP0.duplicate()
	out.merge(S, true)
	return out


# ---- the head on the neck: soft-clamped offsets ----

# |v| -> drawn, per axis (facing.head_soft): a head pushed further moves less, easing to its limit.
static func soft(v: int, axis: String) -> int:
	var tb: Array = (conf().get("head_soft", {}) as Dictionary).get(axis, [])
	if tb.is_empty():
		return v
	var a := mini(absi(v), tb.size() - 1)
	return signi(v) * int(tb[a])


static func soft2(v: Vector2i) -> Vector2i:
	return Vector2i(soft(v.x, "x"), soft(v.y, "y"))


# ---- mirroring a pose for a negative facing ----

const LOOK_MIRROR := {"e": "w", "w": "e", "ne": "nw", "nw": "ne", "se": "sw", "sw": "se"}
const HAIR_MIRROR := {"left": "right", "right": "left"}


static func mirrored(pose: Dictionary) -> Dictionary:
	var p := pose.duplicate()
	if p.get("gaze") != null:
		p["gaze"] = posmod(8 - int(p["gaze"]), 16)
	if p.get("tilt") != null:
		p["tilt"] = posmod(8 - int(p["tilt"]), 16)
	if p.get("gaze_add") is Array:
		p["gaze_add"] = [-int(p["gaze_add"][0]), int(p["gaze_add"][1])]
	if p.get("look"):
		p["look"] = LOOK_MIRROR.get(String(p["look"]), p["look"])
	if p.get("hair") is Array and (p["hair"] as Array).size() >= 2:
		p["hair"] = [HAIR_MIRROR.get(String(p["hair"][0]), p["hair"][0]), p["hair"][1]]
	if p.get("hair_lag") is Array and (p["hair_lag"] as Array).size() >= 2:
		p["hair_lag"] = [HAIR_MIRROR.get(String(p["hair_lag"][0]), p["hair_lag"][0]), p["hair_lag"][1]]
	if p.get("lean") != null:
		p["lean"] = -float(p["lean"])
	if p.get("sway") != null:
		p["sway"] = -int(p["sway"])
	return p


# ---- column remaps ----

# Knots of the head as drawn (facing 2) and as facing f shows it, columns relative to the head's middle: [[src...], [dst...]] for its back
# edge, the near eye, the nose's line, the far eye (unless round the head) and its front edge, both rising (a knot that would not is
# dropped). Hair beside an eye stays beside it, so a facing never puts hair over an eye the drawing showed.
static func knots(V: Dictionary, f: int) -> Array:
	var S := step(f)
	var pairs: Array = [[int(V["lo"]), int(V["lo"]) + int(S["back"])], [int(V["near0"]), int(V["near0"]) + int(S["near"])],
		[int(V["nose0"]), int(V["nose0"]) + int(S["nose"])]]
	if String(S["far_mode"]) != "hidden":
		pairs.append([int(V["far0"]), int(V["far0"]) + int(S["far"])])
	pairs.append([int(V["hi"]), int(V["hi"]) + int(S["front"])])
	return knots_of(pairs)


# Knots from [src, dst] pairs (the last the front edge): sorted, both rising (a knot that would not is dropped; the front edge replaces
# the knot it would not clear).
static func knots_of(pairs: Array) -> Array:
	pairs = pairs.duplicate()
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var src: Array = []
	var dst: Array = []
	for i in pairs.size():
		var pr: Array = pairs[i]
		var last := i == pairs.size() - 1
		if not src.is_empty() and (int(pr[0]) <= int(src[-1]) or int(pr[1]) <= int(dst[-1])):
			if last:  # the front edge always holds: it replaces the knot it would not clear
				src[-1] = pr[0]
				dst[-1] = maxi(int(pr[1]), int(dst[-2]) + 1 if dst.size() > 1 else int(pr[1]))
			continue
		src.append(pr[0])
		dst.append(pr[1])
	return [src, dst]


# The source column (relative to the middle) a facing's column d shows: piecewise straight between the knots, whole pixels, outside them
# moved with the nearest knot.
static func src_col(d: int, K: Array) -> int:
	var s: Array = K[0]
	var t: Array = K[1]
	if d <= int(t[0]):
		return d - (int(t[0]) - int(s[0]))
	if d >= int(t[-1]):
		return d - (int(t[-1]) - int(s[-1]))
	var i := 0
	while i < t.size() - 2 and d >= int(t[i + 1]):
		i += 1
	var dd := int(t[i + 1]) - int(t[i])
	var ds := int(s[i + 1]) - int(s[i])
	if dd <= 0:
		return int(s[i])
	return int(s[i]) + floori(float(2 * (d - int(t[i])) * ds + dd) / float(2 * dd))


# A layer's pixels (any values) remapped column by column about column cx of its own coordinates: hair, a beard, a helmet or hat. The
# silhouette changes with the columns.
static func remap_free(px: Dictionary, cx: int, K: Array) -> Dictionary:
	if px.is_empty() or (K[0] as Array) == (K[1] as Array):
		return px
	var lo := 1 << 20
	var hi := -(1 << 20)
	for k: Vector2i in px:
		lo = mini(lo, k.x)
		hi = maxi(hi, k.x)
	var out := {}
	for d in range(lo - cx - 4, hi - cx + 5):
		var s := src_col(d, K) + cx
		if s < lo or s > hi:
			continue
		for k: Vector2i in px:
			if k.x == s:
				out[Vector2i(d + cx, k.y)] = px[k]
	return _tidy(out)


# A lone pixel (no neighbour on any side) left by a remap dropped: hair never breaks into specks.
static func _tidy(px: Dictionary) -> Dictionary:
	if px.size() < 3:
		return px
	var out := {}
	for k: Vector2i in px:
		var n := 0
		for q: Vector2i in [k + Vector2i.LEFT, k + Vector2i.RIGHT, k + Vector2i.UP, k + Vector2i.DOWN, k + Vector2i(1, 1), k + Vector2i(-1, 1), k + Vector2i(1, -1), k + Vector2i(-1, -1)]:
			if px.has(q):
				n += 1
		if n > 0:
			out[k] = px[k]
	return out


# The face drawing for a facing: each row keeps its outline (its own columns; a profile's skull row a column longer at the back, the nose's
# bump past the front), the colour inside taken from the column the remap gives, held inside the row. {dst: src} (src Vector2i, or
# Vector2i(-9999, y) for the bump: skin).
static func face_map(head: Dictionary, cx: int, K: Array, f: int, eye_y: int) -> Dictionary:
	var rows := {}
	for k: Vector2i in head:
		if not rows.has(k.y):
			rows[k.y] = [k.x, k.x]
		rows[k.y] = [mini(int(rows[k.y][0]), k.x), maxi(int(rows[k.y][1]), k.x)]
	var S := step(f)
	var glo := 1 << 20
	for y: int in rows:
		glo = mini(glo, int(rows[y][0]))
	var out := {}
	var ys: Array = rows.keys()
	ys.sort()
	for y: int in ys:
		var a: int = rows[y][0]
		var b: int = rows[y][1]
		var da := a + (int(S["back"]) if a - glo <= 1 and y <= eye_y + 1 else 0)
		var db := b + int(S["front"])
		for x in range(da, db + 1):
			var s := cx + src_col(x - cx, K)
			if x == da:
				s = a
			elif x == db:
				s = b
			else:
				s = clampi(s, a + 1 if b - a >= 2 else a, b - 1 if b - a >= 2 else b)
			if not head.has(Vector2i(s, y)):  # a hole in the row (an eye's notch): the nearest drawn pixel
				for dx in range(1, b - a + 1):
					if head.has(Vector2i(s - dx, y)):
						s -= dx
						break
					if head.has(Vector2i(s + dx, y)):
						s += dx
						break
			if head.has(Vector2i(s, y)):
				out[Vector2i(x, y)] = Vector2i(s, y)
	return out


# ---- the face as a facing shows it (cached per look and facing) ----

# A copy of ctx (shallow) with the head, its masks and its face (UvFolkFace's ctx["face"]) as facing f (0..4) shows them, the eyes'
# sockets and the layout: near_x, far_x, far_mode, nose_x, front_x; lo, hi, nose0, m (columns of the head drawing).
static func view(ctx: Dictionary, f: int) -> Dictionary:
	if not ctx.has("_facing"):
		ctx["_facing"] = {}
	var cache: Dictionary = ctx["_facing"]
	if cache.has(f):
		return cache[f]
	var V := ctx.duplicate()
	V.erase("_facing")
	var head: Dictionary = ctx["head"]
	var m := -(ctx["head_at"] as Vector2i).x
	var e: Vector2i = ctx["eye_at"]
	var gap := int(ctx["gap"])
	var F: Dictionary = ctx.get("face", {})
	var lo := -3
	var hi := 3
	if not head.is_empty():
		lo = 1 << 20
		hi = -(1 << 20)
		for k: Vector2i in head:
			lo = mini(lo, k.x - m)
			hi = maxi(hi, k.x - m)
	var near0 := e.x - m
	var far0 := e.x + gap - m
	var nose_at: Vector2i = F.get("nose_at", Vector2i(e.x + (gap + 1) / 2, e.y + 1))
	var mouth_at: Vector2i = F.get("mouth_at", nose_at + Vector2i(-1, 1))
	V["m"] = m
	V["lo"] = lo
	V["hi"] = hi
	V["nose0"] = nose_at.x - m
	V["near0"] = near0
	V["far0"] = far0
	var S := step(f)
	var K := knots(V, f)
	V["knots"] = K
	var near_x := m + near0 + int(S["near"])
	var far_x := m + far0 + int(S["far"])
	V["near_x"] = near_x
	V["far_x"] = far_x
	V["far_mode"] = String(S["far_mode"])
	V["nose_x"] = nose_at.x + int(S["nose"])
	V["front_x"] = V["nose_x"]
	V["eye_at"] = Vector2i(near_x, e.y)
	V["gap"] = far_x - near_x
	if head.is_empty():
		cache[f] = V
		return V
	var clean := head.duplicate()  # the harvested face's own eye pixels painted with the skin beside them first
	if not F.is_empty():
		for k: Vector2i in F["ghost"]:
			if head.has(F["ghost"][k]):
				clean[k] = head[F["ghost"][k]]
	var fm := face_map(clean, m, K, f, e.y)
	var vh := {}
	var mask := {}
	var hmask := {}
	var still := {}
	var cm: Dictionary = F.get("mask", {})
	var hm: Dictionary = ctx.get("hair_mask", {})
	var hs: Dictionary = ctx.get("head_still", {})
	for k: Vector2i in fm:
		var s: Vector2i = fm[k]
		vh[k] = clean[s]
		if cm.has(s) or F.get("ghost", {}).has(s):
			mask[k] = true
		if hm.has(s):
			hmask[k] = true
		if hs.has(s):
			still[k] = true
	if bool(S.get("bump", false)) and not F.is_empty():  # the profile's nose: a skin pixel past the face's front on the nose's row
		var ny := nose_at.y
		var front := -(1 << 20)
		for k: Vector2i in vh:
			if k.y == ny:
				front = maxi(front, k.x)
		if front > -(1 << 20):
			var base := _base_skin(F, clean)
			vh[Vector2i(front + 1, ny)] = base
			mask[Vector2i(front + 1, ny)] = true
	V["head"] = vh
	V["hair_mask"] = hmask
	V["head_still"] = still
	if not F.is_empty():
		var f2 := F.duplicate()
		f2["px"] = vh
		f2["mask"] = mask
		f2["ghost"] = {}
		var cov := {}
		var covered: Dictionary = F["covered"]
		if not covered.is_empty():
			cov = remap_free(covered, m, K)
		f2["covered"] = cov
		f2["nose_at"] = Vector2i(nose_at.x + int(S["nose"]), nose_at.y)
		f2["mouth_at"] = Vector2i(mouth_at.x + int(S["mouth"]), mouth_at.y)
		V["face"] = f2
	cache[f] = V
	return V


# The face's own light skin tone (its sidecar's "skin", else its lightest skin pixel).
static func _base_skin(F: Dictionary, px: Dictionary) -> Color:
	var best := Color8(0, 0, 0, 0)
	var bl := -1
	var keys: Array = (F["mask"] as Dictionary).keys()
	keys.sort()
	var counts := {}
	for k: Vector2i in keys:
		if px.has(k):
			var c: Color = px[k]
			counts[c.to_rgba32()] = int(counts.get(c.to_rgba32(), 0)) + 1
	for k: Vector2i in keys:  # the tone the face uses most (its plain skin), the lighter on a tie
		if not px.has(k):
			continue
		var c: Color = px[k]
		var n := int(counts[c.to_rgba32()]) * 1000 + UvFolkFace.luma(c)
		if n > bl:
			bl = n
			best = c
	return best


# ---- the eyes ----

# The eye layer {head place: colour} for facing f's view: each eye on its socket, its lids and brow shading the skin round it, the gaze
# a glance by shading that moves no eye pixel (FolkFaceKit.glance: never against a strong facing unless the pose says gaze_free), the far
# eye narrowed (its top pixel: the nose's bridge over the rest) or round the head. An eye pixel under the hair is covered (it stays put).
static func eyes(V: Dictionary, which: String, pose: Dictionary, hp: Dictionary, f: int) -> Dictionary:
	var F: Dictionary = V.get("face", {})
	var made: Dictionary = FolkFaces.eye_set(V, which, pose) if not F.is_empty() else {}
	var e: Dictionary = made["e"] if not made.is_empty() else UvFolk._eyes(V, which)
	var lid: Dictionary = made["lid"] if not made.is_empty() else (UvFolkFace.lid_depths(V, which) if not F.is_empty() else {})
	var g := UvFolk._gaze(pose)
	var ey := (V["eye_at"] as Vector2i).y
	var sockets: Array = [int(V["near_x"]), int(V["far_x"])]
	var modes: Array = ["full", String(V["far_mode"])]
	var rows: Array = (UvFolkFace.conf().get("eyes", {}) as Dictionary).get("rows", [-1, 1])
	var rlo := int(rows[0])
	var rhi := int(rows[1])
	var px: Dictionary = F.get("px", V["head"])
	var covered: Dictionary = F.get("covered", {})
	var out := {}
	var own: Array = [{}, {}]  # each eye's own pixels, for its glance
	var ks: Array = e.keys()
	ks.sort()
	for k: Vector2i in ks:
		var side := 1 if k.x >= 2 else 0
		var col := 0 if side == 0 else 3
		var mode: String = modes[side]
		if mode == "hidden":
			continue
		var base := Vector2i(int(sockets[side]) + k.x - col, ey + k.y)
		if F.is_empty():  # no skin to keep it on: on the head, as placed
			if hp.has(base) and (mode != "narrow" or k.y == 0):
				out[base] = e[k]
			continue
		if lid.has(k):
			var P := base
			if not made.is_empty() and (made["alt"] as Dictionary).has(k) and UvFolkFace.skin_at(F, P) == null:
				P = Vector2i(int(sockets[side]) + (made["alt"][k] as Vector2i).x - col, ey + k.y)  # a lash line off the face runs in
			if mode == "narrow" and k.y > 0:
				continue
			var under: Variant = UvFolkFace.skin_at(F, P)
			if under == null or not UvFolkFace._same(hp.get(P), px.get(P)) or covered.has(P):
				continue
			if int(lid[k]) == FolkFaces.UNDER:  # an eye half under its lid: its colour mixed with the lid's dark edge
				out[P] = FolkFaces.mix(e[k], UvFolkFace.shaded(under, 2), 128)
			else:
				out[P] = UvFolkFace.shaded(under, int(lid[k]))
			continue
		var r := base.y - ey
		if r < rlo or r > rhi:
			continue  # past its own rows: under the brow, or a lowered lid
		if mode == "narrow" and r != 0:
			continue
		if not hp.has(base) or covered.has(base) or UvFolkFace.skin_at(F, base) == null and not px.has(base):
			continue  # under the hair (it covers the eye; the eye stays put) or off the face
		out[base] = e[k]
		own[side][base] = "T"
	if not F.is_empty():  # the gaze glances by shading (FolkFaceKit.glance): no eye pixel moves
		for side: int in [0, 1]:
			var gg: Vector2i = g[side]
			var gx := clampi(gg.x, -1, 1)
			var gy := clampi(gg.y, -1, 1)
			if gx == 0:
				gx = int(pose.get("_glance", 0))  # a small turn drawn as the facing it glances from
			if modes[side] == "narrow" or (absi(f) >= 3 and gx != 0 and signi(gx) != signi(f) and not pose.get("gaze_free", false)):
				gx = 0  # no glance against a strong facing, nor with a narrowed far eye
			if not made.is_empty() and made["still_y"]:
				gy = 0  # a lowered lid holds the eye
			FolkFaceKit.glance(out, own[side], gx, gy, F, covered, hp, px)
	return out


# ---- ears ----

# The figure's ears: [type, length] from its "ears" (a type name or {type, length}), else its species' (facing.ears.species).
static func ears_of(fig: Dictionary) -> Array:
	var E: Dictionary = conf().get("ears", {})
	var sp := String(fig.get("species", ""))
	var t := String((E.get("species", {}) as Dictionary).get(sp, E.get("default", "round")))
	var L := int((E.get("species_length", {}) as Dictionary).get(sp, -1))
	var own: Variant = fig.get("ears")
	if own is String and String(own) != "":
		t = String(own)
		L = -1
	elif own is Dictionary:
		t = String((own as Dictionary).get("type", t))
		L = int((own as Dictionary).get("length", -1))
	var T: Dictionary = (E.get("types", {}) as Dictionary).get(t, {})
	if T.is_empty():
		t = "round"
		T = (E.get("types", {}) as Dictionary).get("round", {"rows": 2, "side": 2, "tip": 0})
	if L < 0:
		L = int(T.get("length", 0))
	return [t, clampi(L, 0, int(E.get("max_length", 5)))]


static func ear_types() -> PackedStringArray:
	var a: Array = ((conf().get("ears", {}) as Dictionary).get("types", {}) as Dictionary).keys()
	a.sort()
	return PackedStringArray(a)


# Whether the head shows ears: a head of skin, and no helmet or hood over them (a circlet or a hat that covers nothing leaves them).
static func ears_shown(fig: Dictionary, ctx: Dictionary) -> bool:
	if not ctx.has("_ears_shown"):  # once a look, on the shared ctx (the tree that prepared it holds the expanded figure: its garb's hood)
		ctx["_ears_shown"] = _ears_shown(fig, ctx)
	return ctx["_ears_shown"]


static func _ears_shown(fig: Dictionary, ctx: Dictionary) -> bool:
	if (ctx["head"] as Dictionary).is_empty() or (ctx.get("face", {}) as Dictionary).is_empty():
		return false
	if fig.get("helmet") and not (ctx["helm"] as Dictionary).is_empty():
		var side := UvFigure.part(fig["helmet"]).info()
		if String(side.get("covers", "none")) != "none" or bool(side.get("ears_covered", false)):
			return false
		var hood: Variant = (fig.get("garb", {}) as Dictionary).get("hat", {}) if fig.get("garb") is Dictionary else {}
		if hood is Dictionary and String((hood as Dictionary).get("kind", "")) == "hood":
			return false
	return true


# The ears for facing f (0..4) in the view's head coordinates: {"back": {...} (under the face: an ear out at a side, its root column
# overlapping the head's edge, or the far ear squished behind the face), "near": {...} (over the face, under the hair: an ear seen on
# the head's side), "tip": {...} (a pointy or long ear's tip, over the hair)}.
static func ears(fig: Dictionary, V: Dictionary, f: int) -> Dictionary:
	var out := {"back": {}, "near": {}, "tip": {}}
	var et := ears_of(fig)
	var T: Dictionary = ((conf().get("ears", {}) as Dictionary).get("types", {}) as Dictionary).get(et[0], {})
	var rows_n := int(T.get("rows", 2))
	if rows_n <= 0:
		return out
	var F: Dictionary = V["face"]
	var head: Dictionary = V["head"]
	var base := _base_skin(F, head)
	var lit := UvFolkFace.shaded(base, -1)
	var mid := UvFolkFace.shaded(base, 1)
	var dark := UvFolkFace.shaded(base, 2)
	var ey := int(V.get("ear_y", (V["eye_at"] as Vector2i).y))  # the ears' anchor row (the kit's ear_y), else the eyes'
	var y0 := ey - (1 if rows_n >= 3 else 0) + (1 if rows_n == 1 else 0)
	var ys: Array = []
	for i in rows_n:
		ys.append(y0 + i)
	var edge := func(y: int, right: bool) -> int:  # the head's outermost column on row y (or the nearest row that has one)
		for dy: int in [0, -1, 1, -2, 2]:
			var best := -(1 << 20) if right else (1 << 20)
			for k: Vector2i in head:
				if k.y == y + dy:
					best = maxi(best, k.x) if right else mini(best, k.x)
			if absi(best) < (1 << 19):
				return best
		return int(V["m"]) + (int(V["hi"]) if right else int(V["lo"]))
	var L := int(et[1])
	var slope := int(T.get("tip", 0))
	var tip := func(start: Vector2i, o: int, into: Dictionary) -> void:  # the tip from the ear's top, outward o and up
		for i in range(1, L + 1):
			var up := i if slope <= 1 else (i + 1) / 2
			into[start + Vector2i(o * i, -up)] = lit if i < L else mid
	var af := absi(f)
	# the near (screen-left) ear
	if af <= 1:  # out at the side: root column on the edge (under the face), the ear a column past it
		for y: int in ys:
			var x: int = edge.call(y, false)
			out["back"][Vector2i(x, y)] = mid
			out["back"][Vector2i(x - 1, y)] = mid if y != ys[0] else lit
		if T.get("side", 2) as int >= 2 and rows_n >= 2:
			out["back"][Vector2i(int(edge.call(ys[-1], false)) - 1, ys[-1])] = dark  # its lobe in shadow
		if L > 0:
			tip.call(Vector2i(int(edge.call(ys[0], false)) - 1, ys[0]), -1, out["tip"])
	else:  # on the head's side, in from its back edge: the rim lit, the hollow shaded
		var inset := 0 if af == 2 else (1 if af == 3 else maxi(0, int(V["m"]) - 1 - int(edge.call(ys[0], false))))
		var w := clampi(int(T.get("side", 2)), 1, 2)
		for y: int in ys:
			var x0: int = int(edge.call(y, false)) + inset
			if not head.has(Vector2i(x0, y)):
				continue
			out["near"][Vector2i(x0, y)] = lit if y == ys[0] else mid
			if w >= 2 and head.has(Vector2i(x0 + 1, y)):
				out["near"][Vector2i(x0 + 1, y)] = dark if y != ys[0] else mid
		if af == 2 and rows_n >= 2:  # the rim's top just past the head's back
			var xe: int = edge.call(ys[0], false)
			out["back"][Vector2i(xe - 1, ys[0])] = mid
			out["back"][Vector2i(xe, ys[0])] = mid
		if L > 0:
			var x0: int = int(edge.call(ys[0], false)) + inset
			tip.call(Vector2i(x0, ys[0]), -1, out["tip"])
	# the far ear
	if af == 0:
		for y: int in ys:
			var x: int = edge.call(y, true)
			out["back"][Vector2i(x, y)] = mid
			out["back"][Vector2i(x + 1, y)] = mid if y != ys[0] else lit
		if T.get("side", 2) as int >= 2 and rows_n >= 2:
			out["back"][Vector2i(int(edge.call(ys[-1], true)) + 1, ys[-1])] = dark
		if L > 0:
			tip.call(Vector2i(int(edge.call(ys[0], true)) + 1, ys[0]), 1, out["tip"])
	elif af <= 2:  # squished behind the face: a pixel (two at 1) past the cheek, under the face and the hair
		var yy: Array = [ys[-1]] if af == 2 else ys.slice(maxi(0, ys.size() - 2))
		for y: int in yy:
			var x: int = edge.call(y, true)
			out["back"][Vector2i(x, y)] = dark
			out["back"][Vector2i(x + 1, y)] = dark
		if L > 0 and af == 1:
			out["tip"][Vector2i(int(edge.call(ys[0], true)) + 1, ys[0] - 1)] = mid
	return out


# ---- hair that dangles ----

# A loose hair part jostled j = [dir, degree] (UvFolk.jostle), its stiffness falling off down the chain: each pixel moves
# round(degree x t x (1 + dangle% x t)) with t its depth over the deepest's, so the root holds and the far ends travel further. Thrown hard
# (dangle.hard) the extra goes and the outer ends are held back instead; dangle.fill keeps the path each pixel swung through filled.
static func dangle(px: Dictionary, j: Variant, eye_row: int, percent: int) -> Dictionary:
	if not (j is Array) or (j as Array).size() < 2 or int(j[1]) <= 0 or not UvFolk.JOSTLE.has(String(j[0])):
		return px
	var deg := int(j[1])
	var d: Vector2i = UvFolk.JOSTLE[String(j[0])]
	var hair: Array = px.keys()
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
	var dc: Dictionary = conf().get("dangle", {})
	var hard: Dictionary = dc.get("hard", {})
	var is_hard := not hard.is_empty() and deg >= int(hard.get("from", 2))
	if is_hard:
		percent = int(hard.get("percent", percent))
	var out := {}
	var moved := {}
	var swept := {}  # cell -> colour: the path a thrown pixel swung through (dangle.fill)
	for k: Vector2i in hair:  # above the eyes on hanging hair: held
		if not depth.has(k):
			out[k] = px[k]
	for k: Vector2i in hair:
		if not depth.has(k):
			continue
		var dp := int(depth[k])
		var num := deg * dp * (100 * far + percent * dp)
		var den := 100 * far * far
		var m := (2 * num + den) / (2 * den)
		if is_hard:  # thrown hard: the outer ends held back (dangle.hard)
			var tf := float(hard.get("tip_from", 0.7))
			var f := float(dp) / float(far)
			if f > tf:
				m -= roundi(float(hard.get("tip_hold", 1)) * clampf((f - tf) / maxf(0.001, 1.0 - tf), 0.0, 1.0))
			m = clampi(m, 0, deg)
		var t := k + d * m
		if not hanging and t.y >= eye_row - 1:
			t = k
		out[t] = px[k]
		moved[t] = true
		if bool(dc.get("fill", false)):
			for s in range(0, (t - k).length() as int):
				swept[k + d * s] = px[k]
	var fills := {}
	for k: Vector2i in hair:  # a gap closed with the hair beside it (along the push, up to its whole length)
		if out.has(k) or not depth.has(k):
			continue
		for s in range(1, deg + 3):
			if out.has(k - d * s) and out.has(k + d):
				fills[k] = out[k + d]
				break
	out.merge(fills, false)
	out.merge(swept, false)  # redundancy: a thrown strand stays whole along its path (never over a pixel already drawn)
	return out


# How hard the body moves this drawing, 0..3: a pose's own "intensity", else its lean, the hair's push, its air and its motion's speed.
static func intensity(pose: Dictionary) -> int:
	if pose.get("intensity") != null:
		return clampi(int(pose["intensity"]), 0, 3)
	var n := 0
	if absf(float(pose.get("lean", 0) if pose.get("lean") != null else 0)) >= 6.0:
		n += 1
	var j: Variant = pose.get("hair")
	if j is Array and (j as Array).size() >= 2 and int(j[1]) >= 2:
		n += 1
	if float(pose.get("air", 0) if pose.get("air") != null else 0) > 0.0:
		n += 1
	var mo: Variant = pose.get("motion")
	if mo is Dictionary and float((mo as Dictionary).get("velocity", 0)) >= 0.5:
		n += 1
	return clampi(n, 0, 3)


# Curls swaying with the motion (FolkHair.sway_curls), thrown further at a higher intensity (facing.dangle.throw: extra pixels at the
# tip by intensity), the lower curls furthest (the dangle curve). Whole pixels; a gap inside a row closed.
static func sway_curls(px: Dictionary, pose: Dictionary, side: Dictionary, percent: int) -> Dictionary:
	var a := FolkHair.sway_amount(pose, side)
	if px.is_empty():
		return px
	var throw: Array = (conf().get("dangle", {}) as Dictionary).get("throw", [0, 0, 1, 2])
	var extra := int(throw[clampi(intensity(pose), 0, throw.size() - 1)])
	if a == 0 and extra > 0:
		var j: Variant = pose.get("hair")
		if j is Array and (j as Array).size() >= 2:
			a = -1 if String(j[0]) == "left" else (1 if String(j[0]) == "right" else 0)
	if a == 0:
		return px
	a += signi(a) * extra
	var seg := maxi(1, int(side.get("seg", 2)))
	var top := 1 << 20
	var bottom := -(1 << 20)
	for k: Vector2i in px:
		top = mini(top, k.y)
		bottom = maxi(bottom, k.y)
	var last := maxi(1, (bottom - top) / seg)
	var out := {}
	var ks: Array = px.keys()
	ks.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y or (p.y == q.y and p.x < q.x))
	for k: Vector2i in ks:
		var band := (k.y - top) / seg
		var num := absi(a) * band * (100 * last + percent * band)
		var den := 100 * last * last
		var m := (2 * num + den) / (2 * den)
		out[Vector2i(k.x + (m if a > 0 else -m), k.y)] = px[k]
	var fills := {}  # a gap inside a row closed (curls stay one strand)
	for k: Vector2i in out:
		for s in range(1, absi(a) + 2):
			var r := k + Vector2i(s, 0)
			if out.has(r):
				if s > 1:
					for i in range(1, s):
						if not out.has(k + Vector2i(i, 0)) and px.has(k + Vector2i(i, 0) - Vector2i(0, 0)):
							fills[k + Vector2i(i, 0)] = out[k]
				break
	out.merge(fills, false)
	return out


# ---- the hair as a facing shows it ----

# The hair's parts [core, back, front] (hair coordinates; cx the head's middle there) for facing af: from 2 on, each remapped column by
# column (knots K); a front view (0) grows the back side's hair on the front side too (the remapped back half mirrored about the middle,
# the hairline opened in the middle as wide as the face shows it, a column of hair kept at each temple), a slight one (1) the same with
# the front side a column narrower. face: the head's pixels for this facing in hair coordinates (where the hairline may open); ey: the
# eye row in hair coordinates. Lit afterwards by relight (the light never turns with the head).
static func hair_view(parts: Array, cx: int, K: Array, af: int, face: Dictionary, ey: int) -> Array:
	var out: Array = []
	for i in 3:
		out.append(remap_free(parts[i], cx, K))
	if af >= 2:
		return [out[0], out[1], out[2], {}]
	var from := {}  # a pixel grown on the front side -> the pixel it mirrors (for the light)
	var narrow := 1 if af == 1 else 0
	var grown: Array = []
	for i in 3:
		var P: Dictionary = out[i]
		var g := {}
		for k: Vector2i in P:
			if k.x <= cx:
				g[k] = P[k]
		for k: Vector2i in P:
			if k.x < cx:
				var d := 2 * cx - k.x
				if narrow > 0 and d > cx + 1:
					d -= narrow
				var q := Vector2i(d, k.y)
				if not g.has(q):
					g[q] = P[k]
					from[q] = k
		grown.append(g)
	# the hairline: rows over the eyes and the eye rows, opened in the middle as the remapped core opens on the face's front side
	var core: Dictionary = grown[0]
	var src: Dictionary = out[0]
	var rows := {}
	for k: Vector2i in face:
		rows[k.y] = true
	for y: int in rows:
		if y > ey + 1:
			continue
		var hi := -(1 << 20)
		var lo := 1 << 20
		for k: Vector2i in face:
			if k.y == y:
				hi = maxi(hi, k.x)
				lo = mini(lo, k.x)
		var open := 0
		for x in range(cx + 1, hi + 1):
			if face.has(Vector2i(x, y)) and not src.has(Vector2i(x, y)):
				open += 1
		if open <= 0:
			continue
		var r := mini(open, maxi(0, mini(cx - lo, hi - cx) - 1))
		for x in range(cx - r + narrow, cx + r + 1):
			var q := Vector2i(x, y)
			if face.has(q):
				core.erase(q)
	return [_tidy(grown[0]), _tidy(grown[1]), _tidy(grown[2]), from]


# The hair lit by the world's light. FolkHair.shade_base lights a hair from the head drawing's side: a highlight a row under the crown's top
# just left of the middle (columns cx - 2 .. cx + 1), the strands' left edges below the eyes a step down. A pixel keeps its own tone (the
# strands, streaks and curls) less the light its source place had and plus the light its new place has: a pixel grown from another
# (hair_view) or, with mir (the head is mirrored after), every pixel, whose screen place is the mirror of its place here. Tones: the
# hair's colours by brightness.
static func relight(parts: Array, from: Dictionary, mir: bool, ey: int, cx: int) -> Array:
	if from.is_empty() and not mir:
		return parts
	var all := {}
	for i in 3:
		for k: Vector2i in parts[i]:
			all[k] = parts[i][k]
	var seen := {}
	for k: Vector2i in all:
		var c: Color = all[k]
		seen[c.to_rgba32()] = c
	var pal: Array = seen.values()
	pal.sort_custom(func(a: Color, b: Color) -> bool: return UvFolkFace.luma(a) < UvFolkFace.luma(b) or (UvFolkFace.luma(a) == UvFolkFace.luma(b) and a.to_rgba32() < b.to_rgba32()))
	if pal.size() < 2:
		return parts
	var idx := {}
	for i in pal.size():
		idx[(pal[i] as Color).to_rgba32()] = i
	var tops := {}
	for k: Vector2i in all:
		tops[k.x] = mini(int(tops.get(k.x, 1 << 20)), k.y)
	# the drawing's light at a place: +1 the crown's highlight, -1 a shaded left edge; flipped: as the mirror shows it on screen
	var light := func(k: Vector2i, flipped: bool) -> int:
		var x := 2 * cx - k.x if flipped else k.x
		var side := 1 if flipped else -1
		if k.y > ey and not all.has(k + Vector2i(side, 0)):
			return -1
		if k.y - int(tops.get(k.x, -99)) == 1 and x >= cx - 2 and x <= cx + 1:
			return 1
		return 0
	var out: Array = []
	for i in 3:
		var P: Dictionary = parts[i]
		var Q := {}
		for k: Vector2i in P:
			var t := int(idx[(P[k] as Color).to_rgba32()])
			if from.has(k) or mir:
				var s: Vector2i = from.get(k, k)
				t = clampi(t - int(light.call(s, false)) + int(light.call(k, mir)), 0, pal.size() - 1)
			Q[k] = pal[t]
		out.append(Q)
	return out


# ---- the head as a facing shows it ----

# The head for this pose: {"back": hair behind the body (cell pixels), "layers": [[name, cell pixels, Vector2i.ZERO, owner], ...], "neck":
# a necklace (cell pixels, drawn over the collar), "facing"} bottom to top: far ears, the face, its shading and marks, the brows and
# marks under the eyes, a beard, the near ear, the hair's core, the eyes, glasses or a patch, the earrings, the front strands (or a whole
# hair), the ears' tips, the helmet (or the wrapped circlet). As UvFolk.head_stack and FolkFaces.head_layers, by the facing; a head the
# face kit draws (FolkFaceKit.on) is its view and its components.
static func build(fig: Dictionary, ctx: Dictionary, pose: Dictionary, sub: Dictionary, neck: Vector2i) -> Dictionary:
	var f0 := of(pose)
	var f := f0
	var kit := FolkFaceKit.on(fig, ctx)
	var glance := 0
	if not kit and FolkFaceKit.eye_facing(absi(f)) != absi(f):  # a drawn head's small turn: its eyes as it glances from, shaded
		var ea := FolkFaceKit.eye_facing(absi(f))
		glance = signi(f) * signi(absi(f) - ea)
		f = signi(f) * ea
	var af := absi(f)
	var mir := f < 0
	var P := mirrored(pose) if mir else pose
	if glance != 0:
		P = P.duplicate()
		P["_glance"] = glance * (-1 if mir else 1)
	var P0 := P.duplicate()
	P0["turn"] = 0
	var V := FolkFaceKit.view(fig, ctx, af, mir) if kit else view(ctx, af)
	var K: Array = V["knots"] if not kit else kit_knots(ctx, V)
	var pct := int((conf().get("dangle", {}) as Dictionary).get("percent", 60))
	var at: Vector2i = neck + (ctx["head_at"] as Vector2i)
	var stack: Array = []  # [pixels, top-left, owner, name]
	var back := {}
	var hparts: Array = []
	var hair_dark: Variant = null
	if not (ctx["hair"] as Dictionary).is_empty() and ctx.has("hair_parts"):
		var ha: Vector2i = ctx["hair_at"]
		var hj: Variant = FolkMaterials.hair_of(fig, ctx, P, FolkMaterials.HAIR)
		if ctx.has("hair_side"):
			hj = FolkHair.motion(hj, ctx["hair_side"])
		var eh := (ctx["head_at"] as Vector2i).y + (ctx["eye_at"] as Vector2i).y - ha.y
		var tl := neck + ha
		var cx := neck.x - tl.x
		var hk := _hair_key(af, mir) + (100 if kit else 0)  # the still hair for this facing, once a look
		if not ctx.has("_hair_view"):
			ctx["_hair_view"] = {}
		var hv: Dictionary = ctx["_hair_view"]
		if not hv.has(hk):
			var face_h := {}  # the head as this facing shows it, in hair coordinates
			var dh := (ctx["head_at"] as Vector2i) - ha
			for k: Vector2i in V["head"]:
				face_h[k + dh] = true
			var parts: Array = ctx["hair_parts"]
			var vv := hair_view(parts, cx, K, af, face_h, eh)
			hv[hk] = relight([vv[0], vv[1], vv[2]], vv[3], mir, eh, cx)
		var still: Array = hv[hk]
		var hb := FolkHair.held_together(still[1], hj, func(q: Dictionary, jj: Variant) -> Dictionary: return dangle(q, jj, eh, pct), still[0])  # no tuft thrown loose
		var hf := FolkHair.held_together(still[2], hj, func(q: Dictionary, jj: Variant) -> Dictionary: return dangle(q, jj, eh, pct), still[0])
		if ctx.has("hair_side") and int((ctx["hair_side"] as Dictionary).get("sway", 0)) > 0:
			hb = sway_curls(hb, P, ctx["hair_side"], pct)
			hf = sway_curls(hf, P, ctx["hair_side"], pct)
		if af >= 1:  # a forward swing holds the back strands at the back, not hidden behind the body (FolkHair.held_behind)
			hb = FolkHair.held_behind(still[1], hb, hj)
		hparts = [still[0], hb, hf, tl]
		back = _abs(hparts[1], tl)
		hair_dark = _darkest(still[0])
		if kit:  # the core covers the face where it lies (no eye under it): in head coordinates
			var F2: Dictionary = (V["face"] as Dictionary).duplicate()
			var cov := {}
			var d2 := tl - at
			for k: Vector2i in still[0]:
				cov[k + d2] = true
			F2["covered"] = cov
			V = V.duplicate()
			V["face"] = F2
	var eyes_layer: Array = []
	var ear: Dictionary = {}
	var over := {}
	var have_face := not (ctx["head"] as Dictionary).is_empty()
	if have_face:
		var jostled := FolkHair.held_together(V["head"], FolkMaterials.hair_of(fig, ctx, P, FolkMaterials.HEAD), func(q: Dictionary, jj: Variant) -> Dictionary:
				return UvFolk.jostle_lag(q, V.get("hair_mask", {}), jj, P.get("hair_lag"), (ctx["eye_at"] as Vector2i).y, V.get("head_still")))  # no tuft thrown loose; the middle lags (hair_lag)
		if ears_shown(fig, ctx):
			ear = ears(fig, V, af)
			if not (ear["back"] as Dictionary).is_empty():
				stack.append([ear["back"], at, FolkMaterials.HEAD, "ears_back"])
		stack.append([jostled, at, FolkMaterials.HEAD, "face"])
		var shade_px: Dictionary = UvFolkFace.pixels(V, P0, jostled)
		stack.append([shade_px, at, FolkMaterials.HEAD, "face_shade"])
		if kit:
			var acc := FolkFaceKit.accessories(V, ear, shade_px)
			var under: Dictionary = (acc[2] as Dictionary).duplicate()  # make-up (eyeshadow) under the brows
			under.merge(FolkFaceKit.brows(V, hair_dark), true)
			under.merge(acc[0], true)
			if not under.is_empty():
				stack.append([under, at, FolkMaterials.HEAD, "face_kit"])
			over = acc[1]
		if not ear.is_empty() and not (ear["near"] as Dictionary).is_empty() and (ear["tip"] as Dictionary).is_empty():
			stack.append([ear["near"], at, FolkMaterials.HEAD, "ears"])  # a round ear under the hair
		if ctx.has("beard"):
			var bl := FolkHair.beard_layer(ctx, P, neck)
			stack.append([remap_free(bl[0], neck.x - (bl[1] as Vector2i).x, K), bl[1], bl[2], "beard"])
		var which: Variant = sub.get("eyes") if sub.get("eyes") else (P.get("eyes") if P.get("eyes") else ctx["eye"])
		if which:
			var el := FolkFaceKit.eyes(V, String(which), P, jostled, af) if kit else eyes(V, String(which), P, jostled, af)
			eyes_layer = [el, at, FolkMaterials.EYES, "eyes"]
	var trinkets: Array = []  # over the eyes, under the front strands: glasses or a patch, the earrings
	if not over.is_empty():
		trinkets.append([over, at, FolkMaterials.HEAD, "face_over"])
	if kit and not ear.is_empty():
		var er := FolkJewelry.earrings(fig, ctx, P, V["kit"]["spec"], FolkFaceKit.lobes(ear, int(V["m"])), Vector2i.ZERO, false)
		if not er.is_empty():
			trinkets.append([er, at, FolkMaterials.HEAD, "earrings"])
	if not hparts.is_empty():
		stack.append([hparts[0], hparts[3], FolkMaterials.HAIR, "hair_core"])
		if not ear.is_empty() and not (ear["near"] as Dictionary).is_empty() and not (ear["tip"] as Dictionary).is_empty():
			stack.append([ear["near"], at, FolkMaterials.HEAD, "ears"])  # a pointed ear through the hair
		if not eyes_layer.is_empty():
			stack.append(eyes_layer)
		stack.append_array(trinkets)
		stack.append([hparts[2], hparts[3], FolkMaterials.HAIR, "hair_front"])
	else:
		if not ear.is_empty() and not (ear["near"] as Dictionary).is_empty() and not (ear["tip"] as Dictionary).is_empty():
			stack.append([ear["near"], at, FolkMaterials.HEAD, "ears"])
		if not eyes_layer.is_empty():
			stack.append(eyes_layer)
		stack.append_array(trinkets)
	if not (ctx["hair"] as Dictionary).is_empty() and hparts.is_empty():
		var ha2: Vector2i = ctx["hair_at"]
		var hj2: Variant = FolkMaterials.hair_of(fig, ctx, P, FolkMaterials.HAIR)
		var ey2 := (ctx["head_at"] as Vector2i).y + (ctx["eye_at"] as Vector2i).y - ha2.y
		var hp2 := FolkHair.held_together(ctx["hair"], hj2, func(q: Dictionary, jj: Variant) -> Dictionary: return UvFolk.jostle_lag(q, null, jj, P.get("hair_lag"), ey2, ctx.get("hair_still")))  # no tuft thrown loose; the middle lags
		stack.append([remap_free(hp2, neck.x - (neck + ha2).x, K), neck + ha2, FolkMaterials.HAIR, "hair"])
	if not ear.is_empty() and not (ear["tip"] as Dictionary).is_empty():
		stack.append([ear["tip"], at, FolkMaterials.HEAD, "ear_tips"])
	if not (ctx["helm"] as Dictionary).is_empty():
		var HS: Dictionary = ctx.get("helm_sway", {})
		var hs: Array = HS.get(FolkGarb.tip_sway(fig, P, sub), [ctx["helm"], Vector2i.ZERO])  # a garb hat's tip swings with the hair
		var htl: Vector2i = neck + (ctx["helm_at"] as Vector2i) + (hs[1] as Vector2i) + PartData.v2(P.get("hat", [0, 0]))
		var hpx := remap_free(hs[0], neck.x - htl.x, K)
		var hs0: Array = HS.get(FolkGarb.sway_of(fig, P, sub), [ctx["helm"], Vector2i.ZERO])
		if hs0 != hs:  # the swung tip held on: a drawing whose tip comes off at this facing keeps the speed's tip (FolkHair.held_together's rule)
			var htl0: Vector2i = neck + (ctx["helm_at"] as Vector2i) + (hs0[1] as Vector2i) + PartData.v2(P.get("hat", [0, 0]))
			var hpx0 := remap_free(hs0[0], neck.x - htl0.x, K)
			if FolkHair.pieces(hpx) > FolkHair.pieces(hpx0):
				hpx = hpx0
				htl = htl0
		stack.append([hpx, htl, FolkMaterials.HELM, "helm"])
	var layers: Array = []
	for hl: Array in stack:
		layers.append([hl[3], hl[0], hl[1], hl[2]])
	if not ctx.has("_circlet") and not (ctx["helm"] as Dictionary).is_empty():
		FolkFaces.circlet(fig, ctx, P0, 0)  # the wrapped circlet's config, once a look, on the shared ctx (the tree that prepared it holds the expanded figure)
	V["_circlet"] = ctx.get("_circlet", {})
	FolkFaces.head_layers(fig, V, P0, 0, layers)  # bags, dirt, blood on the face; a wrapped circlet's band (its front on the nose's line)
	var out: Array = []
	for L: Array in layers:
		var px := _abs(L[1], L[2])
		out.append([L[0], _mirror(px, neck.x) if mir else px, Vector2i.ZERO, L[3]])
	return {"back": _mirror(back, neck.x) if mir else back, "layers": out, "facing": f0, "kit": kit}


static func _hair_key(af: int, mir: bool) -> int:
	return af * 2 + (1 if mir else 0)


static func _darkest(px: Dictionary) -> Variant:
	var best: Variant = null
	for k: Vector2i in px:
		var c: Color = px[k]
		if best == null or UvFolkFace.luma(c) < UvFolkFace.luma(best):
			best = c
	return best


# The hair's (a beard's, a hat's) knots for a kit's head: where the head drawing has its back edge, near eye, nose, far eye and front edge
# (the hair was made for it) and where the kit's facing puts them (the near eye's back column, the far eye's front one).
static func kit_knots(ctx: Dictionary, V: Dictionary) -> Array:
	var W := view(ctx, 2)  # the drawing as it is
	var KA: Dictionary = V["kit"]
	var en: Dictionary = KA["eye_near"]
	var ef: Dictionary = KA["eye_far"]
	var ey: int = KA["ey"]
	var cols: Dictionary = KA["cols"]
	var near_d: int = int(en["cols"][0]) if en["shown"] and not (en["cols"] as Array).is_empty() else (KA["nose"] as Vector2i).x - 2
	var back := 1 << 20
	var front := -(1 << 20)
	for y in range(ey - 1, ey + 2):  # the head's back and front round the eyes (a profile's nose and skull)
		if cols.has(y):
			back = mini(back, int(cols[y][0]))
			front = maxi(front, int(cols[y][1]))
	var pairs: Array = [[int(W["lo"]), back], [int(W["near0"]), near_d], [int(W["nose0"]), (KA["nose"] as Vector2i).x]]
	if ef["shown"]:
		pairs.append([int(W["far0"]), int(ef["front"])])
	pairs.append([int(W["hi"]), front])
	return knots_of(pairs)


static func _abs(px: Dictionary, tl: Vector2i) -> Dictionary:
	var out := {}
	for k: Vector2i in px:
		out[k + tl] = px[k]
	return out


static func _mirror(px: Dictionary, cx: int) -> Dictionary:
	var out := {}
	for k: Vector2i in px:
		out[Vector2i(2 * cx - k.x, k.y)] = px[k]
	return out
