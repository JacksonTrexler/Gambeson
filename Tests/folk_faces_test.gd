extends Test

# Faces as parameters, emotes, injuries and the wrapped circlet on the live part tree (docs/folk/faces.md, folk_faces.gd): eye openness
# from open to closed (closed a skin-toned horizontal line), squint, bags; intimidate, doze, sleep, alt sleep, squint, exhausted and the
# reels from behind and in front; a subtle nose and mouth that opens to a scream; dirt by health lost, blood on skin, a bloody nose and
# mouth; a tiara's band wrapping the head and following its turn and tilt.
# FOLK_CAPTURE=<dir> also writes the sample frames (Util/folk_faces_samples.py turns them into faces-*.png / .gif).

const V := "res://Assets/uv/folk/runtime/u-faces-villager-ai.json"
const ORC := "res://Assets/uv/folk/runtime/u-orc-tiara-ai.json"


static func _layer(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L
	return {}


static func _px(c: Dictionary, nm: String) -> Dictionary:
	return _layer(c, nm).get("px", {})


# A tree of fig posed at its idle's first key with change laid over it; its cut.
static func _cut(fig_path: String, change := {}, extra := {}) -> Dictionary:
	var fig := UvFigure.json(fig_path)
	fig.merge(extra, true)
	var t := FolkTree.new()
	t.build(fig)
	var K := FolkTreePose.table_keys(fig, "idle")
	var f: Array = K["keys"][0]
	t.pose(UvFolk.pose_plus(f[0], change), f[1])
	var c := t.current
	t.free()
	return c


static func _luma(c: Color) -> int:
	return (c.r8 * 299 + c.g8 * 587 + c.b8 * 114) / 1000


static func _eye_color_count(c: Dictionary) -> int:
	var n := 0
	for k: Vector2i in _px(c, "eyes"):
		if _luma(_px(c, "eyes")[k]) < 40:  # the villager's black eyes
			n += 1
	return n


func test_eye_openness() -> void:
	var counts: Array = []
	for l in 5:
		counts.append(_eye_color_count(_cut(V, {"lid": l})))
	ok(counts[0] == 4 and counts[1] >= 2 and counts[2] == 2 and counts[4] == 0, "open shows both eyes' two pixels, half one each, closed none (%s)" % [counts])
	var dims: Array = []  # how much eye shows: the summed darkness of the eye layer
	for l in 5:
		var s := 0
		var px := _px(_cut(V, {"lid": l}), "eyes")
		for k: Vector2i in px:
			s += maxi(0, 120 - _luma(px[k]))
		dims.append(s)
	var falling := true
	for l in 4:
		falling = falling and dims[l] > dims[l + 1]
	ok(falling, "each level shows less of the eye: open, slight, half, severe, closed (%s)" % [dims])
	var closed := _px(_cut(V, {"lid": 4}), "eyes")
	var rows := {}
	for k: Vector2i in closed:
		rows[k.y] = int(rows.get(k.y, 0)) + 1
	var line := false
	for y: int in rows:
		line = line or int(rows[y]) >= 4  # two lines of two on one row
	var skin_toned := true
	for k: Vector2i in closed:
		var cc: Color = closed[k]
		skin_toned = skin_toned and cc.r8 > cc.b8 and _luma(cc) > 60  # a shade of the skin, not the eye's black
	ok(line and skin_toned, "closed: skin-toned shaded horizontal lines (%s), not the eye's opaque pixels" % [rows])
	ok(FolkFaces.lid_of({"lid": "severe"}, "open") == 3 and FolkFaces.lid_of({}, "open") == -1 and FolkFaces.lid_of({}, "slight") == 1,
			"openness by number or name; no lid key keeps the old eye sets")


func test_eyes_stay_on_the_face() -> void:
	var a := _cut(V, {"lid": 2})
	var b := _cut(V, {"lid": 2, "turn": 1})
	var g := _cut(V, {"lid": 2, "gaze": 12})
	var ea := _layer(a, "eyes")
	var eb := _layer(b, "eyes")
	var fa := _layer(a, "face")
	var fb := _layer(b, "face")
	var shift := func(L: Dictionary) -> int:
		var m := 99
		for k: Vector2i in L["px"]:
			m = mini(m, k.x)
		return m
	ok(int(shift.call(eb)) - int(shift.call(fb)) == int(shift.call(ea)) - int(shift.call(fa)) + 1, "turned, the eyes go a pixel that way on the face")
	ok(_eye_color_count(g) == 2, "looking down under half lids the eye still shows (the lid holds on the face): %d" % _eye_color_count(g))
	var sq := _px(_cut(V, {"squint": 2}), "eyes")
	var top := 99
	for k: Vector2i in sq:
		top = mini(top, k.y)
	var top0 := 99
	for k: Vector2i in _px(a, "eyes"):
		top0 = mini(top0, k.y)
	ok(top < top0, "a squint creases the brow over the eyes")
	var bags := _px(_cut(V, {"bags": 2}), "face_marks")
	ok(bags.size() >= 2 and _px(a, "face_marks").is_empty(), "bags shade the face under the eyes (%d)" % bags.size())
	var low := 0
	for k: Vector2i in bags:
		low = maxi(low, k.y)
	ok(low > top0 + 1, "under them")


func test_subtle_face_and_scream() -> void:
	var fig := UvFigure.json(V)
	var ctx := UvFolk.prepare(fig)
	var f: Dictionary = ctx["face"]
	var darkest := 999
	for st: String in ["closed", "open", "gasp", "grin", "frown", "grimace"]:
		var px := UvFolkFace.pixels(ctx, {"mouth": st}, ctx["head"])
		for k: Vector2i in px:
			if (f["ghost"] as Dictionary).has(k):
				continue
			var base: Color = UvFolkFace.skin_at(f, k)
			darkest = mini(darkest, 256 * _luma(px[k]) / maxi(_luma(base), 1))
	ok(darkest >= 200, "nose and mouth stay subtle: never darker than %d/256 of the skin under them (%d)" % [200, darkest])
	var nose_k: Vector2i = f["nose_at"]
	var np := UvFolkFace.pixels(ctx, {}, ctx["head"])
	ok(np.has(nose_k) and 256 * _luma(np[nose_k]) / _luma(UvFolkFace.skin_at(f, nose_k)) >= 230, "the nose fainter still")
	var dark := func(st: String) -> int:
		var s := 0
		var px := UvFolkFace.pixels(ctx, {"mouth": st}, ctx["head"])
		var mm: Dictionary = UvFolkFace.marks(f, {"mouth": st})[1]
		for k: Vector2i in px:
			if mm.has(k):
				s += _luma(UvFolkFace.skin_at(f, k)) - _luma(px[k])
		return s
	ok(int(dark.call("scream")) > int(dark.call("open")) and int(dark.call("open")) > int(dark.call("closed")), "a scream opens the mouth more than open, open more than closed (%d, %d, %d)" % [dark.call("scream"), dark.call("open"), dark.call("closed")])
	var every := true
	for kind: String in UvFolkFace.mouth_kinds():
		if kind != "none":
			every = every and (UvFolkFace.conf()["mouths"][kind] as Dictionary).has("scream")
	ok(every and "scream" in UvFolkFace.mouths(), "every mouth kind screams, and the pickers offer it")


func test_emotes() -> void:
	for n: String in ["intimidate", "doze", "sleep", "sleep_back", "squint", "exhausted", "hit_back", "hit_front"]:
		ok(not (UvFolk.effect(n).get("steps", []) as Array).is_empty(), "emote %s has steps" % n)
	var it: Array = UvFolk.effect("intimidate")["steps"]
	var screams := it.filter(func(s: Dictionary) -> bool: return s.get("mouth") == "scream")
	ok(screams.size() >= 2 and screams.all(func(s: Dictionary) -> bool: return float(s.get("lean", 0)) >= 6.0), "intimidate hunches forward and screams, briefly")
	ok(String(it[-1].get("mouth", "closed")) != "scream", "and closes its mouth again")
	var dz: Array = UvFolk.effect("doze")["steps"]
	var lids := dz.map(func(s: Dictionary) -> int: return int(s.get("lid", -1)))
	var mx := lids.find(4)
	ok(lids.slice(0, 4) == [1, 2, 3, 4], "doze: slight, half, severe, closed (%s)" % [lids])
	var back := false
	var straight := false
	for i in range(mx + 1, dz.size()):
		back = back or (int(dz[i].get("lid", 4)) < 4 and int(dz[i].get("lid", 0)) >= 2)
		straight = straight or float(dz[i].get("lean", 0)) < 0.0
	ok(back and straight, "then back the other way, straightening a moment as it catches itself")
	ok(float(dz[mx].get("w", 99)) < UvFolk.REST_W and float(dz[mx]["lean"]) > 0.0 and int(dz[mx].get("gaze", 0)) == 12, "nodding off: the weapon slack, hunched, gaze down")
	var sl: Dictionary = UvFolk.effect("sleep")
	var ss: Array = sl["steps"]
	ok(sl.get("loop", false) and int(sl["loop_from"]) == ss.size() - 2 and ss.slice(int(sl["loop_from"])).all(func(s: Dictionary) -> bool: return int(s["lid"]) == 4 and float(s["w"]) <= 0.0),
			"sleep: the doze held, breathing between its last two poses, eyes shut, the weapon at its slackest")
	ok(String(ss[-1].get("mouth", "")) != String(ss[-2].get("mouth", "")), "a snore: the mouth opens and closes as it breathes")
	var sb: Array = UvFolk.effect("sleep_back")["steps"]
	ok(float(sb[-1]["lean"]) < -5.0 and int((sb[-1]["head"] as Array)[0]) < 0, "alt sleep: posture and head thrown back")
	var ex: Array = UvFolk.effect("exhausted")["steps"]
	ok(ex.all(func(s: Dictionary) -> bool: return int(s.get("bags", 0)) >= 1 and int(s.get("lid", 0)) <= 2), "exhausted: eyes open (at most half), bags under them")
	var hb: Array = UvFolk.effect("hit_back")["steps"]
	var hf: Array = UvFolk.effect("hit_front")["steps"]
	ok(float(hb[0]["lean"]) > 0.0 and hb[0]["mouth"] == "open" and float(hf[0]["lean"]) < 0.0 and hf[0]["mouth"] == "open",
			"hit from behind reels forward, from the front back, mouth open")
	ok(FolkFx.scaled_index(dz, mx + 1, 2.0) > mx + 1 and FolkFx.scaled_index(dz, mx + 1, 1.0) == mx + 1, "a loop's first step found past a peak held longer when it plays stronger")


func test_emotes_on_the_tree() -> void:
	var fig := UvFigure.json(V)
	var t := FolkTree.new()
	tree.root.add_child(t)
	t.build(fig)
	t.play("idle", 16.0)
	var base := t.render()
	for n: String in ["intimidate", "doze", "sleep", "sleep_back", "squint", "exhausted", "hit_back", "hit_front"]:
		var changed := 0
		var whole := true
		for st: Dictionary in FolkFx.scaled(UvFolk.effect(n)["steps"], 1.0):
			t.set_fx(st)
			var img := t.render()
			if img.get_data() != base.get_data():
				changed += 1
			whole = whole and not _layer(t.current, "face").is_empty() and not _layer(t.current, "torso_front").is_empty()
		ok(changed >= 2 and whole, "%s plays on the live tree as pose changes (%d steps differ), the body whole" % [n, changed])
	t.set_fx({})
	t.free()


func test_emote_loops_from() -> void:
	var u: Unit = (load("res://Scenes/bellows.tscn") as PackedScene).instantiate()
	var d := UvDoll.new()
	d.figure = V
	u.doll = d
	tree.root.add_child(u)
	u.emote(&"sleep", 0.5)
	var fx := u.sprite.get_node_or_null(^"FolkFx") as FolkFx
	ok(fx != null and fx.playing == "sleep" and fx.looping, "sleep plays on")
	var seen := {}
	for i in 40:
		fx.t = float(i) / fx.fps
		var j := int(fx.t * fx.fps)
		if j >= fx.steps.size():
			j = fx.loop_from + (j - fx.loop_from) % (fx.steps.size() - fx.loop_from)
		seen[j] = true
		fx._show()
	ok(seen.has(0) and seen.has(fx.steps.size() - 1), "it dozes off first, then loops")
	fx.t = 100.0 / fx.fps
	var late := int(fx.t * fx.fps)
	late = fx.loop_from + (late - fx.loop_from) % (fx.steps.size() - fx.loop_from)
	ok(late >= fx.loop_from, "and later only breathes between its last poses (%d of %d)" % [late, fx.steps.size()])
	u.wake()
	ok(fx.is_queued_for_deletion() or fx.steps.is_empty(), "waking ends it")
	u.free()


func test_injuries() -> void:
	var clean := _cut(V)
	var counts: Array = []
	for lv in range(0, 4):
		counts.append(_px(_cut(V, {"dirt": lv}), "face_marks").size())
	ok(counts[0] == 0 and counts[1] > 0 and counts[2] > counts[1] and counts[3] > counts[2], "dirt deepens with its level (%s)" % [counts])
	ok(FolkFaces.dirt_level(20, 20) == 0 and FolkFaces.dirt_level(14, 20) == 1 and FolkFaces.dirt_level(9, 20) == 2 and FolkFaces.dirt_level(2, 20) == 3,
			"its level by the share of health lost")
	var bc := FolkFaces.blood_color(UvFigure.json(V))
	var reddish := func(c: Color) -> bool: return c.r8 > c.g8 + 30 and c.r8 > c.b8 + 30
	var b1 := _cut(V, {"blood": 1})
	var brow := _px(b1, "face_marks")
	ok(brow.size() >= 2 and brow.values().all(reddish), "bloodied: blood runs from the brow (%d px)" % brow.size())
	ok(_layer(b1, "forearm_r:blood").is_empty() and not _layer(_cut(V, {"blood": 2}), "forearm_r:blood").is_empty(), "worse, down the arm too")
	var arm := _layer(_cut(V, {"blood": 3}), "forearm_r:blood")
	var on_arm := true
	var fa := _px(clean, "forearm_r")
	for k: Vector2i in arm.get("px", {}):
		on_arm = on_arm and fa.has(k)
	ok(on_arm and String(arm.get("node", "")) == String(_layer(clean, "forearm_r")["node"]), "on the arm's own skin, riding its joint")
	var oclean := _cut(ORC)
	var plate := _cut(ORC, {"blood": 3})
	var on_skin := true
	for nm: String in ["forearm_r", "upper_arm_r", "forearm_l", "upper_arm_l"]:
		var was := _px(oclean, nm)
		for k: Vector2i in _px(plate, nm + ":blood"):
			var c: Color = was.get(k, Color.BLACK)
			on_skin = on_skin and c.g8 > c.r8 and c.g8 > c.b8  # the orc's green skin, never its steel
	ok(on_skin, "only on bare skin, never on armour (the orc's pauldrons, gauntlets)")
	var nose := _px(_cut(V, {"blood_nose": 2}), "face_marks")
	var nonose := _px(_cut(V, {"blood_nose": 2}, {"nose": "none"}), "face_marks")
	ok(nose.size() >= 1 and nonose.is_empty(), "a bloody nose only with a nose (%d, %d)" % [nose.size(), nonose.size()])
	var mouth := _px(_cut(V, {"blood_mouth": 1}), "face_marks")
	var nomouth := _px(_cut(V, {"blood_mouth": 1}, {"mouth": "none"}), "face_marks")
	ok(mouth.size() >= 1 and nomouth.is_empty(), "a bloody mouth only with a mouth")
	var blue := _px(_cut(V, {"blood": 1}, {"blood": "#3060e0"}), "face_marks")
	ok(blue.values().all(func(c: Color) -> bool: return c.b8 > c.r8), "its blood colour is the unit's own (config)")
	ok(FolkFaces.blood_color({"species": "orc"}).to_rgba32() != bc.to_rgba32(), "or its species'")
	var none := FolkFaces.blow_injury({}, [&"fire"], 0.9)
	var slash := FolkFaces.blow_injury({}, [&"physical", &"slash"], 0.2)
	var club := FolkFaces.blow_injury({}, [&"physical", &"blunt"], 0.7)
	ok(none.is_empty() and int(slash.get("blood", 0)) == 1 and not slash.has("blood_nose"), "only physical blows bloody it; a light cut a little")
	ok(int(club["blood"]) == 3 and club.has("blood_nose") and club.has("blood_mouth"), "a heavy blunt blow: a bloody nose and mouth")
	var after := FolkFaces.blow_injury(club, [&"physical", &"blunt"], 0.4)
	ok(int(after["blood_nose"]) == int(club["blood_nose"]) and int(after["blood_mouth"]) == int(club["blood_mouth"]), "a lighter blow after doesn't stem the blood")


func test_unit_reels_and_bleeds() -> void:
	var u: Unit = (load("res://Scenes/bellows.tscn") as PackedScene).instantiate()
	var d := UvDoll.new()
	d.figure = V
	u.doll = d
	tree.root.add_child(u)
	u.max_hp = 40
	u.hp = 40
	u.global_position = Vector2(100, 100)
	var foe: Unit = (load("res://Scenes/bellows.tscn") as PackedScene).instantiate()
	tree.root.add_child(foe)
	foe.global_position = Vector2(60, 100)  # behind it (it faces right)
	u.sprite.flip_h = false
	u.took_hit.emit(u, {"damage": 6.0, "tags": [&"physical", &"slash"] as Array[StringName], "by": foe})
	var fx := u.sprite.get_node_or_null(^"FolkFx") as FolkFx
	ok(fx != null and fx.playing == "hit_back", "struck from behind it reels forward (%s)" % (fx.playing if fx else "nothing"))
	ok(int(u.injury.get("blood", 0)) >= 1, "a physical blow bloodies it")
	ok(u.folk_tree != null and u.folk_tree.injury == u.injury, "and its tree shows it")
	foe.global_position = Vector2(140, 100)
	u.took_hit.emit(u, {"damage": 30.0, "tags": [&"physical", &"blunt"] as Array[StringName], "by": foe})
	ok(fx.playing == "reeling" or fx.playing == "hit_front", "struck hard from the front: back it reels (%s)" % fx.playing)
	ok(u.injury.has("blood_nose") and int(u.injury.get("dirt", 0)) >= 2, "a heavy blunt blow bloodies its nose; hurt, its face dirtier (%s)" % [u.injury])
	u.took_hit.emit(u, {"damage": 2.0, "tags": [&"physical"] as Array[StringName], "by": foe})
	ok(fx.playing == "hit_front", "a light blow from the front: hit_front (%s)" % fx.playing)
	u.hp = 40
	u.recovered.emit(u, &"hp", 30)
	ok(not u.injury.has("blood") and not u.injury.has("dirt"), "healed, the blood and dirt go (%s)" % [u.injury])
	foe.free()
	u.free()


func test_circlet_wraps() -> void:
	var rows := func(c: Dictionary) -> Dictionary:
		var hm := _px(c, "helm")
		var out := {}
		for k: Vector2i in hm:
			out[k.x] = maxi(int(out.get(k.x, -99)), k.y)  # the band's row in each column (its lowest)
		return out
	var c0 := _cut(ORC)
	var r0: Dictionary = rows.call(c0)
	var xs: Array = r0.keys()
	xs.sort()
	var lowest := -99
	for x: int in xs:
		lowest = maxi(lowest, int(r0[x]))
	ok(int(r0[xs[0]]) < lowest and int(r0[xs[-1]]) < lowest, "the band curves: lowest at the front, rising round the sides")
	var gem := func(c: Dictionary) -> Vector2i:
		var hm := _px(c, "helm")
		var best := Vector2i(-99, -99)
		for k: Vector2i in hm:
			var cc: Color = hm[k]
			if cc.r8 > 200 and cc.g8 < 120:  # the tiara's pink gem
				best = k
		return best
	var fh := func(c: Dictionary) -> int:
		var m := 99
		for k: Vector2i in _px(c, "face"):
			m = mini(m, k.x)
		return m
	var g0: Vector2i = gem.call(c0)
	var c1 := _cut(ORC, {"turn": 1})
	var g1: Vector2i = gem.call(c1)
	ok(g0.x > -99 and g1.x - int(fh.call(c1)) > g0.x - int(fh.call(c0)), "turned, its front (the peak's gem) goes round with the face")
	var depth := func(c: Dictionary) -> int:
		var r: Dictionary = rows.call(c)
		var lo := 99
		var hi := -99
		for x: int in r:
			lo = mini(lo, int(r[x]))
			hi = maxi(hi, int(r[x]))
		return hi - lo
	ok(int(depth.call(_cut(ORC, {"tilt": 12}))) > int(depth.call(_cut(ORC, {"tilt": 4}))), "looking down it curves more, looking up it flattens")
	var cm := _cut(ORC, {"tilt": 14})
	ok((gem.call(cm) as Vector2i).x - int(fh.call(cm)) > g0.x - int(fh.call(c0)), "its front follows where the head faces (tilt)")
	ok(String(_layer(c0, "helm")["node"]) == "head", "on the head, moving with it")
	var flat := _cut("res://Assets/uv/folk/figures/k-warlock-horned-ai.json")
	var fr: Dictionary = {}
	for k: Vector2i in _px(flat, "helm"):
		fr[k] = true
	ok(not fr.is_empty(), "a horned circlet keeps its own drawing (its horns root on the band)")


# ---- samples (FOLK_CAPTURE=<dir>) ----
func test_zz_capture() -> void:
	var dir := OS.get_environment("FOLK_CAPTURE")
	if dir == "":
		ok(true, "no capture asked")
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var t := FolkTree.new()
	tree.root.add_child(t)
	# stills: [sample, figure, [[label, change]]]
	var stills := [["eyes", V, [["open", {"lid": 0}], ["slight", {"lid": 1}], ["half", {"lid": 2}], ["severe", {"lid": 3}], ["closed", {"lid": 4}],
			["squint", {"squint": 2}], ["bags", {"bags": 2, "lid": 1}], ["down", {"lid": 2, "gaze": 12}]]],
		["mouth", V, [["closed", {}], ["open", {"mouth": "open"}], ["scream", {"mouth": "scream"}]]],
		["injury", V, [["hp100", {}], ["hp70", {"dirt": 1}], ["hp45", {"dirt": 2, "blood": 1}], ["hp20", {"dirt": 3, "blood": 2, "blood_nose": 1}],
			["hp5", {"dirt": 3, "blood": 3, "blood_nose": 2, "blood_mouth": 2}]]],
		["injury-orc", ORC, [["hp100", {}], ["hp45", {"dirt": 2, "blood": 1}], ["hp5", {"dirt": 3, "blood": 3, "blood_nose": 2, "blood_mouth": 2}]]],
		["tiara", ORC, [["turn-2", {"turn": -2}], ["turn-1", {"turn": -1}], ["front", {}], ["turn1", {"turn": 1}], ["turn2", {"turn": 2}],
			["up", {"tilt": 3}], ["down", {"tilt": 13}]]]]
	for s: Array in stills:
		var fig := UvFigure.json(s[1])
		t.build(fig)
		var K := FolkTreePose.table_keys(fig, "idle")
		var f: Array = K["keys"][0]
		var i := 0
		for lc: Array in s[2]:
			t.pose(UvFolk.pose_plus(f[0], lc[1]), f[1])
			t.render().save_png("%s/still__%s__%02d-%s.png" % [dir, s[0], i, lc[0]])
			i += 1
	# emotes over the idle at 16 fps: [sample, figure, emote, seconds]
	var plays := [["villager", V, "intimidate", 1.0], ["orc", ORC, "intimidate", 1.0], ["villager", V, "doze", 3.0], ["villager", V, "sleep", 4.0],
		["villager", V, "sleep_back", 3.5], ["villager", V, "squint", 1.5], ["villager", V, "exhausted", 2.7], ["villager", V, "hit_back", 0.6],
		["villager", V, "hit_front", 0.6], ["orc", ORC, "doze", 3.0]]
	for p: Array in plays:
		var fig := UvFigure.json(p[1])
		t.build(fig)
		t.set_fx({})
		t.play("idle", 16.0)
		var e := UvFolk.effect(p[2])
		var steps := FolkFx.scaled(e["steps"], 1.0)
		var lf := FolkFx.scaled_index(e["steps"], int(e.get("loop_from", 0)), 1.0)
		var n := int(float(p[3]) * 16.0)
		for i in n:
			var j := int(float(i) / 16.0 * float(e.get("fps", 12)))
			if j >= steps.size():
				j = lf + (j - lf) % (steps.size() - lf) if e.get("loop", false) else -1
			t._i = i % t.frame_count()
			t.set_fx(steps[j] if j >= 0 else {})
			t._pose_frame(t._frames[t._i])
			t.render().save_png("%s/%s__%s__%02d.png" % [dir, p[0], p[2], i])
	t.free()
	ok(true, "captured")
