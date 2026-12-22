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
		ok(res.get_pixel(0, 0) == violet[0] and res.get_pixel(1, 0) == violet[1] and res.get_pixel(2, 0) == violet[2], "cloth tones keep their order in the new ramp")
		ok(res.get_pixel(0, 1) == Color.BLACK, "an eye pixel is left alone")
	var kept := Image.load_from_file(dir + "/probe-void-ai.png")
	ok(kept != null and kept.get_pixel(3, 0) == skin[0] and kept.get_pixel(5, 0) == skin[2], "skin survives a style that names no skin ramp")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)


# Dye (section 11): any colour makes a 4-tone ramp, dark to light, each step dV .04 to .10, the whole within .25, and never pure black.
func test_dye_keeps_tone_steps() -> void:
	for hex in ["#ff0000", "#3a7bd5", "#000000", "#ffffff", "#808080", "#28c85a", "#1a0f2e"]:
		var r := PartOps.dye_ramp(Color(hex))
		var vs: Array[float] = []
		for c in r:
			vs.append(maxi(c.r8, maxi(c.g8, c.b8)) / 255.0)
		var steps := r.size() == 4
		for i in vs.size() - 1:
			steps = steps and vs[i + 1] - vs[i] >= 0.04 - 1e-9 and vs[i + 1] - vs[i] <= 0.10 + 1e-9
		ok(steps and vs[-1] - vs[0] <= 0.25 + 1e-9 and vs[0] > 8 / 255.0, "dye %s: 4 tones, dark to light, steps .04 to .10 (%s)" % [hex, vs])
