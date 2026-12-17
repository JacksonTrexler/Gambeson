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
	var dir := ProjectSettings.globalize_path("user://zz_tags_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var img := Image.create_empty(12, 10, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(2, 0, 8, 10), Color("#4a6737"))  # a flat top 8 px wide: 4 beside the neck
	var said := {}
	for tags in [[], ["heavy"], ["heavy", "olent"]]:
		var stem := dir + "/probe%d-torso-medium-ai" % tags.size()
		img.save_png(stem + ".png")
		var side := {"title": "probe ??", "ai": true, "slot": "torso", "body": "medium", "materials": {"cloth": ["#4a6737"]}, "tags": tags}
		FileAccess.open(stem + ".json", FileAccess.WRITE).store_string(JSON.stringify(side))
		FileAccess.open(stem + ".tres", FileAccess.WRITE).store_string("[gd_resource format=3]\n")
		var out := []
		var code := OS.execute("python3", [ProjectSettings.globalize_path("res://Util/parts.py"), "check", stem + ".png"], out, true)
		if code == -1 or code == 127:
			print("uv_walk_test: no python3, skipped")
			return
		said[tags.size()] = "".join(out)
	ok("shoulder line" in said[0] and "0 errors" in said[0], "a plain torso with a flat shoulder only warns: %s" % said[0].right(200))
	ok("ERROR" in said[1] and "masculine or heavy" in said[1], "a heavy torso with a flat shoulder fails: %s" % said[1].right(200))
	ok("shoulder line" not in said[2] and "0 errors" in said[2], "an Olent heavy torso (formal by inheritance) passes: %s" % said[2].right(200))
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
