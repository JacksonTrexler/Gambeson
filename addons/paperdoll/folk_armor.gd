class_name FolkArmor
extends RefCounted

# Folk lower armour ?? (docs/folk/armor.md): the composition of pelvis pieces, as Util/folk_armor.py does it, pixel for pixel.
# Jackson, 2026-12-25: "more detail / components on pelvis / lower armor components".
#
# A lower-armour piece is a folk texture piece (its belt and hips texels) with a skirt cloth (16 x 12: columns out from the middle,
# rows up from the hem, read by whole rows by UvFolk.skin), its transparent bottom texels its cut (sidecar skirt_cut). Base skirts
# (fauld, mail skirt, gambeson skirt, tabard tail) are skirts of their own; overlays (tasset plates, war-belt pouch, sword frog)
# only hang on a skirt when composed. compose(layers) stacks them, later over earlier, into one piece; held(layers) keeps that piece
# in memory as a garb:// part (FolkGarb's store), so a runtime builder can dress a doll with it.

const CW := 16
const CH := 12
const CLOTHS := "Assets/uv/parts/folk"


# Per cloth column, how many rows up from the hem it leaves out (its transparent bottom texels; CH for an empty column).
static func cut_of(cloth: Image) -> Array:
	var out: Array = []
	for u in cloth.get_width():
		var n := 0
		while n < cloth.get_height() and cloth.get_pixel(u, cloth.get_height() - 1 - n).a8 == 0:
			n += 1
		out.append(n)
	return out


# Transparent texels above a column's cut (a composed or base cloth must have none).
static func holes(cloth: Image) -> Array:
	var cut := cut_of(cloth)
	var out: Array = []
	for u in cloth.get_width():
		if int(cut[u]) >= cloth.get_height():
			continue
		for v in cloth.get_height() - int(cut[u]):
			if cloth.get_pixel(u, v).a8 == 0:
				out.append(Vector2i(u, v))
	return out


static func _img(path: String, size: Vector2i) -> Image:
	var p := UvFigure.part(path)
	var img: Image = p.image() if p.texture else null
	if img == null:
		img = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	return img


static func _over(dst: Image, src: Image) -> void:
	for y in dst.get_height():
		for x in dst.get_width():
			if x < src.get_width() and y < src.get_height() and src.get_pixel(x, y).a8 != 0:
				dst.set_pixel(x, y, src.get_pixel(x, y))


# The catalogue (Assets/rigs/folk.d/70-armor.json): "bases", "overlays", "order", "figures".
static func catalogue() -> Dictionary:
	return UvFolk.R().get("armor", {})


# A piece's path by name (fauld, mail-skirt ...).
static func piece(name: String) -> String:
	return "Assets/uv/pieces/folk/%s-ai.png" % name


# Names in the catalogue's layer order (bottom first), unknown names last in the order given: what compose expects.
static func ordered(names: Array) -> Array:
	var order: Array = catalogue().get("order", [])
	var out: Array = []
	for n: Variant in order:
		if n in names:
			out.append(n)
	for n: Variant in names:
		if not n in out:
			out.append(n)
	return out


static func lower_name(layers: Array) -> String:
	return "gen-lower-%s" % FolkGarb.sig({"layers": layers.duplicate()})


# Pieces (paths, bottom first) stacked into one: [texture Image, cloth Image, sidecar]. Folk_armor.py compose() is the same.
static func compose(layers: Array, name := "") -> Array:
	if name == "":
		name = lower_name(layers)
	var tex := Image.create(16, 24, false, Image.FORMAT_RGBA8)
	var cloth := Image.create(CW, CH, false, Image.FORMAT_RGBA8)
	var mats := {}
	var comp := {}
	var titles := PackedStringArray()
	var skirt := false
	for p: String in layers:
		var part := UvFigure.part(p)
		var side: Dictionary = part.info()
		_over(tex, _img(p, Vector2i(16, 24)))
		var cp := String((side.get("armor", {}) as Dictionary).get("cloth", side.get("skirt_tex", "")))
		if cp != "":
			_over(cloth, _img(cp, Vector2i(CW, CH)))
			skirt = true
		var ms: Dictionary = side.get("materials", {})
		var mk := ms.keys()
		mk.sort()
		for m: String in mk:
			if not mats.has(m):
				mats[m] = (ms[m] as Array).duplicate()
			if not comp.has(m):
				comp[m] = []
			for t: String in side.get("material_tags", []):
				if not t in comp[m]:
					(comp[m] as Array).append(t)
		titles.append(String(side.get("title", p)).replace(" ??", ""))
	var cpath := "%s/%s-cloth-ai.png" % [CLOTHS, name]
	var sm := {}
	var keys := mats.keys()
	keys.sort()
	for m: String in keys:
		sm[m] = mats[m]
	var out := {"title": "lower armour: %s ??" % ", ".join(titles), "ai": true, "kind": "piece", "rig": "folk", "slot": "over",
			"materials": sm}
	var ct := {}
	var ck := comp.keys()
	ck.sort()
	for m: String in ck:
		if not (comp[m] as Array).is_empty():
			ct[m] = comp[m]
	if not ct.is_empty():
		out["component_tags"] = ct
	out["armor"] = {"layer": "composite", "layers": layers.duplicate(), "cloth": cpath}
	if skirt:
		out["skirt"] = "short"
		out["skirt_tex"] = cpath
		out["skirt_cut"] = cut_of(cloth)
	return [tex, cloth, out]


# The layers composed and held in memory (garb://, as FolkGarb holds a robe made at run time): the piece's path for a figure's textures.
static func held(layers: Array) -> String:
	var name := lower_name(layers)
	var path := "garb://%s-ai.png" % name
	if FolkGarb._mem.has(path):
		return path
	var made := compose(layers, name)
	var side: Dictionary = made[2]
	if side.has("skirt"):
		var cp := "garb://%s-cloth-ai.png" % name
		side["skirt_tex"] = cp
		(side["armor"] as Dictionary)["cloth"] = cp
		FolkGarb._hold(cp, made[1], {"title": String(side["title"]).replace(" ??", " skirt cloth ??"), "ai": true, "kind": "part",
				"materials": side["materials"]})
	FolkGarb._hold(path, made[0], side)
	return path
