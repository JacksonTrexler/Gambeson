extends Test

# Spirits and the siphon's look (docs/folk/spirits.md; Jackson, 2026-12-27): the "Spirit of <X>" template and its types play whole on the
# live tree, as their written presets; the Starman drawn on the folk skeleton stays one piece; the glow follows power; a siphon's
# tether drifts from the siphoned unit toward the siphoning one, only while it siphons; pallor deepens with what's lost and slows the
# unit; in the demo the starmen are the Starman's own art, both villagers are siphoned, the second kneels asleep, drained dry.

const DEMO_TEST := preload("res://Tests/folk_demo_test.gd")
const F := "res://Assets/uv/folk/runtime/u-spirit-%s-ai.json"


static func _key(d: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)), "", true)


func test_spirit_presets_play_whole() -> void:
	var K := FolkSpirit.kinds()
	ok(K.size() >= 5 and K[0] == "lightning", "the template's types, Lightning first (%s)" % [K])
	var tags := {}
	for k: String in K:
		var fig := FolkSpirit.figure(k)
		var file := UvFigure.json(F % k)
		ok(_key(file) == _key(fig), "%s: the preset is the template merged with its type" % k)
		ok(String(fig["title"]).begins_with("Spirit of ") and String(fig["title"]).ends_with(" ??"), "%s: titled %s" % [k, fig["title"]])
		ok("float" in fig.get("modifiers", []) and fig.has("garb") and fig.has("hair_spec"), "%s: the shared base (float, robe, crown)" % k)
		tags[String(fig["spirit"]["tag"])] = true
		var ctx := UvFolk.prepare(fig)
		var worst := 0
		var line_worst := 0
		for an: String in ["idle", "walk", "cast"]:
			var tb := FolkTreePose.table_keys(fig, an)
			for p: Array in FolkTreePose.table_timeline(fig, tb, FolkTreePose.table_frames_at(tb, 12.0)):
				var c := FolkTreePose.cut(fig, ctx, p[0], p[1])
				worst = maxi(worst, DEMO_TEST.pieces(c))
				line_worst = maxi(line_worst, _pieces(FolkSpirit.line_px(c["joints"])))
		ok(worst == 1, "%s: idle, walk and cast draw whole (worst %d pieces)" % [k, worst])
		ok(line_worst == 1, "%s: its Starman line figure is one piece in every frame (worst %d)" % [k, line_worst])
	ok(tags.size() == K.size(), "each type its own effect tag (%s)" % [tags.keys()])
	var light := FolkSpirit.figure("lightning")
	ok(String(light["title"]) == "Spirit of Lightning ??" and String(light["ramps"]["hair"]) == "#ffe680" and String(light["garb"]["robe"]["pattern"]) == "stars",
		"Lightning is the composed starman kept: its gold crown, its starry robe")
	ok(not FileAccess.file_exists("res://Assets/uv/folk/runtime/u-starman-ai.json"), "renamed, not copied")


static func _pieces(P: Dictionary) -> int:
	var seen := {}
	var n := 0
	var ks: Array = P.keys()
	ks.sort()
	for k: Vector2i in ks:
		if seen.has(k):
			continue
		n += 1
		var st: Array = [k]
		seen[k] = true
		while not st.is_empty():
			var q: Vector2i = st.pop_back()
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var r := q + Vector2i(dx, dy)
					if P.has(r) and not seen.has(r):
						seen[r] = true
						st.append(r)
	return n


# "use starman sprite as base": the Starman's ring head and one-pixel limbs on the folk skeleton; its star arms raise them in a V.
func test_line_figure() -> void:
	var fig := FolkSpirit.figure("lightning")
	fig["modifiers"] = ["float", "star_arms"]
	var c := FolkTreePose.cut(fig, UvFolk.prepare(fig), UvFolk.pose_of(fig, {"a": "idle", "k": 0}), {})
	var J: Dictionary = c["joints"]
	var P := FolkSpirit.line_px(J)
	var neck: Vector2i = J["neck"]
	ok(P.has(neck) and P.has(J["pelvis"]) and P.has(J["ankle_l"]) and P.has(J["wrist_r"]), "spine, legs and arms reach their joints")
	ok((J["wrist_l"] as Vector2i).y < neck.y + 2 and (J["wrist_r"] as Vector2i).y < neck.y + 2, "star arms: both hands raised (%s, %s)" % [J["wrist_l"], J["wrist_r"]])
	var ring := 0
	for d: Vector2i in FolkSpirit.RING:
		ring += 1 if P.has(Vector2i((J["head"] as Vector2i).x, (J["head"] as Vector2i).y - 7) + d) else 0
	ok(ring == FolkSpirit.RING.size(), "the hollow ring head over the neck")
	var img := FolkSpirit.line_image(c, Color("#e1f0ff"))
	var cols := {}
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a8 > 0:
				cols[img.get_pixel(x, y).to_html()] = true
	ok(cols.size() == 1, "in one colour, as the Starman art (%d)" % cols.size())
	var art: Image = (load("res://Units/Starman.png") as Texture2D).get_image()
	ok(art.get_size() == Vector2i(14, 14), "the original Starman art survives as it was")


func test_glow_follows_power() -> void:
	ok(FolkSpirit.level(0, 20) == 0 and FolkSpirit.level(1, 20) == 1 and FolkSpirit.level(20, 20) == 4, "level 0 without power, 1 with any, 4 full")
	var lv := []
	for p in 21:
		lv.append(FolkSpirit.level(p, 20))
	var mono := true
	for i in range(1, lv.size()):
		mono = mono and int(lv[i]) >= int(lv[i - 1])
	ok(mono, "never dimmer with more power (%s)" % [lv])
	var art: Image = (load("res://Units/Starman.png") as Texture2D).get_image()
	art.convert(Image.FORMAT_RGBA8)
	var on := FolkSpirit.opaque(art)
	var sums: Array = []
	for l in 5:
		var s := 0
		var over := 0
		for tick in 16:
			var H := FolkSpirit.halo(on, l, tick, 3)
			for k: Vector2i in H:
				over += 1 if on.has(k) else 0
				s += (H[k] as Color).a8
		sums.append(s)
		ok(over == 0, "level %d: the halo never covers the drawing" % l)
	ok(int(sums[0]) == 0, "no power, no glow")
	ok(int(sums[1]) < int(sums[2]) and int(sums[2]) < int(sums[3]) and int(sums[3]) < int(sums[4]), "the glow grows with the level (%s)" % [sums])
	var a := FolkSpirit.halo(on, 3, 0, 3)
	var b := FolkSpirit.halo(on, 3, 1, 3)
	ok(_key({"a": a.keys().map(func(k: Vector2i) -> String: return str(k))}) != _key({"a": b.keys().map(func(k: Vector2i) -> String: return str(k))}) or a.values() != b.values(),
		"it flickers from tick to tick")
	var yellow := true
	for k: Vector2i in FolkSpirit.halo(on, 4, 5, 3):
		var c: Color = FolkSpirit.halo(on, 4, 5, 3)[k]
		yellow = yellow and c.r >= c.g and c.g > c.b
	ok(yellow, "a yellow, fiery glow")
	ok(int(FolkSpirit.light(4)["power"]) > int(FolkSpirit.light(1)["power"]) and FolkSpirit.light(0).is_empty(), "the body light too")


func test_tether_drifts_to_the_siphoner() -> void:
	var src := Vector2(20, 100)
	var dst := Vector2(120, 40)
	var K: Dictionary = FolkSpirit.starman()["tether"]
	var life := roundi(float(K["life"]) * float(K["fps"]))
	for i in int(K["motes"]):
		var prev := -1.0
		var rises := 0
		var falls := 0
		for tick in life * 2:
			var s := FolkSpirit.mote_share(i, tick, 5)
			if prev >= 0.0:
				if s > prev:
					rises += 1
				elif s < prev:
					falls += 1
			prev = s
		ok(falls <= 2 and rises >= life * 2 - 4, "mote %d moves on toward the siphoner, starting again at the siphoned one each life (%d on, %d back)" % [i, rises, falls])
	var near_src := 0
	var near_dst := 0
	var count := 0
	var off := 0
	for tick in life:
		for m: Array in FolkSpirit.motes(src, dst, tick, 5):
			var p := Vector2(m[0] as Vector2i)
			count += 1
			near_src += 1 if p.distance_to(src) < 20.0 else 0
			near_dst += 1 if p.distance_to(dst) < 20.0 else 0
			off += 1 if Geometry2D.get_closest_point_to_segment(p, src, dst).distance_to(p) > 5.0 else 0
	ok(off == 0, "every mote keeps near the line (%d off it)" % off)
	ok(count > 0 and count <= int(K["motes"]) * 5 * life, "sparse: a few motes a tick (%d over %d ticks)" % [count, life])
	ok(near_src > 0 and near_dst > 0, "from the siphoned unit all the way to the siphoner (%d, %d)" % [near_src, near_dst])
	var fx := FolkSpiritFx.new()
	fx.manual = true
	tree.root.add_child(fx)
	var t := fx.add_tether(func() -> Vector2: return src, func() -> Vector2: return dst, 5)
	fx.advance(0.5)
	ok(not fx._motes.is_empty(), "drawn while it siphons")
	t["on"] = false
	fx.advance(0.5)
	ok(fx._motes.is_empty(), "and gone when it stops")
	fx.free()
	ok(FolkSpirit.links(null).is_empty(), "no battle, no siphon")


func test_pallor_deepens_and_slows() -> void:
	var prev := -1
	var mono := true
	for lost in 21:
		var p := FolkSpirit.pallor(20 - lost, 20, 20 - lost, 20)
		mono = mono and p >= prev
		prev = p
	ok(mono and FolkSpirit.pallor(20, 20, 20, 20) == 0 and FolkSpirit.pallor(0, 20, 0, 20) == 4, "pallor 0 untouched .. 4 drained, never lighter with more lost")
	ok(FolkSpirit.pallor(20, 20, 0, 20) > 0 and FolkSpirit.pallor(10, 20, 20, 20) > 0, "health and energy both count")
	var skin := Color("#c49a74")
	var sat := []
	for s in 5:
		var c := FolkSpirit.pale(skin, s)
		sat.append(c.s)
	ok(float(sat[0]) > float(sat[2]) and float(sat[2]) > float(sat[4]), "paler step by step (saturation %s)" % [sat])
	ok(FolkSpirit.pale(skin, 4).get_luminance() >= skin.get_luminance() - 0.02, "pale, not darker")
	ok(FolkSpirit.speed(0) == 1.0 and FolkSpirit.speed(4) < FolkSpirit.speed(2) and FolkSpirit.speed(2) < 1.0, "slower the paler (%.2f, %.2f)" % [FolkSpirit.speed(2), FolkSpirit.speed(4)])


func test_demo_siphon() -> void:
	var demo: FolkDemoDark = load(FolkDemoDark.SCENE).instantiate()
	demo.manual = true
	tree.root.add_child(demo)
	ok(demo.starmen.size() == 2 and demo.starmen.values().all(func(s: Dictionary) -> bool: return (s["sprite"] as Sprite2D).texture.resource_path == "res://Units/Starman.png"),
		"the starmen are the Starman's own art")
	ok(int(demo.starmen["starman_w"]["level"]) > int(demo.starmen["starman_e"]["level"]) and int(demo.starmen["starman_e"]["level"]) > 0,
		"the stronger starman glows brighter (%d, %d)" % [demo.starmen["starman_w"]["level"], demo.starmen["starman_e"]["level"]])
	ok(demo.fx.tethers.size() == 3, "tethers from both villagers to the starmen draining them (%d)" % demo.fx.tethers.size())
	var sl: FolkTree = demo.units["sleeper"]["tree"]
	var vi: FolkTree = demo.units["villager"]["tree"]
	ok(int(demo.fx.pale[sl]) == 4 and int(demo.fx.pale[vi]) > 0 and int(demo.fx.pale[vi]) < 4, "the sleeper drained dry, the dozing villager part way (%d, %d)" % [demo.fx.pale[sl], demo.fx.pale[vi]])
	ok(is_equal_approx(float((sl.lit_material as ShaderMaterial).get_shader_parameter("pallor")), FolkSpirit.pallor_amount(4)), "its materials take the pallor")
	ok(not demo.units.has("random_1") or demo.speed_of("random_1") == 1.0, "the unsiphoned play at full speed")
	var stand := FolkTree.new()
	tree.root.add_child(stand)
	stand.build(UvFigure.json("res://Assets/uv/folk/runtime/u-villager-drained-ai.json"))
	stand.play("idle", 24)
	var high: int = (stand.current["joints"]["pelvis"] as Vector2i).y
	var kneeling := true
	for i in 96:
		demo.advance(1.0 / 24.0)
		var J: Dictionary = sl.current["joints"]
		var pel: Vector2i = J["pelvis"]
		kneeling = kneeling and pel.y >= high + 2 and absi((J["knee_l"] as Vector2i).y - (J["ankle_l"] as Vector2i).y) <= 2
	ok(kneeling, "the sleeper stays kneeling: hips low, shins along the floor, every frame")
	ok(not sl.fx.is_empty() and demo._emotes.has("sleeper") and bool(demo._emotes["sleeper"]["loop"]), "asleep (the sleep emote, looping)")
	var sleep_t := float(demo._emotes["sleeper"]["t"])
	var full_t := float(demo._emotes["random_1"]["t"])
	ok(absf(sleep_t / full_t - FolkSpirit.speed(4)) < 0.05, "its emote plays at its speed (%.2f of full, want %.2f)" % [sleep_t / full_t, FolkSpirit.speed(4)])
	stand.free()
	demo.free()
