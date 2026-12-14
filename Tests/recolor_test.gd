extends Test

# Util/recolor.py (the recolor skill): a whole sprite takes a style's ramps with each family's tone order kept (the darkest source tone
# goes to the darkest place, so the shading survives), and the source file is never written.

func test_recolor_keeps_tone_order() -> void:
	var dir := ProjectSettings.globalize_path("user://zz_recolor_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var cloth := [Color("#4a6737"), Color("#586c42"), Color("#5e6e46")]  # green cloth, 3 tones, dark to light
	var skin := [Color("#5d5041"), Color("#877768"), Color("#96846f")]
	var img := Image.create_empty(6, 2, false, Image.FORMAT_RGBA8)
	for i in 3:
		img.set_pixel(i, 0, cloth[i])
		img.set_pixel(i + 3, 0, skin[i])
	img.set_pixel(0, 1, Color.BLACK)  # an eye stays
	var src := dir + "/probe.png"
	img.save_png(src)
	var before := FileAccess.get_md5(src)
	var out := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://Util/recolor.py"), "sprite", src, "--style", "void", "--out", dir], out, true)
	if code == -1 or code == 127:
		print("recolor_test: no python3, skipped")
		return
	ok(code == 0, "recolor.py sprite runs: %s" % "".join(out))
	ok(FileAccess.get_md5(src) == before, "the source is untouched")
	var res := Image.load_from_file(dir + "/probe-void-ai.png")
	ok(res != null, "it writes <name>-<style>-ai.png")
	if res:
		var violet := PartData.ramp("cloth", "violet")
		var void_skin := PartData.ramp("skin", "void")
		ok(res.get_pixel(0, 0) == violet[0] and res.get_pixel(1, 0) == violet[1] and res.get_pixel(2, 0) == violet[2], "cloth tones keep their order in the new ramp")
		ok(res.get_pixel(3, 0) == void_skin[0] and res.get_pixel(5, 0) == void_skin[3] and res.get_pixel(4, 0).v > res.get_pixel(3, 0).v and res.get_pixel(4, 0).v < res.get_pixel(5, 0).v, "skin's 3 tones spread over the 4, dark to light")
		ok(res.get_pixel(0, 1) == Color.BLACK, "an eye pixel is left alone")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)
