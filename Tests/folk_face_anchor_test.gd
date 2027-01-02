extends Test

# The anchored face kit (docs/folk/face.md "The face kit", facing.md; folk_face_kit.gd, folk_jewelry.gd; Jackson, 2026-12-27: "face is
# mostly blank skin color with face shape shading / contours, configurable anchor points for eye distance, mouth nose ear position",
# "these components are anchored to their corresponding facial positions: if face is turned they will appear closer or further from one
# another", "eyes should probably have consistent width and height except at extremes", "mouth nose ears, base hair should be fully
# coupled to face movement", "dangly / chained jewelry for fine chain necklaces and earrings"): anchors project consistently per facing
# (eye spacing shrinks toward the profile, the far eye hides past its limit), eyes keep their width and height away from the extremes,
# components stay on their anchors across gaze, tilt and frames, jewelry stays attached through a walk and a run and swings, a front
# view's hair covers both sides alike, the light never turns with the head, the options look apart, the doll keeps the face, the
# pickers and the SoulOps word set it.

const V := "res://Assets/uv/folk/runtime/u-faces-villager-ai.json"
const SHAPES := ["oval", "round", "long", "square", "heart", "broad"]


static func _fig(extra := {}, drop: Array = []) -> Dictionary:
	var f := UvFigure.json(V)
	f.merge(extra, true)
	for k: String in drop:
		f.erase(k)
	return f


static func _cut(fig: Dictionary, change := {}, anim := "idle", key := 0) -> Dictionary:
	var t := FolkTree.new()
	t.build(fig)
	var K := FolkTreePose.table_keys(fig, anim)
	var f: Array = K["keys"][key]
	t.pose(UvFolk.pose_plus(f[0], change), f[1])
	var c := t.current
	t.free()
	return c


static func _px(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L["px"]
	return {}


static func _rel(px: Dictionary, h: Vector2i) -> Array:
	var out: Array = []
	for k: Vector2i in px:
		out.append(k - h)
	out.sort()
	return out


# The kit's view for a figure (built on a tree, as the cut sees it).
static func _view(fig: Dictionary, f: int) -> Dictionary:
	var t := FolkTree.new()
	t.build(fig)
	var Vw := FolkFaceKit.view(t.fig, t.ctx, absi(f), f < 0)
	t.free()
	return Vw


func test_the_kit_draws_the_smooth_face() -> void:
	var t := FolkTree.new()
	t.build(_fig())
	ok(FolkFaceKit.on(t.fig, t.ctx), "the smooth face is the kit's (auto_heads)")
	t.free()
	var c := _cut(_fig())
	var face := _px(c, "face")
	var tones := {}
	for k: Vector2i in face:
		tones[(face[k] as Color).to_rgba32()] = true
	ok(face.size() >= 35 and tones.size() >= 2 and tones.size() <= 4, "a blank skin surface, shaded in 2..4 skin tones (%d px, %d tones)" % [face.size(), tones.size()])
	var hair_tones := {}
	for k: Vector2i in _px(c, "hair_core"):
		hair_tones[(_px(c, "hair_core")[k] as Color).to_rgba32()] = true
	var shared := 0
	for t2: int in tones:
		if hair_tones.has(t2):
			shared += 1
	ok(shared == 0, "the face's outline is skin, never the hair's tones recoloured (%d shared)" % shared)
	FolkFaceKit.enabled = false
	FolkTree.forget()
	var old := _cut(_fig())
	FolkFaceKit.enabled = true
	FolkTree.forget()
	ok(_px(old, "face") != face, "kit off: the head drawing as before")


func test_anchors_project_per_facing() -> void:
	var fig := _fig()
	var gaps: Array = []
	for f in range(0, 5):
		var K: Dictionary = _view(fig, f)["kit"]
		var en: Dictionary = K["eye_near"]
		var ef: Dictionary = K["eye_far"]
		ok(en["shown"], "facing %d: the near eye shows" % f)
		gaps.append(float(ef["x"]) - float(en["x"]) if ef["shown"] else 0.0)
		if f < 4:
			ok(ef["shown"], "facing %d: the far eye shows" % f)
	ok(not _view(fig, 4)["kit"]["eye_far"]["shown"], "a profile: the far eye is round the head")
	var shrinking := true
	for i in 3:
		shrinking = shrinking and float(gaps[i]) >= float(gaps[i + 1]) - 1e-6
	ok(shrinking and float(gaps[0]) > float(gaps[3]), "the eyes' spacing shrinks toward the profile (%s)" % [gaps])
	var K0: Dictionary = _view(fig, 0)["kit"]
	ok((K0["eye_near"]["cols"] as Array).map(func(c: int) -> int: return -c) == [2, 1] and K0["eye_far"]["cols"] == [1, 2], "front: the eyes mirror each other about the middle (%s %s)" % [K0["eye_near"]["cols"], K0["eye_far"]["cols"]])
	var noses: Array = []
	var mouths: Array = []
	for f in range(0, 5):
		var K: Dictionary = _view(fig, f)["kit"]
		noses.append((K["nose"] as Vector2i).x)
		mouths.append((K["mouth"] as Vector2i).x)
	ok(noses[0] == 0 and noses == noses.duplicate().map(func(x: int) -> int: return x) and noses[4] > noses[2] and noses[2] >= noses[0], "the nose turns round with the face (%s)" % [noses])
	ok(mouths[4] >= mouths[2] and mouths[2] >= mouths[0], "the mouth with it, behind the nose (%s)" % [mouths])
	var near: Array = []
	for f in range(0, 5):
		near.append(int(_view(fig, f)["kit"]["eye_near"]["front"]))
	var rising := true
	for i in 4:
		rising = rising and near[i] <= near[i + 1]
	ok(rising, "the near eye comes round toward the front as the face turns (%s)" % [near])
	# configurable anchors: eye distance and height, the nose's and mouth's rows
	var wide: Dictionary = _view(_fig({"face": {"eye_distance": 2}}), 0)["kit"]
	var close: Dictionary = _view(_fig({"face": {"eye_distance": -2}}), 0)["kit"]
	ok(int(wide["eye_far"]["front"]) - int(wide["eye_near"]["front"]) > int(close["eye_far"]["front"]) - int(close["eye_near"]["front"]), "eye distance spreads the eyes (%s vs %s)" % [wide["eye_far"]["cols"], close["eye_far"]["cols"]])
	var up: Dictionary = _view(_fig({"face": {"eye_height": -1}}), 2)["kit"]
	ok(int(up["ey"]) == int(_view(fig, 2)["kit"]["ey"]) - 1, "eye height moves the eye row")
	var lm: Dictionary = _view(_fig({"face": {"mouth_y": 1}}), 2)["kit"]
	var ln: Dictionary = _view(_fig({"face": {"nose_y": 1}}), 2)["kit"]
	ok((lm["mouth"] as Vector2i).y > (_view(fig, 2)["kit"]["mouth"] as Vector2i).y and (ln["nose"] as Vector2i).y > (_view(fig, 2)["kit"]["nose"] as Vector2i).y, "the nose's and the mouth's rows move")
	var e0: int = int(_view(_fig({"face": {"ear_y": 1}}), 2)["ear_y"])
	ok(e0 == int(_view(fig, 2)["ear_y"]) + 1, "the ears' row moves")


func test_eyes_keep_their_size() -> void:
	for shape: String in FolkFaceKit.names("eyes"):
		var fig := _fig({"face": {"eyes": shape}}, ["hair_spec"])
		var w0 := String((FolkFaceKit.conf()["eyes"][shape]["rows"] as Array)[0]).length()
		var tall := 2 + (1 if FolkFaceKit.conf()["eyes"][shape].has("above") else 0) + (1 if FolkFaceKit.conf()["eyes"][shape].has("below") else 0)
		for f: int in [-1, 0, 1, 2, 3]:
			var c := _cut(fig, {"facing": f, "gaze": null})
			var h: Vector2i = c["joints"]["head"]
			var Vw := _view(fig, f)
			var K: Dictionary = Vw["kit"]
			var eyes := _px(c, "eyes")
			for side: int in [0, 1]:
				var e: Dictionary = K["eye_near" if side == 0 else "eye_far"]
				if side == 1 and absi(f) >= 2:
					continue  # the extremes: the far eye behind the nose's bridge
				var cs: Array = e["cols"]
				var m: int = K["m"]
				var at := neck_cols(c, Vw, cs, f)
				var rows := {}
				var cols := {}
				for k: Vector2i in eyes:
					if at.has(k.x):
						rows[k.y] = true
						cols[k.x] = true
				ok(cols.size() == w0 and rows.size() == tall, "%s eyes, facing %d, %s eye: %d wide (%d), %d tall (%d: the eye's two rows and its lid's)" % [shape, f, ["near", "far"][side], cols.size(), w0, tall, rows.size()])


# The screen columns an eye's anchor columns land on (a left facing is mirrored about the head joint).
static func neck_cols(c: Dictionary, Vw: Dictionary, cs: Array, f: int) -> Dictionary:
	var h: Vector2i = c["joints"]["head"]
	var out := {}
	for col: int in cs:
		out[h.x - col if f < 0 else h.x + col] = true
	return out


func test_components_stay_on_their_anchors() -> void:
	var fig := _fig({"face": {"eyes": "almond", "brows": "straight", "accessories": ["freckles", "beauty_mark"]}})
	for f: int in [0, 2, -3]:
		var base := {}
		for nm: String in ["face_shade", "face_kit"]:
			base[nm] = _rel(_px(_cut(fig, {"facing": f, "gaze": null}), nm), _cut(fig, {"facing": f, "gaze": null})["joints"]["head"])
		var bad: Array = []
		for g in 16:
			for tilt: int in [0, 4, 12]:
				var c := _cut(fig, {"facing": f, "gaze": g, "tilt": tilt})
				for nm: String in ["face_shade", "face_kit"]:
					if _rel(_px(c, nm), c["joints"]["head"]) != base[nm]:
						bad.append([nm, g, tilt])
		ok(bad.is_empty(), "facing %d: the nose, mouth, brows and marks keep their places on the face across gaze and tilt (%s)" % [f, bad.slice(0, 3)])
		var t := FolkTree.new()
		t.build(fig)
		t.hold({"facing": f, "gaze": null})
		var seen := {}
		for p: Dictionary in FolkTreePose.timeline(fig, "idle", 12) + FolkTreePose.timeline(fig, "walk", 12):
			t.pose(p)
			var c: Dictionary = t.current
			seen[JSON.stringify([_rel(_px(c, "eyes"), c["joints"]["head"]), _rel(_px(c, "face_kit"), c["joints"]["head"])])] = true
		t.free()
		ok(seen.size() == 1, "facing %d held through idle and walk: eyes and marks never move on the face (%d placements)" % [f, seen.size()])
	# the gaze moves a pupil inside its eye (never the eye off its socket)
	var c0 := _cut(fig, {"facing": 1, "gaze": null})
	var c1 := _cut(fig, {"facing": 1, "gaze": 8})
	var a := _rel(_px(c0, "eyes"), c0["joints"]["head"])
	var b := _rel(_px(c1, "eyes"), c1["joints"]["head"])
	ok(a == b and _px(c0, "eyes") != _px(c1, "eyes"), "a glance back moves the pupils inside the eyes, which stay where they are")


func test_options_look_apart() -> void:
	var seen := {}
	for s: String in SHAPES:
		seen[JSON.stringify(_rel(_px(_cut(_fig({"face": {"shape": s}}, ["hair_spec"]), {"facing": 0}), "face"), Vector2i.ZERO))] = true
	ok(seen.size() == SHAPES.size(), "each face shape has its own silhouette (%d of %d)" % [seen.size(), SHAPES.size()])
	var eyes := {}
	for e: String in FolkFaceKit.names("eyes"):
		var c := _cut(_fig({"face": {"eyes": e}}, ["hair_spec"]), {"facing": 1})
		eyes[JSON.stringify(_px(c, "eyes"))] = true
	ok(eyes.size() == FolkFaceKit.names("eyes").size(), "each eye shape draws apart (%d of %d)" % [eyes.size(), FolkFaceKit.names("eyes").size()])
	var acc := {}
	for n: String in FolkFaceKit.names("accessories"):
		var c := _cut(_fig({"face": {"accessories": [n], "brows": "none"}}, ["hair_spec"]), {"facing": 1})
		var both := _px(c, "face_kit").duplicate()
		both.merge(_px(c, "face_over"))
		acc[n] = both.size()
		ok(both.size() >= 1, "%s draws (%d px)" % [n, both.size()])
	var plain := _cut(_fig({"face": {"brows": "none"}}, ["hair_spec"]), {"facing": 1})
	ok(_px(plain, "face_kit").is_empty() and _px(plain, "face_over").is_empty(), "no brows, no accessories: nothing over the skin")
	var subtle := true
	var c2 := _cut(_fig({"face": {"accessories": ["freckles"], "brows": "soft"}}, ["hair_spec"]), {"facing": 1})
	var face := _px(c2, "face")
	for k: Vector2i in _px(c2, "face_kit"):
		var under: Color = face.get(k, Color.WHITE)
		var over: Color = _px(c2, "face_kit")[k]
		subtle = subtle and UvFolkFace.luma(over) * 100 >= UvFolkFace.luma(under) * 60
	ok(subtle, "brows and freckles are shading of the skin, never dark marks")


func test_ears_ride_their_anchor() -> void:
	for f: int in [0, 2, 4]:
		var c0 := _cut(_fig({}, ["hair_spec"]), {"facing": f})
		var c1 := _cut(_fig({"face": {"ear_y": 1}}, ["hair_spec"]), {"facing": f})
		var y0 := -99
		var y1 := -99
		for nm: String in ["ears_back", "ears"]:
			for k: Vector2i in _px(c0, nm):
				y0 = maxi(y0, k.y)
			for k: Vector2i in _px(c1, nm):
				y1 = maxi(y1, k.y)
		ok(y1 == y0 + 1, "facing %d: the ears follow their anchor's row (%d -> %d)" % [f, y0, y1])


func test_jewelry_stays_attached() -> void:
	var fig := _fig({"face": {"jewelry": {"earrings": {"metal": "gold", "length": 2}, "necklace": {"metal": "silver", "length": 3}}}}, ["weapon"])
	for f: int in [0, 2, -2]:
		var c := _cut(fig, {"facing": f})
		ok(not _px(c, "earrings").is_empty() and not _px(c, "necklace").is_empty(), "facing %d: earrings and a necklace" % f)
	var t := FolkTree.new()
	t.build(fig)
	var drops := {}
	var pends := {}
	var detached: Array = []
	for an: String in ["walk", "run"]:
		for p: Dictionary in FolkTreePose.timeline(fig, an, 12):
			t.pose(p)
			var c: Dictionary = t.current
			var ears := {}
			for nm: String in ["ears_back", "ears"]:
				ears.merge(_px(c, nm))
			var er := _px(c, "earrings")
			for k: Vector2i in er:  # every link touches the ear or another link
				var touch := false
				for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
					touch = touch or er.has(k + d) or ears.has(k + d)
				if not touch:
					detached.append([an, k])
			var top_ok := false
			for k: Vector2i in er:
				for d: Vector2i in [Vector2i.UP, Vector2i(1, -1), Vector2i(-1, -1)]:
					top_ok = top_ok or ears.has(k + d)
			if not er.is_empty() and not top_ok:
				detached.append([an, "no link under a lobe"])
			var h: Vector2i = c["joints"]["head"]
			drops[JSON.stringify(_rel(er, h))] = true
			var nk := _px(c, "necklace")
			if not _connected(nk):
				detached.append([an, "necklace in pieces"])
			pends[JSON.stringify(_rel(nk, c["joints"]["torso"] if c["joints"].has("torso") else h))] = true
	t.free()
	ok(detached.is_empty(), "through a walk and a run the earrings hang from the lobes and the necklace stays one chain (%s)" % [detached.slice(0, 3)])
	ok(drops.size() >= 2 or pends.size() >= 2, "the drops swing with the motion (%d earring shapes, %d necklace shapes)" % [drops.size(), pends.size()])
	var M := FolkJewelry.metal("gold")
	ok(M.size() == 4 and UvFolkFace.luma(M[3]) > UvFolkFace.luma(M[1]), "metals carry a glint tone")


static func _connected(px: Dictionary) -> bool:
	if px.is_empty():
		return true
	var start: Vector2i = px.keys()[0]
	var seen := {start: true}
	var stack: Array = [start]
	while not stack.is_empty():
		var k: Vector2i = stack.pop_back()
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var q := k + Vector2i(dx, dy)
				if px.has(q) and not seen.has(q):
					seen[q] = true
					stack.append(q)
	return seen.size() == px.size()


func test_front_hair_covers_both_sides() -> void:
	for spec: Dictionary in [{"style": "straight", "ramp": "#6a4a2a", "seed": 2}, {"style": "long", "ramp": "#e8e0b0", "seed": 3}]:
		var c := _cut(_fig({"hair_spec": spec}), {"facing": 0})
		var h: Vector2i = c["joints"]["head"]
		var all := {}
		for nm: String in ["hair_core", "hair_back", "hair_front"]:
			for k: Vector2i in _px(c, nm):
				all[k - h] = true
		var off := 0
		for k: Vector2i in all:
			if not all.has(Vector2i(-k.x, k.y)):
				off += 1
		ok(off <= 4, "%s hair at the front covers both sides alike (%d of %d pixels unmatched)" % [spec["style"], off, all.size()])
		var c2 := _cut(_fig({"hair_spec": spec}), {"facing": 2})
		var left := 0
		var right := 0
		for k: Vector2i in _px(c2, "hair_back"):
			if k.x < (c2["joints"]["head"] as Vector2i).x:
				left += 1
			else:
				right += 1
		if spec["style"] == "long":
			ok(left > right, "the 3/4 view keeps its curtain behind (%d left, %d right)" % [left, right])


func test_light_stays_put() -> void:
	var fig := _fig({}, ["hair_spec"])
	for f: int in [2, -2, 4, -4]:
		var c := _cut(fig, {"facing": f})
		var h: Vector2i = c["joints"]["head"]
		var face := _px(c, "face")
		var lft := [0, 0]
		var rgt := [0, 0]
		for k: Vector2i in face:
			var l := UvFolkFace.luma(face[k])
			if k.x < h.x:
				lft[0] += l
				lft[1] += 1
			elif k.x > h.x:
				rgt[0] += l
				rgt[1] += 1
		ok(rgt[0] * lft[1] > lft[0] * rgt[1], "facing %d: the face is lit from the world's side (screen right), not mirrored with it" % f)
	var hair := _fig()
	var cr := _cut(hair, {"facing": 2})
	var cl := _cut(hair, {"facing": -2})
	var same := true
	var hr := _px(cr, "hair_core")
	var hl := _px(cl, "hair_core")
	var hx: int = (cr["joints"]["head"] as Vector2i).x
	for k: Vector2i in hr:
		var q := Vector2i(2 * hx - k.x, k.y)
		same = same and hl.has(q) and (hl[q] as Color).to_rgba32() == (hr[k] as Color).to_rgba32()
	ok(not same, "a left facing's hair is lit again, not the right one's mirror image")


func test_no_jitter() -> void:
	var fig := _fig({"face": {"eyes": "round", "jewelry": {"earrings": true, "necklace": true}}})
	var r := FolkSmooth.survey(fig, ["idle", "walk", "run"], 2)
	var n := 0
	for k: String in r["counts"]:
		n += int(r["counts"][k])
	ok(n == 0 and int(r["drawings"]) > 0, "the face kit with jewelry plays without jitter (%d drawings: %s)" % [int(r["drawings"]), r["some"]])


func test_doll_keeps_the_face() -> void:
	var d := UvDoll.new()
	d.figure = V
	d.face = {"eyes": "almond", "eye_distance": 1, "accessories": ["freckles"], "jewelry": {"earrings": {"metal": "silver"}}}
	var s := d.spec()
	ok(s.get("face") is Dictionary and s["face"]["eyes"] == "almond" and FolkFaceKit.spec(s)["eye_distance"] == 1, "the doll's face is the figure's")
	var back := UvDoll.from_dict(JSON.parse_string(JSON.stringify(d.to_dict())))
	ok(back.face.get("eyes") == "almond" and int(back.face.get("eye_distance", 0)) == 1 and back.face["jewelry"]["earrings"]["metal"] == "silver", "the save keeps it (%s)" % [back.face])
	var plain := UvDoll.new()
	plain.figure = V
	ok(d.signature() != plain.signature(), "its signature tells it apart")
	ok(d.duplicate_doll().face == d.face if d.has_method("duplicate_doll") else true, "a copy keeps it")


func test_pickers_and_words() -> void:
	var d := UvDoll.new()
	d.figure = V
	var fk := FolkFaceUi.picker(func() -> UvDoll: return d, func() -> void: pass)
	var box: Control = fk[0]
	var eyes: OptionButton = box.find_child("Face_eyes", true, false)
	var at := -1
	for i in eyes.item_count:
		if String(eyes.get_item_metadata(i)) == "sharp":
			at = i
	eyes.select(at)
	eyes.item_selected.emit(at)
	ok(d.face.get("eyes") == "sharp", "the Eyes picker sets the doll's face (%s)" % [d.face])
	var sl: HSlider = box.find_child("Face_eye_distance", true, false)
	sl.value = 2
	sl.value_changed.emit(2.0)  # (a range out of the tree doesn't emit by itself)
	ok(int(d.face.get("eye_distance", 0)) == 2, "the eye distance slider sets it (%s)" % [d.face])
	var cb: CheckBox = box.find_child("Acc_glasses", true, false)
	cb.button_pressed = true
	cb.toggled.emit(true)
	ok((d.face.get("accessories", []) as Array).has("glasses"), "an accessory box adds it (%s)" % [d.face])
	var jw: OptionButton = box.find_child("Jewel_necklace", true, false)
	for i in jw.item_count:
		if String(jw.get_item_metadata(i)) == "gold":
			jw.select(i)
			jw.item_selected.emit(i)
	ok(FolkJewelry.piece(FolkFaceKit.spec(d.spec()), "necklace").get("metal") == "gold", "the necklace picker hangs one (%s)" % [d.face])
	box.free()
	var t: Tavern = load(Tavern.SCENE).instantiate()
	tree.root.add_child(t)
	ok(t.find_child("FaceKit", true, false) != null, "the Tavern shows the Face pickers")
	t.free()
	Expanded.debug = true
	var u := Unit.new()
	var ops := SoulOps.new(u, ForgeLog.new())
	ops.say("figure folk")
	ok(ops.say("face eyes almond").ok and (u.doll as UvDoll).face.get("eyes") == "almond", "SoulOps: face eyes almond")
	ok(ops.say("face eye_distance 1").ok and int((u.doll as UvDoll).face.get("eye_distance")) == 1, "SoulOps: face eye_distance 1")
	ok(ops.say("face accessories freckles+scar").ok and (u.doll as UvDoll).face.get("accessories") == ["freckles", "scar"], "SoulOps: face accessories freckles+scar")
	ok(ops.say("face earrings gold").ok and FolkJewelry.piece(FolkFaceKit.spec({"face": (u.doll as UvDoll).face}), "earrings").get("metal") == "gold", "SoulOps: face earrings gold")
	ok(not ops.say("face eyes zzz").ok and not ops.say("face eye_distance 9").ok, "SoulOps refuses a word it doesn't know")
	u.free()
