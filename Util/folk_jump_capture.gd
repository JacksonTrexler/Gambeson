extends SceneTree

# The jump attack as drawings (docs/folk/combat.md "Jump attack"): each figure plays a sequence of animations on one live tree (FolkTree.play
# at each animation's draw rate), every drawing on a tall canvas (the cell with `top` rows above it and `side` columns each side, so a leap
# and a blade raised overhead aren't cut off) with its smear, and its length of time, for Util/folk_attack_gif.py:
#   godot --headless --path . -s Util/folk_jump_capture.gd -- out=/tmp/jmp seq=idle,jump_attack,idle figs=res://...,res://... [top=16] [side=8] [set=1:offhand=null]


func _initialize() -> void:
	var out := "/tmp/jmp"
	var seq: Array = ["jump_attack", "idle"]
	var figs: Array = ["res://Assets/uv/folk/runtime/u-fighter-curly-ai.json"]
	var top := 16
	var side := 8
	var rate := -1.0
	var edits := {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("seq="):
			seq = Array(a.substr(4).split(","))
		elif a.begins_with("figs="):
			figs = Array(a.substr(5).split(","))
		elif a.begins_with("top="):
			top = int(a.substr(4))
		elif a.begins_with("side="):
			side = int(a.substr(5))
		elif a.begins_with("rate="):
			rate = float(a.substr(5))
		elif a.begins_with("set="):  # set=<figure index>:key=json (a figure edit: a weapon, an off hand; null takes it away)
			var kv := a.substr(4).split(":", true, 1)
			var e := kv[1].split("=", true, 1)
			if not edits.has(kv[0]):
				edits[kv[0]] = {}
			edits[kv[0]][e[0]] = JSON.parse_string(e[1])
	DirAccess.make_dir_recursive_absolute(out)
	var cell := int(UvFolk.R()["cell"])
	var off := Vector2i(side, top)
	var index := {}
	var n := 0
	for fp: String in figs:
		var fig := UvFigure.json(fp)
		var nm := "%d-%s" % [n, fp.get_file().get_basename()]
		n += 1
		for k: String in edits.get(str(n - 1), {}):
			var v: Variant = edits[str(n - 1)][k]
			if v == null:
				fig.erase(k)
			else:
				fig[k] = v
		fig["held"] = String(FolkSmooth.held_of(fig))
		var t := FolkTree.new()
		t.build(fig)
		var files: Array = []
		for an: String in seq:
			t.play(an, rate)
			var sched := FolkTreePose.table_schedule(t.fig, t.table, t.fps)
			for i in t.frame_count():
				t._i = i
				t._pose_frame(t._frames[i])
				var img := Image.create_empty(cell + 2 * side, cell + top, false, Image.FORMAT_RGBA8)
				for L: Dictionary in t.current["layers"]:
					UvFigure.put(img, L["px"], FolkTreePose.nudge_of(String(L["node"]), t.nudges) + off)
				for k: Vector2i in t.smear_px:
					var q := k + off
					if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
						img.set_pixelv(q, img.get_pixelv(q).blend(t.smear_px[k]))
				var f := "%s/%s-%03d.png" % [out, nm, files.size()]
				img.save_png(f)
				var sub: Dictionary = t._frames[i][1]
				var pz: Dictionary = t._frames[i][0]
				files.append([f, float(t.durs[i]), an, String(sub.get("phase", "")), not t.smear_px.is_empty(), String(pz.get("stage", "")),
						int(sched[i].get("key", -1)) if i < sched.size() else -1, int(sched[i].get("step", 0)) if i < sched.size() else 0])
		index[nm] = files
		print("%s: %d drawings" % [nm, files.size()])
		t.free()
	var f := FileAccess.open(out + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, " "))
	f.close()
	quit()
