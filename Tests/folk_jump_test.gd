extends Test

# The jump attack (docs/folk/combat.md "Jump attack"; Jackson, 2026-12-28: "animation for 1.5h jump attack: unit tenses, crouches, smeared
# jump > unit in the air 1-2 hands above head with weapon raised above, mouth open > then smeared landing attack with unit ending in near
# knelt position, weapon ending in front held low, face tilted down such that hair covers it/face > recover / for 1h version use 1 hand with
# other adjusting for leverage / still holding offhand").

const RT := "res://Assets/uv/folk/runtime/%s.json"
const FF := "res://Assets/uv/folk/figures/%s.json"
const BASTARD := "Assets/parts/weapon/bastard-sword-nne-ai.png"
const STAGES := ["tense", "tense_hold", "coil", "launch", "rise", "peak", "swing", "strike", "land", "kneel", "kneel_hold", "rise_up", "recover"]


# The three sample figures: the curly fighter with a bastard sword in both hands (no off-hand item), with her sword and shield, the orc
# with its sword and orb.
static func _figs() -> Array:
	var two := UvFigure.json(RT % "u-fighter-curly-ai")
	two["weapon"] = BASTARD
	two.erase("offhand")
	return [["two hands", two], ["sword and shield", UvFigure.json(RT % "u-fighter-curly-ai")], ["sword and orb", UvFigure.json(RT % "u-orc-tiara-ai")]]


static func _tree(fig: Dictionary) -> FolkTree:
	fig["held"] = String(FolkSmooth.held_of(fig))
	var t := FolkTree.new()
	t.build(fig)
	return t


# Every drawing as the tree plays it: [{joints, phase, stage, key, smear, pose, cut, img}].
static func _drawings(t: FolkTree, an: String) -> Array:
	t.play(an)
	var sched := FolkTreePose.table_schedule(t.fig, t.table, t.fps)
	var out: Array = []
	for i in t.frame_count():
		t._i = i
		t._pose_frame(t._frames[i])
		var sub: Dictionary = t._frames[i][1]
		var pz: Dictionary = t._frames[i][0]
		out.append({"joints": (t.current["joints"] as Dictionary).duplicate(), "phase": String(sub.get("phase", "")),
			"stage": String(pz.get("stage", "")), "key": int(sched[i].get("step", 0)) == 0, "smear": not t.smear_px.is_empty(),
			"pose": t.current["pose"], "cut": t.current, "img": t.render()})
	return out


static func _jump(a: Dictionary, b: Dictionary) -> int:
	var m := 0
	for j: String in b:
		if a.has(j):
			var d: Vector2i = b[j] - a[j]
			m = maxi(m, maxi(absi(d.x), absi(d.y)))
	return m


# The lowest drawn row of the body (not the hand items, not the smear) in a cut.
static func _feet(cut: Dictionary) -> int:
	var lo := -999
	for L: Dictionary in cut["layers"]:
		var nd := String(L["node"])
		if nd.begins_with("knee") or nd.begins_with("ankle") or nd.begins_with("hip"):
			for k: Vector2i in L["px"]:
				lo = maxi(lo, k.y)
	return lo


static func _key(D: Array, stage: String) -> Dictionary:
	for d: Dictionary in D:
		if d["key"] and d["stage"] == stage:
			return d
	return {}


# One jump_attack for every figure, two-handed for a hand-and-a-half weapon in both hands (and a two-hander), one-handed otherwise; every
# stage in order, phased: in, the launch, the strike, out, the settle back to the idle's first key.
func test_built_from_the_grip() -> void:
	var F := _figs()
	for e: Array in F:
		var fig: Dictionary = e[1]
		var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig, FolkSmooth.held_of(fig)))
		ok(A.has("jump_attack"), "%s: a jump attack" % e[0])
		var fr: Array = A["jump_attack"]["frames"]
		var stg: Array = fr.map(func(f: Dictionary) -> String: return String(f.get("stage", "")))
		ok(stg == STAGES, "%s: tense, crouch, launch, air, strike, kneel, recover (%s)" % [e[0], stg])
		var two := fr.all(func(f: Dictionary) -> bool: return f.get("two", false))
		ok(two == (e[0] == "two hands"), "%s: %s" % [e[0], "both hands on the weapon" if two else "one hand on it, the other its own (own_hand)"])
		var T := UvFolk.tables(fig, FolkSmooth.held_of(fig))
		var ph: Array = []
		for s: Dictionary in T["jump_attack"]["frames"]:
			if ph.is_empty() or ph[-1] != String(s.get("phase", "")):
				ph.append(String(s.get("phase", "")))
		ok(ph == ["in", "launch", "in", "strike", "out", "settle"], "%s: phases %s" % [e[0], ph])
		ok(FolkRate.hit_key(T["jump_attack"]["frames"]) == T["jump_attack"]["frames"].map(func(s: Dictionary) -> String: return String(s.get("phase", ""))).rfind("strike"),
				"%s: the blow lands on the landing strike, not the launch" % e[0])
	var claymore := UvFigure.json(FF % "l-twohand-claymore-ai")
	ok(FolkCombat.jump_two(UvFolk.weapon_set(claymore, FolkSmooth.held_of(claymore))), "a two-hander jumps two-handed")
	ok(not FolkCombat.jump_two("bow"), "a bow jumps one-handed (combat.jump.one_sets)")
	var R: Dictionary = PartData.table("anims")
	var rule: Array = (R["actions"]["rules"] as Array).filter(func(r: Dictionary) -> bool: return r.get("action") == "jump_attack")
	ok(not rule.is_empty() and (rule[0]["when"] as Array).has("jump") and (rule[0]["when"] as Array).has("offensive"), "an offensive jump skill plays it (anims.json actions)")
	ok((R["fallbacks"] as Dictionary).has("jump_attack"), "a figure without it plays its heavy attack (fallbacks)")


# In the air: 4 to 8 px off the ground at the top, the mouth open (a scream), the weapon raised; two-handed, both hands on it above the
# shoulders; one-handed, the other arm out for balance holding its item.
func test_in_the_air() -> void:
	for e: Array in _figs():
		var t := _tree(e[1])
		var D := _drawings(t, "jump_attack")
		var ground := _feet(D[0]["cut"])
		var top := 0
		for d: Dictionary in D:
			top = maxi(top, ground - _feet(d["cut"]))
		ok(top >= 4 and top <= 8, "%s: the leap's top %d px off the ground (4..8)" % [e[0], top])
		var pk := _key(D, "peak")
		var p: Dictionary = pk["pose"]
		ok(String(p.get("mouth", "")) == "scream" and float(p.get("air", 0)) >= 4.0, "%s: at the peak, mouth open, air %s" % [e[0], p.get("air")])
		var fr: Dictionary = UvFolk.bones(FolkBuild.body_of(t.fig), p)[1]
		var neck: Array = fr["neck"]
		if e[0] == "two hands":
			var hl: Array = fr["hand_l"]
			var hr: Array = fr["hand_r"]
			ok(p.get("two", false) and absi(int(hl[0]) - int(hr[0])) <= 3 and absi(int(hl[1]) - int(hr[1])) <= 3, "two hands: both hands together on the grip (%s, %s)" % [hl, hr])
			ok(int(hl[1]) < int(neck[1]) - 4 and int(hr[1]) < int(neck[1]) - 4, "two hands: raised over the head (hands %d, %d; neck %d)" % [hl[1], hr[1], neck[1]])
		else:
			var hr: Array = fr["hand_r"]
			ok(int(hr[1]) <= int(neck[1]) - 4, "%s: the weapon hand over the head (%d; neck %d)" % [e[0], hr[1], neck[1]])
			ok(float(p["al"][0]) < -60.0 and p.get("own_hand", false), "%s: the other arm thrown out behind for balance (%s)" % [e[0], p["al"]])
		ok(float(p.get("w", 0)) > 90.0 and float(p.get("w", 0)) < 180.0, "%s: the weapon raised above, point up and back (w %s)" % [e[0], p.get("w")])
		t.free()


# The off-hand item never leaves the hand: drawn in every drawing, moved with the arm (out in the air, braced low at the landing).
func test_offhand_kept() -> void:
	for e: Array in _figs().slice(1):
		var t := _tree(e[1])
		var D := _drawings(t, "jump_attack")
		var held := 0
		for d: Dictionary in D:
			for L: Dictionary in d["cut"]["layers"]:
				if String(L["name"]).begins_with("off") and not (L["px"] as Dictionary).is_empty():
					held += 1
					break
		ok(held == D.size(), "%s: its off-hand item drawn in all %d drawings (%d)" % [e[0], D.size(), held])
		var a: Array = _key(D, "peak")["pose"]["al"]
		var b: Array = _key(D, "kneel")["pose"]["al"]
		ok(float(a[0]) < -60.0 and float(b[0]) > 10.0, "%s: out for balance in the air (%s), braced forward on landing (%s)" % [e[0], a, b])
		t.free()


# Smears only on the launch (the body and the weapon springing up) and the landing strike.
func test_smear_only_launch_and_strike() -> void:
	for e: Array in _figs():
		var t := _tree(e[1])
		var D := _drawings(t, "jump_attack")
		var good := true
		var n := {"launch": 0, "strike": 0}
		for d: Dictionary in D:
			if d["smear"]:
				good = good and n.has(d["phase"])
				if n.has(d["phase"]):
					n[d["phase"]] += 1
		ok(good and n["launch"] >= 1 and n["strike"] >= 1, "%s: smears on the launch (%d) and the strike (%d), nowhere else" % [e[0], n["launch"], n["strike"]])
		t.free()


# The end: near knelt (low, the front thigh forward and the back knee down), the weapon in front held low, the face bowed and covered
# by the hair (no eye pixel showing where the idle shows them).
func test_kneel_face_down_covered() -> void:
	for e: Array in _figs():
		var t := _tree(e[1])
		var D := _drawings(t, "jump_attack")
		var kn := _key(D, "kneel_hold")
		var p: Dictionary = kn["pose"]
		var Bd := FolkBuild.body_of(t.fig)
		var f0: Dictionary = UvFolk.bones(Bd, D[0]["pose"])[1]
		var f1: Dictionary = UvFolk.bones(Bd, p)[1]
		var neck0: Array = f0["neck"]
		var neck1: Array = f1["neck"]
		ok(int(neck1[1]) - int(neck0[1]) >= 3, "%s: kneeling low (the neck %d px down)" % [e[0], int(neck1[1]) - int(neck0[1])])
		ok(float(p["lr"][0]) >= 60.0 and float(p["ll"][1]) <= -60.0, "%s: front thigh forward, back shin along the ground (%s, %s)" % [e[0], p["lr"], p["ll"]])
		var hand: Array = f1["hand_r"]
		var foot: Array = f1["foot_l"]
		ok(float(p.get("w", 0)) < -20.0 and float(p.get("w", 0)) > -90.0 and int(hand[0]) > int(foot[0]) + 2, "%s: the weapon held low in front, point down (w %s; hand %d, back foot %d)" % [e[0], p.get("w"), hand[0], foot[0]])
		ok(int(p.get("roll", 0)) < 0 and int(p.get("gaze", 0)) == 12 and int(p.get("veil", 0)) > 0, "%s: the head bowed, looking down, the fringe let fall" % e[0])
		var shown := 0
		var eyes := 0
		var img: Image = kn["img"]
		for L: Dictionary in kn["cut"]["layers"]:
			if String(L["name"]).begins_with("eyes"):
				for k: Vector2i in L["px"]:
					eyes += 1
					var c: Color = L["px"][k]
					if k.x >= 0 and k.y >= 0 and k.x < img.get_width() and k.y < img.get_height() and img.get_pixelv(k) == c and c.a8 > 0:
						shown += 1
		var idle_eyes := 0
		for L: Dictionary in D[0]["cut"]["layers"]:
			if String(L["name"]).begins_with("eyes"):
				idle_eyes += (L["px"] as Dictionary).size()
		ok(idle_eyes > 0 and shown == 0, "%s: the face under the hair (%d of %d eye pixels show; %d at rest)" % [e[0], shown, eyes, idle_eyes])
		t.free()


# The veil only over the face: every pixel it draws lies on the face, and a head with no hair on its face gets none.
func test_veil_on_the_face() -> void:
	var t := _tree(_figs()[0][1])
	var D := _drawings(t, "jump_attack")
	var kn := _key(D, "kneel_hold")
	var face := {}
	var veil := {}
	for L: Dictionary in kn["cut"]["layers"]:
		if String(L["node"]) == "head" and (String(L["name"]) == "face" or String(L["name"]).begins_with("eyes") or String(L["name"]) == "face_shade"):
			face.merge(L["px"])
		if String(L["name"]) == "hair_veil":
			veil.merge(L["px"])
	ok(not veil.is_empty() and veil.keys().all(func(k: Vector2i) -> bool: return face.has(k)), "the veil (%d px) lies on the face only" % veil.size())
	t.free()
	var placed: Array = [{"name": "face", "node": "head", "px": {Vector2i(0, 0): Color.WHITE, Vector2i(0, 1): Color.WHITE}}]
	FolkTreePose.veiled(placed, 3)
	ok(placed.size() == 1, "no hair, no veil")


# Recover back to idle: idle > jump_attack > idle joins with no snap (at most 1 px), the last drawing the idle's first pixel for pixel.
func test_recover_to_idle() -> void:
	for e: Array in _figs():
		var t := _tree(e[1])
		var I := _drawings(t, "idle")
		var D := _drawings(t, "jump_attack")
		ok(_jump(I[0]["joints"], D[0]["joints"]) <= 1, "%s: starts from the idle's first key" % e[0])
		ok((D[-1]["img"] as Image).get_data() == (I[0]["img"] as Image).get_data(), "%s: ends on the idle's first drawing exactly" % e[0])
		var worst := 0
		for i in range(1, D.size()):
			if D[i]["phase"] in ["settle", "out"] and D[i - 1]["phase"] in ["settle", "out"]:
				worst = maxi(worst, _jump(D[i - 1]["joints"], D[i]["joints"]))
		ok(worst <= 3, "%s: the recovery walks in small steps (worst %d px)" % [e[0], worst])
		t.free()


# The smoothness check stays clean over the jump attack.
func test_smooth_clean() -> void:
	var bad := 0
	var said: Array = []
	for e: Array in _figs():
		var r := FolkSmooth.survey(e[1], ["jump_attack"], 2)
		for k: String in r["counts"]:
			bad += int(r["counts"][k])
			if int(r["counts"][k]) > 0:
				said.append("%s %s %s" % [e[0], k, r["some"][k]])
	ok(bad == 0, "no reversal, leap, drift or seam (%s)" % ", ".join(PackedStringArray(said)))
