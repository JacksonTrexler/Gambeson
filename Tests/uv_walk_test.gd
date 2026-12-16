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


# A straight shoulder fails a plain torso; an Olent one passes, since Olent's parent formal exempts it (Assets/parts/sprite_tags.json).
func test_tags_pick_rules() -> void:
	var dir := ProjectSettings.globalize_path("user://zz_tags_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var img := Image.create_empty(12, 10, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(2, 0, 8, 10), Color("#4a6737"))  # a flat top 8 px wide: 4 beside the neck
	var said := {}
	for tags in [[], ["olent"]]:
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
	ok("shoulder line" in said[0], "a plain torso with a flat shoulder fails: %s" % said[0].right(200))
	ok("shoulder line" not in said[1] and "0 errors" in said[1], "an Olent torso (formal by inheritance) passes: %s" % said[1].right(200))
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)
