extends SceneTree

# godot --headless --path . -s Util/parts_preview.gd -- <doll.tres> <out.png> [scale]: every animation of a prefab figure on one sheet
# (Util/parts.py preview).

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var doll := load(args[0]) as PrefabDoll
	if not doll:
		push_error("not a PrefabDoll: " + args[0])
		quit(1)
		return
	doll.sheet(int(args[2]) if args.size() > 2 else 6).save_png(args[1])
	print("sheet: ", doll.signature())
	quit()
