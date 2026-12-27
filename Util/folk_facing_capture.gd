extends SceneTree

# Frames for the facing samples (docs/folk/facing.md), rendered from the live part tree:
#   godot --headless --path . -s Util/folk_facing_capture.gd -- <dir>
# then python3 Util/folk_facing_samples.py <dir> (facing-sweep.gif, facing-strip.png, look-around.gif, hair-dangle.gif at 8x).
# Writes <dir>/strip__<head>__<facing>__<hair|bald>.png, sweep__<head>__NNN.png, look__<emote>__NNN.png, dangle__<head>__NNN.png.

const RT := "res://Assets/uv/folk/runtime/%s.json"
const ELF := {"title": "elf with pointy ears ??", "rig": "folk", "style": "nimble", "species": "elf", "body": "medium",
	"textures": ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/pants-trousers-ai.png", "Assets/uv/pieces/folk/boots-low-ai.png",
		"Assets/uv/pieces/folk/belt-ai.png"],
	"head": "Assets/uv/parts/folk/smooth-face-ai.png", "eyes": "open", "ears": {"type": "pointy", "length": 2},
	"hair_spec": {"style": "long", "ramp": "#e8e0b0", "seed": 3}, "ramps": {"skin": "#f0d0b0", "eye": "#3a8a3a", "hair": "#e8e0b0", "pants": "slate", "boots": "brown"}}
const FAIRY := {"title": "fairy with long ears ??", "rig": "folk", "style": "nimble", "species": "fairy", "body": "medium",
	"textures": ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/pants-trousers-ai.png", "Assets/uv/pieces/folk/boots-low-ai.png"],
	"head": "Assets/uv/parts/folk/smooth-face-ai.png", "eyes": "open", "ears": {"type": "long", "length": 4},
	"hair_spec": {"style": "straight", "ramp": "#c070c0", "seed": 8}, "ramps": {"skin": "#f4dcc8", "eye": "#8040c0", "hair": "#c070c0", "pants": "slate", "boots": "brown"}}


static func figure(n: String) -> Dictionary:
	match n:
		"elf": return ELF.duplicate(true)
		"fairy": return FAIRY.duplicate(true)
		"knight": return UvFigure.json(RT % "u-paladin-ai").merged({"helmet": "Assets/uv/parts/humanoid/kettle-helm-ai.png"}, true)
		"curly": return UvFigure.json(RT % "u-fighter-curly-ai")
		"villager": return UvFigure.json(RT % "u-faces-villager-ai")
		"orc": return UvFigure.json(RT % "u-orc-tiara-ai")
	return UvFigure.json(RT % n)


static var _trees := {}


static func posed(fig: Dictionary, change: Dictionary, anim := "idle", key := 0) -> Image:
	var sig := JSON.stringify(fig)
	if not _trees.has(sig):
		var nt := FolkTree.new()
		nt.build(fig)
		_trees[sig] = nt
	var t: FolkTree = _trees[sig]
	var K := FolkTreePose.table_keys(fig, anim)
	var f: Array = K["keys"][clampi(key, 0, (K["keys"] as Array).size() - 1)]
	var p := UvFolk.pose_plus(f[0], change)
	t.pose(p, f[1])
	return t.render()


func _initialize() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/folk-facing"
	DirAccess.make_dir_recursive_absolute(dir)
	var heads := ["villager", "elf", "knight", "curly", "fairy", "orc"]
	for h: String in heads:  # each facing, with and without hair
		var fig := figure(h)
		var bald := fig.duplicate(true)
		bald.erase("hair_spec")
		bald.erase("hair")
		bald.erase("helmet")
		for f in range(-4, 5):
			posed(fig, {"facing": f, "gaze": null}).save_png("%s/strip__%s__%d__hair.png" % [dir, h, f + 4])
			posed(bald, {"facing": f}).save_png("%s/strip__%s__%d__bald.png" % [dir, h, f + 4])
		FolkTree.forget()
	for h: String in ["villager", "elf", "knight", "curly"]:  # a sweep left profile -> right profile -> back, two drawings a facing
		var fig := figure(h)
		var n := 0
		var seq: Array = []
		for f in range(-4, 5):
			seq.append(f)
		for f in range(3, -4, -1):
			seq.append(f)
		for f: int in seq:
			var img := posed(fig, {"facing": f})
			for r in 2:
				img.save_png("%s/sweep__%s__%03d.png" % [dir, h, n])
				n += 1
		FolkTree.forget()
	for em: String in ["look_calm", "look_ordinary", "look_frantic"]:  # the look-around emotes, played on the tree at 12 fps
		var fig := figure("villager")
		var E: Dictionary = UvFolk.effect(em)
		var steps: Array = E.get("steps", [])
		var fps := float(E.get("fps", 4))
		var n := 0
		var total := 36
		for i in total:
			var tt := float(i) / 12.0
			var si := int(tt * fps) % steps.size()
			posed(fig, steps[si]).save_png("%s/look__%s__%03d.png" % [dir, em, n])
			n += 1
		FolkTree.forget()
	for h: String in ["curly", "elf"]:  # hair dangling through a run
		var fig := figure(h)
		var t := FolkTree.new()
		t.build(fig)
		var frames := FolkTreePose.timeline(fig, "run", 12)
		for i in frames.size():
			t.pose(frames[i])
			t.render().save_png("%s/dangle__%s__%03d.png" % [dir, h, i])
		t.free()
		FolkTree.forget()
	for k: String in _trees:
		(_trees[k] as FolkTree).free()
	quit()
