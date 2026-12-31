extends Test

# Attack phases, combos and reels (docs/folk/combat.md "Attack phases", "Reels"; Jackson, 2026-12-28: "for physical attack animations,
# start and end each part with low motion > high motion (blurred or smudged etc, the "slash") > low motion (end position / inertia, physics
# bounce on hair and fabric rebalance if needed) / combo animation must seamlessly transition from previous attack, transition frames OK";
# "particularly noticable for hurt animations: head needs to tilt, not just move backwards and upwards. / decrease extent head moves
# backwards / in general, lower fps somewhat without dropping frames per animation").

const FF := "res://Assets/uv/folk/figures/%s.json"
const RT := "res://Assets/uv/folk/runtime/%s.json"
const FIGS := [["sword", RT, "u-fighter-curly-ai"], ["greatsword", FF, "l-twohand-claymore-ai"], ["dagger", FF, "p-rogue-ai"],
	["maul", FF, "l-twohand-maul-ai"]]


static func _fig(e: Array) -> Dictionary:
	return UvFigure.json(String(e[1]) % String(e[2]))


# Every drawing of an animation as a tree plays it at its draw rate: [{joints, phase, dur, smear, sub, pose}].
static func _drawings(t: FolkTree, an: String) -> Array:
	t.play(an)
	var out: Array = []
	for i in t.frame_count():
		t._i = i
		t._pose_frame(t._frames[i])
		var sub: Dictionary = t._frames[i][1]
		out.append({"joints": (t.current["joints"] as Dictionary).duplicate(), "phase": String(sub.get("phase", "")), "dur": float(t.durs[i]),
			"smear": not t.smear_px.is_empty(), "sub": sub, "pose": t.current["pose"], "img": t.render()})
	return out


static func _jump(a: Dictionary, b: Dictionary) -> int:
	var m := 0
	for j: String in b:
		if a.has(j):
			var d: Vector2i = b[j] - a[j]
			m = maxi(m, maxi(absi(d.x), absi(d.y)))
	return m


# Low > strike > low: the slow phases' drawings step less and last longer than the strike's; every physical attack and follow-up of every
# weapon set has all three phases and the settle.
func test_phases_slow_fast_slow() -> void:
	var said: Array = []
	var all := true
	for e: Array in FIGS:
		var fig := _fig(e)
		var t := FolkTree.new()
		t.build(fig)
		for an: String in ["attacking", "attacking.combo", "heavy"]:
			var D := _drawings(t, an)
			var step := {"in": [0, 0], "strike": [0, 0], "out": [0, 0], "settle": [0, 0]}
			var dur := {"in": 0.0, "strike": 0.0}
			var n := {"in": 0, "strike": 0}
			for i in range(1, D.size()):
				var ph: String = D[i]["phase"]
				if step.has(ph):
					step[ph][0] += _jump(D[i - 1]["joints"], D[i]["joints"])
					step[ph][1] += 1
				if dur.has(ph):
					dur[ph] += float(D[i]["dur"])
					n[ph] += 1
			var mean := func(ph: String) -> float: return float(step[ph][0]) / maxf(1.0, float(step[ph][1]))
			var good: bool = step["in"][1] > 0 and step["strike"][1] > 0 and step["out"][1] > 0 and step["settle"][1] > 0
			good = good and mean.call("in") < mean.call("strike") and mean.call("out") < mean.call("strike") and mean.call("settle") < mean.call("strike")
			good = good and dur["in"] / maxf(1, n["in"]) > dur["strike"] / maxf(1, n["strike"])
			all = all and good
			if an == "attacking":
				said.append("%s in %.1f strike %.1f out %.1f settle %.1f px" % [e[0], mean.call("in"), mean.call("strike"), mean.call("out"), mean.call("settle")])
		t.free()
	ok(all, "every attack and follow-up: small slow steps, the strike's big fast ones, small steps out and the settle (%s)" % ", ".join(PackedStringArray(said)))
	var fig := _fig(FIGS[0])
	var T := UvFolk.tables(fig, FolkSmooth.held_of(fig))
	var phased := true
	for n: String in T:
		if n.begins_with("attack") or n.begins_with("thrust") or n.begins_with("slam") or n.begins_with("heavy") or n.begins_with("agile"):
			var fr: Array = T[n]["frames"]
			phased = phased and fr.any(func(s: Dictionary) -> bool: return s.get("phase") == "strike") and String((fr[-1] as Dictionary).get("phase")) == "settle"
	ok(phased, "every attack table (attack, thrust, slam, the plays, their flourishes and follow-ups) is phased")


# The strike's drawings smear the weapon (and the weapon arm); nothing smears in the slow phases, a figure's own fast_motion tags included.
func test_smear_only_in_the_strike() -> void:
	var ok_all := true
	var some := 0
	for e: Array in FIGS + [["orc", RT, "u-orc-tiara-ai"]]:
		var fig := _fig(e)
		var t := FolkTree.new()
		t.build(fig)
		for an: String in ["attacking", "attacking.combo"]:
			for d: Dictionary in _drawings(t, an):
				if d["smear"]:
					ok_all = ok_all and d["phase"] == "strike"
					some += 1
		t.free()
	ok(ok_all and some >= 8, "smears only on strike drawings (%d of them), none winding up or settling (the orc's tagged sword arm too)" % some)


# The settle: the hair (and curls, a robe's hem) thrown the strike's way, back, then still on the end pose: the idle's first key.
func test_settle_bounce_then_still() -> void:
	var fig := _fig(FIGS[0])
	var T := UvFolk.tables(fig, FolkSmooth.held_of(fig))
	var fr: Array = T["attacking"]["frames"]
	var st: Array = fr.filter(func(s: Dictionary) -> bool: return s.get("phase") == "settle")
	ok(st.size() == 3, "three settle keys (%d)" % st.size())
	var s0: Dictionary = st[0].get("settle", {})
	var s1: Dictionary = st[1].get("settle", {})
	ok(s0.has("hair") and s1.has("hair") and s0["hair"][0] != s1["hair"][0] and int(s0["hair"][1]) > int(s1["hair"][1]),
			"the hair thrown on, then back less (%s, %s)" % [s0.get("hair"), s1.get("hair")])
	ok(int(s0.get("sway", 0)) * int(s1.get("sway", 0)) < 0 and int(s0.get("hem", 0)) * int(s1.get("hem", 0)) < 0, "curls and hem swing and swing back")
	ok(not (st[2] as Dictionary).has("settle") and (st[2] as Dictionary).get("a") == T["idle"]["frames"][0].get("a") and int((st[2] as Dictionary).get("k")) == int(T["idle"]["frames"][0].get("k")),
			"then still, on the idle's first key")
	var t := FolkTree.new()
	t.build(fig)
	var D := _drawings(t, "attacking")
	var I := _drawings(t, "idle")
	ok((D[-1]["img"] as Image).get_data() == (I[0]["img"] as Image).get_data(), "the attack's last drawing is the idle's first, pixel for pixel")
	var S := D.filter(func(d: Dictionary) -> bool: return d["phase"] == "settle")
	ok((S[0]["img"] as Image).get_data() != (D[-1]["img"] as Image).get_data(), "the settle moves (the arm past the end pose, the hair, the curls)")
	t.free()
	var robe := UvFigure.json(FF % "e-robe-ai")
	var a := FolkTreePose.bones(FolkBuild.body_of(robe), FolkTreePose.dressed_pose(_ctx(robe), UvFolk.pose_of(robe, {"a": "idle", "k": 0})))
	var b := FolkTreePose.bones(FolkBuild.body_of(robe), FolkTreePose.dressed_pose(_ctx(robe), UvFolk.pose_plus(UvFolk.pose_of(robe, {"a": "idle", "k": 0}), {"hem": 1})))
	ok(_skirt_end(a) + 1.0 == _skirt_end(b), "a robe's hem swings a pixel (%s > %s)" % [_skirt_end(a), _skirt_end(b)])


static func _ctx(fig: Dictionary) -> Dictionary:
	var t := FolkTree.new()
	t.build(fig)
	var c: Dictionary = t.ctx
	t.free()
	return c


static func _skirt_end(ba: Array) -> float:
	for bone: Array in ba[0]:
		if String(bone[0]) == "s" and (int(bone[5]) & UvFolk.SKIRT) != 0:
			return float(bone[2][0])
	return -99.0


# attack > .combo > attack > .combo > idle (and heavy from the idle): no joint jumps at a boundary more than an in-between steps (1 px).
func test_combos_join_without_a_snap() -> void:
	var worst := 0
	var said: Array = []
	for e: Array in FIGS:
		var fig := _fig(e)
		var t := FolkTree.new()
		t.build(fig)
		var prev := {}
		for an: String in ["idle", "attacking", "attacking.combo", "attacking", "attacking.combo", "idle", "heavy", "heavy.combo", "idle"]:
			var D := _drawings(t, an)
			if not prev.is_empty():
				var j := _jump(prev, D[0]["joints"])
				worst = maxi(worst, j)
				if j > 1:
					said.append("%s >%s %d" % [e[0], an, j])
			prev = D[-1]["joints"]
		t.free()
	ok(worst <= 1, "every boundary at most 1 px (%s)" % (", ".join(PackedStringArray(said)) if not said.is_empty() else "worst %d" % worst))
	var st := {}
	var got: Array = []
	for i in 4:
		got.append(String(FolkCombat.combo(st, &"attacking", 1000 + i * 500)))
	ok(got == ["attacking", "attacking.combo", "attacking", "attacking.combo"], "Unit.animate's window: down, up, down, up (%s)" % [got])


# Reels tip the head against the blow; the head's own move on the neck stays within a pixel and never up; harder blows tip further.
func test_hurt_head_tilts() -> void:
	var fig := _fig(FIGS[0])
	var t := FolkTree.new()
	t.build(fig)
	var I := _drawings(t, "idle")
	var h0: Vector2i = I[0]["joints"]["head"]
	var D := _drawings(t, "hurt")
	var rolls: Array = D.map(func(d: Dictionary) -> int: return int((d["pose"] as Dictionary).get("roll", 0)))
	ok(rolls.max() >= 15 and rolls[-1] == 0, "hurt tips the head back (rolls %s), upright again by its end" % [rolls])
	var up := 0
	var back := 0
	for d: Dictionary in D:
		var dh: Vector2i = d["joints"]["head"] - h0
		up = mini(up, dh.y)
		back = mini(back, dh.x)
	ok(up == 0, "the head never rises (%d)" % up)
	var B: Array = (FolkCombat.C()["reel"] as Dictionary)["head"]
	var own := true
	for k in (UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig))["hurt"]["frames"] as Array).size():
		var p := UvFolk.pose_of(fig, {"a": "hurt", "k": k})
		var lk := String(p.get("look", "")) if p.get("look") else ""
		var d := Vector2i(int(p["head"][0]), int(p["head"][1])) + (UvFigure.look(lk) if lk != "" else Vector2i.ZERO)
		own = own and d.x >= int(B[0][0]) and d.x <= int(B[0][1]) and d.y >= int(B[1][0]) and d.y <= int(B[1][1]) and p.get("tilt") == null
	ok(own, "the head's own move on the neck within the cap %s, no tilt nudge" % [B])
	var reel: Dictionary = FolkCombat.C()["reel"]
	(UvFolk.R()["combat"] as Dictionary).erase("reel")
	FolkTree.forget()
	var t2 := FolkTree.new()
	t2.build(fig)
	var back0 := 0
	for d: Dictionary in _drawings(t2, "hurt"):
		back0 = mini(back0, (d["joints"]["head"] - h0).x)
	t2.free()
	UvFolk.R()["combat"]["reel"] = reel
	FolkTree.forget()
	ok(back > back0, "the head goes back less than before (%d px, was %d)" % [-back, -back0])
	var hf := func(k: float) -> int:
		var st: Array = FolkFx.scaled(UvFolk.effect("hit_front")["steps"], k).map(func(x: Dictionary) -> Dictionary: return FolkCombat.reeled(x))
		return int((st[0] as Dictionary).get("roll", 0))
	var hb: Array = FolkFx.scaled(UvFolk.effect("hit_back")["steps"], 1.0).map(func(x: Dictionary) -> Dictionary: return FolkCombat.reeled(x))
	ok(hf.call(1.8) > hf.call(0.5) and hf.call(0.5) > 0 and int((hb[0] as Dictionary).get("roll", 0)) < 0,
			"a harder blow tips it further (hit_front %d at 0.5, %d at 1.8); from behind it tips forward (%d)" % [hf.call(0.5), hf.call(1.8), (hb[0] as Dictionary).get("roll", 0)])
	ok(FolkCombat.reel_effect("hit_back") and FolkCombat.reel_effect("hit_front") and FolkCombat.reel_effect("flinch"), "hit_back, hit_front, flinch are reels")
	# the tipped head stays one piece with the face's features on it: every head pixel touches another head pixel
	t.play("hurt")
	t._i = 1
	t._pose_frame(t._frames[1])
	var px := {}
	for L: Dictionary in t.current["layers"]:
		if String(L["node"]) == "head":
			px.merge(L["px"])
	var lone := 0
	for k: Vector2i in px:
		var n := 0
		for dd: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			n += 1 if px.has(k + dd) else 0
		lone += 1 if n == 0 else 0
	ok(int(t.current["pose"].get("roll", 0)) != 0 and lone == 0, "the tipped head has no lone pixels (%d)" % lone)
	t.free()
	var hat := UvFigure.json("res://Assets/uv/folk/runtime/u-firewizard-cone-wild-ai.json")  # a pointed hat's thin tip stays on a tipped head
	hat["held"] = String(FolkSmooth.held_of(hat))
	var th := FolkTree.new()
	th.build(hat)
	th.play("hurt")
	var loose := 0
	for i in th.frame_count():
		th._i = i
		th._pose_frame(th._frames[i])
		var hp := {}
		for L: Dictionary in th.current["layers"]:
			if String(L["node"]) == "head":
				hp.merge(L["px"])
		loose += FolkHair.pieces(hp) - 1 if int(th.current["pose"].get("roll", 0)) != 0 else 0
	ok(loose == 0, "a pointed hat's tip bends with the tipped head, never cut loose (%d loose pieces)" % loose)
	th.free()


# 8 drawings a second by default (was 10), every key still drawn: an attack's keys at its new rate.
func test_rate_lowered_keys_kept() -> void:
	ok(is_equal_approx(FolkRate.DEFAULT, 8.0) and is_equal_approx(float(FolkRate.project()), 8.0), "the default draw rate: 8")
	var fig := _fig(FIGS[1])
	for an: String in ["attacking", "attacking.combo", "walk", "hurt"]:
		var K := FolkTreePose.table_keys(fig, an)
		var S := FolkTreePose.table_schedule(fig, K, FolkRate.rate_of(fig, an, K))
		var seen := {}
		for d: Dictionary in S:
			if int(d["step"]) == 0:
				seen[int(d["key"])] = true
		ok(seen.size() == (K["keys"] as Array).size(), "%s: all %d keys drawn at %s a second" % [an, (K["keys"] as Array).size(), FolkRate.rate_of(fig, an, K)])


# The smoothness check stays clean over the phased attacks, their follow-ups and the reels (eases read, keys of their own lengths).
func test_smooth_clean() -> void:
	var bad := 0
	var said: Array = []
	for e: Array in FIGS:
		var fig := _fig(e)
		var r := FolkSmooth.survey(fig, ["attacking", "attacking.combo", "hurt"], 2)
		for k: String in r["counts"]:
			bad += int(r["counts"][k])
			if int(r["counts"][k]) > 0:
				said.append("%s %s %s" % [e[0], k, r["some"][k]])
	ok(bad == 0, "no reversal, leap, drift or seam (%s)" % ", ".join(PackedStringArray(said)))
	var fx := FolkSmooth.survey_fx(RT % "u-villager-tired-ai", ["hit_back", "hit_front"], 2)
	var n := 0
	for k: String in fx["counts"]:
		n += int(fx["counts"][k])
	ok(n == 0, "hit_back and hit_front walk clean (%s)" % [fx["some"]])
