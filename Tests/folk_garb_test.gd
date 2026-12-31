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
		if not (f.begins_with("gen-hat-") and f.ends_with("-ai.json")) or f.begins_with("gen-hat-hood-") or f.begins_with("gen-hat-robe-") or f.begins_with("gen-hat-circlet-"):
			continue
		var side := UvFigure.json(HATS + f)
		var got := FolkGarb.hat(side["garb"])
		var d := _diff(got[0], _raw(HATS + f.get_basename() + ".png"))
		ok(d == 0 and got[1]["materials"] == side["materials"] and got[1]["components"] == side["components"],
				"%s: FolkGarb.hat makes Util/folk_garb.py's pixels and sidecar (%d differ)" % [f, d])
		n += 1
	ok(n >= 7, "hat samples found (%d)" % n)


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
	ok(n >= 8, "robe samples found (%d)" % n)
	var nh := 0
	for f in DirAccess.get_files_at(HATS):
		if not (f.begins_with("gen-hat-hood-") and f.ends_with("-ai.json")):
			continue
		var hs := UvFigure.json(HATS + f)
		var h := FolkGarb.hood(hs["garb"], hs["garb_head"])
		var d := _diff(h[0], _raw(HATS + f.get_basename() + ".png"))
		ok(d == 0 and PartData.v2(h[1]["joint"]) == PartData.v2(hs["joint"]) and h[1]["materials"] == hs["materials"],
				"%s: a raised hood (%s) fitted to its head as Python fits it (%d differ)" % [f, hs["garb"]["hood_style"], d])
		nh += 1
	ok(nh >= 4, "hood samples found (plain, coif, cowl: %d)" % nh)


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
	ok(fig["material_tags"].get("hat_pattern", []) == ["radiating=#ff9a30"] and fig["material_tags"].get("robe_pattern", []) == ["radiating=#b8482a"],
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
	ok(FolkGarb.sway_of(fig, {}, {"a": "run_out"}) == 1 and FolkGarb.tip_sway(fig, {"hair": ["right", 2]}, {"a": "run_out"}) == -1
			and FolkGarb.tip_sway(fig, {"hair": ["left", 2]}, {"a": "idle"}) == 1 and FolkGarb.tip_sway(fig, {"hair": ["right", 1]}, {"a": "run_out"}) == 1,
			"live, the tip swings with a strong sideways hair throw: forward on a stop, behind on a trail; a weak throw leaves sway_of")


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


func test_circlets_match_python() -> void:
	var n := 0
	for f in DirAccess.get_files_at(HATS):
		if not (f.begins_with("gen-hat-circlet-") and f.ends_with("-ai.json")):
			continue
		var side := UvFigure.json(HATS + f)
		var got := FolkGarb.circlet(side["garb"], side["garb_head"])
		var d := _diff(got[0], _raw(HATS + f.get_basename() + ".png"))
		ok(d == 0 and got[1]["components"] == side["components"] and PartData.v2(got[1]["joint"]) == PartData.v2(side["joint"]),
				"%s: FolkGarb.circlet makes Python's circlet (%d differ)" % [f, d])
		n += 1
	ok(n >= 2, "circlet samples found (%d)" % n)


func test_mitre_and_cap_brims() -> void:
	var bad := 0
	var flat := 0
	var n := 0
	for kind: String in ["mitre", "cap"]:
		for brim in [7, 8, 9, 11]:
			for tip in [2, 3, 4, 6, 8, 10]:
				for rows in [1, 2]:
					var cfg := FolkGarb.norm({"kind": kind, "brim": brim, "tip": tip, "trim_rows": rows, "pattern": "sun", "lappets": 2}, FolkGarb.HAT)
					var px: Dictionary = FolkGarb.hat_px(cfg, FolkGarb.hat_pal(cfg))[0]
					var rws := {}
					for p: Vector2i in px:
						rws[p.y] = int(rws.get(p.y, 0)) + 1
					var best := 0
					var top := 0
					for y: int in rws:
						top = mini(top, y)
						if rws[y] > rws.get(best, 0) or (rws[y] == rws.get(best, 0) and y > best):
							best = y
					if best != 0 or int(rws[0]) != brim:
						bad += 1
					if int(rws[top]) >= int(rws.get(top + 1, 0)):
						flat += 1
					n += 1
	ok(bad == 0, "a mitre's band and a cap's are their widest lowest row (seat_helm) (%d of %d bad)" % [bad, n])
	ok(flat == 0, "their tops are round or pointed: the top row narrower than the next (%d of %d flat)" % [flat, n])


func test_hood_styles() -> void:
	var head := "Assets/uv/parts/folk/smooth-face-ai.png"
	var plain := FolkGarb.hood({"hood": "up"}, head)
	var cowl := FolkGarb.hood({"hood": "up", "hood_style": "cowl", "hood_depth": 2, "hood_peak": 2}, head)
	var coif := FolkGarb.hood({"hood": "up", "hood_style": "coif"}, head)
	var horned := FolkGarb.hood({"hood": "up", "hood_style": "cowl", "horns": 3}, head)
	ok(cowl[0].get_height() > plain[0].get_height() and cowl[0].get_width() > plain[0].get_width(), "a cowl is deeper than a plain hood")
	ok(coif[0].get_height() > plain[0].get_height() - 2 and not (coif[1].has("components")), "a coif: a mail collar, no drape")
	ok(horned[1].has("components") and horned[1]["components"].has("horn") and horned[1]["materials"].has("horn"), "horns come through a hood as their own component")
	var px := PartOps.pixels(horned[0])
	var tones := {}
	for p: Vector2i in px:
		tones[(px[p] as Color).to_rgba32()] = true
	ok(tones.size() >= 5, "a horned hood shades its hood and horns (%d tones)" % tones.size())


func test_robe_detail_and_vestments() -> void:
	var plain := FolkGarb.robe({"folds": 0, "pattern": "none"})
	var folded := FolkGarb.robe({"folds": 3, "pattern": "none"})
	ok(_diff(plain[2], folded[2]) >= 8, "folds and the hem's shadow shade the skirt cloth (%d)" % _diff(plain[2], folded[2]))
	var torn := FolkGarb.robe({"hem": "tattered", "pattern": "none"})
	var holes := 0
	for y in FolkGarb.SKIRT_H:
		for x in FolkGarb.SKIRT_W:
			if torn[2].get_pixel(x, y).a8 == 0:
				holes += 1
	ok(holes == 0, "a tattered hem's cloth keeps its torn rows (in its deepest tone), so nothing shows through without the hook (%d holes)" % holes)
	for seed in range(1, 13):
		var ds: Array = FolkGarb.tatters(seed)
		var steep := 0
		var lone := 0
		var torn_cols := 0
		var run := 1
		for u in ds.size():
			if int(ds[u]) > 0:
				torn_cols += 1
			if u > 0 and absi(int(ds[u]) - int(ds[u - 1])) > 1:
				steep += 1
			if u > 0 and int(ds[u]) == int(ds[u - 1]):
				run += 1
			elif u > 0:
				if run < 2:
					lone += 1
				run = 1
		ok(ds.size() == FolkGarb.SKIRT_W and steep == 0 and lone == 0 and torn_cols >= 4 and torn_cols < FolkGarb.SKIRT_W,
				"seed %d: torn in stepped notches, two or more columns wide, a row at a time (%s)" % [seed, ds])
	var fig := UvFigure.json("res://Assets/uv/folk/figures/k-warlock-violet-ai.json").duplicate(true)
	var ctx := UvFolk.prepare(fig)
	ok(ctx.get("skirt_cut", []) == FolkGarb.tatters(7), "prepare hands the skirt its torn rows (skirt_cut)")
	var vest := FolkGarb.robe({"stole": "tabard", "symbol": "sun", "symbol_tags": ["radiating"], "mantle": "near", "belt": "#806040", "belt_style": "cord"})
	var c: Dictionary = vest[1]["components"]
	ok(c.has("stole") and c.has("symbol") and c.has("mantle") and c["symbol"]["tags"] == ["fabric", "radiating"], "vestment components inherit the robe's tags")


func test_clerics_and_warlocks_build_in_memory() -> void:
	for path: String in ["res://Assets/uv/folk/figures/j-cleric-sun-ai.json", "res://Assets/uv/folk/figures/j-cleric-battle-ai.json",
			"res://Assets/uv/folk/figures/k-warlock-violet-ai.json", "res://Assets/uv/folk/figures/k-warlock-horned-ai.json"]:
		var fig := UvFigure.json(path).duplicate(true)
		var pose := UvFolk.full("steady", UvFolk.anims("steady")["idle"]["frames"][0])
		var want := UvFolk.frame(fig, UvFolk.prepare(fig), pose, {"a": "idle", "k": 0})
		var mem := UvFigure.json(path).duplicate(true)
		mem.erase("_garb_made")
		mem.erase("helmet")
		mem.erase("material_tags")
		mem["textures"] = (mem["textures"] as Array).slice(0, 4)
		for k: String in mem["garb"]:
			mem["garb"][k]["id"] = "not-a-sample"
		var ctx := UvFolk.prepare(mem)
		ok(String(mem["textures"][-1]).begins_with("garb://") and String(mem.get("helmet", "")).begins_with("garb://"), "%s: made in memory" % path.get_file())
		ok(_diff(UvFolk.frame(mem, ctx, pose, {"a": "idle", "k": 0}), want) == 0, "%s: built from its garb in memory, it is its sample figure" % path.get_file())


func test_hat_tips_round_and_fit() -> void:
	for tip in [4, 6, 8, 9, 10, 12, 14]:
		for flop in 8:
			for dir: String in ["back", "front"]:
				var cfg := FolkGarb.norm({"tip": tip, "flop": flop, "flop_dir": dir, "pattern": "none"}, FolkGarb.HAT)
				var cn := FolkGarb.cone(cfg, flop)
				var top := 0
				for p: Vector2i in cn:
					top = mini(top, p.y)
				var row: Array = []
				for p: Vector2i in cn:
					if p.y == top:
						row.append(p)
				var lone := 0
				for p: Vector2i in cn:
					var near := 0
					for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
						if cn.has(p + d):
							near += 1
					if near == 0:
						lone += 1
				ok(top >= -int(cfg["room"]) and lone == 0 and row.size() <= 3,
						"tip %d flop %d %s: inside the room (top %d), no lone pixel, a narrow round top (%d wide)" % [tip, flop, dir, top, row.size()])
	var tall := FolkGarb.norm({"tip": 12, "flop": 1}, FolkGarb.HAT)
	ok(FolkGarb.tip_of(tall, 1) == [5, 8], "a tip past the room curls: each row over adds a flop (%s)" % [FolkGarb.tip_of(tall, 1)])
