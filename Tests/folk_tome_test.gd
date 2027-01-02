extends Test

# The tome, the 1.5-handed prayer and the planted weapon (docs/folk/tome.md; Jackson, 2026-12-27: "1.5 handed prayer (hands together),
# tome (chant, read head tilt towards tome) / for 2h weapons have units rest them on the ground while chanting / praying / casting if
# they need to gesture with their other hand"). Composed (Assets/rigs/folk.d/67-tome.json, Util/folk_tome.py): the chant and read loops
# are 8 frames, their leads 2; a tome figure's cast is the tome's; the new figures draw every composed animation as Util/folk.py does;
# a planted weapon's lowest pixel stands on the ground row; the 1.5-handed prayer has both hands together on the planted hilt; the look
# gate holds.

const DIR := "res://Assets/uv/folk/figures/"
const FIGS := ["s-tome-cleric-ai", "s-tome-caster-ai", "s-cleric-bastard-ai", "s-caster-halberd-ai", "j-cleric-battle-ai", "j-caster-ai"]
const LOOPS := ["tome_chant", "tome_read"]
const LEADS := ["tome_in", "tome_out"]


static func _fig(name: String) -> Dictionary:
	return UvFigure.json(DIR + name + ".json")


static func _raw(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	return img


static func _played(fig: Dictionary) -> Dictionary:
	return UvFolk.armed(UvFolk.anims(UvFolk.style_of(fig)), UvFolk.weapon_set(fig))


# The figure's frames of an animation as drawn: posed and gripped.
static func _poses(fig: Dictionary, name: String) -> Array:
	var style := UvFolk.style_of(fig)
	var st := UvFolk.stand(style)
	var out: Array = []
	var k := 0
	for p: Dictionary in _played(fig)[name]["frames"]:
		out.append(FolkGrip.gripped(fig, FolkBuild.posed(fig, UvFolk.full(style, p), st, name, k)))
		k += 1
	return out


# The held weapon's lowest row on the pose (cell anchors: the ground row is grips.plant.ground).
static func _lowest(fig: Dictionary, pose: Dictionary) -> int:
	var h: Array = UvFolk.bones(FolkBuild.body_of(fig), pose)[1]["hand_r"]
	var low := -999
	for p: Vector2i in FolkGrip.weapon_px(String(fig["weapon"]), int(h[2])):
		low = maxi(low, int(h[1]) + p.y)
	return low


static func _ground() -> int:
	return int((FolkGrip.rules().get("plant", {}) as Dictionary).get("ground", -1))


func test_frame_counts() -> void:
	for f: String in ["s-tome-cleric-ai", "s-tome-caster-ai"]:
		var A := _played(_fig(f))
		for n: String in LOOPS:
			ok(A.has(n) and (A[n]["frames"] as Array).size() == 8 and bool(A[n].get("loop", false)), "%s %s: an 8-frame loop" % [f, n])
		for n: String in LEADS:
			ok(A.has(n) and (A[n]["frames"] as Array).size() == 2, "%s %s: a 2-frame lead" % [f, n])
		ok(not A.has("tome_cast") and String(A["cast"]["frames"][0].get("book", "")) == "open" and (A["cast"]["frames"] as Array).size() == 8,
				"%s: its cast is the tome's (read, then the far hand)" % f)
		var tilt := true
		for p: Dictionary in A["tome_chant"]["frames"]:
			tilt = tilt and int(p.get("tilt", 0)) in [12, 14] and int(p.get("gaze", 0)) in [12, 14]
		ok(tilt, "%s chants with its head bowed a pixel toward the tome, its eyes on it" % f)
	var plain := _played(_fig("r-cleric-field-ai"))
	ok(not plain.has("tome_chant") and String(plain["cast"]["frames"][0].get("book", "")) == "", "a cleric without a tome neither chants from one nor casts with it")
	for f: String in ["j-cleric-battle-ai", "s-cleric-bastard-ai", "s-caster-halberd-ai"]:
		var A := _played(_fig(f))
		for n: String in ["cleric_pray", "cleric_bless", "invoke_raise"]:
			if A.has(n):
				ok((A[n]["frames"] as Array).size() == 8, "%s %s: 8 frames" % [f, n])


func test_marks() -> void:
	var tc := _fig("s-tome-cleric-ai")
	var w := UvFolk.weapon_set(tc)
	ok(w.ends_with("+tome") and FolkCompose.tweak_for(w) == "tome" and FolkCompose.plain_set(w) == FolkCompose.plain_set(UvFolk.weapon_set(_fig("r-cleric-field-ai"))),
			"an open tome marks the set (%s), the weapon's own set under it" % w)
	ok(FolkCompose.tweak_for(UvFolk.weapon_set(_fig("j-cleric-battle-ai"))) == "plant", "a two-handed hammer rests on the ground")
	ok(FolkCompose.tweak_for(UvFolk.weapon_set(_fig("s-caster-halberd-ai"))) == "plant", "so does a halberd")
	var bc := _fig("s-cleric-bastard-ai")
	ok(FolkCompose.tweak_for(UvFolk.weapon_set(bc)) == "half", "a bastard sword in both hands plays the 1.5-handed tweak")
	var one := bc.duplicate(true)
	one["grip"] = "one"
	ok(UvFolk.weapon_set(one).ends_with("+half") and FolkCompose.tweak_for(UvFolk.weapon_set(one)) == "half",
			"held in one hand with nothing in the other, too (%s)" % UvFolk.weapon_set(one))
	var sym := bc.duplicate(true)
	sym["offhand"] = "Assets/parts/weapon/holy-symbol-nne-ai.png"
	ok(FolkCompose.tweak_for(UvFolk.weapon_set(sym)) == "onehand", "with a holy symbol in the other hand, the sword is one-handed")


# Every composed animation (and the cast) of the figures as the game draws them against the strip Util/folk.py composed.
func test_figures_match_python() -> void:
	for f: String in FIGS:
		var fig := _fig(f)
		var want := _raw(DIR + f + ".png")
		var style := UvFolk.style_of(fig)
		var A := _played(fig)
		var ctx := UvFolk.prepare(fig)
		var st := UvFolk.stand(style)
		var i := 0
		var diff := 0
		var n := 0
		for name: String in A:
			var k := 0
			var mine := bool((A[name] as Dictionary).get("composed", false)) or name == "cast"
			for p: Dictionary in A[name]["frames"]:
				if mine:
					var pose := FolkGrip.gripped(fig, FolkBuild.posed(fig, UvFolk.full(style, p), st, name, k))
					var img := UvFolk.frame(fig, ctx, pose, {"a": name, "k": k}, 0)
					for y in 32:
						for x in 32:
							var a := want.get_pixel(i * 32 + x, y)
							var b := img.get_pixel(x, y)
							if (a.a8 != 0 or b.a8 != 0) and a.to_rgba32() != b.to_rgba32():
								diff += 1
					n += 1
				k += 1
				i += 1
		ok(n > 0 and diff == 0 and i * 32 == want.get_width(), "%s: %d composed frames drawn as Util/folk.py drew them (%d pixels differ)" % [f, n, diff])


# The grounded frames (all but the leads) rest the weapon's lowest pixel on the ground row.
func test_planted_on_the_ground() -> void:
	for pair: Array in [["j-cleric-battle-ai", ["cleric_pray", "cleric_bless", "cleric_heal", "cleric_curse"]],
			["s-caster-halberd-ai", ["invoke_raise", "invoke_blast", "staff_chant"]], ["s-cleric-bastard-ai", ["cleric_bless"]]]:
		var fig := _fig(pair[0])
		for n: String in pair[1]:
			var A := _played(fig)
			var ps := _poses(fig, n)
			var bad := PackedStringArray()
			var grounded := 0
			for k in ps.size():
				var stage := String(A[n]["frames"][k].get("stage", ""))
				if stage in ["lift", "ease", "settle"]:
					continue
				if bool(ps[k].get("planted", false)) and _lowest(fig, ps[k]) == _ground():
					grounded += 1
				else:
					bad.append("%d %s" % [k, stage])
			ok(grounded > 0 and bad.is_empty(), "%s %s: the weapon rests on the ground in %d frames (off: %s)" % [pair[0], n, grounded, ", ".join(bad)])
	var hc := _fig("s-caster-halberd-ai")
	var last: Dictionary = _poses(hc, "invoke_raise")[7]
	ok(not last.has("planted") and bool(last.get("two", false)), "the cast's lead out takes the halberd back up in both hands, to its guard")


# A smite is a weapon swing (review-9): a two-hander is swung, not planted (planted, its light lit the ground), and a tome's reader
# raises the weapon behind the head at the peak as a mace does (the bare fist's frames hid the mace behind the head and lit the face).
func test_smite_swings_the_weapon() -> void:
	var mace := _poses(_fig("r-cleric-field-ai"), "cleric_smite")
	for fn: String in ["j-cleric-battle-ai", "s-cleric-bastard-ai", "s-tome-cleric-ai"]:
		var ps := _poses(_fig(fn), "cleric_smite")
		var planted := 0
		for p: Dictionary in ps:
			planted += 1 if bool(p.get("planted", false)) else 0
		ok(planted == 0 and ps[3]["ar"] == mace[3]["ar"] and is_equal_approx(float(ps[3]["w"]), float(mace[3]["w"])),
				"%s smites as the mace does (planted %d, peak ar %s w %s)" % [fn, planted, ps[3]["ar"], ps[3]["w"]])


func test_hands_together_on_the_hilt() -> void:
	var fig := _fig("s-cleric-bastard-ai")
	for n: String in ["cleric_pray", "cleric_pray_held"]:
		var ps := _poses(fig, n)
		var good := 0
		var from := 1 if n == "cleric_pray" else 0
		var to := 5 if n == "cleric_pray" else 7
		for k in range(from, to + 1):
			var fr: Dictionary = UvFolk.bones(FolkBuild.body_of(fig), ps[k])[1]
			var a: Array = fr["hand_l"]
			var b: Array = fr["hand_r"]
			if bool(ps[k].get("planted", false)) and _lowest(fig, ps[k]) == _ground() and absi(int(a[0]) - int(b[0])) <= 2 and absi(int(a[1]) - int(b[1])) <= 2:
				good += 1
		ok(good == to - from + 1, "%s: both hands together on the hilt, the point on the ground (%d of %d frames)" % [n, good, to - from + 1])


# The look gate (docs/sprite-qa.md): no error above the baseline.
func test_look_gate() -> void:
	var said := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://Util/folk_qa.py"), "check", "--gate"], said, true)
	if code == -1 or code == 127:
		ok(true, "python3 not here: the gate is checked by hand")
		return
	var out := "".join(said)
	var at := out.find("folk_qa check --gate:")
	ok(code == 0, "folk_qa --gate passes (%s)" % (out.substr(at).left(160) if at >= 0 else out.right(300)))
