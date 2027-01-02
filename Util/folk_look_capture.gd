extends SceneTree

# Look-direction samples (docs/folk/facing.md, docs/folk/combat.md "Look samples"; Jackson, 2026-12-28: "samples for unit looking left,
# center, right, up, down"): several heads drawn on the live tree looking each way (facing for left and right, the gaze and the head's roll
# and tilt for up and down), then python3 Util/folk_look_samples.py <dir> (r14-look.png, r14-look.gif in screenshots/tavern).
#   godot --headless --path . -s Util/folk_look_capture.gd -- <dir>
# Writes <dir>/look__<head>__<way>.png and <dir>/turn__<head>__NNN.png (the turn sequence: index.json lists the steps).

const FC := preload("res://Util/folk_facing_capture.gd")
const HEADS := ["villager", "elf", "knight", "curly", "orc"]
const WAYS := {"left": {"facing": -3}, "center": {"facing": 0}, "right": {"facing": 3},
	"up": {"facing": 0, "gaze": 4, "roll": 8, "tilt": 4}, "down": {"facing": 0, "gaze": 12, "roll": -8, "tilt": 12}}
# the turn: center, round to the left, back across to the right, home, up, home, down, home (a way's name holds it)
const TURN := [["center", 3], [{"facing": -1}, 1], [{"facing": -2}, 1], ["left", 4], [{"facing": -2}, 1], [{"facing": -1}, 1], ["center", 1],
	[{"facing": 1}, 1], [{"facing": 2}, 1], ["right", 4], [{"facing": 2}, 1], [{"facing": 1}, 1], ["center", 3],
	[{"facing": 0, "gaze": 4, "tilt": 4}, 1], ["up", 4], [{"facing": 0, "gaze": 4, "tilt": 4}, 1], ["center", 3],
	[{"facing": 0, "gaze": 12, "tilt": 12}, 1], ["down", 4], [{"facing": 0, "gaze": 12, "tilt": 12}, 1]]


func _initialize() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/folk-look"
	DirAccess.make_dir_recursive_absolute(dir)
	var steps: Array = []
	for st: Array in TURN:
		steps.append([st[0] if st[0] is String else JSON.stringify(st[0]), st[1]])
	for h: String in HEADS:
		var fig: Dictionary = FC.figure(h)
		fig.erase("weapon")  # empty hands, so nothing held up hides a face (the orc's orb)
		fig.erase("offhand")
		for w: String in WAYS:
			FC.posed(fig, WAYS[w]).save_png("%s/look__%s__%s.png" % [dir, h, w])
		var n := 0
		for st: Array in TURN:
			var ch: Dictionary = WAYS[st[0]] if st[0] is String else st[0]
			FC.posed(fig, ch).save_png("%s/turn__%s__%03d.png" % [dir, h, n])
			n += 1
		FolkTree.forget()
	var f := FileAccess.open(dir + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"heads": HEADS, "ways": WAYS.keys(), "turn": steps}))
	f.close()
	quit()
