extends Test

# The UV-mapped walk (docs/sprite-components.md section 10): Godot dresses every figure spec pixel for pixel as Util/uv.py, the reference
# composer, does (base lookup, textures stacked, ramps and dyes, head, eyes, hair or helmet and weapon on the per-frame anchors, the head's
# look, a tag's default eyes); and the checker's rules follow a sprite's tags, inherited (section 11).


func test_godot_matches_python() -> void:
	var dir := "res://Assets/uv/figures/"
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".json"):
			continue
		var want := (load(dir + f.get_basename() + ".png") as Texture2D).get_image()
		want.convert(Image.FORMAT_RGBA8)
		var got := UvFigure.strip(UvFigure.json(dir + f))
		var diff := 0
		for y in want.get_height():
			for x in want.get_width():
				var a := want.get_pixel(x, y)
				var b := got.get_pixel(x, y)
				if (a.a8 != 0 or b.a8 != 0) and a.to_rgba32() != b.to_rgba32():
					diff += 1
		ok(got.get_size() == want.get_size() and diff == 0, "%s: Godot and Util/uv.py agree (%d pixels differ)" % [f, diff])
		n += 1
	ok(n >= 2, "figure specs found (%d)" % n)


# A straight shoulder fails a heavy (or masculine) torso and only warns on a plain one (the user, 2026-12-17: a cap for those bodies, never a
# requirement); an Olent heavy one passes, since Olent's parent formal exempts it (Assets/parts/sprite_tags.json).
func test_tags_pick_rules() -> void:
	# The checker's limits are body parameters (section 12): a tag's or an override's limit.shoulder_flat_cap, read per figure.
	var dir := ProjectSettings.globalize_path("user://zz_tags_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var img := Image.create_empty(12, 10, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(2, 0, 8, 10), Color("#4a6737"))  # a flat top 8 px wide: 4 beside the neck
	var said := {}
	var cases := [[["femme"], {}], [["masculine"], {}], [["heavy", "olent"], {}], [["masculine"], {"limit.shoulder_flat_cap": 9}]]
	for i in cases.size():
		var stem := dir + "/probe%d-torso-medium-ai" % i
		img.save_png(stem + ".png")
		var side := {"title": "probe ??", "ai": true, "slot": "torso", "body": "medium", "materials": {"cloth": ["#4a6737"]}, "tags": cases[i][0]}
		if not (cases[i][1] as Dictionary).is_empty():
			side["params"] = cases[i][1]
		FileAccess.open(stem + ".json", FileAccess.WRITE).store_string(JSON.stringify(side))
		FileAccess.open(stem + ".tres", FileAccess.WRITE).store_string("[gd_resource format=3]\n")
		var out := []
		var code := OS.execute("python3", [ProjectSettings.globalize_path("res://Util/parts.py"), "check", stem + ".png"], out, true)
		if code == -1 or code == 127:
			print("uv_walk_test: no python3, skipped")
			return
		said[i] = "".join(out)
	ok("limit.shoulder_flat_warn = 4" in said[0] and "0 errors" in said[0], "femme (no cap) with a flat shoulder only warns: %s" % said[0].right(200))
	ok("ERROR" in said[1] and "limit.shoulder_flat_cap = 4" in said[1], "masculine over the cap fails: %s" % said[1].right(200))
	ok("shoulder flat" not in said[2] and "0 errors" in said[2], "an Olent heavy torso (formal by inheritance) passes: %s" % said[2].right(200))
	ok("shoulder flat" not in said[3] and "0 errors" in said[3], "a figure's own cap (an override) is the one read: %s" % said[3].right(200))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)


# Duplicates share one composition (UvDoll._made): a second doll of the same figure, dye and body composes nothing and plays the very same
# textures; a new dye or body composes its own once. Flipping is flip_h, so facing never composes either.
func test_duplicates_share_textures() -> void:
	var a: UvDoll = load("res://Dolls/uv_duelist.tres")
	var fa := a.frames()
	var n := UvDoll.composed
	var b := UvDoll.new()
	b.figure = a.figure
	b.body = a.body
	var fb := b.frames()
	ok(UvDoll.composed == n and fb.get_frame_texture(&"walk", 1) == fa.get_frame_texture(&"walk", 1), "a duplicate composes nothing and shares the textures")
	b.dye = {"cloth": "#3a7bd5"}
	var fd := b.frames()
	ok(UvDoll.composed > n and fd.get_frame_texture(&"walk", 1) != fa.get_frame_texture(&"walk", 1), "a dyed copy composes its own")
	var m := UvDoll.composed
	b.frames()
	ok(UvDoll.composed == m, "...once")
	var lanky := UvFigure.derived("Assets/uv/walk-medium-ai.png", &"lanky")
	var baked := (load("res://Assets/uv/walk-lanky-ai.png") as Texture2D).get_image()
	baked.convert(Image.FORMAT_RGBA8)
	var diff := 0
	for y in baked.get_height():
		for x in baked.get_width():
			var p := baked.get_pixel(x, y)
			var q := (lanky[0] as Image).get_pixel(x, y)
			if (p.a8 != 0 or q.a8 != 0) and p.to_rgba32() != q.to_rgba32():
				diff += 1
	ok(diff == 0 and PartData.v2(lanky[1]["frames"][0]["neck"]) == PartData.v2(UvFigure.json("res://Assets/uv/walk-lanky-ai.json")["frames"][0]["neck"]), "a body derived at run time is Util/uv.py derive's (%d pixels differ)" % diff)


# Body parameters (section 12) compose body, then tags (parents first), then the figure's override: deltas add, a limit takes the last word;
# Util/body.py composes the same set. A derived base's anchors follow its seams (rows repeated under the neck lift it; feet stay down).
func test_params_compose_in_order() -> void:
	var over := {"chest_w": 1, "limit.shoulder_flat_cap": 7}
	var P := BodyParams.compose(&"stout", ["femme"], over)
	ok(int(P["chest_w"]) == 4 and int(P["shoulder_drop"]) == 1 and int(P["limit.shoulder_flat_cap"]) == 7, "stout 3 + override 1; femme's drop; the override's cap over heavy's 4: %s" % [[P["chest_w"], P["shoulder_drop"], P["limit.shoulder_flat_cap"]]])
	ok(BodyParams.compose(&"stout", ["femme"]).get("limit.shoulder_flat_cap") == 4.0 and BodyParams.compose(&"medium", ["femme"]).get("limit.shoulder_flat_cap") == null, "heavy (stout's tag) caps; femme alone has no cap")
	var out := []
	var args := ProjectSettings.globalize_path("user://zz_params_%d.json" % OS.get_process_id())
	FileAccess.open(args, FileAccess.WRITE).store_string(JSON.stringify(["stout", ["femme"], over]))
	var code := OS.execute("python3", ["-c", "import sys,json;sys.path.insert(0,sys.argv[1]);import body;a=json.load(open(sys.argv[2]));print(json.dumps(body.compose(*a)))", ProjectSettings.globalize_path("res://Util"), args], out, true)
	DirAccess.remove_absolute(args)
	if code != -1 and code != 127:
		var py: Variant = JSON.parse_string("".join(out))
		ok(code == 0 and py is Dictionary and JSON.stringify(py, "", true) == JSON.stringify(JSON.parse_string(JSON.stringify(P)), "", true), "Util/body.py composes the same set: %s" % "".join(out).right(300))
	var b := UvFigure.derived("Assets/uv/walk-medium-ai.png", &"medium", [], {"neck_h": 2, "leg_upper_h": 1, "anchor.neck": [1, 0]})
	var m := UvFigure.derived("Assets/uv/walk-medium-ai.png", &"medium")
	var fr: Dictionary = b[1]["frames"][0]
	var mf: Dictionary = m[1]["frames"][0]
	ok(PartData.v2(fr["neck"]) == PartData.v2(mf["neck"]) + Vector2i(1, -3) and PartData.v2(fr["foot_l"]) == PartData.v2(mf["foot_l"]), "the neck rides 2 + 1 rows up and 1 right; the feet stay: %s" % [fr["neck"]])
	var o := PartData.v2(b[1]["origin"])
	ok((b[0] as Image).get_pixelv(o + PartData.v2(fr["neck"]) - Vector2i(1, 0)).a8 != 0, "the neck's pixels moved with its anchor")
