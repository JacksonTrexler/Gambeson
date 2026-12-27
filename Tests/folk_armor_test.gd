extends Test

# Folk lower armour (docs/folk/armor.md): the pelvis pieces (fauld, tasset plates, mail skirt, war-belt, gambeson skirt, tabard tail,
# sword frog), their skirt cloths and cuts, FolkArmor composing them as Util/folk_armor.py does, and the three armoured figures dressed
# as Python dresses them. Needs HOOKS.md's skirt_cut (FolkGarb.skirt_of) for the cut rows.

const PIECES := "Assets/uv/pieces/folk/"
const FIGS := "res://Assets/uv/folk/figures/"
const BASES := ["fauld", "mail-skirt", "gambeson-skirt", "tabard-tail"]
const OVERS := ["tasset-plates", "war-belt", "sword-frog"]
const FIGURES := ["knight", "sergeant", "footman"]


static func _bytes(img: Image) -> PackedByteArray:
	var c := img.duplicate() as Image
	c.convert(Image.FORMAT_RGBA8)
	return c.get_data()


# Two images' pixels the same where either is opaque (an import may change a transparent pixel's colour).
static func _same(a: Image, b: Image) -> bool:
	if a == null or b == null or a.get_size() != b.get_size():
		return false
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if (p.a8 != 0 or q.a8 != 0) and p.to_rgba32() != q.to_rgba32():
				return false
	return true


static func _ints(a: Variant) -> Array:
	var out: Array = []
	for x: Variant in (a as Array):
		out.append(int(x))
	return out


static func _sample(tex: String) -> Dictionary:
	return {"title": "sample ??", "rig": "folk", "style": "steady", "body": "medium",
		"textures": [PIECES + "body-bare-ai.png", PIECES + "shirt-tunic-ai.png", PIECES + "pants-trousers-ai.png", PIECES + "boots-low-ai.png", tex],
		"head": "Assets/uv/parts/folk/brown-hair-head-ai.png", "eyes": "open", "ramps": {"skin": "#917f69", "eye": "black"}}


func test_pieces_and_cloths() -> void:
	for n: String in BASES + OVERS:
		var p := UvFigure.part(PIECES + n + "-ai.png")
		var side := p.info()
		ok(p.texture != null and p.image().get_size() == Vector2i(16, 24) and String(side.get("title", "")).ends_with("??"),
				"%s: a folk texture piece, AI-marked" % n)
		var cp := String((side.get("armor", {}) as Dictionary).get("cloth", ""))
		var cloth := UvFigure.part(cp).image()
		ok(cloth != null and cloth.get_size() == Vector2i(FolkArmor.CW, FolkArmor.CH), "%s: its skirt cloth is 16 x 12 (%s)" % [n, cp])
		if cloth == null:
			continue
		var base := n in BASES
		ok(base == side.has("skirt"), "%s: %s" % [n, "a skirt of its own" if base else "an overlay, no skirt of its own (it never takes a robe's place)"])
		if base:
			ok(String(side["skirt_tex"]) == cp and _ints(side["skirt_cut"]) == FolkArmor.cut_of(cloth) and FolkArmor.holes(cloth).is_empty(),
					"%s: its cut is its cloth's empty bottom rows, nothing empty above it (%s)" % [n, side["skirt_cut"]])
		var mats: Dictionary = p.materials()
		var stray := 0
		for img: Image in [p.image(), cloth]:
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a8 == 0:
						continue
					var found := false
					for m: String in mats:
						for t: Variant in mats[m]:
							if t != null and (t as Color).to_rgba32() == c.to_rgba32():
								found = true
					stray += 0 if found else 1
		ok(stray == 0, "%s: every pixel is a declared tone, so it recolours (%d strays)" % [n, stray])
	ok("metallic" in UvFigure.part(PIECES + "fauld-ai.png").info()["material_tags"] and "metallic" in UvFigure.part(PIECES + "mail-skirt-ai.png").info()["material_tags"],
			"plate and mail glint (metallic)")
	ok("fabric" in UvFigure.part(PIECES + "tabard-tail-ai.png").info()["material_tags"] and "fabric" in UvFigure.part(PIECES + "gambeson-skirt-ai.png").info()["material_tags"],
			"cloth tails trail (fabric)")
	var tail: Array = _ints(UvFigure.part(PIECES + "tabard-tail-ai.png").info()["skirt_cut"])
	ok(tail[7] == 0 and tail[8] == 0 and tail[4] == FolkArmor.CH and tail[11] == FolkArmor.CH, "the tabard tail is a panel down the middle (%s)" % [tail])
	var fauld: Array = _ints(UvFigure.part(PIECES + "fauld-ai.png").info()["skirt_cut"])
	ok(fauld[8] == 2, "the fauld stops above the knee (two rows cut)")


func test_compose_matches_python() -> void:
	for k: String in FIGURES:
		var path := PIECES + "gen-lower-%s-ai.png" % k
		var saved := UvFigure.part(path)
		var ss := saved.info()
		var layers: Array = (ss["armor"] as Dictionary)["layers"]
		var made := FolkArmor.compose(layers, "gen-lower-" + k)
		var side: Dictionary = made[2]
		ok(_same(made[0], saved.image()), "%s: the texels composed as Python did" % k)
		ok(_same(made[1], UvFigure.part(String(ss["skirt_tex"])).image()), "%s: the cloth composed as Python did" % k)
		ok(side["title"] == ss["title"] and side["materials"] == ss["materials"] and side.get("component_tags", {}) == ss.get("component_tags", {})
				and _ints(side["skirt_cut"]) == _ints(ss["skirt_cut"]) and side["skirt_tex"] == ss["skirt_tex"] and FolkArmor.holes(made[1]).is_empty(),
				"%s: the sidecar as Python wrote it (%s)" % [k, side["title"]])
	var kn: Dictionary = UvFigure.part(PIECES + "gen-lower-knight-ai.png").info()
	ok((kn["component_tags"] as Dictionary).get("armor", []) == ["metallic"], "each layer's tags stay on its own materials")
	var ft: Dictionary = UvFigure.part(PIECES + "gen-lower-footman-ai.png").info()
	ok("fabric" in (ft["component_tags"] as Dictionary).get("tabard", []) and "fabric" in (ft["component_tags"] as Dictionary).get("armor2", []),
			"the footman's gambeson and tabard both trail")


func test_held_part_dresses_like_the_file() -> void:
	var fig := UvFigure.json(FIGS + "m-armor-sergeant-ai.json")
	var layers: Array = (UvFigure.part(PIECES + "gen-lower-sergeant-ai.png").info()["armor"] as Dictionary)["layers"]
	var held := FolkArmor.held(layers)
	ok(held.begins_with("garb://") and String(UvFigure.part(held).info()["skirt_tex"]).begins_with("garb://"), "composed at run time, held in memory (%s)" % held)
	var live := fig.duplicate(true)
	var ts: Array = live["textures"]
	ts[ts.size() - 1] = held
	var a := UvFolk.prepare(fig)
	var b := UvFolk.prepare(live)
	var diff := 0
	for an: String in ["idle", "walk", "run"]:
		for p: Dictionary in UvFolk.anims("heavy")[an]["frames"]:
			var pose := UvFolk.full("heavy", p)
			if not _same(UvFolk.frame(fig, a, pose), UvFolk.frame(live, b, pose)):
				diff += 1
	ok(diff == 0, "a figure dressed with the held composite draws as with the saved one (%d frames differ)" % diff)


func test_nothing_see_through() -> void:
	var bare := _sample(PIECES + "pants-trousers-ai.png")
	var cb := UvFolk.prepare(bare)
	for n: String in BASES + ["gen-lower-knight", "gen-lower-sergeant", "gen-lower-footman"]:
		var fig := _sample(PIECES + n + "-ai.png")
		var cx := UvFolk.prepare(fig)
		var lost := 0
		var changed := false
		for an: String in ["idle", "walk", "run", "attack"]:
			for p: Dictionary in UvFolk.anims("steady")[an]["frames"]:
				var pose := UvFolk.full("steady", p)
				var i0 := UvFolk.frame(bare, cb, pose)
				var i1 := UvFolk.frame(fig, cx, pose)
				for y in i0.get_height():
					for x in i0.get_width():
						if i0.get_pixel(x, y).a8 != 0 and i1.get_pixel(x, y).a8 == 0:
							lost += 1
				changed = changed or not _same(i0, i1)
		ok(lost == 0 and changed, "%s: covers or shows the body, never leaves it see-through (%d px lost)" % [n, lost])


func test_figures_match_python() -> void:
	for k: String in FIGURES:
		var f := FIGS + "m-armor-%s-ai" % k
		var want := Image.load_from_file(ProjectSettings.globalize_path(f + ".png"))
		want.convert(Image.FORMAT_RGBA8)
		var frames := UvFolk.compose(UvFigure.json(f + ".json"), 0)
		var diff := 0
		for i in frames.size():
			var img: Image = frames[i]
			for y in img.get_height():
				for x in img.get_width():
					var a := want.get_pixel(i * img.get_width() + x, y)
					var b := img.get_pixel(x, y)
					if (a.a8 != 0 or b.a8 != 0) and a.to_rgba32() != b.to_rgba32():
						diff += 1
		ok(frames.size() * 32 == want.get_width() and diff == 0, "m-armor-%s: dressed as Util/folk.py does (%d pixels differ)" % [k, diff])


func test_catalogue() -> void:
	var cat := FolkArmor.catalogue()
	ok((cat.get("bases", []) as Array) == BASES and (cat.get("overlays", []) as Array) == OVERS, "the rig overlay lists the pieces (70-armor.json)")
	ok(FolkArmor.ordered(["sword-frog", "mail-skirt", "war-belt"]) == ["mail-skirt", "war-belt", "sword-frog"], "layers come in the catalogue's order, bottom first")
	var kn: Array = (cat["figures"] as Dictionary)["knight"]
	var layers: Array = (UvFigure.part(PIECES + "gen-lower-knight-ai.png").info()["armor"] as Dictionary)["layers"]
	ok(kn.map(func(n: String) -> String: return FolkArmor.piece(n)) == layers, "the knight's composite is its catalogue layers")
