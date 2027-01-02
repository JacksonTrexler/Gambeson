class_name FolkFaces
extends RefCounted

# Faces as parameters, injuries and a wrapped circlet on the live part tree (docs/folk/faces.md; Jackson, 2026-12-27: "implement as
# parameters for eyes: how eyes can dynamically present", "keep nose / mouth components subtle", "injured: face 'dirty' with degree
# depending on max hp. / bloodied ... blood component added to a skin component", "curve tiara hat to fit head better").
#
# Everything here is a pose key, so emotes (FolkFx steps) and a unit's state (FolkTree.injure) set it and the tree's cut draws it:
#   lid 0..4 (or open, slight, half, severe, closed): how open the eyes are, drawn from the figure's own eye colours; closed is a
#     skin-toned shaded horizontal line, not the eye's opaque vertical pixels. squint 0..2: a crease over the eye, the lid pulled down.
#     bags 0..2: shading under the eyes. The lids stay where the face is while the eyes look (gaze 12: looking down under the lids).
#   dirt 0..3: smudges on the face. blood 0..3: blood running on bare skin (the forehead, then down the near arm, then the far arm).
#   blood_nose, blood_mouth: blood under the nose, from the mouth's corner (only with a nose, a mouth). The figure's "blood" colour,
#     else its species' (Assets/rigs/folk.d/76-faces.json faces.blood).
# Runtime only: the Python reference (Util/folk.py) draws none of these keys (no old figure or animation uses them).

const UNDER := 9  # a lid depth: the eye's own pixel half under the lid (its colour mixed with the lid's dark edge: UvFolkFace.eyes)
const LIDS := ["open", "slight", "half", "severe", "closed"]
# an old eye set's name -> [lid, squint] when a pose asks for parameters on top of it
const NAMED := {"open": [0, 0], "wide": [0, 0], "half": [2, 0], "droopy": [2, 0], "closed": [4, 0], "squint": [1, 1], "slight": [1, 0], "severe": [3, 0], "shut": [4, 0]}


static func conf() -> Dictionary:
	return UvFolk.R().get("faces", {})


# The pose's eye openness 0..4, or -1 when it asks for none (the eye set is drawn as it always was).
static func lid_of(pose: Dictionary, which: String) -> int:
	var l: Variant = pose.get("lid")
	if l is String:
		return LIDS.find(l)
	if l != null:
		return clampi(int(l), 0, 4)
	if which in ["slight", "severe", "shut"] or pose.get("squint") != null:
		return int(NAMED.get(which, [0, 0])[0])
	return -1


# The eye set made from parameters: {"e": {set place: colour}, "lid": {set place: depth}} in the eye set's coordinates (left eye column
# 0, right eye column 3, rows 0 and 1, -1 the brow), or {} when the pose asks for none. The eye's colours are the figure's own set's
# (its eye colour, a monster's two tones). lid: shading of the skin under it (UvFolkFace.shaded depths; placed by UvFolkFace.eyes, held
# on the face while the eye itself looks).
static func eye_set(ctx: Dictionary, which: String, pose: Dictionary) -> Dictionary:
	var lid := lid_of(pose, which)
	if lid < 0:
		return {}
	var sq := clampi(int(pose.get("squint", NAMED.get(which, [0, 0])[1])), 0, 2)
	var base_name := "open"  # the figure's own eye colours: its default set unless that is a lid variant (a monster's two tones)
	var dflt := String(ctx["eye"]) if ctx.get("eye") else ""
	if dflt != "" and not NAMED.has(dflt):
		base_name = dflt
	if not NAMED.has(which) and ResourceLoader.exists(UvFigure.UV + "eyes/eyes-%s-ai.png" % which):
		base_name = which
	var base := UvFolk._eyes(ctx, base_name)
	var top: Color = base.get(Vector2i(0, 0), base.get(Vector2i(0, 1), Color.BLACK))
	var bot: Color = base.get(Vector2i(0, 1), top)
	if sq > 0:
		lid = maxi(lid, sq)  # a squint narrows the eye at least that much
	var e := {}
	var dp := {}
	var alt := {}
	for side: int in [0, 1]:
		var x := 0 if side == 0 else 3
		var out := -1 if side == 0 else 1  # away from the nose
		match lid:
			0:
				e[Vector2i(x, 0)] = top
				e[Vector2i(x, 1)] = bot
			1:  # slight: the upper lid's edge half over the eye's top
				e[Vector2i(x, 0)] = top
				dp[Vector2i(x, 0)] = UNDER
				e[Vector2i(x, 1)] = bot
			2:  # half: the lid's dark edge where the eye's top was
				dp[Vector2i(x, 0)] = 2
				e[Vector2i(x, 1)] = bot
			3:  # severe: the lid the skin itself, a sliver of eye under it, the lashes running out
				dp[Vector2i(x, 0)] = 0
				e[Vector2i(x, 1)] = bot
				dp[Vector2i(x, 1)] = UNDER
				dp[Vector2i(x + out, 1)] = 1
				alt[Vector2i(x + out, 1)] = Vector2i(x - out, 1)
			_:  # closed: the eye's spot skin, a shaded horizontal lash line
				dp[Vector2i(x, 0)] = 0
				dp[Vector2i(x, 1)] = 2
				dp[Vector2i(x + out, 1)] = 2
				alt[Vector2i(x + out, 1)] = Vector2i(x - out, 1)  # off the face that way (the face's edge): the line runs in
		if sq >= 1:  # the brow pulled down over it
			dp[Vector2i(x, -1)] = 1
		if sq >= 2:
			dp[Vector2i(x - out, -1)] = 1
	for k: Vector2i in dp:
		if not e.has(k):
			e[k] = Color.BLACK  # (placed as shading: UvFolkFace.eyes reads lid for these)
	return {"e": e, "lid": dp, "still_y": lid > 0, "alt": alt}


# ---- the head: bags, dirt, the face's blood; the circlet wrapped round the head ----

# The head's layers (UvFolk.head_stack, renamed [name, pixels, top-left, owner]) changed for this pose: a "face_marks" layer after the
# face's shading (bags under the eyes, dirt, blood from the brow, nose and mouth), under the eyes; a wrapped circlet's band for the helm.
static func head_layers(fig: Dictionary, ctx: Dictionary, pose: Dictionary, turn: int, layers: Array) -> void:
	var fi := -1
	var hi := -1
	for i in layers.size():
		if layers[i][0] == "face_shade":
			fi = i
		elif layers[i][0] == "helm":
			hi = i
	if hi >= 0:
		var band := circlet(fig, ctx, pose, turn)
		if not band.is_empty() and fi >= 0:  # in the head's coordinates, jolted with the hat
			layers[hi] = ["helm", band, (layers[fi][2] as Vector2i) + PartData.v2(pose.get("hat", [0, 0])), layers[hi][3]]
	if fi < 0:
		return
	var marks := face_marks(fig, ctx, pose, turn, layers[fi - 1][1] if layers[fi - 1][0] == "face" else {})
	if not marks.is_empty():
		layers.insert(fi + 1, ["face_marks", marks, layers[fi][2], FolkMaterials.HEAD])


static func _skin(f: Dictionary, face_px: Dictionary, k: Vector2i) -> Variant:
	var c: Variant = UvFolkFace.skin_at(f, k)
	if c == null or not UvFolkFace._same(face_px.get(k), (f["px"] as Dictionary).get(k)) or (f["covered"] as Dictionary).has(k):
		return null
	return c


static func mix(a: Color, b: Color, k: int) -> Color:  # a toward b by k / 256, integer maths
	return Color8((a.r8 * (256 - k) + b.r8 * k) >> 8, (a.g8 * (256 - k) + b.g8 * k) >> 8, (a.b8 * (256 - k) + b.b8 * k) >> 8, a.a8)


static func blood_color(fig: Dictionary) -> Color:
	if fig.get("blood"):
		return Color(String(fig["blood"]))
	var B: Dictionary = conf().get("blood", {})
	return Color(String((B.get("species", {}) as Dictionary).get(String(fig.get("species", "")), B.get("default", "#8e1b1b"))))


# Stable small hash for where dirt goes.
static func _h(x: int, y: int, s: int) -> int:
	var v := (x * 73856093) ^ (y * 19349663) ^ (s * 83492791)
	v = (v ^ (v >> 13)) * 1274126177
	return absi(v ^ (v >> 16)) & 0xffff


# {head place: colour}: the marks over the face for this pose, in the head drawing's coordinates.
static func face_marks(fig: Dictionary, ctx: Dictionary, pose: Dictionary, turn: int, face_px: Dictionary) -> Dictionary:
	var f: Dictionary = ctx.get("face", {})
	if f.is_empty():
		return {}
	var C := conf()
	var out := {}
	var e: Vector2i = ctx["eye_at"]
	var gap := int(ctx["gap"])
	var sh := signi(turn)
	var px: Dictionary = f["px"]
	# bags under the eyes (exhausted): shading on the row under each eye, a pixel out from it at 2
	var mouth_px: Dictionary = UvFolkFace.marks(f, pose)[1]
	var bags := clampi(int(pose.get("bags", 0)), 0, 2)
	if bags > 0:
		for side: int in [0, 1]:
			if absi(turn) == 2 and side == (1 if turn > 0 else 0):
				continue  # round the head
			var x := e.x + (0 if side == 0 else gap) + sh
			var o := -1 if side == 0 else 1
			var pts := [[Vector2i(x, e.y + 2), bags]]
			if bags >= 2:
				pts.append([Vector2i(x + o, e.y + 2), 1])
			for pt: Array in pts:
				var c: Variant = _skin(f, face_px, pt[0])
				var by_mouth := false
				for q: Vector2i in [pt[0] + Vector2i.LEFT, pt[0] + Vector2i.RIGHT, pt[0]]:
					by_mouth = by_mouth or (mouth_px as Dictionary).has(q)
				if c != null and not by_mouth:  # never running into the mouth (a long mouth)
					out[pt[0]] = UvFolkFace.shaded(c, int(pt[1]))
	# dirt: smudges on the face's skin, more the more of its health is gone (faces.dirt.spots: [dx, dy] from the eyes' spot, each level's
	# smudges added to the last's; a column past the right eye counts from the head's own gap), skin only, never on the mouth
	var dirt := clampi(int(pose.get("dirt", 0)), 0, 3)
	if dirt > 0:
		var D: Dictionary = C.get("dirt", {})
		var dc := Color(String(D.get("color", "#4a3a28")))
		var mix_k: Array = D.get("mix", [0, 72, 88, 104])
		var spots: Array = D.get("spots", [[], [[3, 2], [4, 1]], [[-1, 2], [-1, 1], [1, -1]], [[2, -1], [3, -1], [0, 2], [4, 2]]])
		for lv in range(1, dirt + 1):
			for sp: Array in spots[lv]:
				var dx := int(sp[0])
				var k := Vector2i(e.x + (dx + gap - 3 if dx >= 3 else dx) + sh, e.y + int(sp[1]))
				var c: Variant = _skin(f, face_px, k)
				if c == null or out.has(k) or (mouth_px as Dictionary).has(k):
					continue
				out[k] = mix(c, dc, int(mix_k[dirt]) - (lv - 1) * 8)
	var bc := blood_color(fig)
	# blood from the brow: down from the hairline beside the front eye, longer the worse
	var blood := clampi(int(pose.get("blood", 0)), 0, 3)
	if blood > 0:
		var col := e.x + gap + 1 + sh
		if _skin(f, face_px, Vector2i(col, e.y)) == null:
			col -= 1
		var y0 := -1
		for y in range(e.y - 4, e.y + 3):
			if _skin(f, face_px, Vector2i(col, y)) != null:
				y0 = y
				break
		if y0 >= 0:
			var n := 1 + blood
			for i in n:
				var k := Vector2i(col, y0 + i)
				var c: Variant = _skin(f, face_px, k)
				if c == null:
					break
				out[k] = mix(c, bc, 230 - i * 26)
	var mm := UvFolkFace.marks(f, pose)
	if pose.get("blood_nose") and String(f["nose"]) != "none":
		var n0: Vector2i = (f["nose_at"] as Vector2i) + Vector2i(sh, 0)
		for i in [1, 2] if int(pose["blood_nose"]) >= 2 else [1]:
			var k := n0 + Vector2i(0, i)
			var c: Variant = _skin(f, face_px, k)
			if c != null and not (mm[1] as Dictionary).has(k):
				out[k] = mix(c, bc, 220 - (i - 1) * 40)
	if pose.get("blood_mouth") and String(f["mouth"]) != "none":
		var corner := Vector2i(-999, 0)  # the mouth's front corner as drawn now (its rightmost mark), else its spot
		for k: Vector2i in mm[1]:
			if k.x > corner.x:
				corner = k
		if corner.x == -999:
			corner = (f["mouth_at"] as Vector2i) + Vector2i(sh, 0)
		var trail: Array = [corner + Vector2i(1, 0), corner + Vector2i(1, 1), corner + Vector2i(1, 2)]  # the corner, then down the chin
		for i in (3 if int(pose["blood_mouth"]) >= 2 else 2):
			var k: Vector2i = trail[i]
			var c: Variant = _skin(f, face_px, k)
			if c == null or (mm[1] as Dictionary).has(k):
				break
			out[k] = mix(c, bc, 220 - i * 36)
	return out


# ---- the body: blood on bare skin ----

# The skin texels of each of the figure's textures: {texture index: {Vector2i texel: true}} (its sidecar's skin tones).
static func _skin_texels(fig: Dictionary, ctx: Dictionary) -> Dictionary:
	if ctx.has("_skin_texels"):
		return ctx["_skin_texels"]
	var out := {}
	var ts: Array = fig.get("textures", [])
	for i in ts.size():
		var p := UvFigure.part(ts[i])
		var tones: Array = (p.materials().get("skin", []) as Array).filter(func(t: Variant) -> bool: return t != null)
		var m := {}
		if not tones.is_empty():
			var tol := int(p.info().get("tolerance", PartData.table("spec").get("tolerance", 1)))
			var raw := PartOps.pixels(p.image())
			for k: Vector2i in raw:
				if UvFolkFace._near(raw[k], tones, tol) >= 0:
					m[k] = true
		out[i] = m
	ctx["_skin_texels"] = out
	return out


# Blood running down bare skin, inserted over each bloodied limb's layer (same joint): from blood 2 the near arm, from 3 the far arm too.
# A trail down the limb's skin pixels in one column (the one nearest its middle with the most skin), deep at its top, thinning, a drop
# on the hand below it.
static func body_layers(fig: Dictionary, ctx: Dictionary, pose: Dictionary, placed: Array) -> void:
	var blood := clampi(int(pose.get("blood", 0)), 0, 3)
	if blood < 2:
		return
	var sk := _skin_texels(fig, ctx)
	var bc := blood_color(fig)
	var limbs: Array = ["forearm_r", "upper_arm_r"] if blood == 2 else ["forearm_r", "upper_arm_r", "forearm_l", "upper_arm_l"]
	for nm: String in limbs:
		var at := -1
		for i in placed.size():
			if String(placed[i]["name"]) == nm:
				at = i
				break
		if at < 0:
			continue
		var L: Dictionary = placed[at]
		var own: Dictionary = L.get("own", {})
		var cols := {}
		for k: Vector2i in L["px"]:
			if own.has(k):
				var o: Vector3i = own[k]
				if ((sk.get(o.x, {}) as Dictionary).has(Vector2i(o.y, o.z))):
					if not cols.has(k.x):
						cols[k.x] = []
					cols[k.x].append(k)
		if cols.is_empty():
			continue
		var best := -1
		var xs: Array = cols.keys()
		xs.sort()
		for x: int in xs:
			if best < 0 or (cols[x] as Array).size() > (cols[best] as Array).size():
				best = x
		var line: Array = cols[best]
		line.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y)
		var n := mini(line.size(), 1 + blood)
		var start := maxi(0, (line.size() - n) / 2 - (1 if nm.begins_with("upper") else 0))
		var px := {}
		for i in n:
			var k: Vector2i = line[start + i]
			px[k] = mix(L["px"][k], bc, 224 - i * 28)
		placed.insert(at + 1, FolkTreePose._layer(nm + ":blood", L["node"], px))


# ---- the circlet: a band wrapping the head ----

# A garb circlet's band (no horns, or "wrap": true in the figure's garb) drawn for this pose in the head drawing's coordinates: the row
# two over the eyes, its front (the face's middle, the nose's column) lowest and the band rising a row toward the sides as it wraps round
# (two when the head looks down, flat when it looks up), its front following the head's turn and the way it faces (tilt, look), lit at
# the front, a tone down along the sides, darkest where it goes round; a tiara's peak and gem at the front. {} : not a wrapped circlet.
static func circlet(fig: Dictionary, ctx: Dictionary, pose: Dictionary, turn: int) -> Dictionary:
	if (ctx["head"] as Dictionary).is_empty():
		return {}
	if not ctx.has("_circlet"):  # once a look (the tree that prepared it holds the expanded figure; later trees of the look share ctx)
		ctx["_circlet"] = {}
		if fig.get("helmet") and String(fig["helmet"]).contains("circlet"):
			var side := UvFigure.part(fig["helmet"]).info()
			if side.has("garb") and side.has("garb_head"):
				var raw: Dictionary = (fig.get("garb", {}) as Dictionary).get("circlet", {}) if fig.get("garb") is Dictionary else {}
				var c0 := FolkGarb.norm(side["garb"], FolkGarb.CIRCLET)
				if bool(raw.get("wrap", int(c0["horns"]) == 0)):
					ctx["_circlet"] = c0
	var cfg: Dictionary = ctx["_circlet"]
	if cfg.is_empty():
		return {}
	var pal := FolkGarb.circlet_pal(cfg)
	var ts: Array = (pal["circlet"] as Array).duplicate()
	ts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] * 299 + a[1] * 587 + a[2] * 114 > b[0] * 299 + b[1] * 587 + b[2] * 114)  # lightest first
	var head: Dictionary = ctx["head"]
	var e: Vector2i = ctx["eye_at"]
	var cy := e.y - 2
	var xs: Array = []
	for p: Vector2i in head:
		if p.y == cy:
			xs.append(p.x)
	if xs.is_empty():
		return {}
	xs.sort()
	var x0: int = int(xs[0]) - 1
	var x1: int = int(xs[-1]) + 1
	# where the front is and how the head faces
	var fc := e.x + (int(ctx["gap"]) + 1) / 2 + signi(turn) + (signi(turn) if absi(turn) == 2 else 0)
	if ctx.has("front_x"):  # the facing model's nose line (folk_facing.gd)
		fc = int(ctx["front_x"])
	var dir := -1
	if pose.get("tilt") != null:
		dir = posmod(int(pose["tilt"]), 16)
	var look := String(pose.get("look", ""))
	if look != "":
		var lv := UvFigure.look(look)
		fc += signi(lv.x)
		if dir < 0 and lv.y != 0:
			dir = 4 if lv.y < 0 else 12
	var curve := 1
	if dir >= 0:
		var a := UvFolk.rad(float(dir) * 22.5)
		fc += UvFolk.rnd(UvFolk.cosq(a))
		curve = clampi(1 - UvFolk.rnd(UvFolk.sinq(a)), 0, 2)
	fc = clampi(fc, x0 + 1, x1 - 1)
	var col := func(i: int) -> Color:
		var c: Array = ts[clampi(i, 0, ts.size() - 1)]
		return Color8(c[0], c[1], c[2], 255)
	var yat := func(x: int) -> int: return _band_y(x, fc, x0, x1, cy, curve)
	var out := {}
	for x in range(x0, x1 + 1):
		var d := absi(x - fc)
		var t := 0 if d == 0 else (1 if d <= 2 else 2)
		if x == x0 or x == x1:
			t = 3
		elif x < fc and fc - x0 >= 4 and x == x0 + 1:
			t = 2
		out[Vector2i(x, yat.call(x))] = col.call(t)
	var pk := int(cfg.get("peak", 0))
	var top: int = yat.call(fc)
	if pk > 0:
		var pts: Array = [[Vector2i(fc - 1, yat.call(fc - 1) - 1), 1], [Vector2i(fc, top - 1), 0], [Vector2i(fc + 1, yat.call(fc + 1) - 1), 2]]
		if pk >= 2:
			pts.append([Vector2i(fc, top - 2), 0])
		if pk >= 3:
			pts.append([Vector2i(fc, top - 3), 1])
			for s: int in [-3, 3]:
				var x := fc + s
				if x > x0 and x < x1:
					pts.append([Vector2i(x, yat.call(x) - 1), 2 if s < 0 else 1])
		for pt: Array in pts:
			out[pt[0]] = col.call(pt[1])
	if String(cfg["gem"]) != "":
		var g: Array = (pal["circlet_gem"] as Array).duplicate()
		g.sort_custom(func(a: Array, b: Array) -> bool: return a[0] * 299 + a[1] * 587 + a[2] * 114 > b[0] * 299 + b[1] * 587 + b[2] * 114)
		var gems: Array = [[Vector2i(fc, top - 1), 1], [Vector2i(fc, top), 2]] if pk > 0 else [[Vector2i(fc, top), 1]]
		for pt: Array in gems:
			var c: Array = g[clampi(int(pt[1]), 0, g.size() - 1)]
			out[pt[0]] = Color8(c[0], c[1], c[2], 255)
	return out


# The band's row at column x: the front (fc) lowest, rising toward either end by up to curve rows, in whole steps.
static func _band_y(x: int, fc: int, x0: int, x1: int, cy: int, curve: int) -> int:
	var d := absi(x - fc)
	var span := (fc - x0) if x < fc else (x1 - fc)
	if d == 0 or span <= 0:
		return cy
	return cy - clampi((curve * d * 2 + span) / (2 * span), 0, curve)


# ---- a unit's state as pose keys (Unit: its health and the blows it took) ----

# How dirty its face is, 0..3, by the share of its health gone (faces.dirt.lost: the shares out of 100 where each level starts).
static func dirt_level(hp: float, max_hp: float) -> int:
	if max_hp <= 0.0:
		return 0
	var lost := 100.0 * (1.0 - clampf(hp / max_hp, 0.0, 1.0))
	var at: Array = (conf().get("dirt", {}) as Dictionary).get("lost", [25, 50, 75])
	var n := 0
	for v: Variant in at:
		if lost >= float(v):
			n += 1
	return n


# A blow's injury keys added to what it already shows: physical blows bloody it (by how hard: blood 1..3), blunt ones bloody its nose
# from impact 0.35, a heavy one (0.6) its mouth too. was: its injury keys so far (kept, only ever more until healed).
static func blow_injury(was: Dictionary, tags: Array, k: float) -> Dictionary:
	var out := was.duplicate()
	var physical := false
	var blunt := false
	for t: Variant in tags:
		var s := String(t)
		if s in ["physical", "slash", "slashing", "pierce", "piercing", "blade", "blunt", "bludgeon", "bludgeoning", "melee", "ranged", "arrow", "bite", "claw"]:
			physical = true
		if s in ["blunt", "bludgeon", "bludgeoning"]:
			blunt = true
	if not physical:
		return out
	var lv := 1 if k < 0.35 else (2 if k < 0.7 else 3)
	out["blood"] = maxi(int(out.get("blood", 0)), lv)
	if blunt and k >= 0.35:
		out["blood_nose"] = maxi(int(out.get("blood_nose", 0)), 2 if k >= 0.6 else 1)  # a lighter blow after doesn't stem it
	if k >= 0.6:
		out["blood_mouth"] = maxi(int(out.get("blood_mouth", 0)), 2 if k >= 0.85 else 1)
	return out
