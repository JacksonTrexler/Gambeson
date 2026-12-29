extends SceneTree

# Glance samples (docs/folk/facing.md "Glances"; Jackson, 2026-12-29: "eye changes should be more subtle (use shading / light shadow /
# make existing eye pixels more transparent if not looking in a direction, distance between should stay the same while looking for
# slight right, center, slight left"): several heads and eye shapes on the live tree looking slight left, centre, slight right, up and
# down (and a 3/4 head glancing back and forward), plus the look-around emotes; then python3 Util/folk_gaze_samples.py.
#   godot --headless --path . -s Util/folk_gaze_capture.gd -- <dir>
# Writes <dir>/way__<head>__<way>.png, <dir>/emote__<emote>__NNN.png and <dir>/index.json.

const FC := preload("res://Util/folk_facing_capture.gd")
const V := "res://Assets/uv/folk/runtime/u-faces-villager-ai.json"
const HEADS := ["villager", "dot", "almond", "sharp", "elf", "knight", "drawn", "drawn elf"]
const WAYS := [["slight left", {"facing": -1, "gaze": null}], ["centre", {"facing": 0, "gaze": null}],
	["slight right", {"facing": 1, "gaze": null}], ["up", {"facing": 0, "gaze": 4}], ["down", {"facing": 0, "gaze": 12}],
	["3/4 back", {"facing": 2, "gaze": 8}], ["3/4", {"facing": 2, "gaze": null}], ["3/4 forward", {"facing": 2, "gaze": 0}]]
const EMOTES := ["look_calm", "look_ordinary", "look_frantic"]


static func figure(h: String) -> Dictionary:
	var fig: Dictionary
	match h:
		"dot", "almond", "sharp":
			fig = UvFigure.json(V)
			fig["face"] = {"eyes": h}
		"drawn":  # a drawn head (not the kit's): FolkFacing.eyes
			fig = UvFigure.json("res://Assets/uv/folk/figures/i-martial-ai.json")
		"drawn elf":
			fig = UvFigure.json("res://Assets/uv/folk/figures/l-twohand-bastard-ai.json")
		_:
			fig = FC.figure(h)
	fig.erase("weapon")
	fig.erase("offhand")
	return fig


func _initialize() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/folk-gaze"
	DirAccess.make_dir_recursive_absolute(dir)
	var ways: Array = []
	for w: Array in WAYS:
		ways.append(w[0])
	for h: String in HEADS:
		var fig := figure(h)
		for i in WAYS.size():
			FC.posed(fig, WAYS[i][1]).save_png("%s/way__%s__%d.png" % [dir, h, i])
		FolkTree.forget()
	var counts := {}
	for em: String in EMOTES:
		var E: Dictionary = UvFolk.effect(em)
		var steps: Array = E.get("steps", [])
		var n := 0
		for h: String in ["villager", "elf", "almond"]:
			var fig := figure(h)
			for si in steps.size():
				FC.posed(fig, steps[si]).save_png("%s/emote__%s__%s__%03d.png" % [dir, em, h, si])
			FolkTree.forget()
		counts[em] = [steps.size(), float(E.get("fps", 4))]
	var f := FileAccess.open(dir + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"heads": HEADS, "ways": ways, "emotes": counts, "emote_heads": ["villager", "elf", "almond"]}))
	f.close()
	for k: String in FC._trees:
		(FC._trees[k] as FolkTree).free()
	quit()
