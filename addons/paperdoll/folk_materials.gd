class_name FolkMaterials
extends RefCounted

# Material tags on folk figures (docs/folk/materials.md): what a part is made of changes how its pixels look and move, subtly. A piece,
# head, hair, helmet or weapon sidecar may say "material_tags": [tag]; a figure spec's "material_tags" {key: [tag]} adds to them, where a
# key is a slot (boots, shirt, over...), a part (head, hair, helmet, eyes, weapon), a colour material (armor, hair, boots...) or "*". A tag
# "-x" takes x away; "dripping=#rrggbb" drips that colour. UvFolk.frame() records which part drew each pixel (owners, claim) and calls
# apply() at the end; hair_of() bends the hair's jostle. Util/folk_materials.py is the same, pixel for pixel (integer maths, the same
# float steps, noise from a hash of a pixel's place on its part and the frame).
# Child components take their parent's tags: a sidecar's "parent": <slot or part key> takes that part's tags first, its own over them;
# the eyes are the head's; the face's shading takes the skin's material; "component_tags" {colour material: [tag]} tags one material of
# a part; a child joins its parent's family (one glint, one set of drips, one noise pattern). register() adds a component layer.

# Assets/rigs/tables/folk.json (FolkTables), shared with Util/folk_materials.py. HEAD to WEAPON: owner ids of the layers over the body (a body
# texture's id is its index); COMPONENT: register()ed components take ids from here up.
static var HEAD: int = FolkTables.at("materials.owners.head")
static var HAIR: int = FolkTables.at("materials.owners.hair")
static var HELM: int = FolkTables.at("materials.owners.helmet")
static var EYES: int = FolkTables.at("materials.owners.eyes")
static var WEAPON: int = FolkTables.at("materials.owners.weapon")
static var OFFHAND: int = FolkTables.at("materials.owners.offhand")
static var COMPONENT: int = FolkTables.at("materials.component")
static var MOTION: Array = FolkTables.strings("materials.motion")


static func conf() -> Dictionary:
	return UvFolk.R().get("materials", {})


# The tags a material control may toggle: name -> {title, kind (motion or look)}.
static func names() -> Dictionary:
	return conf().get("tags", {})


# A hash of three integers: 32 bits (Util/folk_materials.py h3).
static func h3(a: int, b: int, c: int) -> int:
	var n := (a * 374761393 + b * 668265263 + c * 1442695041) & 0xffffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
	return n ^ (n >> 16)


static func luma(c: Color) -> int:
	return (c.r8 * 299 + c.g8 * 587 + c.b8 * 114) / 1000


static func parse(tags: Variant) -> Array:
	var out: Array = []
	for t: Variant in (tags if tags is Array else []):
		var s := String(t)
		var i := s.find("=")
		out.append([s if i < 0 else s.substr(0, i), "" if i < 0 else s.substr(i + 1)])
	return out


# What the figure's tags are, worked out once (kept in ctx).
static func state(fig: Dictionary, ctx: Dictionary) -> Dictionary:
	if ctx.has("_mt"):
		return ctx["_mt"]
	var st := {"on": false, "fig": {}, "side": {}, "keys": {}, "mat": {}, "cache": {}, "parent": {}, "comp": {}}
	var named := {}  # src -> the key its sidecar names as its parent
	var ft: Variant = fig.get("material_tags", {})
	if ft is Dictionary:
		for k: Variant in ft:
			st["fig"][String(k)] = parse(ft[k])
			if ft[k] is Array and not (ft[k] as Array).is_empty():
				st["on"] = true
	var parts: Array = []
	var texs: Array = fig.get("textures", [])
	for i in texs.size():
		var p := UvFigure.part(String(texs[i]))
		st["side"][i] = parse(p.info().get("material_tags", []))
		st["keys"][i] = [String(p.info()["slot"])] if p.info().get("slot") else []
		parts.append(p)
		_child(st, named, i, p.info())
	for pair: Array in [[HEAD, "head"], [HAIR, "hair"], [HELM, "helmet"], [WEAPON, "weapon"], [OFFHAND, "offhand"]]:
		st["keys"][pair[0]] = [pair[1]]
		if fig.get(pair[1]):
			var p := UvFigure.part(String(fig[pair[1]]))
			st["side"][pair[0]] = parse(p.info().get("material_tags", []))
			parts.append(p)
			_child(st, named, pair[0], p.info())
	st["keys"][EYES] = ["eyes"]
	st["parent"][EYES] = HEAD  # the eyes are the head's
	var order: Array = range(texs.size()) + [HEAD, HAIR, HELM, WEAPON, OFFHAND]
	for src: int in _sorted_keys(named):
		for o: int in order:
			if o != src and (st["keys"].get(o, []) as Array).has(named[src]):
				st["parent"][src] = o
				break
	for s: Variant in st["side"]:
		if not (st["side"][s] as Array).is_empty():
			st["on"] = true
	for s: Variant in st["comp"]:
		for m: Variant in st["comp"][s]:
			if not (st["comp"][s][m] as Array).is_empty():
				st["on"] = true
	if st["on"]:  # colour -> its material, as the figure's ramps recolour each part's declared tones (the first found keeps it)
		var chosen: Dictionary = ctx.get("chosen", {})
		for p: SpritePart in parts:
			var mats := p.materials()
			var mine := {}
			for m: String in chosen:
				if mats.has(m):
					mine[m] = chosen[m]
			var tol := int(p.info().get("tolerance", PartData.table("spec").get("tolerance", 1)))
			var ms: Array = mats.keys()
			ms.sort()
			for m: String in ms:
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
					var key := (got[Vector2i(i, 0)] as Color).to_rgba32() | 0xff
					if not (st["mat"] as Dictionary).has(key):
						st["mat"][key] = m
		var skins: Array = []  # the face's shading of the skin (nose, mouth, lids) is skin too
		for key: int in st["mat"]:
			if st["mat"][key] == "skin":
				skins.append(key)
		skins.sort()
		for key: int in skins:
			for d: int in [1, 2, -1]:
				var sk := UvFolkFace.shaded(Color.hex(key), d).to_rgba32() | 0xff
				if not (st["mat"] as Dictionary).has(sk):
					st["mat"][sk] = "skin"
	ctx["_mt"] = st
	return st


# A sidecar's parent key and component tags.
static func _child(st: Dictionary, named: Dictionary, src: int, side: Dictionary) -> void:
	if side.get("parent"):
		named[src] = String(side["parent"])
	var ct: Variant = side.get("component_tags", {})
	if ct is Dictionary and not (ct as Dictionary).is_empty():
		var c := {}
		for m: Variant in ct:
			c[String(m)] = parse(ct[m])
		st["comp"][src] = c


# A component drawn as its own layer (owner src, from COMPONENT up): its figure keys, its parent's owner id (-1: none), its own tags.
static func register(st: Dictionary, src: int, keys: Array, parent: int = -1, tags: Array = []) -> void:
	st["keys"][src] = keys.duplicate()
	st["side"][src] = parse(tags)
	if parent >= 0:
		st["parent"][src] = parent
	st["cache"] = {}
	if not (st["side"][src] as Array).is_empty():
		st["on"] = true


# [root, ..., src]: the owners whose tags a pixel of src takes, eldest first.
static func lineage(st: Dictionary, src: int) -> Array:
	var out: Array = []
	var s: Variant = src
	while s != null and not out.has(s):
		out.push_front(s)
		s = (st["parent"] as Dictionary).get(s)
	return out


static func root(st: Dictionary, src: int) -> int:
	return lineage(st, src)[0]


# {name: arg} for a pixel drawn by owner src in colour material mat: its sidecar's, then the figure's for *, its slot or part, its
# material (later ones may take earlier ones away).
static func tags_of(st: Dictionary, src: int, mat: String) -> Dictionary:
	var key := "%d|%s" % [src, mat]
	if st["cache"].has(key):
		return st["cache"][key]
	var out := {}
	var fg: Dictionary = st["fig"]
	var lists: Array = []
	var line := lineage(st, src)
	for i in line.size():  # the parent's first, a child's own over them
		var s: int = line[i]
		lists.append(st["side"].get(s, []))
		if i == 0:
			lists.append(fg.get("*", []))
		for k: String in st["keys"].get(s, []):
			lists.append(fg.get(k, []))
		if mat != "":
			lists.append((st["comp"].get(s, {}) as Dictionary).get(mat, []))
	if mat != "":
		lists.append(fg.get(mat, []))
	for L: Array in lists:
		for t: Array in L:
			var n := String(t[0])
			if n.begins_with("-"):
				out.erase(n.substr(1))
			else:
				out[n] = t[1]
	st["cache"][key] = out
	return out


# {} to record which part drew each pixel, for a figure with material tags; null (record nothing, draw as ever) without.
static func owners(fig: Dictionary, ctx: Dictionary) -> Variant:
	return {} if state(fig, ctx)["on"] else null


# Pixels px (keys placed in the image already) drawn by owner src: each place remembers it, and its place relative to ref (the neck).
static func claim(own: Variant, img: Image, px: Dictionary, src: int, ref: Vector2i) -> void:
	if own == null:
		return
	for k: Vector2i in px:
		if k.x >= 0 and k.y >= 0 and k.x < img.get_width() and k.y < img.get_height():
			own[k] = Vector3i(src, k.x - ref.x, k.y - ref.y)


# The pose's hair jostle [dir, degree] as the hair's motion tags bend it (src HEAD: a head's own hair; HAIR: a hair part).
static func hair_of(fig: Dictionary, ctx: Dictionary, pose: Dictionary, src: int) -> Variant:
	var j: Variant = pose.get("hair")
	var st := state(fig, ctx)
	if not st["on"]:
		return j
	var tg := tags_of(st, src, "hair")
	if not (tg.has("rigid") or tg.has("bouncy") or tg.has("flowing")):
		return j
	var ok: bool = j is Array and (j as Array).size() >= 2 and String(j[0]) in ["up", "down", "left", "right"]
	var d := String(j[0]) if ok else ""
	var deg := int(j[1]) if ok else 0
	if tg.has("bouncy") and deg <= 0:  # a landing lifts it, the top of a step lets it fall: curls answer where the frame says nothing
		var g := String(pose.get("gravity", ""))
		if g == "low":
			d = "up"
			deg = 0
		elif g == "high":
			d = "down"
			deg = 0
	if d == "":
		return j
	if tg.has("rigid"):
		deg -= 1
	if tg.has("bouncy"):
		deg += 1
	if tg.has("flowing"):
		deg += -1 if d == "down" else 1
	return [d, clampi(deg, 0, 3)]


static func _by_row(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)


static func _c(r: int, g: int, b: int, a: int) -> Color:
	return Color8(r, g, b, a)


# The frame's tagged pixels changed by their tags, in place (UvFolk.frame() calls it before the gleam).
static func apply(img: Image, fig: Dictionary, ctx: Dictionary, pose: Dictionary, sub: Dictionary, own: Dictionary) -> void:
	ctx["_own"] = own  # the last frame's owners, for a look at which part drew what (the tests, an editor)
	var st := state(fig, ctx)
	var C := conf()
	var W := img.get_width()
	var H := img.get_height()
	var tagged := {}  # Vector2i -> [src, su, sv, tags]
	for p: Vector2i in own:
		var c := img.get_pixelv(p)
		if c.a8 == 0:
			continue
		var o: Vector3i = own[p]
		var tg := tags_of(st, o.x, String(st["mat"].get(c.to_rgba32() | 0xff, "")))
		if not tg.is_empty():
			tagged[p] = [o.x, o.y, o.z, tg]
	if tagged.is_empty():
		return
	# fabric: each row's back edge trails behind the way the body moves (pose vel, else the animation's speed), lower rows further,
	# over empty pixels and the trunk and legs behind it, in its own darker tone (its underside)
	var v := float(pose["vel"]) if pose.has("vel") else float(C.get("speed", {}).get(String(sub.get("a", "")), 0.0))
	if v != 0.0:
		var fc: Dictionary = C.get("fabric", {})
		var back := -1 if v > 0 else 1
		var groups := _group(st, tagged, "fabric")
		for src: int in _sorted_keys(groups):
			var ps: Array = groups[src]
			var top: int = ps[0].y
			var rows: int = ps[ps.size() - 1].y - top + 1
			var edge := {}
			for p: Vector2i in ps:
				if not edge.has(p.y) or (p.x < edge[p.y].x if back < 0 else p.x > edge[p.y].x):
					edge[p.y] = p
			for y: int in _sorted_keys(edge):
				var e: Vector2i = edge[y]
				var tg: Dictionary = tagged[e][3]
				var stretch := float(fc.get("stretch", 0.6))
				var mx := int(fc.get("max", 2))
				if tg.has("rigid"):
					stretch = stretch * 0.5
				if tg.has("bouncy"):
					stretch = stretch * 1.5
				if tg.has("flowing"):
					stretch = stretch * 1.5
					mx += 1
				var m := mini(mx, UvFolk.rnd(stretch * absf(v) * float(y - top + 1) / float(rows)))
				var c := UvFolk.shade(ctx, img.get_pixelv(e))
				for s in range(1, m + 1):
					var X := e.x + back * s
					if X < 0 or X >= W or not _under(img, own, Vector2i(X, y)):
						break
					img.set_pixel(X, y, c)
					own[Vector2i(X, y)] = own[e]
					tagged[Vector2i(X, y)] = tagged[e]
	for p: Vector2i in tagged:  # drained: the colour two thirds washed out toward its grey
		if tagged[p][3].has("drained"):
			var c := img.get_pixelv(p)
			var g := luma(c)
			img.set_pixelv(p, _c((c.r8 * 2 + g * 3) / 5, (c.g8 * 2 + g * 3) / 5, (c.b8 * 2 + g * 3) / 5, c.a8))
	for p: Vector2i in tagged:  # dirty: about one texel in six of the part grimier (stuck to the part: its own place, not the frame's)
		var t: Array = tagged[p]
		if t[3].has("dirty") and h3(root(st, int(t[0])) * 7 + 1, t[1], t[2]) % 6 == 0:
			var c := img.get_pixelv(p)
			img.set_pixelv(p, _c(c.r8 * 3 / 4, c.g8 * 7 / 10, c.b8 * 3 / 5, c.a8))
	var snap := {}
	for p: Vector2i in tagged:
		snap[p] = img.get_pixelv(p)
	for p: Vector2i in tagged:  # clean: a speck much darker than the clean pixels around it eased halfway to them
		if not tagged[p][3].has("clean"):
			continue
		var n := 0
		var sr := 0
		var sg := 0
		var sb := 0
		for q: Vector2i in [p + Vector2i.LEFT, p + Vector2i.RIGHT, p + Vector2i.UP, p + Vector2i.DOWN]:
			if tagged.has(q) and tagged[q][3].has("clean"):
				var qc: Color = snap[q]
				n += 1
				sr += qc.r8
				sg += qc.g8
				sb += qc.b8
		if n < 3:
			continue
		var avg := _c(sr / n, sg / n, sb / n, 255)
		var c: Color = snap[p]
		if luma(avg) - luma(c) >= 24:
			img.set_pixelv(p, _c((c.r8 + avg.r8) / 2, (c.g8 + avg.g8) / 2, (c.b8 + avg.b8) / 2, c.a8))
	for p: Vector2i in tagged:  # soaked: wet splotches (2x2 texel blobs) darker, the rest a little; damp: half the splotches, lightly
		var t: Array = tagged[p]
		var tg: Dictionary = t[3]
		if tg.has("soaked") or tg.has("damp"):
			var w := h3(root(st, int(t[0])) * 7 + 2, int(t[1]) >> 1, int(t[2]) >> 1) % 4
			var c := img.get_pixelv(p)
			if tg.has("soaked"):
				img.set_pixelv(p, _c(c.r8 * 3 / 4, c.g8 * 3 / 4, c.b8 * 4 / 5, c.a8) if w != 0 else _c(c.r8 * 7 / 8, c.g8 * 7 / 8, c.b8 * 9 / 10, c.a8))
			elif w <= 1:
				img.set_pixelv(p, _c(c.r8 * 7 / 8, c.g8 * 7 / 8, c.b8 * 9 / 10, c.a8))
	# metallic: one glint on the part's upper edge, slid along it by the lean, turn and tilt; a softer one below and behind it
	var k := UvFolk.rnd(float(pose.get("lean", 0)) / 3.0) + int(pose.get("turn", 0))
	if pose.get("tilt") != null:
		k += UvFolk.rnd(2.0 * UvFolk.cosq(UvFolk.rad(float(posmod(int(pose["tilt"]), 16)) * 22.5)))
	k = clampi(k, -3, 3)
	var mg := _group(st, tagged, "metallic")
	for src: int in _sorted_keys(mg):
		var ps: Array = mg[src]
		var best: Vector2i = ps[0]
		for p: Vector2i in ps:
			if -4 * p.y + k * p.x > -4 * best.y + k * best.x:
				best = p
		var c := img.get_pixelv(best)
		img.set_pixelv(best, _c(c.r8 + (255 - c.r8) / 2, c.g8 + (255 - c.g8) / 2, c.b8 + (255 - c.b8) / 2, c.a8))
		var q := best + Vector2i(-1, 1)
		if tagged.has(q) and tagged[q][3].has("metallic"):
			c = img.get_pixelv(q)
			img.set_pixelv(q, _c(c.r8 + (255 - c.r8) / 4, c.g8 + (255 - c.g8) / 4, c.b8 + (255 - c.b8) / 4, c.a8))
	# dripping / bleeding: a few beads each run down one of the part's own columns, frame by frame, and some fall off its bottom
	var tick := int(pose["tick"]) if pose.has("tick") else int(sub.get("k", 0))
	var dc: Dictionary = C.get("drip", {})
	for pair: Array in [[3, "dripping"], [4, "bleeding"]]:
		var gs := _group(st, tagged, pair[1])
		for src: int in _sorted_keys(gs):
			var ps: Array = gs[src]
			var arg := String(tagged[ps[0]][3][pair[1]])
			var col := Color(arg if arg.begins_with("#") else String(dc.get(pair[1], "#a9d3ee")))
			var us := {}
			for p: Vector2i in ps:
				us[int(tagged[p][1])] = true
			var cols: Array = us.keys()
			cols.sort()
			for j in int(dc.get("drops", 2)):
				var hj := h3(src * 7 + int(pair[0]), j, 0)
				var u: int = cols[hj % cols.size()]
				var line: Array = ps.filter(func(p: Vector2i) -> bool: return int(tagged[p][1]) == u)
				var falls := (hj >> 5) % 2 == 0
				var P := line.size() + (4 if falls else 2)
				var t := (tick + (hj >> 9) % P) % P
				if t < line.size() or not falls:
					var p: Vector2i = line[mini(t, line.size() - 1)]
					var c := img.get_pixelv(p)
					img.set_pixelv(p, _c((c.r8 + col.r8) / 2, (c.g8 + col.g8) / 2, (c.b8 + col.b8) / 2, c.a8))
				else:
					var b: Vector2i = line[line.size() - 1]
					var yy := b.y + 1 + (t - line.size()) * 2
					if yy >= 0 and yy < H:
						img.set_pixel(b.x, yy, _c(col.r8, col.g8, col.b8, 255))
	_radiate(img, st, tagged, C, W, H)

# radiating (FolkMaterials.apply calls it last). Util/folk_materials.py alike.
static func _radiate(img: Image, st: Dictionary, tagged: Dictionary, C: Dictionary, W: int, H: int) -> void:
	# radiating: the part brightens toward its glow, and the pixels of other parts beside it (2 at most) catch its light on the side
	# that faces it, the nearer the more. Util/folk_materials.py alike.
	var glow := _group(st, tagged, "radiating")
	if not glow.is_empty():
		var rc: Dictionary = C.get("radiate", {})
		var near: Array = (rc.get("near", [48, 24]) as Array).map(func(x: Variant) -> int: return int(x))
		var lit := {}
		var near_d := {}
		for src: int in _sorted_keys(glow):
			var ps: Array = glow[src]
			var arg := String(tagged[ps[0]][3]["radiating"])
			var gc := Color(arg if arg.begins_with("#") else String(rc.get("color", "#fff3a0")))
			for p: Vector2i in ps:
				lit[p] = gc
				for dy in range(-near.size(), near.size() + 1):
					for dx in range(-near.size(), near.size() + 1):
						var q := p + Vector2i(dx, dy)
						var d := maxi(absi(dx), absi(dy))
						if d > 0 and q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and (not near_d.has(q) or d < int(near_d[q][0])):
							near_d[q] = [d, gc]
		var snap := {}
		var qs: Array = near_d.keys()
		qs.sort_custom(_by_row)
		for q: Vector2i in qs:
			if lit.has(q) or img.get_pixelv(q).a8 == 0:
				continue
			var k: int = near[int(near_d[q][0]) - 1]
			var gc: Color = near_d[q][1]
			var c := img.get_pixelv(q)
			snap[q] = _c((c.r8 * (256 - k) + gc.r8 * k) >> 8, (c.g8 * (256 - k) + gc.g8 * k) >> 8, (c.b8 * (256 - k) + gc.b8 * k) >> 8, c.a8)
		var ks := int(rc.get("self", 64))
		var ls: Array = lit.keys()
		ls.sort_custom(_by_row)
		for p: Vector2i in ls:
			var gc: Color = lit[p]
			var c := img.get_pixelv(p)
			snap[p] = _c((c.r8 * (256 - ks) + gc.r8 * ks) >> 8, (c.g8 * (256 - ks) + gc.g8 * ks) >> 8, (c.b8 * (256 - ks) + gc.b8 * ks) >> 8, c.a8)
		for q: Vector2i in snap:
			img.set_pixelv(q, snap[q])


# May trailing fabric cover this pixel: an empty one, or the body's trunk or legs behind it (not an arm, a head or a weapon).
static func _under(img: Image, own: Dictionary, p: Vector2i) -> bool:
	if img.get_pixelv(p).a8 == 0:
		return true
	if not own.has(p):
		return false
	var o: Vector3i = own[p]
	return o.x < HEAD and not String(UvFolk.R()["rest"][o.z][o.y]) in ["u", "U", "a", "A", "h", "H"]


# {src: [Vector2i] by row, then column} of the pixels tagged name.
static func _group(st: Dictionary, tagged: Dictionary, name: String) -> Dictionary:
	var out := {}
	for p: Vector2i in tagged:
		if tagged[p][3].has(name):
			var s: int = root(st, int(tagged[p][0]))
			if not out.has(s):
				out[s] = []
			out[s].append(p)
	for s: int in out:
		(out[s] as Array).sort_custom(_by_row)
	return out


static func _sorted_keys(d: Dictionary) -> Array:
	var ks: Array = d.keys()
	ks.sort()
	return ks
