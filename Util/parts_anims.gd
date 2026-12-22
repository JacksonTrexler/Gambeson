extends SceneTree

# godot --headless --path . -s Util/parts_anims.gd -- <doll.tres> <out dir> [anim ...]: each animation of a prefab figure as 1x frame PNGs
# (<anim>-<i>.png) plus index.json (fps, loop, frame count, pixels spilled past the cell). Util/parts.py anims makes the sheet and GIFs.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var doll := load(args[0]) as PrefabDoll
	if not doll:
		push_error("not a PrefabDoll: " + args[0])
		quit(1)
		return
	var dir: String = args[1]
	DirAccess.make_dir_recursive_absolute(dir)
	var names: Array = args.slice(2)
	if names.is_empty():
		names = doll.shown_animations()
	var index := []
	var cache := {}
	for n: String in names:
		var a := PartData.animation(n)
		var spill := 0
		var frames: Array = a.get("frames", [])
		for i in frames.size():
			var stats := {}
			doll.frame_image(frames[i], cache, stats).save_png(dir.path_join("%s-%d.png" % [n, i]))
			spill += int(stats.get("spill", 0))
		index.append({"name": n, "fps": a.get("fps", 5), "loop": a.get("loop", true), "frames": frames.size(), "spill": spill})
	var f := FileAccess.open(dir.path_join("index.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(index, " "))
	f.close()
	print("anims: ", JSON.stringify(index))
	quit()
