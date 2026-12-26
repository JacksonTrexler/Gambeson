extends Test

# Two-handed weapons and off-hand trinkets (docs/folk/weapons.md; Jackson, 2026-12-25: "would love to see animation sets for two handers /
# bastard swords, twohanded weapons (or using 1.5 handed weapons with two hands) and offhanded trinkets are mutually exclusive"): FolkGrip
# draws every l-twohand figure as Util/folk_grip.py and Util/folk.py do, keeps the grip rules as Python does, never draws an off-hand item
# beside a two-handed grip, puts the near hand on the hilt, and every two-handed animation has its frame counts.

const DIR := "res://Assets/uv/folk/figures/"
const W := "Assets/parts/weapon/"
const SETS := ["twohand", "pole", "maul", "bastard"]


static func _fig(name: String) -> Dictionary:
	return UvFigure.json(DIR + name + ".json")


static func _raw(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	return img


static func _same(a: Array[Image], b: Array[Image]) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i].get_data() != b[i].get_data():
			return false
	return true


func test_figures_match_python() -> void:
	var n := 0
	for f in DirAccess.get_files_at(DIR):
		if not (f.begins_with("l-twohand-") and f.ends_with(".json")):
			continue
		var want := _raw(DIR + f.get_basename() + ".png")
		var frames := UvFolk.compose(UvFigure.json(DIR + f))
		var diff := 0
		for i in frames.size():
			var img: Image = frames[i]
			for y in img.get_height():
				for x in img.get_width():
					var a := want.get_pixel(i * img.get_width() + x, y)
					var b := img.get_pixel(x, y)
					if (a.a8 != 0 or b.a8 != 0) and a.to_rgba32() != b.to_rgba32():
						diff += 1
		ok(frames.size() * 32 == want.get_width() and diff == 0, "%s: drawn as Util/folk.py draws it (%d frames, %d pixels differ)" % [f, frames.size(), diff])
		n += 1
	ok(n >= 6, "the two-handed figures are there (%d)" % n)


# The cases of Util/folk_grip.py CASES, as `python3 Util/folk_grip.py sig` computes them.
static func _cases() -> Array:
	return [
		{"weapon": W + "claymore-nne-ai.png"},
		{"weapon": W + "claymore-nne-ai.png", "offhand": W + "lantern-nne-ai.png"},
		{"weapon": W + "bastard-sword-nne-ai.png"},
		{"weapon": W + "bastard-sword-nne-ai.png", "offhand": W + "lantern-nne-ai.png"},
		{"weapon": W + "bastard-sword-nne-ai.png", "offhand": W + "lantern-nne-ai.png", "grip": "two"},
		{"weapon": W + "bastard-sword-nne-ai.png", "grip": "one"},
		{"weapon": W + "dagger-nne-ai.png", "offhand": W + "buckler-nne-ai.png"},
		{"weapon": W + "warhammer-nne-ai.png", "offhand": W + "holy-symbol-nne-ai.png"},
		{"weapon": W + "staff-nne-ai.png", "offhand": W + "lantern-nne-ai.png"},
		{"offhand": W + "lantern-nne-ai.png"},
		{"weapon": W + "halberd-nne-ai.png", "grip": "one"},
		{"weapon_set": "greatsword", "offhand": W + "buckler-nne-ai.png"},
	]


func test_grip_rules_match_python() -> void:
	var said := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://Util/folk_grip.py"), "sig"], said, true)
	if code != 0:
		ok(code == -1 or code == 127, "folk_grip.py sig ran (%s)" % "".join(said).right(200))
		return
	var want: Variant = JSON.parse_string("".join(said).strip_edges())
	var got := []
	for c: Dictionary in _cases():
		got.append([FolkGrip.allowed(c), FolkGrip.grip_of(c), FolkGrip.offhand_free(c), FolkGrip.offhand_drawn(c), FolkGrip.weapon_set(c),
				FolkGrip.settled(c, "offhand"), FolkGrip.settled(c, "weapon"), FolkGrip.fits(c, "offhand", W + "lantern-nne-ai.png"),
				FolkGrip.fits(c, "weapon", W + "claymore-nne-ai.png")])
	ok(want is Array and JSON.stringify(got) == JSON.stringify(want), "the grip rules as Python keeps them:\n%s\n%s" % [JSON.stringify(got), JSON.stringify(want)])


func test_exclusive() -> void:
	var clay := {"weapon": W + "claymore-nne-ai.png"}
	var half := {"weapon": W + "bastard-sword-nne-ai.png"}
	ok(not FolkGrip.offhand_free(clay), "a claymore takes both hands: the off-hand slot holds nothing")
	ok(FolkGrip.grip_of(half) == "two" and UvFolk.weapon_set(half) != "" and FolkGrip.weapon_set(half) == "bastard", "a bastard sword alone: both hands")
	var with_lantern := half.duplicate()
	with_lantern["offhand"] = W + "lantern-nne-ai.png"
	ok(FolkGrip.grip_of(with_lantern) == "one" and FolkGrip.weapon_set(with_lantern) == "standard", "with a lantern in the other hand: one hand")
	with_lantern["grip"] = "two"
	ok(not FolkGrip.offhand_drawn(with_lantern), "a figure that grips it with both hands drops the lantern")
	ok(FolkGrip.offhand_free({"weapon": W + "dagger-nne-ai.png"}) and FolkGrip.offhand_free({}), "a dagger or bare hands leave the off hand free")
	# drawing: the claymore figure with a holy symbol draws exactly as it would without one
	var sym := _fig("l-twohand-symbol-ai")
	var bare := sym.duplicate()
	bare.erase("offhand")
	var ctx := UvFolk.prepare(sym)
	var ctx2 := UvFolk.prepare(bare)
	var same := true
	var A := UvFolk.armed(UvFolk.anims("steady"), UvFolk.weapon_set(sym))
	for n: String in ["idle", "walk", "attack"]:
		for k in (A[n]["frames"] as Array).size():
			var a := UvFolk.frame(sym, ctx, UvFolk.pose_of(sym, {"a": n, "k": k}), {"a": n, "k": k})
			var b := UvFolk.frame(bare, ctx2, UvFolk.pose_of(bare, {"a": n, "k": k}), {"a": n, "k": k})
			same = same and a.get_data() == b.get_data()
	ok(same, "beside a two-handed grip the off-hand item is not drawn")
	# and a one-handed grip draws it
	var lan := _fig("l-twohand-bastard-lantern-ai")
	var nol := lan.duplicate()
	nol.erase("offhand")
	nol["grip"] = "one"
	var la := UvFolk.frame(lan, UvFolk.prepare(lan), UvFolk.pose_of(lan, {"a": "idle", "k": 0}))
	var lb := UvFolk.frame(nol, UvFolk.prepare(nol), UvFolk.pose_of(nol, {"a": "idle", "k": 0}))
	ok(la.get_data() != lb.get_data(), "a one-handed grip draws the lantern in the near hand")
	# the Tavern: a two-handed weapon clears the off-hand item, and an off-hand item can't go with a two-handed-only weapon
	ok(FolkGrip.settled({"weapon": W + "claymore-nne-ai.png", "offhand": W + "buckler-nne-ai.png"}, "weapon") == ["offhand"],
			"choosing a claymore clears the buckler")
	ok(FolkGrip.settled({"weapon": W + "bastard-sword-nne-ai.png", "offhand": W + "buckler-nne-ai.png"}, "weapon").is_empty(),
			"choosing a bastard sword keeps the buckler (it goes to one hand)")
	ok(not FolkGrip.fits(clay, "offhand", W + "lantern-nne-ai.png") and FolkGrip.fits(half, "offhand", W + "lantern-nne-ai.png"),
			"the off-hand grid greys out beside a claymore, not beside a bastard sword")


func test_near_hand_on_the_hilt() -> void:
	for name: String in ["l-twohand-claymore-ai", "l-twohand-halberd-ai", "l-twohand-maul-ai", "l-twohand-bastard-ai"]:
		var fig := _fig(name)
		var wset := UvFolk.weapon_set(fig)
		var A := UvFolk.armed(UvFolk.anims(UvFolk.style_of(fig)), wset)
		var on := 0
		var two := 0
		for n: String in ["idle", "walk", "run", "ready", "guard", "attack", "thrust", "slam", "hurt"]:
			for k in (A[n]["frames"] as Array).size():
				var p := UvFolk.pose_of(fig, {"a": n, "k": k})
				if not p.get("two", false):
					continue
				two += 1
				var an: Dictionary = UvFolk.bones(FolkBuild.body_of(fig), p)[1]
				var g := int(an["hand_r"][2])
				var at := FolkGrip.hilt_at(fig, g, int(p.get("hilt", FolkGrip.side(fig["weapon"]).get("hilt", 2))))
				var dx := int(an["hand_l"][0]) - int(an["hand_r"][0]) - at.x
				var dy := int(an["hand_l"][1]) - int(an["hand_r"][1]) - at.y
				if dx * dx + dy * dy <= 1:
					on += 1
		ok(two > 40 and on * 10 >= two * 9, "%s (%s): the near hand on the hilt in %d of %d two-handed frames" % [name, wset, on, two])


func test_frame_counts() -> void:
	var leads := ["walk_in", "walk_out", "run_in", "run_out", "ready_in", "ready_out"]
	for s: String in SETS:
		ok((UvFolk.R()["weapons"] as Dictionary).has(s), "the %s set is in the rig" % s)
		for st: String in UvFolk.styles():
			var A := UvFolk.armed(UvFolk.anims(st), s)
			var bad := []
			for n: String in ["idle", "walk", "run", "ready", "guard", "attack", "thrust", "slam", "hurt"]:
				var k := (A[n]["frames"] as Array).size()
				if k != 8 and (n in ["idle", "walk", "run", "ready"] or k < 8):  # a style's longer blow (a berserker's 10-frame hack) keeps its length
					bad.append(n)
				var arms: Array = (UvFolk.R()["weapons"][s]["anims"] as Dictionary).get(n, {}).get("arms", [])
				if k > 8 and arms.size() == 8 and A[n]["frames"][k - 1].get("w") != arms[7].get("w", A[n]["frames"][k - 1].get("w")):
					bad.append(n + " ends off the set's last arms")  # the set's arms spread over it, never restarted part-way
			for n: String in leads:
				if (A[n]["frames"] as Array).size() != 2:
					bad.append(n)
			if s != "bastard" and (not A.has("sweep") or (A["sweep"]["frames"] as Array).size() != 8):
				bad.append("sweep")
			ok(bad.is_empty(), "%s on %s: 8-frame loops, blows of 8 or more with the arms spread over them, 2-frame leads (%s)" % [s, st, bad])


# The Tavern's side: the folk rig's offhand slot lists the trinkets, a doll wears one as the figure's "offhand", and its grip follows.
func test_offhand_slot_on_a_doll() -> void:
	UvCatalog.reload()
	var names := UvCatalog.options("folk", "offhand").map(func(p: SpritePart) -> String: return p.texture.resource_path.get_file())
	ok("lantern-nne-ai.png" in names and "holy-symbol-nne-ai.png" in names and "buckler-nne-ai.png" in names,
			"the Tavern's offhand grid lists the trinkets (%s)" % [names])
	ok(UvCatalog.slots("folk").any(func(s: Dictionary) -> bool: return s["slot"] == "offhand"), "the folk rig has an offhand slot")
	var d := UvDoll.new()
	d.figure = "res://Assets/uv/folk/figures/t0-tavern-ai.json"
	var ps: Array[SpritePart] = [UvFigure.part(W + "bastard-sword-nne-ai.png"), UvFigure.part(W + "lantern-nne-ai.png")]
	d.pieces = ps
	var f := d.spec()
	ok(String(f.get("offhand", "")).ends_with("lantern-nne-ai.png") and FolkGrip.offhand_drawn(f) and UvFolk.weapon_set(f).begins_with("standard"),
			"a doll holding a bastard sword and a lantern: the lantern in the near hand, the sword in one (%s)" % UvFolk.weapon_set(f))
	ps = [UvFigure.part(W + "claymore-nne-ai.png"), UvFigure.part(W + "lantern-nne-ai.png")]
	d.pieces = ps
	f = d.spec()
	ok(not FolkGrip.offhand_drawn(f) and FolkGrip.settled(f, "weapon") == ["offhand"], "with a claymore the lantern is not drawn, and the Tavern clears it")


# A frame that poses the near arm itself ("own_hand": a class's signature move, docs/folk/weapons.md) keeps it with an off-hand item held;
# any other frame takes the item's hold pose.
func test_own_hand_keeps_the_near_arm() -> void:
	var f := UvFigure.json("res://Assets/uv/folk/figures/n-fighter-ai.json").duplicate(true)
	var p := UvFolk.full("fighter", {"al": [62, 98]})
	var held := FolkGrip.gripped(f, p)
	p["own_hand"] = true
	var own := FolkGrip.gripped(f, p)
	ok(FolkGrip.offhand_drawn(f) and own["al"] == [62, 98] and held["al"] != [62, 98],
			"own_hand keeps the frame's near arm (%s), else the hold pose (%s)" % [own["al"], held["al"]])
