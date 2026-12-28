extends SceneTree

# Frames for the face kit's samples (docs/folk/face.md "The face kit"), rendered from the live part tree:
#   godot --headless --path . -s Util/folk_face_kit_capture.gd -- <dir>
# then python3 Util/folk_face_kit_samples.py <dir> (face-anchors.png, face-options.png, face-sweep2.gif, jewelry.gif at 8x in
# screenshots/tavern). Writes <dir>/anchors__<f>.png + anchors.json, opt__<group>__<name>.png + options.json, sweep__<head>__NNN.png,
# jewel__<anim>__NNN.png.

const V := "res://Assets/uv/folk/runtime/u-faces-villager-ai.json"
const BODY := ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/pants-trousers-ai.png", "Assets/uv/pieces/folk/boots-low-ai.png",
	"Assets/uv/pieces/folk/belt-ai.png"]


static func villager(face := {}, bald := false) -> Dictionary:
	var f := UvFigure.json(V)
	f.erase("weapon")
	if bald:
		f.erase("hair_spec")
	if not face.is_empty():
		f["face"] = face
	return f


static func elf(face := {}) -> Dictionary:
	return {"title": "elf with jewelry ??", "rig": "folk", "style": "nimble", "species": "elf", "body": "medium", "textures": BODY.duplicate(),
		"head": "Assets/uv/parts/folk/smooth-face-ai.png", "eyes": "open", "ears": {"type": "pointy", "length": 2},
		"hair_spec": {"style": "long", "ramp": "#e8e0b0", "seed": 3}, "face": face,
		"ramps": {"skin": "#f0d0b0", "eye": "#3a8a3a", "hair": "#e8e0b0", "pants": "slate", "boots": "brown"}}


static func dark(face := {}) -> Dictionary:
	return {"title": "dark-skinned villager ??", "rig": "folk", "style": "steady", "species": "human", "body": "medium", "textures": BODY.duplicate(),
		"head": "Assets/uv/parts/folk/smooth-face-ai.png", "eyes": "open", "hair_spec": {"style": "curly", "ramp": "#2a1a12", "seed": 5},
		"face": face, "ramps": {"skin": "#7a4a30", "eye": "black", "hair": "#2a1a12", "pants": "slate", "boots": "brown"}}


static var _trees := {}


static func tree_of(fig: Dictionary) -> FolkTree:
	var sig := JSON.stringify(fig)
	if not _trees.has(sig):
		var nt := FolkTree.new()
		nt.build(fig)
		_trees[sig] = nt
	return _trees[sig]


static func posed(fig: Dictionary, change: Dictionary, anim := "idle", key := 0) -> Image:
	var t := tree_of(fig)
	var K := FolkTreePose.table_keys(fig, anim)
	var f: Array = K["keys"][clampi(key, 0, (K["keys"] as Array).size() - 1)]
	t.pose(UvFolk.pose_plus(f[0], change), f[1])
	return t.render()


func _initialize() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/folk-face-kit"
	DirAccess.make_dir_recursive_absolute(dir)
	# 1. one head, its anchors per facing
	var fig := villager({"accessories": [], "brows": "soft"}, true)
	var marks := {}
	for f in range(-4, 5):
		posed(fig, {"facing": f, "gaze": null}).save_png("%s/anchors__%d.png" % [dir, f + 4])
		var t := tree_of(fig)
		var h: Vector2i = t.current["joints"]["head"]
		var Vw := FolkFaceKit.view(t.fig, t.ctx, absi(f), f < 0)
		var K: Dictionary = Vw["kit"]
		var at: Vector2i = h + (t.ctx["head_at"] as Vector2i)
		var m: int = K["m"]
		var pts: Array = []
		var put := func(kind: String, col: int, row: int) -> void:
			var p := at + Vector2i(m + col, row)
			if f < 0:
				p.x = 2 * h.x - p.x
			pts.append([kind, p.x, p.y])
		for side: String in ["eye_near", "eye_far"]:
			var e: Dictionary = K[side]
			if e["shown"]:
				for c: int in e["cols"]:
					put.call("eye", c, int(K["ey"]))
		put.call("nose", (K["nose"] as Vector2i).x, (K["nose"] as Vector2i).y)
		put.call("mouth", (K["mouth"] as Vector2i).x, (K["mouth"] as Vector2i).y)
		for c: Variant in K["cheeks"]:
			if c != null:
				put.call("cheek", (c as Vector2i).x, (c as Vector2i).y)
		var ears := FolkFacing.ears(t.fig, Vw, absi(f))
		for lb: Vector2i in FolkFaceKit.lobes(ears, m):
			put.call("lobe", lb.x - m, lb.y)
		marks[str(f + 4)] = pts
	_save_json("%s/anchors.json" % dir, marks)
	# 2. the options, a head each at the slight facing
	var groups := {}
	var add := func(group: String, name: String, f2: Dictionary, facing := 1) -> void:
		posed(f2, {"facing": facing, "gaze": null}).save_png("%s/opt__%s__%s.png" % [dir, group, name])
		if not groups.has(group):
			groups[group] = []
		groups[group].append(name)
	for s: String in FolkFaceKit.names("shapes"):
		add.call("shape", s, villager({"shape": s}, true), 0)
	for e: String in FolkFaceKit.names("eyes"):
		add.call("eyes", e, villager({"eyes": e}))
	for d in range(-2, 3):
		add.call("eye_distance", "%d turned" % d, villager({"eye_distance": d}), 2)
	for d in range(-2, 3):
		add.call("eye_distance_dot", "%d dot front" % d, villager({"eye_distance": d, "eyes": "dot"}), 0)
	for b: String in FolkFaceKit.names("brows"):
		add.call("brows", b, villager({"brows": b}, true))
	for n: String in UvFolkFace.noses():
		add.call("nose", n, villager({"nose": n}, true), 2)
	for mo: String in UvFolkFace.mouth_kinds():
		add.call("mouth", mo, villager({"mouth": mo}, true), 1)
	for et: String in FolkFacing.ear_types():
		var vf := villager({}, true)
		vf["ears"] = {"type": et}
		add.call("ears", et, vf, 0)
	for a: String in FolkFaceKit.names("accessories"):
		add.call("accessory", a, villager({"accessories": [a], "brows": "none"}, true), 1)
	add.call("jewelry", "earrings-gold", villager({"jewelry": {"earrings": {"metal": "gold"}}}, true), 0)
	add.call("jewelry", "earrings-silver-long", villager({"jewelry": {"earrings": {"metal": "silver", "length": 2, "gem": "sapphire"}}}, true), 1)
	add.call("jewelry", "necklace-silver", villager({"jewelry": {"necklace": {"metal": "silver"}}}, true), 1)
	add.call("jewelry", "necklace-gold-plain", villager({"jewelry": {"necklace": {"metal": "gold", "pendant": "plain", "length": 2}}}, true), 1)
	_save_json("%s/options.json" % dir, groups)
	# 3. several heads sweeping their facings: right profile round to the left and back
	var heads := {"villager": villager({"eyes": "round"}), "elf": elf({"eyes": "almond", "jewelry": {"earrings": {"metal": "gold"}}}),
		"square": villager({"shape": "square", "eyes": "sharp", "brows": "stern", "accessories": ["scar"]}),
		"dark": dark({"shape": "round", "eyes": "wide", "accessories": ["glasses"], "jewelry": {"necklace": {"metal": "gold"}}})}
	var seq: Array = [2, 2, 3, 4, 4, 3, 2, 1, 0, 0, -1, -2, -3, -4, -4, -3, -2, -1, 0, 1]
	var hn: Array = heads.keys()
	hn.sort()
	for n: String in hn:
		for i in seq.size():
			posed(heads[n], {"facing": seq[i], "gaze": null}).save_png("%s/sweep__%s__%03d.png" % [dir, n, i])
	# 4. jewelry on a walk and a run
	var jf := elf({"eyes": "almond", "jewelry": {"earrings": {"metal": "gold", "length": 2}, "necklace": {"metal": "silver", "length": 3}}})
	var t2 := tree_of(jf)
	for an: String in ["walk", "run"]:
		var i := 0
		for p: Dictionary in FolkTreePose.timeline(jf, an, 10):
			t2.pose(p)
			t2.render().save_png("%s/jewel__%s__%03d.png" % [dir, an, i])
			i += 1
	print("face kit frames in ", dir)
	quit()


static func _save_json(path: String, v: Variant) -> void:
	var fh := FileAccess.open(path, FileAccess.WRITE)
	fh.store_string(JSON.stringify(v, " "))
	fh.close()
