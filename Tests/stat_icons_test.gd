extends Test

# Stat icons (StatIcons.gd, w66): a glyph with modifiers composes the same in the game as in `icon.py stat` (sheets and
# the game agree pixel for pixel), at every size, a stat's alias and alternates included.

func test_compose_matches_python() -> void:
	var dir := ProjectSettings.globalize_path("user://zz_stat_icons_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var cases := [[&"hp", [&"plus"], 16], [&"health", [&"regen"], 32], [&"strength", [&"down"], 8], [&"mana", [&"plus", &"down"], 16], [&"wisdom-eye", [&"decay"], 8]]
	for c: Array in cases:
		var out := []
		var f := "%s/%s-%d.png" % [dir, c[0], c[2]]
		var args := [ProjectSettings.globalize_path("res://Util/icon.py"), "stat", String(c[0]), "--size", str(c[2]), "--out", f]
		for m: StringName in c[1]:
			args.append_array(["--mod", String(m)])
		var code := OS.execute("python3", args, out, true)
		if code == -1 or code == 127:
			print("stat_icons_test: no python3, skipped")
			return
		ok(code == 0, "icon.py stat runs: %s" % "".join(out))
		var want := Image.load_from_file(f)
		var got := StatIcons.icon(c[0], c[1], c[2])
		ok(want != null and got != null, "%s: both compose" % [c])
		if want == null or got == null:
			continue
		want.convert(Image.FORMAT_RGBA8)
		var img := got.get_image()
		var diff := 0
		for y in c[2]:
			for x in c[2]:
				var a := want.get_pixel(x, y)
				if a.a == 0.0:
					a = Color(0, 0, 0, 0)
				diff += int(a != img.get_pixel(x, y))
		ok(img.get_size() == Vector2i(c[2], c[2]) and diff == 0, "%s: pixel-equal (%d differ)" % [c, diff])
	ok(StatIcons.icon(&"strength", [&"plus"], 16) == StatIcons.icon(&"strength", [&"plus"], 16), "a composed icon is cached")
	ok(StatIcons.icon(&"nonsense") == null, "an unknown stat has no icon")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	DirAccess.remove_absolute(dir)
