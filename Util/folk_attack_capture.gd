extends SceneTree

# The attack phases and their combos as drawings (docs/folk/combat.md "Attack phases"): each figure plays a sequence of animations on one
# live tree (FolkTree.play at each animation's draw rate), every drawing's cell with its smear (render_fx) and its length of time, for
# Util/folk_attack_gif.py:
#   godot --headless --path . -s Util/folk_attack_capture.gd -- out=/tmp/atk seq=attacking,attacking.combo,attacking.again,idle \
#       figs=res://Assets/uv/folk/runtime/u-fighter-curly-ai.json,... [rate=n] [old_rate]


func _initialize() -> void:
	var out := "/tmp/atk"
	var seq: Array = ["attacking", "attacking.combo", "attacking.again", "idle"]
	var figs: Array = ["res://Assets/uv/folk/runtime/u-fighter-curly-ai.json"]
	var rate := -1.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("seq="):
			seq = Array(a.substr(4).split(","))
		elif a.begins_with("figs="):
			figs = Array(a.substr(5).split(","))
		elif a.begins_with("rate="):
			rate = float(a.substr(5))
		elif a == "old_rate":  # the draw rate as it was before 2026-12-28: 10 a second, auto within 6..24
			ProjectSettings.set_setting(FolkRate.SETTING, 10)
			(UvFolk.R()["draw_rate"] as Dictionary)["auto"] = {"min": 6, "max": 24}
	DirAccess.make_dir_recursive_absolute(out)
	var index := {}
	for fp: String in figs:
		var fig := UvFigure.json(fp)
		fig["held"] = String(FolkSmooth.held_of(fig))
		var t := FolkTree.new()
		t.build(fig)
		var nm := fp.get_file().get_basename()
		var files: Array = []
		for an: String in seq:
			t.play(an, rate)
			for i in t.frame_count():
				t._i = i
				t._pose_frame(t._frames[i])
				var f := "%s/%s-%03d.png" % [out, nm, files.size()]
				t.render_fx().save_png(f)
				var sub: Dictionary = t._frames[i][1]
				files.append([f, float(t.durs[i]), an, String(sub.get("phase", "")), not t.smear_px.is_empty()])
		index[nm] = files
		print("%s: %d drawings" % [nm, files.size()])
		t.free()
	var f := FileAccess.open(out + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, " "))
	f.close()
	quit()
