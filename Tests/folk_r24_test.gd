extends Test

# Round 24 (docs/folk/weapons.md "Ground items and support", docs/folk/moves.md, docs/folk/garb.md, docs/folk/materials.md "Reactive
# trim", docs/folk/looks.md; Jackson, 2027-01-02): weight on a staff, cane or spear by how much the unit relies on it, the sentry's
# stance, the new weapons, the throw / stab / polearm swing / chant, the ponytail, worn robes, the witch's hat, the reactive trim, and the
# Lancin, Wearg, Coven and witch presets.

const RT := "res://Assets/uv/folk/runtime/u-look-%s-ai.json"
const W := "Assets/parts/weapon/%s-nne-ai.png"
const WIZ := "res://Assets/uv/folk/runtime/u-wizard-classic-ai.json"
const SOLDIER := "res://Assets/uv/folk/runtime/u-look-buzz-soldier-ai.json"


static func _fig(path: String, over := {}) -> Dictionary:
	var f := UvFigure.json(path).duplicate(true)
	for k: String in over:
		if over[k] == null:
			f.erase(k)
		else:
			f[k] = over[k]
	return f


static func _cut(fig: Dictionary, anim := "idle", k := 0) -> Dictionary:
	var t := FolkTree.new()
	t.build(fig)
	var K := FolkTreePose.table_keys(fig, anim)
	var sched: Array = FolkTreePose.table_schedule(fig, K, 24.0)
	var d: Dictionary = sched[mini(k, sched.size() - 1)]
	t.pose(d["pose"], d["sub"])
	var c: Dictionary = t.current
	t.free()
	return c


static func _has_layer(c: Dictionary, nm: String) -> bool:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm and not (L.get("px", {}) as Dictionary).is_empty():
			return true
	return false


func test_new_weapons() -> void:
	for n: String in ["spear", "trident", "pitchfork", "cane", "javelin", "broomstick"]:
		ok(FileAccess.file_exists("res://" + W % n) and FileAccess.file_exists("res://" + (W % n).replace(".png", ".json")), "%s: art and sidecar" % n)
	ok(FolkItems.has(W % "spear", "ground") and FolkItems.has(W % "spear", "hand_half") and FolkItems.has(W % "spear", "throwable"), "a spear: ground, one and a half hands, throwable")
	ok(FolkItems.has(W % "cane", "ground") and FolkItems.has(W % "cane", "support"), "a cane: ground, support")
	ok(FolkItems.has(W % "broomstick", "staff") and FolkItems.has(W % "javelin", "throwable"), "a broomstick is a staff; a javelin throws")


func test_support_levels() -> void:
	ok(FolkHold.support_of(_fig(WIZ, {"support": 2})) == 2, "a figure's own support")
	ok(FolkHold.support_of(_fig(WIZ, {"tags": ["frail"]})) == 3 and FolkHold.support_of(_fig(WIZ, {"tags": ["elder"]})) == 2, "support from tags: frail 3, elder 2")
	ok(FolkHold.support_of(_fig(WIZ, {"weapon": W % "cane"})) == 1, "a cane leans a little by itself")
	ok(FolkHold.support_of(_fig(WIZ, {"support": 0, "params": {"support": 3}})) == 3, "the Tavern's per-unit override (params.support) wins")
	var leans: Array = []
	var hunch: Array = []
	for s in 4:
		var p := UvFolk.pose_of(_fig(WIZ, {"support": s}), {"a": "idle", "k": 0})
		leans.append(absf(float(p.get("lean", 0))))
		hunch.append(absf(float(p.get("hunch", 0))))
	ok(float(leans[3]) > float(leans[1]) and float(leans[1]) > float(leans[0]) - 0.01, "the lean grows with support (%s)" % str(leans))
	ok(float(hunch[3]) >= 14.0 and float(hunch[0]) < 1.0, "a frail unit hunches over its staff (%s)" % str(hunch))
	var p3 := UvFolk.pose_of(_fig(WIZ, {"support": 3}), {"a": "idle", "k": 0})
	ok(p3.has("staff_ground"), "leaning on it: the staff on the ground")
	var t0 := FolkRate.tempo_of(_fig(WIZ, {"support": 0}), "walk")
	var t3 := FolkRate.tempo_of(_fig(WIZ, {"support": 3}), "walk")
	ok(t3 < t0 * 0.7 and absf(FolkRate.tempo_of(_fig(WIZ, {"support": 3}), "idle") - FolkRate.tempo_of(_fig(WIZ, {"support": 0}), "idle")) < 0.001, "a frail unit walks slower (%.2f vs %.2f), other animations as they were" % [t3, t0])


func test_sentry_spear() -> void:
	var f := _fig(SOLDIER, {"weapon": W % "spear", "offhand": null})
	var p := UvFolk.pose_of(f, {"a": "idle", "k": 0})
	ok(not p.get("two", false) and p.has("staff_ground"), "a two-handed spear at rest: stood on the ground in one hand (a sentry)")
	var s := UvFolk.pose_of(f, {"a": "stab", "k": 3})
	ok(not s.has("staff_ground"), "the stab levels it (not on the ground)")


func test_moves() -> void:
	for n: String in ["stab", "pole_swing", "throw", "chant.stand", "chant.kneel"]:
		ok(FolkMoves.is_move(n), "move %s" % n)
	var stand := UvFolk.tables(_fig(WIZ, {"support": 0}), &"")
	var kneel := UvFolk.tables(_fig(WIZ, {"support": 3}), &"")
	ok(stand.has("chant") and kneel.has("chant") and stand["chant"] != kneel["chant"], "the chant: standing, or knelt for a frail unit")
	ok(String((UvFolk.R()["moves"]["chant.stand"]["frames"][0] as Dictionary).get("eyes", "")) == "closed", "the chant's eyes are closed")
	var f := _fig(SOLDIER, {"weapon": W % "javelin"})
	var hidden := 0
	var shown := 0
	var K := FolkTreePose.table_keys(f, "throw")
	var t := FolkTree.new()
	t.build(f)
	for d: Dictionary in FolkTreePose.table_schedule(f, K, 24.0):
		t.pose(d["pose"], d["sub"])
		if _has_layer(t.current, "weapon"):
			shown += 1
		else:
			hidden += 1
	t.free()
	ok(hidden > 0 and shown > 0, "the throw lets the javelin go (%d drawings without it, %d with)" % [hidden, shown])


func test_ponytail() -> void:
	var fc := FolkHair.face("res://Assets/uv/parts/folk/smooth-face-ai.png")
	var plain: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "straight", "length": "chin", "seed": 1})
	var tail: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "straight", "length": "chin", "tail": 7, "seed": 1})
	var extra := 0
	var back := true
	for k: Vector2i in tail["tones"]:
		if not (plain["tones"] as Dictionary).has(k):
			extra += 1
			back = back and String(tail["layer"][k]) == "back"
	ok(extra >= 10 and back, "a ponytail: %d pixels, all loose behind the head (so the hair's dangle swings it)" % extra)


func test_worn_robes_and_witch_hat() -> void:
	var base := FolkGarb.norm({"color": "#5e4a6a", "seed": 3}, FolkGarb.ROBE)
	var a := FolkGarb.robe_px(base, FolkGarb.robe_pal(base))
	var worn := base.duplicate(true)
	worn["wear"] = 3
	var b := FolkGarb.robe_px(worn, FolkGarb.robe_pal(worn))
	var d := 0
	for p: Vector2i in b[2]:
		if (a[2] as Dictionary).get(p) != (b[2] as Dictionary)[p]:
			d += 1
	ok(d >= 10, "wear 3 patches and holes the skirt (%d px)" % d)
	ok(a[0] == FolkGarb.robe_px(base, FolkGarb.robe_pal(base))[0], "wear 0 draws the robe as before")
	var hat := FolkGarb.samples("hats")["witch-classic"] as Dictionary
	ok(int(hat.get("brim", 0)) >= 15, "the witch's hat has a large brim")


func test_reactive_trim() -> void:
	var f := UvFigure.json(RT % "witch-classic")
	ok(FolkMaterials.reactive_tags(f).size() >= 1, "the witch wears a reactive trim")
	ok(FolkMaterials.charge_of({"material_tags": {"charge": ["charge=3", "charge@haste=1"]}}, "") == 3 and FolkMaterials.charge_of({"material_tags": {"charge": ["charge=3", "charge@haste=1"]}}, "haste") == 1, "the charge from its material tags, all buffs or one")
	var count := func(fig: Dictionary) -> int:
		var im := FolkTreePose.render(_cut(fig))
		var n := 0
		for y in im.get_height():
			for x in im.get_width():
				var c := im.get_pixel(x, y)
				if c.a > 0.0 and c.r > 0.55 and c.b > 0.7 and c.g < 0.45:
					n += 1
		return n
	var c0: int = count.call(_fig(RT % "witch-classic", {"charge": 0}))
	var c2: int = count.call(_fig(RT % "witch-classic", {"charge": 2}))
	var c4: int = count.call(_fig(RT % "witch-classic", {"charge": 4}))
	var c9: int = count.call(_fig(RT % "witch-classic", {"charge": 9}))
	ok(c0 == 0 and c4 > c2 and c4 > 4, "plain until buffed, brighter with ranks (neon pixels: %d, %d, %d)" % [c0, c2, c4])
	ok(c9 == c4, "full at 4 ranks (more changes nothing)")


func test_units() -> void:
	for n: String in ["lancin-soldier", "lancin-javelin", "wearg", "coven-witch", "coven-warlock", "coven-mage", "coven-hag", "witch-classic"]:
		var f := UvFigure.json(RT % n)
		ok(not f.is_empty(), "%s reads" % n)
		var im := FolkTreePose.render(_cut(f))
		var px := 0
		for y in im.get_height():
			for x in im.get_width():
				if im.get_pixel(x, y).a > 0.0:
					px += 1
		ok(px > 150, "%s draws whole (%d px)" % [n, px])
	ok(FolkHold.support_of(UvFigure.json(RT % "wearg")) == 3, "Wearg leans hard on her staff")
	var kit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Assets/uv/folk/kits/lancin-soldier.json"))
	ok(float(kit["sex"]["female"]) > float(kit["sex"]["male"]), "most Lancin foot-soldiers are women")
