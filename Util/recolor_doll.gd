extends SceneTree

# godot --headless --path . -s Util/recolor_doll.gd -- <doll.tres> <out dir> <style,style...>: the doll's idle frame as it is and in each style of
# Assets/parts/styles.json, as <doll>-<style>-ai.png (Util/recolor.py doll).

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var doll := load(args[0]) as PrefabDoll
	if not doll:
		push_error("not a PrefabDoll: " + args[0])
		quit(1)
		return
	var base: String = args[0].get_file().get_basename()
	var styles: Dictionary = PartData.table("styles").get("styles", {})
	var names: PackedStringArray = ["original"] + Array(args[2].split(",", false))
	for s in names:
		var d: PrefabDoll = doll.duplicate()
		d.ramps = {}
		if s != "original":
			if not styles.has(s):
				push_error("no style " + s)
				quit(1)
				return
			d.ramps = (styles[s] as Dictionary).duplicate()
		d.frame_image({}).save_png("%s/%s-%s-ai.png" % [args[1], base, s])
	quit()
