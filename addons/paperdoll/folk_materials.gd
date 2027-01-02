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
	for pair: Array in [[HEAD, "head"], [HAIR, "hair"], [HELM, "helmet"], [WEAPON, "weapon"]]:
		st["keys"][pair[0]] = [pair[1]]
		if fig.get(pair[1]):
			var p := UvFigure.part(String(fig[pair[1]]))
			st["side"][pair[0]] = parse(p.info().get("material_tags", []))
			parts.append(p)
			_child(st, named, pair[0], p.info())
	st["keys"][EYES] = ["eyes"]
	st["parent"][EYES] = HEAD  # the eyes are the head's
	var order: Array = range(texs.size()) + [HEAD, HAIR, HELM, WEAPON]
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
			for tb: String in ["nose_depth", "mouth_depth"]:  # the nose's and the mouth's own depths
				for d: int in range(1, (UvFolkFace.conf().get(tb, {}) as Dictionary).size() + 1):
					var sk := UvFolkFace.shaded(Color.hex(key), d, tb).to_rgba32() | 0xff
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
	var extra := extra_keys(st, img, own)  # "hands", "weapon_head": keys that pick pixels, not parts
	if not st.has("tags_by"):
		st["tags_by"] = {}
	var by: Dictionary = st["tags_by"]  # Vector2i(src, colour) -> tags_of (the colour names the material): no text made per pixel
	var mats: Dictionary = st["mat"]
	for p: Vector2i in own:
		var c := img.get_pixelv(p)
		if c.a8 == 0:
			continue
		var o: Vector3i = own[p]
		var rgba := c.to_rgba32() | 0xff
		var bk := Vector2i(o.x, rgba)
		var tg: Dictionary
		if by.has(bk):
			tg = by[bk]
		else:
			tg = tags_of(st, o.x, String(mats.get(rgba, "")))
			by[bk] = tg
		if extra.has(p):
			tg = with_keys(st, tg, extra[p])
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
			var reach := {}  # each row's furthest pixel once trailed: at most one past the row above (a clean stair, no sliver)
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
				if reach.has(y - 1):
					m = mini(m, (e.x - int(reach[y - 1]) + 1) if back < 0 else (int(reach[y - 1]) + 1 - e.x))
				var c := UvFolk.shade(ctx, img.get_pixelv(e))
				var got := e.x
				for s in range(1, m + 1):
					var X := e.x + back * s
					if X < 0 or X >= W or not _under(img, own, Vector2i(X, y)):
						break
					img.set_pixel(X, y, c)
					own[Vector2i(X, y)] = own[e]
					tagged[Vector2i(X, y)] = tagged[e]
					got = X
				reach[y] = got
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
	_react(img, fig, st, tagged, C, W, H)
	# magic effects (sparking, embers, lightning, frost, radiant, shadow, arcane, venom): drawn last, over the part and beside it
	effects(img, fx_groups(st, tagged, own), tick)

# ---- reactive trim (Jackson, 2027-01-02: "new tag 'reactive' for charging trim: witch robes appear plain but they have neon purple or
# neon green trim when a chosen buff is applied / buffs are applied. in this case max trim brightness at 4 buff ranks of any buff effect") ----
# A part tagged reactive=#rrggbb (or reactive=#rrggbb@<buff>: only that buff's ranks count) is drawn as it is until its unit bears buffs;
# then it turns toward that neon colour and lights the pixels beside it, by charge / materials.reactive.max (4 ranks: full). The charge:
# the figure's own "charge" (a number), else its material tag charge=N (charge@<buff>=N), which DollLook.dressed adds from Unit.buff_ranks.
# Runtime only (the live tree and the timing track; the Python reference draws the trim plain).

# The reactive tags a figure wears anywhere (its garb's components, its material_tags): what Unit watches its buffs for.
static func reactive_tags(fig: Dictionary) -> Array:
	var out: Array = []
	var scan := func(ts: Variant) -> void:
		if ts is Array:
			for t: Variant in ts:
				if String(t).begins_with("reactive"):
					out.append(String(t).get_slice("=", 1) if String(t).contains("=") else "")
	var g: Variant = fig.get("garb", {})
	if g is Dictionary:
		for kind: Variant in g:
			var cfg: Variant = g[kind]
			if cfg is Dictionary:
				for k: Variant in cfg:
					if String(k).ends_with("tags"):
						scan.call(cfg[k])
	var mt: Variant = fig.get("material_tags", {})
	if mt is Dictionary:
		for k: Variant in mt:
			scan.call(mt[k])
	return out


# The charge for a reactive part: its named buff's ranks, else all of them.
static func charge_of(fig: Dictionary, named: String) -> int:
	if fig.get("charge") is float or fig.get("charge") is int:
		return int(fig["charge"])
	var mt: Variant = fig.get("material_tags", {})
	var ts: Array = (mt as Dictionary).get("charge", []) if mt is Dictionary else []
	var want := "charge@%s=" % named if named != "" else "charge="
	for t: Variant in ts:
		if String(t).begins_with(want):
			return int(String(t).get_slice("=", 1))
	return 0


static func _react(img: Image, fig: Dictionary, st: Dictionary, tagged: Dictionary, C: Dictionary, W: int, H: int) -> void:
	var grp := _group(st, tagged, "reactive")
	if grp.is_empty():
		return
	var rc: Dictionary = C.get("reactive", {})
	var most := maxf(1.0, float(rc.get("max", 4)))
	var selfk := int(rc.get("self", 224))
	var near: Array = (rc.get("near", [72, 32]) as Array).map(func(x: Variant) -> int: return int(x))
	var snap := {}
	for src: int in _sorted_keys(grp):
		var ps: Array = grp[src]
		var arg := String(tagged[ps[0]][3]["reactive"])
		var hexs := arg.get_slice("@", 0)
		var named := arg.get_slice("@", 1) if arg.contains("@") else ""
		var f := clampf(float(charge_of(fig, named)) / most, 0.0, 1.0)
		if f <= 0.0:
			continue
		var gc := Color(hexs if hexs.begins_with("#") else String(rc.get("color", "#c040ff")))
		var on := {}
		for p: Vector2i in ps:
			on[p] = true
		for p: Vector2i in ps:
			var c := img.get_pixelv(p)
			var k := int(float(selfk) * f)
			snap[p] = _c((c.r8 * (256 - k) + gc.r8 * k) >> 8, (c.g8 * (256 - k) + gc.g8 * k) >> 8, (c.b8 * (256 - k) + gc.b8 * k) >> 8, c.a8)
			for dy in range(-near.size(), near.size() + 1):
				for dx in range(-near.size(), near.size() + 1):
					var q := p + Vector2i(dx, dy)
					var d := maxi(absi(dx), absi(dy))
					if d == 0 or on.has(q) or q.x < 0 or q.y < 0 or q.x >= W or q.y >= H or img.get_pixelv(q).a8 == 0:
						continue
					var kn := int(float(near[d - 1]) * f)
					if not snap.has(q) or d == 1:
						var c2 := img.get_pixelv(q)
						snap[q] = _c((c2.r8 * (256 - kn) + gc.r8 * kn) >> 8, (c2.g8 * (256 - kn) + gc.g8 * kn) >> 8, (c2.b8 * (256 - kn) + gc.b8 * kn) >> 8, c2.a8)
	for q: Vector2i in snap:
		img.set_pixelv(q, snap[q])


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


# ---- magic effect tags (docs/folk/materials.md "Magic effects"; Assets/rigs/folk.d/55-effects.json). Util/folk_materials.py alike. ----
const FX := ["shadow", "frost", "radiant", "venom", "arcane", "embers", "sparking", "lightning"]  # drawn in this order: darks first
const RUNES := [[Vector2i(0, 0), Vector2i(1, 1)], [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0)], [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
		[Vector2i(1, 0), Vector2i(0, 1)]]  # arcane's blinking glyphs


# A body pixel's place on the rest map ("h", "H": a hand), "" for any other owner.
static func _letter(o: Vector3i) -> String:
	if o.x >= HEAD:
		return ""
	var rest: Array = UvFolk.R()["rest"]
	if o.z >= 0 and o.z < rest.size() and o.y >= 0 and o.y < String(rest[o.z]).length():
		return String(rest[o.z])[o.y]
	return ""


# {Vector2i: [key]}: per-pixel keys beyond slots, parts and materials: "hands" (the body's hand texels) and "weapon_head" (the held
# weapon's pixels round its far end from the hand that grips it).
static func extra_keys(st: Dictionary, img: Image, own: Dictionary) -> Dictionary:
	var out := {}
	var F: Dictionary = st["fig"]
	if not F.has("hands") and not F.has("weapon_head"):
		return out
	var ks: Array = own.keys()
	ks.sort_custom(_by_row)
	if F.has("hands"):
		for p: Vector2i in ks:
			if img.get_pixelv(p).a8 != 0 and _letter(own[p]) in ["h", "H"]:
				if not out.has(p):
					out[p] = []
				out[p].append("hands")
	if F.has("weapon_head"):
		var wp: Array = []
		var ws := {}
		for p: Vector2i in ks:
			if (own[p] as Vector3i).x == WEAPON and img.get_pixelv(p).a8 != 0:
				wp.append(p)
				ws[p] = true
		if not wp.is_empty():
			var n := 0
			var sx := 0
			var sy := 0
			for p: Vector2i in ks:
				if img.get_pixelv(p).a8 == 0 or not _letter(own[p]) in ["h", "H"]:
					continue
				var touch := false
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						touch = touch or ws.has(p + Vector2i(dx, dy))
				if touch:
					n += 1
					sx += p.x
					sy += p.y
			var g: Vector2i = wp[wp.size() - 1]
			if n > 0:
				g = Vector2i(sx / n, sy / n)
			var far: Vector2i = wp[0]
			var best := -1
			for p: Vector2i in wp:
				var d2 := (p.x - g.x) * (p.x - g.x) + (p.y - g.y) * (p.y - g.y)
				if d2 > best or (d2 == best and (p.x > far.x or (p.x == far.x and p.y > far.y))):
					best = d2
					far = p
			var r := int(conf().get("weapon_head", 2))
			for p: Vector2i in wp:
				if maxi(absi(p.x - far.x), absi(p.y - far.y)) <= r:
					if not out.has(p):
						out[p] = []
					out[p].append("weapon_head")
	return out


# A pixel's tags with the figure's lists for its extra keys laid over them.
static func with_keys(st: Dictionary, tg: Dictionary, keys: Array) -> Dictionary:
	var out := tg.duplicate()
	for k: String in keys:
		for pair: Array in (st["fig"] as Dictionary).get(k, []):
			var n := String(pair[0])
			if n.begins_with("-"):
				out.erase(n.substr(1))
			else:
				out[n] = pair[1]
	return out


# [[name, seed, arg, [Vector2i] by row then column]] of the magic-tagged pixels: a group per tag and part (its family's root; each hand
# apart), the part's seed its group key.
static func fx_groups(st: Dictionary, tagged: Dictionary, own: Dictionary) -> Array:
	var g := {}
	var ks: Array = tagged.keys()
	ks.sort_custom(_by_row)
	for p: Vector2i in ks:
		var t: Array = tagged[p]
		for n: String in FX:
			if (t[3] as Dictionary).has(n):
				var l := _letter(own.get(p, Vector3i(HEAD, 0, 0)))
				var key: int = root(st, int(t[0])) * 4 + (1 if l == "h" else (2 if l == "H" else 0))
				if not g.has(n):
					g[n] = {}
				if not g[n].has(key):
					g[n][key] = []
				g[n][key].append(p)
	var out: Array = []
	for n: String in FX:
		if not g.has(n):
			continue
		for key: int in _sorted_keys(g[n]):
			var ps: Array = g[n][key]
			out.append([n, key, String(tagged[ps[0]][3][n]), ps])
	return out


static func effects(img: Image, groups: Array, tick: int) -> void:
	for gr: Array in groups:
		fx(img, String(gr[0]), gr[3], int(gr[1]), String(gr[2]), tick)


static func _mix(c: Color, g: Color, k: int) -> Color:
	return Color8((c.r8 * (256 - k) + g.r8 * k) >> 8, (c.g8 * (256 - k) + g.g8 * k) >> 8, (c.b8 * (256 - k) + g.b8 * k) >> 8, c.a8)


# [[bright, main, dim], light] for a magic tag: its own colour's (tag=#rrggbb), else folk.d/55-effects.json's.
static func fx_tones(name: String, arg: String) -> Array:
	var E: Dictionary = (conf().get("effects", {}) as Dictionary).get(name, {})
	if arg.begins_with("#"):
		var m := Color(arg)
		var t: Array = [Color8(m.r8 + (255 - m.r8) / 2, m.g8 + (255 - m.g8) / 2, m.b8 + (255 - m.b8) / 2), m,
				Color8(m.r8 * 5 / 8, m.g8 * 5 / 8, m.b8 * 5 / 8)]
		return [t, t[int(E.get("light_tone", 1))]]
	var tt: Array = []
	for h: Variant in E.get("tones", ["#ffffff", "#c0c0c0", "#808080"]):
		tt.append(Color(String(h)))
	return [tt, Color(String(E["light"])) if E.has("light") else tt[1]]


static func _sgn(v: int) -> int:
	return 1 if v > 0 else (-1 if v < 0 else 0)


# One magic effect tag drawn on a part's pixels ps [Vector2i] (by row, then column), in place: seeded by seed, moved by tick.
static func fx(img: Image, name: String, ps: Array, seed: int, arg: String, tick: int) -> void:
	if ps.is_empty() or not name in FX:
		return
	var E: Dictionary = (conf().get("effects", {}) as Dictionary).get(name, {})
	var tl := fx_tones(name, arg)
	var tones: Array = tl[0]
	var light: Color = tl[1]
	var W := img.get_width()
	var H := img.get_height()
	var pset := {}
	var sx := 0
	var sy := 0
	var left: int = ps[0].x
	var right: int = ps[0].x
	for p: Vector2i in ps:
		pset[p] = true
		sx += p.x
		sy += p.y
		left = mini(left, p.x)
		right = maxi(right, p.x)
	var n := ps.size()
	var cen := Vector2i(sx / n, sy / n)
	var top: int = ps[0].y
	var edge: Array = []
	var tops: Array = []
	var bottoms: Array = []
	for p: Vector2i in ps:
		if not pset.has(p + Vector2i.UP) or not pset.has(p + Vector2i.LEFT) or not pset.has(p + Vector2i.RIGHT) or not pset.has(p + Vector2i.DOWN):
			edge.append(p)
		if not pset.has(p + Vector2i.UP):
			tops.append(p)
		if not pset.has(p + Vector2i.DOWN):
			bottoms.append(p)
	var S := seed * 31
	var count := int(E.get("count", 2))
	var near: Array = []
	for k: Variant in E.get("near", []):
		near.append(int(k))
	match name:
		"sparking":  # sparks pop off the edge for a frame: one pixel out, or (one in four) a short streak of two; the edge flickers
			for j in count:
				var h := h3(S + 11, tick, j)
				if h % 3 == 0:
					continue
				var e: Variant = _pick(img, edge, (h >> 2) % edge.size(), cen, 0)
				if e == null:
					continue
				var d := _out(e, cen, false)
				_lit(img, e, tones[0], 64)
				if (h >> 12) & 3 == 0:
					_dot(img, pset, e + d, tones[1], 160)
					_dot(img, pset, e + d * 2, tones[0], 224)
				else:
					_dot(img, pset, e + d, tones[0], 224)
		"embers":  # specks rise off its top and fade over three frames (bright, orange, red), a warm flickering light beside it
			var ring: Array = [] if near.is_empty() else [int(near[0]) + int(E.get("flicker", 8)) * (h3(S + 10, tick, 0) % 2)]
			_shine(img, ps, ring, light, pset)
			for j in count:
				var t2 := tick + h3(S + 12, j, 0) % 4
				var life := t2 % 4
				var cyc := (t2 / 4) % 2
				if life == 3:
					continue
				var h := h3(S + 13, j, cyc)
				var b: Variant = _pick(img, tops, h % tops.size(), cen, 1)
				if b == null:
					continue
				var drift := (h >> 8) % 3 - 1
				_dot(img, pset, Vector2i((b as Vector2i).x + (drift if life >= 2 else 0), (b as Vector2i).y - 1 - life), tones[life], [224, 192, 128][life])
		"lightning":  # on some frames a jagged bolt of 2-4 px crackles out from one point of the edge and along it, a flash beside it
			var h := h3(S + 15, tick, 1)
			var pts: Array = []
			var e: Vector2i = edge[(h >> 2) % edge.size()]
			if h % 2 == 0:  # up to six tries round the edge for a bolt with room: all of it on empty pixels
				var sg := 1 if (h >> 7) & 1 else -1
				var L := 2 + (h >> 9) % 3
				var s := (h >> 11) & 1
				for c in 6:
					e = edge[((h >> 2) + c * 5) % edge.size()]
					var d := _out(e, cen, true)
					var pr := Vector2i(-d.y * sg, d.x * sg)
					pts = []
					var room := true
					for i in L:
						var jg := 1 if i == 0 else 1 + (i + s) % 2
						var q := e + d * jg + pr * i
						pts.append(q)
						room = room and _free(img, q)
					if room:
						break
					pts = []
			if not pts.is_empty():
				var skip := {}
				for q: Vector2i in pts:
					skip[q] = true
				_shine(img, pts + [e], near, light, skip)
				_lit(img, e, tones[0], 128)
				for i in pts.size():
					var q: Vector2i = pts[i]
					if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H:
						var c: Color = tones[0] if i == pts.size() / 2 else tones[1]
						img.set_pixelv(q, Color8(c.r8, c.g8, c.b8, 255))
			else:
				_lit(img, edge[(h >> 2) % edge.size()], tones[1], 80)  # between bolts: a crackle on the edge
		"frost":  # a rime creeping round the edge and back over the loop, and a pale glint every other pair of frames
			_shine(img, ps, near, light, pset)
			var tri := mini(tick % 8, 8 - tick % 8)
			var stage := 1 + tri / 2
			for p: Vector2i in edge:
				if h3(S + 16, p.x - left, p.y - top) % 6 < stage:
					_lit(img, p, tones[1], 112)
			if tick % 4 < 2:
				_lit(img, edge[h3(S + 17, tick / 2, 0) % edge.size()], tones[0], 176)
		"radiant":  # a soft gold light on it and beside it (as radiating), motes rising slowly above it
			_shine(img, ps, near, light, pset)
			for p: Vector2i in ps:
				_lit(img, p, tones[1], int(E.get("self", 40)))
			var wd := right - left + 3
			for j in count:
				var life := (tick + h3(S + 18, j, 0) % 8) % 8
				if life >= 6:
					continue
				var h := h3(S + 19, j, 0)
				_dot(img, pset, Vector2i(left - 1 + h % wd, top - 1 - life / 2), tones[1] if life < 4 else tones[2], 128 if life < 4 else 80)
		"shadow":  # it and what's beside it darkened a little, dark wisps drifting down off its bottom
			_shine(img, ps, near, light, pset)
			for p: Vector2i in ps:
				_lit(img, p, tones[2], int(E.get("self", 24)))
			for j in count:
				var t2 := tick + h3(S + 20, j, 0) % 4
				var life := t2 % 4
				var cyc := (t2 / 4) % 2
				if life == 3:
					continue
				var h := h3(S + 21, j, cyc)
				var b: Vector2i = bottoms[h % bottoms.size()]
				var q := Vector2i(b.x + ((h >> 8) % 3 - 1 if life == 2 else 0), b.y + 1 + life)
				_dot(img, pset, q, tones[life], [176, 128, 80][life])
				if life == 1:
					_dot(img, pset, q + Vector2i.UP, tones[2], 64)
		"arcane":  # little runes of 2-3 pixels blink violet on it (bright a frame, fading the next), a faint violet light
			for j in count:
				var t2 := tick + h3(S + 22, j, 0) % 4
				var life := t2 % 4
				var cyc := (t2 / 4) % 2
				if life >= 2:
					continue
				var h := h3(S + 23, j, cyc)
				var a: Vector2i = ps[(h >> 4) % n]
				var rune: Array = []
				for o: Vector2i in RUNES[h % RUNES.size()]:
					if pset.has(a + o):
						rune.append(a + o)
				if life == 0:
					_shine(img, rune, near, light, pset)
				for q: Vector2i in rune:
					_lit(img, q, tones[0] if life == 0 else tones[1], 192 if life == 0 else 112)
		"venom":  # a green bead runs down one of its columns and drips off, a mote rising now and then, a faint green light
			_shine(img, ps, near, light, pset)
			var xs := {}
			for p: Vector2i in ps:
				xs[p.x] = true
			var cols: Array = xs.keys()
			cols.sort()
			var h := h3(S + 24, 0, 0)
			var u: int = cols[h % cols.size()]
			var line: Array = ps.filter(func(p: Vector2i) -> bool: return p.x == u)
			var P := line.size() + 3
			var t := (tick + (h >> 9) % P) % P
			if t < line.size():
				_lit(img, line[t], tones[1], 144)
			else:
				var b: Vector2i = line[line.size() - 1]
				_dot(img, pset, Vector2i(b.x, b.y + 1 + (t - line.size()) * 2), tones[1], 112)
			var life := (tick + h3(S + 25, 0, 0) % 8) % 8
			if life < 4:
				var h2 := h3(S + 26, 0, 0)
				var b: Vector2i = tops[h2 % tops.size()]
				_dot(img, pset, Vector2i(b.x + (h2 >> 8) % 3 - 1, b.y - 1 - life / 2), tones[0] if life < 2 else tones[2], 128)


static func _free(img: Image, q: Vector2i) -> bool:
	return q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and img.get_pixelv(q).a8 == 0


# The way out of the part from p (axis: along x or y only).
static func _out(p: Vector2i, cen: Vector2i, axis: bool) -> Vector2i:
	var dx := p.x - cen.x
	var dy := p.y - cen.y
	if dx == 0 and dy == 0:
		return Vector2i(0, -1)
	if axis:
		return Vector2i(_sgn(dx), 0) if absi(dx) >= absi(dy) else Vector2i(0, _sgn(dy))
	return Vector2i(_sgn(dx), _sgn(dy))


# The first of cands from start (round the list) whose speck lands on an empty pixel (mode 0: a step out of the part; 1: the pixel
# above), else null.
static func _pick(img: Image, cands: Array, start: int, cen: Vector2i, mode: int) -> Variant:
	for i in cands.size():
		var c: Vector2i = cands[(start + i) % cands.size()]
		var to := c + (_out(c, cen, false) if mode == 0 else Vector2i.UP)
		if _free(img, to):
			return c
	return null


# A speck beside the part: drawn over empty pixels, blended k over drawn ones, never on the part itself.
static func _dot(img: Image, pset: Dictionary, q: Vector2i, col: Color, k: int) -> void:
	if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height() or pset.has(q):
		return
	var c := img.get_pixelv(q)
	img.set_pixelv(q, Color8(col.r8, col.g8, col.b8, 255) if c.a8 == 0 else _mix(c, col, k))


# A pixel of the part tinted toward col.
static func _lit(img: Image, p: Vector2i, col: Color, k: int) -> void:
	var c := img.get_pixelv(p)
	if c.a8 != 0:
		img.set_pixelv(p, _mix(c, col, k))


# The drawn pixels near pts (not in skip) pulled toward col, the nearer the more (ks: 1 px away, then 2 ...).
static func _shine(img: Image, pts: Array, ks: Array, col: Color, skip: Dictionary) -> void:
	var best := {}
	var r := ks.size()
	for p: Vector2i in pts:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var d := maxi(absi(dx), absi(dy))
				var q := p + Vector2i(dx, dy)
				if d != 0 and q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and not skip.has(q) and (not best.has(q) or d < int(best[q])):
					best[q] = d
	for q: Vector2i in best:
		var c := img.get_pixelv(q)
		if c.a8 != 0:
			img.set_pixelv(q, _mix(c, col, int(ks[int(best[q]) - 1])))
