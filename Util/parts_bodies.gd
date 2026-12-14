extends SceneTree

# godot --headless --path . -s Util/parts_bodies.gd -- <doll.tres> <out dir>: the figure's idle frame on every body type of bodies.json,
# as <out dir>/<body>.png (Util/parts.py bodies).

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var doll := load(args[0]) as PrefabDoll
	if not doll:
		push_error("not a PrefabDoll: " + args[0])
		quit(1)
		return
	for b in PartData.bodies():
		var d: PrefabDoll = doll.duplicate()
		d.body = StringName(b)
		d.frame_image({}).save_png("%s/%s.png" % [args[1], b])
	quit()
