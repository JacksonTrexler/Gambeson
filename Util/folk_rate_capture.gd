extends SceneTree

# The live tree's draw rate, as drawings (docs/folk/runtime.md, "Draw rate"): each animation of a figure played by FolkTree.play at a rate
# (a number, or auto), every drawing's cell image and its length of time, for Util/folk_rate_gif.py to time a GIF by:
#   godot --headless --path . -s Util/folk_rate_capture.gd -- out=/tmp/rate fig=res://Assets/uv/folk/figures/t0-tavern-ai.json anims=walk,attack rates=24,10,auto


func _initialize() -> void:
	var out := "/tmp/rate"
	var fig_path := "res://Assets/uv/folk/figures/t0-tavern-ai.json"
	var anims: Array = ["walk", "attack"]
	var rates: Array = ["24", "10", "auto"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("fig="):
			fig_path = a.substr(4)
		elif a.begins_with("anims="):
			anims = Array(a.substr(6).split(","))
		elif a.begins_with("rates="):
			rates = Array(a.substr(6).split(","))
	DirAccess.make_dir_recursive_absolute(out)
	var fig := UvFigure.json(fig_path)
	var t := FolkTree.new()
	t.build(fig)
	var index := {}
	for an: String in anims:
		var K := FolkTreePose.table_keys(fig, an)
		for rs: String in rates:
			var r := FolkRate.auto(fig, K) if rs == "auto" else float(rs)
			t.play(an, r)
			var S := FolkTreePose.table_schedule(fig, K, r)
			var files: Array = []
			for i in t.frame_count():
				t._i = i
				t._pose_frame(t._frames[i])
				var f := "%s/%s-%s-%02d.png" % [out, an, rs, i]
				t.render().save_png(f)
				files.append([f, float(t.durs[i]), int(S[i]["step"]) == 0])
			index["%s-%s" % [an, rs]] = {"rate": r, "keys": (K["keys"] as Array).size(), "key_fps": K["fps"], "frames": files}
			print("%s at %s: %d a second, %d keys at %d a second, %d drawings" % [an, rs, roundi(r), (K["keys"] as Array).size(), roundi(float(K["fps"])), files.size()])
	t.free()
	var f := FileAccess.open(out + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, " "))
	f.close()
	quit()
