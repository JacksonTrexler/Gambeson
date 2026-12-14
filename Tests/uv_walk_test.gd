extends Test

# The UV-mapped walk (docs/sprite-components.md section 10): Godot dresses every figure spec pixel for pixel as Util/uv.py, the reference
# composer, does (base lookup, textures stacked, ramps, head, eyes, hair or helmet and weapon on the per-frame anchors).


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
