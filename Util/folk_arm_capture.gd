extends SceneTree

# Arms samples (docs/folk/magic.md "Arms"): figures played on the live tree at their own draw rate, every drawing's cell image and its
# length of time, for Util/folk_hold_gif.py to lay side by side in time (as Util/folk_hold_capture.gd); arms=off draws them as before
# FolkArms (no purposeful keys, no ability table):
#   godot --headless --path . -s Util/folk_arm_capture.gd -- jobs=Util/folk_arm_jobs.json out=/tmp/arms [arms=off] [holds=off]
# jobs.json: {"<sample>": [{"fig": "res://...json", "set": {figure keys over it}, "anims": ["idle", "walk"], "label": "flame"}, ...]}


func _initialize() -> void:
	var out := "/tmp/hold"
	var jobs_path := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("jobs="):
			jobs_path = a.substr(5)
		elif a == "arms=off":
			UvFolk.R().erase("arms")
			UvFolk.R().erase("ability")
		elif a == "holds=off":
			UvFolk.R().erase("holds")
	var jobs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(jobs_path))
	var index := {}
	for sample: String in jobs:
		var panels: Array = []
		var pi := 0
		for J: Dictionary in jobs[sample]:
			var fig := UvFigure.json(String(J["fig"]))
			var over: Dictionary = J.get("set", {})
			for k: String in over:
				if over[k] == null:
					fig.erase(k)
				else:
					fig[k] = over[k]
			var t := FolkTree.new()
			t.build(fig)
			var files: Array = []
			for an: String in J["anims"]:
				var reps := 1
				var nm := an
				if an.contains("*"):
					nm = an.get_slice("*", 0)
					reps = int(an.get_slice("*", 1))
				t.play(nm)
				for _r in reps:
					for i in t.frame_count():
						t._i = i
						t._pose_frame(t._frames[i])
						var f := "%s/%s-%d-%s-%02d.png" % [out, sample, pi, nm, i]
						DirAccess.make_dir_recursive_absolute(out)
						t.render().save_png(f)
						files.append([f, float(t.durs[i]), nm])
			t.free()
			panels.append({"label": J.get("label", ""), "frames": files})
			pi += 1
		index[sample] = panels
	var f := FileAccess.open(out + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, " "))
	f.close()
	quit()
