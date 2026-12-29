extends SceneTree

# Renders figures' animations at the live tree's drawings, before (fixed order, FolkDepth.enabled off, the other r16 rules off) and after,
# as 1x PNG cells for Util/folk_depth_gif.py (docs/folk/tree.md "Draw order by depth"):
#   godot --headless --path . -s Util/folk_depth_capture.gd -- out=/tmp/depth job=<figure>:<anim>[:key=value,...] [job=...] [mode=both|after|before]
# A job's extras are merged into the figure (hair_spec.braid_side=far ...: dotted keys go into that dictionary).


func _initialize() -> void:
	var out := "/tmp/folk_depth"
	var jobs: Array = []
	var mode := "both"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("job="):
			jobs.append(a.substr(4))
		elif a.begins_with("mode="):
			mode = a.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	var index := []
	for j: String in jobs:
		var parts := j.split(":")
		var name := parts[0]
		var an := parts[1]
		var path := "res://Assets/uv/folk/runtime/%s.json" % name
		if not FileAccess.file_exists(path):
			path = "res://Assets/uv/folk/figures/%s.json" % name
		var fig := UvFigure.json(path)
		var tag := name + "_" + an
		for x in range(2, parts.size()):
			var kv := parts[x].split("=")
			var keys := kv[0].split(".")
			var raw := String(kv[1])
			var v: Variant = JSON.parse_string(raw) if raw.is_valid_float() or raw in ["true", "false"] or raw.begins_with("{") or raw.begins_with("[") else raw
			if keys.size() == 2:
				var d: Dictionary = (fig.get(keys[0], {}) as Dictionary).duplicate(true) if fig.get(keys[0]) is Dictionary else {}
				d[keys[1]] = v
				fig[keys[0]] = d
			else:
				fig[keys[0]] = v
			tag += "_" + kv[1]
		for m: String in (["before", "after"] if mode == "both" else [mode]):
			FolkDepth.enabled = m == "after"
			FolkHold.clear_face = m == "after"
			FolkHold.staff_beside = m == "after"
			FolkHold._plans.clear()
			FolkTree.forget()
			FolkTreePose.forget()
			var t := FolkTree.new()
			t.build(fig)
			var K := FolkTreePose.table_keys(fig, an)
			var S := FolkTreePose.table_schedule(fig, K, t.draw_rate(an))
			var i := 0
			for e: Dictionary in S:
				t.pose(e["pose"], e["sub"])
				t.render().save_png(out.path_join("%s_%s_%02d.png" % [tag, m, i]))
				i += 1
			index.append({"tag": tag, "mode": m, "n": i, "durs": S.map(func(e: Dictionary) -> float: return float(e["dur"]))})
			t.free()
	FolkDepth.enabled = true
	var f := FileAccess.open(out.path_join("index.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(index))
	f.close()
	quit()
