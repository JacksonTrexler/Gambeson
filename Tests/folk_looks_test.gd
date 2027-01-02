extends Test

# Round 23's looks (docs/folk/looks.md; Util/folk_looks.py; Jackson, 2027-01-01: "samples with more unit variation / parametized options
# ... long curly dark brown hair that frames the face / mustache / freckles / short - medium beard / lipstick / eyeshadow / cowboy hat /
# monocle / long wavy hair ... bald / very short hair options / armor for high fantasy: paladins / heavy plate knights in blue silver, white
# gold palettes"): every preset builds and draws on the live tree, and each new option draws something of its own.

const RT := "res://Assets/uv/folk/runtime/u-look-%s-ai.json"
const LOOKS := ["paladin-blue-silver", "knight-white-gold", "paladin-white-gold", "knight-blue-silver", "curls-framed", "waves-eyeshadow",
	"cowboy", "cowboy-black", "monocle", "bald-bruiser", "buzz-soldier", "tight-curls", "waist-curls", "raven-framed"]


static func _cut(fig: Dictionary, anim := "idle", k := 0) -> Dictionary:
	var t := FolkTree.new()
	t.build(fig)
	var K := FolkTreePose.table_keys(fig, anim)
	var d: Dictionary = FolkTreePose.table_schedule(fig, K, 24.0)[k]
	t.pose(d["pose"], d["sub"])
	var c: Dictionary = t.current
	t.free()
	return c


static func _layer(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L
	return {}


static func _px(c: Dictionary, nm: String) -> Dictionary:
	var L := _layer(c, nm)
	return L.get("px", {}) if not L.is_empty() else {}


static func _all(c: Dictionary) -> Image:
	return FolkTreePose.render(c)


static func _count(im: Image, pred: Callable) -> int:
	var n := 0
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.0 and pred.call(c):
				n += 1
	return n


func test_presets_build_and_draw() -> void:
	for n: String in LOOKS:
		var fig := UvFigure.json(RT % n)
		ok(not fig.is_empty(), "%s: the preset reads" % n)
		var drawn := _count(_all(_cut(fig)), func(_c: Color) -> bool: return true)
		ok(drawn > 150, "%s: a whole unit drawn (%d px)" % [n, drawn])


func test_hair_and_beards_on_the_tree() -> void:
	var bald := _cut(UvFigure.json(RT % "bald-bruiser"))
	ok(_px(bald, "hair").size() + _px(bald, "hair_back").size() + _px(bald, "hair_front").size() == 0, "bald: no hair drawn")
	ok(_px(bald, "beard").size() > 0, "bald bruiser: the medium beard drawn")
	var framed := UvFigure.json(RT % "curls-framed")
	var plain := framed.duplicate(true)
	(plain["hair_spec"] as Dictionary).erase("frame")
	var a := _cut(framed)
	var b := _cut(plain)
	var fa := _px(a, "hair_front").size() + _px(a, "hair_back").size() + _px(a, "hair").size()
	var fb := _px(b, "hair_front").size() + _px(b, "hair_back").size() + _px(b, "hair").size()
	ok(fa > fb, "the framing locks add hair (%d vs %d px)" % [fa, fb])
	var mus := _cut(UvFigure.json(RT % "cowboy"))
	ok(_px(mus, "beard").size() > 0 and _px(mus, "beard").size() <= 8, "the cowboy's moustache: a few pixels (%d)" % _px(mus, "beard").size())


func test_face_details_draw() -> void:
	for pair: Array in [["curls-framed", "lipstick"], ["waves-eyeshadow", "eyeshadow"], ["monocle", "monocle"], ["tight-curls", "freckles_dense"]]:
		var fig := UvFigure.json(RT % String(pair[0]))
		var bare := fig.duplicate(true)
		var fc: Dictionary = (bare["face"] as Dictionary).duplicate(true)
		var acc: Array = (fc["accessories"] as Array).duplicate()
		for x: Variant in acc.duplicate():
			if String(x).begins_with(String(pair[1]).get_slice("_", 0)):
				acc.erase(x)
		fc["accessories"] = acc
		bare["face"] = fc
		var with := _cut(fig)
		var without := _cut(bare)
		var d := 0
		var iw := _all(with)
		var io := _all(without)
		for y in iw.get_height():
			for x in iw.get_width():
				if iw.get_pixel(x, y) != io.get_pixel(x, y):
					d += 1
		ok(d > 0, "%s: %s changes the face (%d px)" % [pair[0], pair[1], d])


func test_cowboy_hat() -> void:
	var cfg := FolkGarb.norm({"kind": "cowboy", "brim": 13, "crown": 7, "tip": 4}, FolkGarb.HAT)
	var hp := FolkGarb.hat_px(cfg, FolkGarb.hat_pal(cfg))
	var px: Dictionary = hp[0]
	var lo := 1 << 20
	var hi := -(1 << 20)
	var top := 0
	for p: Vector2i in px:
		top = mini(top, p.y)
		if p.y == 0:
			lo = mini(lo, p.x)
			hi = maxi(hi, p.x)
	var widest := true
	for p: Vector2i in px:
		widest = widest and p.x >= lo and p.x <= hi
	ok(hi - lo + 1 == 13 and widest, "the brim is the bottom row and the widest (13 px): seat_helm puts it over the eyes")
	ok(px.has(Vector2i(lo, -1)) and px.has(Vector2i(hi, -1)) and not px.has(Vector2i(lo + 1, -1)), "the brim's ends turn up")
	ok(not px.has(Vector2i(0, top)) or not px.has(Vector2i(-1, top)), "the crown's top is pinched (a crease)")
	var tan := Image.load_from_file("res://Assets/uv/parts/folk/gen-hat-cowboy-tan-ai.png")
	var mine: Image = FolkGarb.hat(FolkGarb.samples("hats")["cowboy-tan"])[0]
	ok(tan != null and mine.get_data() == tan.get_data(), "FolkGarb draws the cowboy hat as folk_garb.py wrote it")


func test_plate_palettes() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Assets/parts/ramps.json"))["materials"]
	for pair: Array in [["armor", "silver"], ["armor", "white"], ["armor2", "royal"], ["armor2", "white"], ["armor3", "gold"], ["armor3", "azure"]]:
		ok((raw[pair[0]] as Dictionary).has(pair[1]) and ((raw[pair[0]] as Dictionary)[pair[1]] as Array).size() == 4, "%s ramp %s: 4 tones" % pair)
	var blue := _count(_all(_cut(UvFigure.json(RT % "knight-blue-silver"))), func(c: Color) -> bool: return c.b > c.r + 0.15)
	var gold := _count(_all(_cut(UvFigure.json(RT % "knight-white-gold"))), func(c: Color) -> bool: return c.r > c.b + 0.25 and c.g > c.b + 0.1)
	ok(blue > 10, "the blue and silver knight shows blue (%d px)" % blue)
	ok(gold > 3, "the white and gold knight shows gold (%d px)" % gold)
