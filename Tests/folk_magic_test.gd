extends Test

# Composed magic animations (docs/folk/magic.md): FolkCompose builds them from a base plus variants (charged, held, curse, buff) and
# weapon tweaks (staff, onehand, offhand), and draws their energy, as Util/folk_compose.py does (numbers from `python3
# Util/folk_compose.py sig`; rerun it and update PY when the rules in Assets/rigs/folk.d/50-magic.json change on purpose).

const FIG := "res://Assets/uv/folk/figures/e-robe-ai.json"
const PY := {"invoke_blast_charged": [441689, 3985321158], "invoke_coalesce": [38937, 1959049813],
	"staff_attack_charged": [404310, 4369375105], "staff_imbue_self_curse": [159402, 2416547649], "invoke_raise_held": [197208, 2301992676]}
const ARMED := {"invoke_blast_charged": true, "invoke_coalesce": false, "staff_attack_charged": true, "staff_imbue_self_curse": true,
	"invoke_raise_held": true}
const CASTS := ["invoke_raise", "invoke_blast", "invoke_coalesce", "staff_raise", "staff_imbue_self", "staff_imbue_other", "staff_attack",
	"staff_barrier"]


static func _anims(style := "steady") -> Dictionary:
	return FolkCompose.composed(style, UvFolk.anims(style))  # what UvFolk.anims returns once its hook is in


static func _stages(a: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for f: Dictionary in a["frames"]:
		out.append(String(f.get("stage", "")))
	return out


static func _sig_anim(a: Dictionary) -> int:
	var t := 0.0
	var i := 0
	for f: Dictionary in a["frames"]:
		var v := 0.0
		var j := 0
		for k: String in FolkCompose.LIMBS:
			var p: Array = f.get(k, [0, 0])
			v += (j * 2 + 1) * float(p[0]) + (j * 2 + 2) * float(p[1])
			j += 1
		v += 17 * float(f.get("lean", 0)) + 19 * float(f.get("w", 0))
		for e: Dictionary in FolkCompose._energies(f.get("energy")):
			v += 23 * int(e.get("size", 1)) + 29 * int(e.get("dx", 0)) + 31 * int(e.get("dy", 0)) + 37 * String(e.get("at", "")).length() \
					+ 41 * String(e.get("kind", "")).length()
		t += (i + 1) * v
		i += 1
	return floori(t * 2 + 0.5)


static func _sig_pixels(img: Image) -> int:
	var t := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a8 != 0:
				t += (x + 1) * (y + 3) * (c.r8 + 3 * c.g8 + 7 * c.b8 + 11 * c.a8)
	return t


static func _fig(armed: bool) -> Dictionary:
	var f := UvFigure.json(FIG).duplicate(true)
	if not armed:
		f.erase("weapon")
	return f


static func _rendered(fig: Dictionary, name: String, armed: bool) -> Array[Image]:
	var style := UvFolk.style_of(fig)
	var A := _anims(style)
	if armed:
		A = FolkCompose.tweaked(A, UvFolk.weapon_set(fig))
	var ctx := UvFolk.prepare(fig)
	var st := UvFolk.stand(style)
	var O := Vector2i(int(UvFolk.R()["origin"][0]), int(UvFolk.R()["origin"][1]))
	var out: Array[Image] = []
	var k := 0
	for p: Dictionary in A[name]["frames"]:
		var pose := FolkBuild.posed(fig, UvFolk.full(style, p), st, name, k)
		var bare := pose.duplicate()
		bare.erase("energy")  # drawn here, whether UvFolk.frame's hook is in or not
		var img := UvFolk.frame(fig, ctx, bare, {"a": name, "k": k})
		var fr: Dictionary = UvFolk.skin(FolkBuild.body_of(fig), pose)[1]
		FolkCompose.energy(img, fig, ctx, fr, O, pose)
		out.append(img)
		k += 1
	return out


func test_casts_are_composed() -> void:
	ok(FolkCompose.has_rules(), "the rig has compose rules (folk.d/50-magic.json)")
	var A := _anims()
	for n: String in CASTS:
		ok(A.has(n) and (A[n]["frames"] as Array).size() == 8, "%s: 8 frames" % n)
		ok(_stages(A[n]).slice(0, 4) == PackedStringArray(["lift", "gather", "charge", "peak"]) and _stages(A[n])[7] == "settle",
				"%s: in from idle in 2 frames, charge, peak ... settle (%s)" % [n, _stages(A[n])])
	ok(A.has("staff_chant") and A["staff_chant"]["loop"] and (A["staff_chant"]["frames"] as Array).size() == 8, "the chant: an 8-frame loop")
	ok(A.has("idle") and A.keys().find("idle") < A.keys().find("invoke_raise"), "the style's own animations come first")


func test_charged_extends_and_interjects() -> void:
	var A := _anims()
	for n: String in ["invoke_raise", "invoke_blast", "invoke_coalesce", "staff_attack", "staff_barrier", "staff_raise"]:
		var c: Dictionary = A[n + "_charged"]
		var s := _stages(c)
		ok(s.size() == 13 and s.count("charge") == 5, "%s_charged: the charge 4 frames longer, a flash put in (%s)" % [n, s])
		ok(s.find("flash") == s.find("release") - 1, "%s_charged: the flash just before the release" % n)
		var e0: Variant = (A[n]["frames"] as Array)[_stages(A[n]).find("release")].get("energy")
		var e1: Variant = (c["frames"] as Array)[s.find("release")].get("energy")
		var z0 := int((FolkCompose._energies(e0)[0] as Dictionary)["size"])
		var z1 := int((FolkCompose._energies(e1)[0] as Dictionary)["size"])
		ok(z1 == z0 + 1, "%s_charged: a stronger release (%d -> %d)" % [n, z0, z1])
	var held: Dictionary = A["invoke_blast_held"]
	ok(held["loop"] and (held["frames"] as Array).size() == 8 and _stages(held).count("charge") == 8, "held: an 8-frame loop of the charge")


func test_curse_and_buff() -> void:
	var A := _anims()
	for n: String in ["staff_imbue_self", "staff_imbue_other"]:
		for v: String in ["curse", "buff"]:
			var a: Dictionary = A["%s_%s" % [n, v]]
			var tints := {}
			for f: Dictionary in a["frames"]:
				for e: Dictionary in FolkCompose._energies(f.get("energy")):
					tints[String(e.get("tint", ""))] = true
			ok(tints.keys() == [v], "%s_%s: every energy takes the %s tint (%s)" % [n, v, v, tints.keys()])
		var cc := FolkCompose.make("steady", n, ["curse", "charged"])
		ok((cc["frames"] as Array).size() == 13 and String(cc["frames"][4]["energy"].get("tint", "")) == "curse",
				"%s: curse and charged compose at run time" % n)
	var c: Dictionary = A["staff_imbue_self_curse"]
	var b: Dictionary = A["staff_imbue_self"]
	ok(float(c["frames"][4]["lean"]) == float(b["frames"][4]["lean"]) + 1.0, "a curse hunches forward")


func test_weapon_tweaks() -> void:
	var A := _anims()
	ok(FolkCompose.tweak_of("staff") == "staff" and FolkCompose.tweak_of("standard") == "onehand", "weapon sets pick their tweak")
	var S := FolkCompose.tweaked(A, "staff")
	var f0: Dictionary = A["invoke_blast"]["frames"][4]
	var f1: Dictionary = S["invoke_blast"]["frames"][4]
	ok(f1["ar"] == [22.0, 8.0] and float(f1["w"]) == 92.0, "with a staff its hand stays at its side (%s)" % [f1["ar"]])
	ok(float(f1["al"][0]) == float(f0["ar"][0]) - 24.0, "and the near hand casts, lower (%s from %s)" % [f1["al"], f0["ar"]])
	ok(String(f1["energy"]["at"]) == "hand_l", "the energy moves to the casting hand")
	ok(S["staff_attack"] == A["staff_attack"], "a staff animation is not tweaked")
	ok(S["idle"] == A["idle"], "nor a style's own")
	var O := FolkCompose.tweaked(A, "offhand")
	ok(O["invoke_blast"]["frames"][4]["ar"] == f0["ar"] and O["invoke_blast"]["frames"][4]["al"] == [-16.0, -16.0],
			"something in the near hand: the far hand casts as written, the near one stays low")
	var C: Dictionary = S["invoke_coalesce"]["frames"][2]
	ok(String(C["energy"]["at"]) == "hand_l" and int(C["energy"]["size"]) == 1, "a frame's own tw: one hand gathers beside the staff")
	ok((S["invoke_blast_charged"]["frames"] as Array).size() == 13, "a charged variant takes the tweak too")


func test_matches_python() -> void:
	for n: String in PY:
		var fig := _fig(ARMED[n])
		var A := _anims()
		if ARMED[n]:
			A = FolkCompose.tweaked(A, UvFolk.weapon_set(fig))
		ok(_sig_anim(A[n]) == int(PY[n][0]), "%s: frames as Python composes them (%d, py %d)" % [n, _sig_anim(A[n]), PY[n][0]])
		var t := 0
		for img: Image in _rendered(fig, n, ARMED[n]):
			t += _sig_pixels(img)
		ok(t == int(PY[n][1]), "%s: pixels and energy as Python draws them (%d, py %d)" % [n, t, PY[n][1]])


func test_energy_draws_and_lights() -> void:
	var fig := _fig(false)
	var A := _anims()
	var pose := UvFolk.full("steady", A["invoke_blast"]["frames"][4])
	var ctx := UvFolk.prepare(fig)
	var bare := pose.duplicate()
	bare.erase("energy")
	var img := UvFolk.frame(fig, ctx, bare)
	var before := img.duplicate() as Image
	var fr: Dictionary = UvFolk.skin(FolkBuild.body_of(fig), pose)[1]
	var O := Vector2i(int(UvFolk.R()["origin"][0]), int(UvFolk.R()["origin"][1]))
	FolkCompose.energy(img, fig, ctx, fr, O, pose)
	var hand := O + Vector2i(int(fr["hand_r"][0]), int(fr["hand_r"][1]))
	var core := Color.html(String(FolkCompose.rules()["elements"]["arcane"][0]))
	ok(img.get_pixel(hand.x + 5, hand.y).to_html(false) == core.to_html(false), "the burst's core sits 5 px past the hand")
	var lit := 0
	for y in img.get_height():
		for x in img.get_width():
			var a := before.get_pixel(x, y)
			var b := img.get_pixel(x, y)
			if a.a8 != 0 and b != a and b.r8 + b.g8 + b.b8 > a.r8 + a.g8 + a.b8:
				lit += 1
	ok(lit > 4, "the body beside it catches the light (%d pixels)" % lit)
	var fire := _fig(false)
	fire["element"] = "fire"
	var img2 := UvFolk.frame(fire, UvFolk.prepare(fire), bare)
	FolkCompose.energy(img2, fire, ctx, fr, O, pose)
	ok(img2.get_pixel(hand.x + 5, hand.y).to_html(false) == Color.html(String(FolkCompose.rules()["elements"]["fire"][0])).to_html(false),
			"a figure's element colours it")


func test_every_energy_has_its_stamp() -> void:
	var S: Dictionary = FolkCompose.rules()["stamps"]
	var missing: Array = []
	for t: String in ["", "staff", "standard", "offhand"]:
		var A := FolkCompose.tweaked(_anims(), t)
		for n: String in A:
			for f: Dictionary in A[n]["frames"]:
				for e: Dictionary in FolkCompose._energies(f.get("energy")):
					var b := "%s%d" % [e["kind"], int(e["size"])]
					if not S.has(b) and not S.has(b + "_0"):
						missing.append("%s %s %s" % [t, n, b])
	ok(missing.is_empty(), "every energy, charged and tweaked too, has a stamp of its own size (%s)" % [missing])
