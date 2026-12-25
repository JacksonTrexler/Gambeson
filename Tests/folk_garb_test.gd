extends Test

# Folk garb (docs/folk/garb.md): wizard hats, robes and raised hoods made from a config by FolkGarb match Util/folk_garb.py's samples
# pixel for pixel; brims stay the widest lowest row (seat_helm); component tags inherit; a figure's garb dresses it at run time (in
# memory when no sample matches) and its hat's tip swings while the pattern holds still.

const HATS := "res://Assets/uv/parts/folk/"
const ROBES := "res://Assets/uv/pieces/folk/"
const GRAY := "res://Assets/uv/folk/figures/g-wizard-gray-ai.json"
const FIRE := "res://Assets/uv/folk/figures/h-wizard-fire-ai.json"


static func _raw(res_path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	img.convert(Image.FORMAT_RGBA8)
	return img


static func _diff(a: Image, b: Image) -> int:
	if a.get_size() != b.get_size():
		return 1 << 20
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if (p.a8 != 0 or q.a8 != 0) and p.to_rgba32() != q.to_rgba32():
				n += 1
	return n


func test_hats_match_python() -> void:
	var n := 0
	for f in DirAccess.get_files_at(HATS):
		if not (f.begins_with("gen-hat-") and f.ends_with("-ai.json")) or f.begins_with("gen-hat-hood-") or f.begins_with("gen-hat-robe-"):
			continue
		var side := UvFigure.json(HATS + f)
		var got := FolkGarb.hat(side["garb"])
		var d := _diff(got[0], _raw(HATS + f.get_basename() + ".png"))
		ok(d == 0 and got[1]["materials"] == side["materials"] and got[1]["components"] == side["components"],
				"%s: FolkGarb.hat makes Util/folk_garb.py's pixels and sidecar (%d differ)" % [f, d])
		n += 1
	ok(n >= 4, "hat samples found (%d)" % n)


func test_robes_match_python() -> void:
	var n := 0
	for f in DirAccess.get_files_at(ROBES):
		if not (f.begins_with("gen-robe-") and f.ends_with("-ai.json")):
			continue
		var side := UvFigure.json(ROBES + f)
		var got := FolkGarb.robe(side["garb"])
		var d := _diff(got[0], _raw(ROBES + f.get_basename() + ".png"))
		var ds := _diff(got[2], _raw("res://" + String(side["skirt_tex"])))
		ok(d == 0 and ds == 0 and got[1]["materials"] == side["materials"] and got[1]["skirt"] == side["skirt"],
				"%s: FolkGarb.robe makes the texture and skirt cloth Util/folk_garb.py does (%d, %d differ)" % [f, d, ds])
		n += 1
	ok(n >= 3, "robe samples found (%d)" % n)
	var hs := UvFigure.json(HATS + "gen-hat-hood-hooded-ai.json")
	var h := FolkGarb.hood(hs["garb"], hs["garb_head"])
	ok(_diff(h[0], _raw(HATS + "gen-hat-hood-hooded-ai.png")) == 0 and PartData.v2(h[1]["joint"]) == PartData.v2(hs["joint"]), "a raised hood fitted to its head as Python fits it")


func test_brim_is_widest_lowest_row() -> void:
	var bad := 0
	var n := 0
	for brim in [9, 11, 13, 15]:
		for flop in 7:
			for tip in [4, 8, 12]:
				var cfg := FolkGarb.norm({"brim": brim, "flop": flop, "tip": tip, "pattern": "stars"}, FolkGarb.HAT)
				var px: Dictionary = FolkGarb.hat_px(cfg, FolkGarb.hat_pal(cfg))[0]
				var rows := {}
				for p: Vector2i in px:
					rows[p.y] = int(rows.get(p.y, 0)) + 1
				var best := 0
				for y: int in rows:
					if rows[y] > rows.get(best, 0) or (rows[y] == rows.get(best, 0) and y > best):
						best = y
				if best != 0 or int(rows[0]) != brim:
					bad += 1
				n += 1
	ok(bad == 0, "every hat's brim (row 0, as wide as asked) is its widest, lowest row, so seat_helm seats it (%d of %d bad)" % [bad, n])


func test_tags_inherit() -> void:
	ok(FolkGarb.inherit(["fabric", "flowing"], ["-flowing", "radiating=#ff9a30"]) == ["fabric", "radiating=#ff9a30"],
			"a component takes its garment's tags, takes one away (-x) and adds its own")
	ok(FolkGarb.inherit(["radiating"], ["radiating=#ff0000"]) == ["radiating=#ff0000"], "its own argument replaces the garment's")
	var r := FolkGarb.robe({"tags": ["fabric", "dirty"], "pattern_tags": ["-dirty", "radiating"], "hood": "down", "hood_tags": ["flowing"]})
	ok(r[1]["components"]["pattern"]["tags"] == ["fabric", "radiating"] and r[1]["components"]["hood"]["tags"] == ["fabric", "dirty", "flowing"]
			and r[1]["material_tags"] == ["fabric", "dirty"], "a robe's sidecar: the garment's tags on all of it, each component's resolved")
	var fig := UvFigure.json(FIRE).duplicate(true)
	fig.erase("_garb_made")
	fig.erase("material_tags")
	FolkGarb.expand(fig)
	ok(fig["material_tags"].get("hat_pattern", []) == ["radiating=#ff9a30"] and fig["material_tags"].get("robe_pattern", []) == ["radiating=#ff9a30"],
			"expand puts the patterns' own tags on their colour materials (%s)" % [fig.get("material_tags")])
	var again := fig.duplicate(true)
	FolkGarb.expand(again)
	ok(again["textures"] == fig["textures"] and again["material_tags"] == fig["material_tags"], "expanding twice changes nothing")


func test_runtime_builder_in_memory() -> void:
	var fig := UvFigure.json(GRAY).duplicate(true)
	var pose := UvFolk.full("steady", UvFolk.anims("steady")["idle"]["frames"][0])
	var want := UvFolk.frame(fig, UvFolk.prepare(fig), pose, {"a": "idle", "k": 0})
	var mem := UvFigure.json(GRAY).duplicate(true)
	mem.erase("_garb_made")
	mem.erase("helmet")
	mem.erase("material_tags")
	mem["textures"] = (mem["textures"] as Array).slice(0, 4)
	mem["garb"]["hat"]["id"] = "not-a-sample"
	mem["garb"]["robe"]["id"] = "not-a-sample"
	var ctx := UvFolk.prepare(mem)
	ok(String(mem["helmet"]).begins_with("garb://") and String(mem["textures"][-1]).begins_with("garb://"), "no sample matches: made in memory (%s)" % mem["helmet"])
	ok(_diff(UvFolk.frame(mem, ctx, pose, {"a": "idle", "k": 0}), want) == 0, "a figure built from its garb in memory is the sample's figure, pixel for pixel")
	var bare := UvFigure.json(GRAY).duplicate(true)
	bare.erase("garb")
	bare.erase("helmet")
	bare["textures"] = (bare["textures"] as Array).slice(0, 4)
	ok(_diff(UvFolk.frame(bare, UvFolk.prepare(bare), pose, {"a": "idle", "k": 0}), want) > 60, "the garb shows (hat and robe)")


func test_hat_sways_pattern_holds() -> void:
	var cfg := FolkGarb.norm({"flop": 2, "tip": 10, "density": 4}, FolkGarb.HAT)
	var pal := FolkGarb.hat_pal(cfg)
	var base: Array = FolkGarb.hat_px(cfg, pal)
	var moved := 0
	for f in [1, 3]:
		var sw: Array = FolkGarb.hat_px(cfg, pal, f)
		var stray := 0
		for p: Vector2i in sw[1]["pattern"]:
			if not base[1]["pattern"].has(p):
				stray += 1
		ok(stray == 0 and (sw[1]["pattern"] as Dictionary).size() >= 2, "flop %d: the pattern's marks stay where they were (%d moved)" % [f, stray])
		if sw[0] != base[0]:
			moved += 1
	ok(moved == 2, "the tip swings either way")
	var fig := UvFigure.json(GRAY).duplicate(true)
	var ctx := UvFolk.prepare(fig)
	ok((ctx.get("helm_sway", {}) as Dictionary).size() == 2, "a garb hat prepares its swung drawings")
	ok(FolkGarb.sway_of(fig, {}, {"a": "walk"}) == 1 and FolkGarb.sway_of(fig, {}, {"a": "idle"}) == 0
			and FolkGarb.sway_of(fig, {"vel": -2.0}, {"a": "walk"}) == -1, "walking right the tip trails back; still, it rests; vel overrides")


func test_glow_lights_the_pattern_only() -> void:
	var plain := UvFigure.json(GRAY).duplicate(true)
	var glow := plain.duplicate(true)
	glow["garb"]["hat"] = {"id": "classic-blue-glow", "pattern_tags": ["radiating=#ffe680"]}
	var pose := UvFolk.full("steady", UvFolk.anims("steady")["idle"]["frames"][0])
	var a := UvFolk.frame(plain, UvFolk.prepare(plain), pose, {"a": "idle", "k": 0})
	var b := UvFolk.frame(glow, UvFolk.prepare(glow), pose, {"a": "idle", "k": 0})
	var d := _diff(a, b)
	ok(d > 3 and d < 60, "a radiating pattern changes the pattern and a little round it, not the whole figure (%d pixels)" % d)
	var low := 0
	for y in range(16, 32):
		for x in 32:
			if a.get_pixel(x, y).to_rgba32() != b.get_pixel(x, y).to_rgba32():
				low += 1
	ok(low == 0, "nothing below the hat changes (%d)" % low)
