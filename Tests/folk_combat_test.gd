extends Test

# Combat motion on the live tree (docs/folk/combat.md; FolkCombat), all composition and tags: combos (a second attack within the window
# plays the follow-up, its own lead-out to idle), flourish inserts chosen by the main item's tags with a glint or gleam on the items
# tagged so, knee bend (build knee, and posture bends the knees), the weapon held by state (alert, paranoid up; relaxed, drowsy down;
# added), and the float style. FOLK_CAPTURE=<dir> also writes sample frames (Util/folk_combat_samples.py makes the strips and GIFs).

const RT := preload("res://Tests/folk_runtime_test.gd")
const W := "Assets/parts/weapon/"
const SWORD := "Assets/parts-sample/duelist-sword-nne-ai.png"


static func _base() -> Dictionary:
	return UvFigure.json("res://Assets/uv/folk/figures/t0-tavern-ai.json")


static func _with(more: Dictionary, base := {}) -> Dictionary:
	var f := (base if not base.is_empty() else _base()).duplicate(true)
	for k: String in more:
		if more[k] == null:
			f.erase(k)
		else:
			f[k] = more[k]
	return f


static func _orc() -> Dictionary:
	return UvFigure.json("res://Assets/uv/folk/runtime/u-orc-tiara-ai.json")


static func _layer(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L
	return {}


# The anchors of a pose (UvFolk.bones on the figure's body): hand_r, hand_l, foot_l ... in cell pixels from the origin.
static func _an(fig: Dictionary, p: Dictionary) -> Dictionary:
	return UvFolk.bones(FolkBuild.body_of(fig), FolkTreePose.dressed_pose(UvFolk.prepare(fig), p))[1]


static func _keys(fig: Dictionary, anim: String) -> Array:
	return FolkTreePose.table_keys(fig, anim)["keys"]


static func _stage_key(fig: Dictionary, anim: String, stage: String) -> Array:
	var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig))
	for f: Array in _keys(fig, anim):
		var sub: Dictionary = f[1]
		var fr: Array = (A.get(String(sub["a"]), {}) as Dictionary).get("frames", [])
		if int(sub["k"]) < fr.size() and String(fr[int(sub["k"])].get("stage", "")) == stage and not sub.has("set") and not sub.has("shine"):
			return f
	return []


func _orc_unit() -> Unit:
	var u := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Folk")
	var d := UvDoll.new()
	d.figure = "res://Assets/uv/folk/runtime/u-orc-tiara-ai.json"
	u.doll = d
	u.live_folk = true
	tree.root.add_child(u)
	return u


# ---- combos ----
func test_combo_follow_up() -> void:
	var fig := _with({"weapon": SWORD})
	var T := UvFolk.tables(fig, &"blade")
	ok(T.has("attacking.combo") and T.has("attacking.combo!") and T.has("heavy.combo") and T.has("attack.combo"), "the attacks have follow-ups (.combo, .combo!)")
	var a := _stage_key(fig, "attacking", "follow-through")
	var c := _stage_key(fig, "attacking.combo", "follow-through")
	ok(not a.is_empty() and not c.is_empty(), "both have a follow-through")
	if a.is_empty() or c.is_empty():
		return
	var ha: Array = _an(fig, a[0])["hand_r"]
	var hc: Array = _an(fig, c[0])["hand_r"]
	ok(int(hc[1]) <= int(ha[1]) - 6, "the down swing ends low, its follow-up up high (hand row %d vs %d)" % [hc[1], ha[1]])
	ok(float(a[0]["w"]) < 0.0 and float(c[0]["w"]) > 0.0, "the blade ends pointing down, then up (%s, %s)" % [a[0]["w"], c[0]["w"]])
	var ka := _keys(fig, "attacking")
	var kc := _keys(fig, "attacking.combo")
	ok(ka[-1][0] == kc[-1][0], "each ends on the same lead-out toward idle")
	var A := UvFolk.played("steady", UvFolk.weapon_set(fig))
	ok(String(A["attack_combo"]["frames"][-2]["stage"]) == "recoil" and String(A["attack_combo"]["frames"][0]["stage"]) == "anticipation", "the follow-up leads in and has its own lead-out (recoil, then settled)")
	var ctx := UvFolk.prepare(fig)
	var worst := 0
	var held := true
	for f: Array in FolkTreePose.table_timeline(fig, FolkTreePose.table_keys(fig, "attacking.combo"), 24):
		var cu := FolkTreePose.cut(fig, ctx, f[0], f[1])
		worst = maxi(worst, RT.pieces(cu))
		held = held and RT._held(cu, "weapon", "hand_r")
	ok(worst == 1 and held, "the follow-up in-betweens: one piece, the sword in hand (most pieces %d)" % worst)
	for n: String in ["attack", "thrust", "slam"]:
		ok(A.has(n + "_combo"), "%s has a follow-up" % n)
	var two := _with({"weapon": W + "claymore-nne-ai.png"})
	var held2 := true
	var c2 := UvFolk.prepare(two)
	for f: Array in _keys(two, "attacking.combo"):
		var cu := FolkTreePose.cut(two, c2, f[0], f[1])
		held2 = held2 and RT._held(cu, "weapon", "hand_r")
	ok(held2, "a two-hander's follow-up keeps both hands on it")


func test_combo_from_unit() -> void:
	var s := {}
	ok(FolkCombat.combo(s, &"attacking", 1000) == &"attacking", "a first attack: the attack")
	ok(FolkCombat.combo(s, &"attacking", 1800) == &"attacking.combo", "a second soon after: its follow-up")
	ok(FolkCombat.combo(s, &"heavy", 2600) == &"heavy", "a third: the first swing again")
	ok(FolkCombat.combo(s, &"attacking", 3000) == &"attacking.combo", "and the follow-up")
	ok(FolkCombat.combo(s, &"attacking", 9000) == &"attacking", "long after: a fresh attack")
	ok(FolkCombat.combo(s, &"cast", 9100) == &"cast" and FolkCombat.combo(s, &"attacking", 9200) == &"attacking.combo", "a cast is no attack and doesn't break the count")
	var u := _orc_unit()
	ok(u.folk_tree != null, "a folk unit on the live tree")
	ok(u.animate(&"attacking") == &"attacking", "battle: the unit swings")
	var p1: Dictionary = (u.folk_tree.current.get("pose", {}) as Dictionary).duplicate()
	ok(u.animate(&"attacking") == &"attacking.combo" and u.sprite.animation == &"attacking.combo", "battle: its next attack plays the follow-up (%s)" % u.sprite.animation)
	u.sprite.frame = 5
	u.folk_tree.sync_host()
	var hand_follow: Array = _an(u.folk_tree.fig, u.folk_tree.current["pose"])["hand_r"]
	ok(u.animate(&"attacking") == &"attacking", "and the one after, the down swing again")
	u.sprite.frame = 5
	u.folk_tree.sync_host()
	var hand_down: Array = _an(u.folk_tree.fig, u.folk_tree.current["pose"])["hand_r"]
	ok(int(hand_follow[1]) < int(hand_down[1]), "the tree draws the follow-up's swing high, the attack's low (%d, %d)" % [hand_follow[1], hand_down[1]])
	ok(u.animate(&"attacking", {"crit": true}) == &"attacking.combo!", "a crit on a follow-up: flourished")
	ok(not p1.is_empty(), "posed")
	u.queue_free()


# ---- flourishes, glint and gleam ----
func test_flourish_by_tags() -> void:
	var dag := _with({"weapon": W + "dagger-nne-ai.png"})
	var sw := _with({"weapon": SWORD})
	ok(FolkCombat.kind_of(dag) == "spin" and FolkCombat.kind_of(_with({"weapon": W + "wand-nne-ai.png"})) == "spin", "a dagger and a wand spin")
	ok(FolkCombat.kind_of(sw) == "point" and FolkCombat.kind_of(_with({"weapon": W + "claymore-nne-ai.png"})) == "point", "swords point")
	ok(FolkCombat.kind_of(_with({"weapon": W + "maul-nne-ai.png"})) == "heft", "a maul is hefted")
	ok(FolkCombat.kind_of(_with({"weapon": W + "orb-nne-ai.png"})) == "raise" and FolkCombat.kind_of(_with({"weapon": W + "staff-nne-ai.png"})) == "raise", "an orb and a staff are raised")
	ok(FolkCombat.kind_of(_orc(), true) == "raise", "a cast flourish with a focus in either hand: raised")
	ok(FolkItems.has(SWORD, "glint") and FolkItems.has(W + "orb-nne-ai.png", "glint") and FolkItems.has(W + "wand-nne-ai.png", "glint"), "sword, orb, wand: glint")
	ok(FolkItems.has(W + "holy-symbol-nne-ai.png", "gleam") and FolkItems.has(W + "tome-nne-ai.png", "gleam") and not FolkItems.has(W + "holy-symbol-nne-ai.png", "glint"), "symbol, tome: gleam")
	# the dagger's spin: grip turns with a smear, then the glint
	var T := UvFolk.tables(dag, &"dagger")
	var subs: Array = T["attacking!"]["frames"]
	var grips: Array = []
	var shines: Array = []
	for s: Dictionary in subs:
		if s.has("smear"):
			grips.append(int(s.get("grip", 0)))
		if s.has("shine"):
			shines.append(int(s["shine"]))
	ok(grips == [4, 8, 12, 16] and shines == [0, 1, 2], "the dagger spins a turn in four steps, smeared, then glints (%s %s)" % [grips, shines])
	ok(subs.size() > (T["attacking"]["frames"] as Array).size(), "the flourish is inserted (%d frames, %d plain)" % [subs.size(), (T["attacking"]["frames"] as Array).size()])
	var t := FolkTree.new()
	t.build(dag)
	var smeared := 0
	var plain := 0
	for s: Dictionary in subs:
		t.pose(UvFolk.pose_of(dag, s), s)
		if s.has("smear"):
			smeared += 1 if not t.smear_px.is_empty() else 0
		elif not s.has("shine"):
			plain += 1 if not t.smear_px.is_empty() and t._smear.visible else 0
	ok(smeared >= 3, "the spin smears on the live tree, though the figure tags nothing (%d of 4)" % smeared)
	t.free()
	# the sword: the point brought level and held, glinting
	var ts := UvFolk.tables(sw, &"blade")
	var pt: Dictionary = {}
	for s: Dictionary in ts["attacking!"]["frames"]:
		if String(s.get("set", "")) == "point" and int(s.get("shine", -1)) == 2:
			pt = s
	ok(not pt.is_empty(), "the sword's flourish: the point held")
	if pt.is_empty():
		return
	var pose := UvFolk.pose_of(sw, pt)
	var an := _an(sw, pose)
	ok(float(pose["w"]) == 0.0 and int(an["hand_r"][0]) >= 5, "the blade level, the arm out before it (hand at %s)" % [an["hand_r"]])
	var ctx := UvFolk.prepare(sw)
	var c := FolkTreePose.cut(sw, ctx, pose, pt)
	var gl: Dictionary = _layer(c, "shine@main").get("px", {})
	ok(gl.size() == 5, "a star glints at its tip (%d px)" % gl.size())
	var c0 := FolkTreePose.cut(sw, ctx, pose, pt.merged({"shine": 0}, true))
	var g0: Dictionary = _layer(c0, "shine@main").get("px", {})
	var wpx: Dictionary = _layer(c0, "weapon")["px"]
	ok(g0.size() == 1 and wpx.has(g0.keys()[0]), "before it, a highlight runs along the blade (on its pixels)")
	ok(RT.pieces(c) == 1 and RT._held(c, "weapon", "hand_r"), "pointing, held and attached")
	# the orc: the sword and the orb both glint; a symbol gleams
	var orc := _orc()
	var to := UvFolk.tables(orc, &"blade")
	var oc := UvFolk.prepare(orc)
	var both := false
	for s: Dictionary in to["attacking!"]["frames"]:
		if int(s.get("shine", -1)) == 1:
			var cu := FolkTreePose.cut(orc, oc, UvFolk.pose_of(orc, s), s)
			both = not _layer(cu, "shine@main").is_empty() and not _layer(cu, "shine@off").is_empty()
	ok(both, "the orc's sword and orb glint together")
	var cl := UvFigure.json("res://Assets/uv/folk/runtime/u-orc-cleric-symbol-ai.json")
	var tc := UvFolk.tables(cl, StringName(String(cl.get("held", ""))))
	ok(tc.has("cast!"), "a caster's cast has a flourished copy")
	var ccx := UvFolk.prepare(cl)
	var soft := false
	var from_cast := false
	for s: Dictionary in tc["cast!"]["frames"]:
		if String(s["a"]) in ["staff_raise", "invoke_raise", "cleric_bless", "invoke_coalesce"]:
			from_cast = true
		if int(s.get("shine", -1)) == 1:
			var cu := FolkTreePose.cut(cl, ccx, UvFolk.pose_of(cl, s), s)
			for nm: String in ["shine@main", "shine@off"]:
				for k: Vector2i in _layer(cu, nm).get("px", {}):
					if (_layer(cu, nm)["px"][k] as Color).a < 0.99:
						soft = true
	ok(from_cast, "the cast flourish reuses the composed cast's peak and flash")
	ok(soft, "the holy symbol gleams: a soft halo")


# ---- knee bend ----
static func _bend(fig: Dictionary) -> int:
	var c := FolkTreePose.cut(fig, UvFolk.prepare(fig), UvFolk.pose_of(fig, {"a": "idle", "k": 0}))
	var J: Dictionary = c["joints"]
	return (J["knee_r"] as Vector2i).x - ((J["hip_r"] as Vector2i).x + (J["ankle_r"] as Vector2i).x) / 2


func test_knee_bend() -> void:
	var plain := _base()
	var p := UvFolk.pose_of(plain, {"a": "idle", "k": 0})
	ok(FolkBuild.postured(plain, p) == p, "no build: today's look")
	ok(FolkBuild.BUILD.has("knee") and int(FolkBuild.BUILD["knee"]) == 0, "knee is a build key (0 by default)")
	var hunch := _with({"build": {"posture": 3}})
	var knee := _with({"build": {"knee": 3}})
	var ph := UvFolk.pose_of(hunch, {"a": "idle", "k": 0})
	ok(float(ph["ll"][0]) - float(p["ll"][0]) == 2 * FolkBuild.KNEE_POSTURE, "a high hunch bends the knees")
	ok(_bend(hunch) >= _bend(plain) + 1 and _bend(knee) >= _bend(plain) + 1, "bent: the knee further ahead of the hip and foot (plain %d, hunch %d, knee 3: %d)" % [_bend(plain), _bend(hunch), _bend(knee)])
	ok(_pelvis(knee) > _pelvis(plain), "it sinks as the legs bend (pelvis row %d, straight %d)" % [_pelvis(knee), _pelvis(plain)])
	var c := FolkTreePose.cut(knee, UvFolk.prepare(knee), UvFolk.pose_of(knee, {"a": "walk", "k": 2}))
	ok(RT.pieces(c) == 1, "a bent walk stays in one piece")
	ok(_low(c) == _low(FolkTreePose.cut(plain, UvFolk.prepare(plain), UvFolk.pose_of(plain, {"a": "walk", "k": 2}))), "its feet on the ground (row %d)" % _low(c))
	ok(FolkBuildUi.KEYS.any(func(r: Array) -> bool: return r[0] == "knee"), "Bioforge has a Knees control")


static func _pelvis(fig: Dictionary) -> int:
	return (FolkTreePose.cut(fig, UvFolk.prepare(fig), UvFolk.pose_of(fig, {"a": "idle", "k": 0}))["joints"]["pelvis"] as Vector2i).y


static func _low(c: Dictionary) -> int:
	var low := 0
	for L: Dictionary in c["layers"]:
		for k: Vector2i in L["px"]:
			low = maxi(low, k.y)
	return low


# ---- holds by state ----
static func _hand(fig: Dictionary, hand := "hand_r", anim := "idle", k := 0) -> Array:
	return _an(fig, UvFolk.pose_of(fig, {"a": anim, "k": k}))[hand]


func test_hold_by_state() -> void:
	var base := _with({"weapon": SWORD})
	var mods := {"none": [], "alert": ["alert"], "paranoid": ["paranoid"], "drowsy": ["drowsy"], "both": ["drowsy", "paranoid"], "relaxed": ["relaxed"]}
	var y := {}
	var w := {}
	for m: String in mods:
		var f := _with({"modifiers": mods[m]}, base)
		y[m] = int(_hand(f)[1])
		w[m] = float(UvFolk.pose_of(f, {"a": "idle", "k": 0})["w"])
	ok(y["paranoid"] < y["alert"] and y["alert"] < y["none"] and y["none"] <= y["relaxed"] and y["relaxed"] <= y["drowsy"] and y["none"] < y["drowsy"], "the hand: paranoid highest, alert, none, relaxed, drowsy lowest (%s)" % y)
	ok(w["paranoid"] > w["alert"] and w["alert"] > w["none"] and w["none"] > w["relaxed"] and w["relaxed"] > w["drowsy"], "the point: up when wary, slack when tired (%s)" % w)
	ok(y["both"] > y["paranoid"] and y["both"] < y["drowsy"], "drowsy and paranoid: in between (%d of %d..%d)" % [y["both"], y["paranoid"], y["drowsy"]])
	var orc := _orc()
	var up := _with({"modifiers": ["paranoid"]}, orc)
	ok(int(_hand(up, "hand_l")[1]) <= int(_hand(orc, "hand_l")[1]), "the off hand's orb no lower when wary")
	FolkHold.clear_face = false  # (kept clear of the small orc's face, both holds come down to its chin's edge: folk_hold.gd clear_of_face)
	ok(int(_hand(up, "hand_l")[1]) < int(_hand(orc, "hand_l")[1]), "the off hand's orb raised too")
	FolkHold.clear_face = true
	var a0 := UvFolk.pose_of(base, {"a": "attack", "k": 3})
	ok(UvFolk.pose_of(_with({"modifiers": ["paranoid"]}, base), {"a": "attack", "k": 3}) == a0, "a blow swings as it always does")
	var two := _with({"weapon": W + "claymore-nne-ai.png"})
	var two_up := _with({"modifiers": ["alert"]}, two)
	ok(int(_hand(two_up)[1]) < int(_hand(two)[1]), "a two-hander held higher")
	var c2 := FolkTreePose.cut(two_up, UvFolk.prepare(two_up), UvFolk.pose_of(two_up, {"a": "idle", "k": 0}))
	ok(RT._held(c2, "weapon", "hand_r") and RT._held(c2, "weapon", "hand_l"), "both hands still on it")
	var bare := _with({"modifiers": ["paranoid"]})
	ok(int(_hand(bare)[1]) < int(_hand(_base())[1]), "bare fists come up too")
	var u := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Folk")
	var d := UvDoll.new()
	d.figure = "res://Assets/uv/folk/figures/t0-tavern-ai.json"
	u.doll = d
	u.afflict(load("res://Effects/wary.tres"), 2)
	var dd := DollLook.dressed(u)
	ok(dd is UvDoll and (dd as UvDoll).modifiers.has(&"alert") and not d.modifiers.has(&"alert"), "a wary unit holds its weapon alert (its doll untouched)")
	u.free()


# ---- float ----
func test_float() -> void:
	var f := _with({"modifiers": ["float"], "weapon": SWORD})
	var g := _with({"weapon": SWORD})
	var ctx := UvFolk.prepare(f)
	var airs := {}
	for k in 8:
		var p := UvFolk.pose_of(f, {"a": "idle", "k": k})
		airs[float(p["air"])] = true
		var c := FolkTreePose.cut(f, ctx, p)
		var low := _low(c)
		ok(low <= _low(FolkTreePose.cut(g, UvFolk.prepare(g), UvFolk.pose_of(g, {"a": "idle", "k": k}))) - 3, "idle %d: off the ground (lowest row %d)" % [k, low])
		ok(RT.pieces(c) == 1, "idle %d: one piece" % k)
	ok(airs.size() == 2, "a slow bob (%s)" % [airs.keys()])
	ok(_bend(f) >= _bend(g), "legs hanging, knees a little bent (%d)" % _bend(f))
	var pw := UvFolk.pose_of(f, {"a": "walk", "k": 2})
	var pi := UvFolk.pose_of(f, {"a": "idle", "k": 2})
	ok(pw["ll"] != pi["ll"] and float(pw["lean"]) > float(UvFolk.pose_of(g, {"a": "walk", "k": 2}).get("lean", 0)), "walking it drifts: legs trailing, leaning in")
	var pd := UvFolk.pose_of(f, {"a": "defeated", "k": 3})
	ok(pd == UvFolk.pose_of(g, {"a": "defeated", "k": 3}), "it falls as anyone does")


# ---- samples (FOLK_CAPTURE=<dir>) ----
func test_samples() -> void:
	var dir := OS.get_environment("FOLK_CAPTURE")
	if dir == "":
		ok(true, "no capture asked")
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var orc := _orc()
	var fighter := _with({"weapon": SWORD, "textures": _base()["textures"] + ["Assets/uv/pieces/folk/cuirass-ai.png"], "part_tags": {"arm_r": ["fast_motion=2"]}})
	var rogue := _with({"weapon": W + "dagger-nne-ai.png"})
	var cleric := UvFigure.json("res://Assets/uv/folk/runtime/u-orc-cleric-symbol-ai.json")
	var jobs := [
		["combo", 0, fighter, ["attacking", "attacking.combo", "attacking", "attacking.combo"]],
		["combo", 1, orc, ["attacking", "attacking.combo", "attacking", "attacking.combo"]],
		["combo", 2, _with({"weapon": W + "maul-nne-ai.png"}), ["heavy", "heavy.combo", "heavy", "heavy.combo"]],
		["combo", 3, rogue, ["agile", "agile.combo", "agile", "agile.combo"]],
		["crit", 0, fighter, ["attacking!"]],
		["crit", 1, rogue, ["attacking!"]],
		["crit", 2, orc, ["attacking!"]],
		["crit", 3, cleric, ["cast!"]],
		["crit", 4, _with({"weapon": W + "maul-nne-ai.png"}), ["heavy!"]],
		["float", 0, _with({"modifiers": ["float"], "weapon": W + "wand-nne-ai.png", "species": "elf"}), ["idle", "idle", "walk", "walk", "attacking"]],
		["float", 1, _with({"modifiers": ["float"], "offhand": W + "orb-nne-ai.png", "species": "halfling"}), ["idle", "idle", "walk", "walk", "cast"]],
	]
	for j: Array in jobs:
		var t := FolkTree.new()
		t.build(j[2])
		var n := 0
		for an: String in j[3]:
			t.play(an, 24.0)
			for i in t.frame_count():
				t._i = i
				t._pose_frame(t._frames[i])
				t.render_fx().save_png("%s/%s__%02d__%03d.png" % [dir, j[0], j[1], n])
				n += 1
		t.free()
	# side by side stills: knees, holds
	var rows := {
		"knee": [_base(), _with({"build": {"posture": 3}}), _with({"build": {"posture": 3, "knee": 2}}), _with({"build": {"knee": 3}})],
		"hold": [_with({"weapon": SWORD}), _with({"weapon": SWORD, "modifiers": ["paranoid"]}), _with({"weapon": SWORD, "modifiers": ["drowsy"]}),
			_with({"weapon": SWORD, "modifiers": ["drowsy", "paranoid"]}), _with({"modifiers": ["paranoid"]}, orc), _with({"modifiers": ["drowsy"]}, orc)],
	}
	for r: String in rows:
		var col := 0
		for f: Dictionary in rows[r]:
			var t := FolkTree.new()
			t.build(f)
			t.play("idle", 8.0)
			for i in t.frame_count():
				t._i = i
				t._pose_frame(t._frames[i])
				t.render().save_png("%s/%s__%02d__%03d.png" % [dir, r, col, i])
			t.free()
			col += 1
	ok(true, "samples written to %s" % dir)
