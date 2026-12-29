extends Test

# Light orbs (docs/folk/magic.md "Light orbs"; FolkLightOrb): each element's orb in either hand of any style, floating over an open palm,
# drawn from its own frames; its light present and coloured by its element, lighting its holder and its neighbours on the side facing it,
# following the hand across a walk; a shadow orb darkens; the shader's light data and maths agree with the CPU's (FolkLight.shade); the
# words and the Tavern's hand grid hold it.

const RT := "res://Assets/uv/folk/runtime/%s.json"
const STYLES := ["standard", "nimble", "steady", "cleric"]


static func _fig(base: String, over := {}) -> Dictionary:
	var f := UvFigure.json(RT % base).duplicate(true)
	for k: String in over:
		if over[k] == null:
			f.erase(k)
		else:
			f[k] = over[k]
	return f


static func _layer(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L
	return {}


static func _tones(el: String) -> Dictionary:
	var out := {}
	for h: Variant in ((FolkLightOrb.R()["elements"] as Dictionary)[el] as Dictionary)["tones"]:
		out[Color(String(h)).to_rgba32()] = true
	return out


static func _connected(px: Dictionary) -> bool:
	if px.is_empty():
		return false
	var ks: Array = px.keys()
	ks.sort()
	var seen := {ks[0]: true}
	var stack: Array = [ks[0]]
	while not stack.is_empty():
		var q: Vector2i = stack.pop_back()
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var r := q + Vector2i(dx, dy)
				if px.has(r) and not seen.has(r):
					seen[r] = true
					stack.append(r)
	return seen.size() == px.size()


func _tree(fig: Dictionary) -> FolkTree:
	var t := FolkTree.new()
	tree.root.add_child(t)
	t.build(fig)
	return t


func test_catalogue_and_words() -> void:
	var els := FolkLightOrb.elements()
	ok(els.size() == 8 and els.has("flame") and els.has("shadow") and els.has("light"), "eight orbs: light and seven elements (%s)" % [els])
	var listed := {}
	for p: SpritePart in FolkItems.options(UvFolk.RIG):
		listed[String(FolkItems.entry(UvDoll.part_path(p)).get("id", ""))] = true
	var all_in := true
	for el: String in els:
		var path := FolkLightOrb.path_of(el)
		all_in = all_in and listed.has(FolkLightOrb.id_of(el)) and FolkItems.all(path, ["one_hand", "focus", "held_up", "light"]) \
			and FolkHold.palm_item(path) and FolkLightOrb.element_of(path) == el
		var fr := FolkLightOrb.frames(el)
		for f in fr:
			all_in = all_in and _connected(FolkLightOrb.frame_px(el, f))
	ok(all_in, "each is in the Tavern's hand grid, tagged one_hand focus held_up light, a palm item, every frame whole (no orphan pixel)")
	ok(FolkLightOrb.element_word("fire") == "flame" and FolkLightOrb.element_word("lightning") == "spark" and FolkLightOrb.element_word("holy") == "radiant"
		and FolkLightOrb.element_word("nope") == "", "element words: fire is the flame, lightning the spark, holy the radiant mote")
	Expanded.debug = true
	var u := Unit.new()
	var ops := SoulOps.new(u, ForgeLog.new())
	ops.say("figure folk")
	var r := ops.say("hold off light fire")
	var held := ""
	for p: SpritePart in (u.doll as UvDoll).pieces:
		if p and UvDoll.slot_of(p) == "offhand":
			held = UvDoll.part_path(p)
	ok(r.ok and FolkLightOrb.element_of(held) == "flame", "SoulOps: hold off light fire puts the flame orb in the off hand (%s, %s)" % [r.get("why"), held])
	var r2 := ops.say("hold main light")
	var main := ""
	for p: SpritePart in (u.doll as UvDoll).pieces:
		if p and UvDoll.slot_of(p) == "weapon":
			main = UvDoll.part_path(p)
	ok(r2.ok and FolkLightOrb.element_of(main) == "light", "hold main light: the plain light orb in the main hand (%s)" % main)
	ok(ops.say("hold off light pudding").why == &"bad_word" and ops.words_for(&"hold", 2, ["off", "light"]).has("frost"), "an unknown element is refused, offering the elements")
	var fig: Dictionary = u.to_dict().get("figure", {})
	var back := UvDoll.from_dict(fig)
	ok(back != null and FolkLightOrb.element_of(String(back.spec().get("offhand", ""))) == "flame", "saved with the unit: its figure comes back holding the flame")
	u.free()


# Every element in the off hand and in the main hand, on four styles: drawn from the element's frames in its tones, on an open palm,
# floating clear of it, whole.
func test_either_hand_any_style() -> void:
	var bad: Array = []
	var n := 0
	for st: String in STYLES:
		for el: String in FolkLightOrb.elements():
			for hand: String in ["off", "main"]:
				var over := {"style": st, "weapon": null, "offhand": null, "part_tags": null}
				over["offhand" if hand == "off" else "weapon"] = FolkLightOrb.path_of(el)
				if hand == "main":
					over["offhand"] = null
				var t := _tree(_fig("u-rogue-hooded-ai", over))
				for an: String in ["idle", "walk"]:
					t.play(an)
					for i in [0, 4]:
						t._i = i
						t._pose_frame(t._frames[i])
						var c := t.current
						var L := _layer(c, "offhand" if hand == "off" else "weapon")
						var hn := "hand_l" if hand == "off" else "hand_r"
						var H := _layer(c, hn)
						var px: Dictionary = L.get("px", {})
						var tones := _tones(el)
						var in_tones := not px.is_empty() and (px.values() as Array).all(func(col: Color) -> bool: return tones.has(col.to_rgba32()))
						var back: bool = ("al" if hand == "off" else "ar") in (c["pose"].get("back", []) as Array)  # (an arm behind the body keeps its fist)
						var palm: bool = c["pose"].get("palm_" + hn.substr(5), false) or back
						var low := -1000
						for k: Vector2i in px:
							low = maxi(low, k.y)
						var top := 1000
						for k: Vector2i in H.get("px", {}):
							top = mini(top, k.y)
						var clear: bool = low <= top or not c["pose"].get("palm_" + hn.substr(5), false)  # (clear of the palm's row; a flicker's spark may reach the fingertips' row)
						for k: Vector2i in px:  # (on a palm it floats; a fist holds it)
							clear = clear and not (c["pose"].get("palm_" + hn.substr(5), false) and (H.get("px", {}) as Dictionary).has(k))
						n += 1
						if not (in_tones and palm and clear and _connected(px)):
							bad.append("%s %s %s %s%d: tones %s palm %s clear %s (%d/%d)" % [st, el, hand, an, i, in_tones, palm, clear, low, top])
				t.free()
	ok(bad.is_empty(), "%d drawings: each orb in its tones, whole, floating over an open palm (a fist where the arm is behind the body), either hand, any style %s" % [n, bad.slice(0, 4)])


func test_light_coloured_by_element() -> void:
	var bad: Array = []
	for el: String in FolkLightOrb.elements():
		var t := _tree(_fig("u-rogue-hooded-ai", {"offhand": FolkLightOrb.path_of(el), "part_tags": null}))
		var want: Array = FolkItems.entry(FolkLightOrb.path_of(el)).get("part_tags", [])
		var col := String(want[0]).get_slice("=", 1)
		var got := {}
		for l: Dictionary in t.current.get("lights", []):
			if String(l["part"]) == "off":
				got = l
		var glow := bool(_layer(t.current, "offhand").get("glow", false))
		if got.is_empty() or String(got["color"]) != col or not glow or (int(got["power"]) < 0) != (el == "shadow"):
			bad.append("%s: %s glow %s" % [el, got, glow])
		t.free()
	ok(bad.is_empty(), "each orb gives off its element's light from the off hand and shines full-bright (the shadow's drinks the light) %s" % [bad])
	var t2 := _tree(_fig("u-wizard-classic-ai", {"offhand": FolkLightOrb.path_of("frost"), "part_tags": {"offhand": ["light_radius=12"]}}))
	var l2 := {}
	for l: Dictionary in t2.current.get("lights", []):
		if String(l["part"]) == "off":
			l2 = l
	ok(not l2.is_empty() and int(l2["radius"]) == 12 and String(l2["color"]) == "#a0dcff", "a figure's own tags on the orb win over the item's (radius 12, the frost's colour kept)")
	var plain := {"rig": "folk", "style": "standard", "body": "medium"}
	ok(is_same(FolkItems.tagged(plain, {}), plain), "a figure whose items carry no tags is drawn as it was (the same figure)")
	t2.free()


# The holder lit on the side facing its orb, a neighbour standing in front of it lit on the edge facing the holder.
func test_lights_holder_and_neighbour_from_its_side() -> void:
	var holder := _tree(_fig("u-rogue-hooded-ai", {"offhand": FolkLightOrb.path_of("flame"), "part_tags": null}))
	var other := _tree(_fig("u-villager-tired-ai"))
	holder.position = Vector2(100, 100)
	other.position = Vector2(118, 100)  # (in front of the holder, the way it faces)
	var L: Array = []
	for l: Dictionary in holder.current["lights"]:
		var w := l.duplicate()
		w["at"] = holder.position + (l["at"] as Vector2)
		w["owner"] = 0
		L.append(w)
	var amb := Color(String(FolkLight.C().get("ambient", "#6a7096")))
	var img := other.render()
	var lit := FolkLight.shade(img, other.position, L, amb)
	var dark := FolkLight.shade(img, other.position, [], amb)
	var near := 0.0
	var far := 0.0
	var nr := 0
	var brighter := 0
	for y in img.get_height():
		var xs: Array = []
		for x in img.get_width():
			if img.get_pixel(x, y).a8 > 0:
				xs.append(x)
				if lit.get_pixel(x, y).get_luminance() > dark.get_pixel(x, y).get_luminance() + 0.01:
					brighter += 1
		if xs.size() >= 4:
			near += lit.get_pixel(xs[0], y).get_luminance() / maxf(dark.get_pixel(xs[0], y).get_luminance(), 0.01)
			far += lit.get_pixel(xs[-1], y).get_luminance() / maxf(dark.get_pixel(xs[-1], y).get_luminance(), 0.01)
			nr += 1
	ok(brighter > 40, "the flame lights the neighbour (%d px brighter)" % brighter)
	ok(near / maxi(nr, 1) > far / maxi(nr, 1) * 1.1, "on the edge facing the holder more than the far edge (%.2f vs %.2f)" % [near / maxi(nr, 1), far / maxi(nr, 1)])
	var himg := holder.render()
	var hl := FolkLight.shade(himg, holder.position, L, amb, FolkLight.glow_px(holder.current), -1, -1, 0)
	var hd := FolkLight.shade(himg, holder.position, [], amb, FolkLight.glow_px(holder.current), -1, -1, 0)
	var orb_x := int((holder.current["lights"][0]["at"] as Vector2).x)
	var side_n := 0.0
	var side_f := 0.0
	var cn := 0
	var cf := 0
	for y in himg.get_height():
		for x in himg.get_width():
			if himg.get_pixel(x, y).a8 == 0 or FolkLight.glow_px(holder.current).has(Vector2i(x, y)):
				continue
			var gain := hl.get_pixel(x, y).get_luminance() - hd.get_pixel(x, y).get_luminance()
			if absi(x - orb_x) <= 3:
				side_n += gain
				cn += 1
			elif absi(x - orb_x) >= 6:
				side_f += gain
				cf += 1
	ok(cn > 0 and side_n / cn > 0.0 and side_n / maxi(cn, 1) > side_f / maxi(cf, 1), "its holder lit by it, most where it is held (%.3f vs %.3f)" % [side_n / maxi(cn, 1), side_f / maxi(cf, 1)])
	holder.free()
	other.free()


# The light comes from the orb's own pixels and moves with the hand as the unit walks (and floats with the orb).
func test_light_follows_the_hand() -> void:
	var t := _tree(_fig("u-rogue-hooded-ai", {"offhand": FolkLightOrb.path_of("radiant"), "part_tags": null}))
	t.play("walk")
	var seen := {}
	var ok_all := true
	for i in t.frame_count():
		t._i = i
		t._pose_frame(t._frames[i])
		var px: Dictionary = _layer(t.current, "offhand")["px"]
		var mid := Vector2.ZERO
		for k: Vector2i in px:
			mid += Vector2(k) + Vector2(0.5, 0.5)
		mid /= px.size()
		var l: Dictionary = t.current["lights"][0]
		var w: Vector2i = t.current["joints"]["wrist_l"]
		var d := (l["at"] as Vector2) - Vector2(w)
		ok_all = ok_all and (l["at"] as Vector2).distance_to(mid) < 0.01 and absf(d.x) <= 4.0 and d.y < 0.0 and d.y > -8.0
		seen[Vector2i((l["at"] as Vector2).floor())] = true
	ok(ok_all, "on every drawing of the walk the light is the orb's middle, just over the hand")
	ok(seen.size() >= 3, "and it moves with the hand across the walk (%d places)" % seen.size())
	t.position = Vector2(40, 0)
	ok((t.lights()[0]["at"] as Vector2).x - (t.current["lights"][0]["at"] as Vector2).x == 40.0, "in world px where the tree stands (what the rig feeds the shader)")
	t.free()


func test_shadow_orb_darkens() -> void:
	var t := _tree(_fig("u-rogue-hooded-ai", {"offhand": FolkLightOrb.path_of("shadow"), "part_tags": null}))
	var l: Dictionary = (t.current["lights"][0] as Dictionary).duplicate()
	var g := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	g.fill(Color8(90, 80, 110))
	var amb := Color(String(FolkLight.C().get("ambient", "#6a7096")))
	var with := FolkLight.shade(g, Vector2.ZERO, [l], amb, {}, 0, 0)
	var without := FolkLight.shade(g, Vector2.ZERO, [], amb, {}, 0, 0)
	var at := Vector2i((l["at"] as Vector2).floor())
	ok(int(l["power"]) < 0 and with.get_pixelv(at).get_luminance() < without.get_pixelv(at).get_luminance() - 0.05,
		"the shadow orb drinks the light round it (%.3f < %.3f)" % [with.get_pixelv(at).get_luminance(), without.get_pixelv(at).get_luminance()])
	var gl := _layer(t.current, "shine@orb_off")
	var darker := not gl.is_empty()
	for k: Vector2i in gl.get("px", {}):
		var under := Color(0, 0, 0, 0)
		for L: Dictionary in t.current["layers"]:
			if L["px"].has(k) and not String(L["name"]).begins_with("shine@"):
				under = L["px"][k]
		darker = darker and (gl["px"][k] as Color).get_luminance() <= under.get_luminance() + 0.001
	ok(darker, "and darkens the palm under it, where the others brighten it")
	var t2 := _tree(_fig("u-rogue-hooded-ai", {"offhand": FolkLightOrb.path_of("flame"), "part_tags": null}))
	ok(not _layer(t2.current, "shine@orb_off").is_empty(), "a flame's glint on the palm under it")
	t.free()
	t2.free()


# The shader path: the rig feeds the orb's light (where the tree stands, flickered) into the uniforms; the shader's maths, read from those
# uniforms (a port of folk_lit.gdshader's map and glow paths), shade a floor and the orb exactly as FolkLight.shade does on the CPU.
func test_cpu_and_shader_paths_agree() -> void:
	var rig := FolkLightRig.new()
	rig.manual = true
	tree.root.add_child(rig)
	var t := FolkTree.new()
	rig.add_tree(t)
	tree.root.add_child(t)
	t.build(_fig("u-rogue-hooded-ai", {"offhand": FolkLightOrb.path_of("flame"), "part_tags": null}))
	t.position = Vector2(48, 20)
	rig.tick = 5
	var L := rig.lights_now()
	var mine := t.lights()[0] as Dictionary
	var fed := {}
	for l: Dictionary in L:
		if String(l.get("part", "")) == "off":
			fed = l
	ok(not fed.is_empty() and (fed["at"] as Vector2) == (mine["at"] as Vector2) and String(fed["color"]) == String(mine["color"])
		and int(fed["radius"]) == int(mine["radius"]), "the rig feeds the orb's light where the hand holds it (%s)" % [fed])
	rig.update()
	var A: PackedVector4Array = rig.map_mat.get_shader_parameter("light_a")
	var B: PackedVector4Array = rig.map_mat.get_shader_parameter("light_b")
	var count := int(rig.map_mat.get_shader_parameter("light_count"))
	var idx := L.find(fed)
	ok(idx >= 0 and idx < count and is_equal_approx(A[idx].x, (fed["at"] as Vector2).x) and is_equal_approx(A[idx].w, float(fed["power"]) / 100.0)
		and is_equal_approx(B[idx].x, Color(String(fed["color"])).r) and int(B[idx].w) == int(fed["owner"]), "in the shader's uniforms as it is on the CPU")
	var C := FolkLight.C()
	var amb := Color(String(C.get("ambient", "#6a7096")))
	var floor_img := Image.create_empty(96, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 96:
			floor_img.set_pixel(x, y, Color8(60 + (x * 7 + y * 3) % 20, 50, 80 + (x + y) % 9))
	var tint := int(C.get("pool_tint", 0))
	var cpu := FolkLight.shade(floor_img, Vector2.ZERO, L, amb, {}, 0, 0, -2, tint)
	var worst := 0
	for y in 64:
		for x in 96:
			var g := _shader_map(floor_img.get_pixel(x, y), Vector2(x, y), A, B, count, amb, float(C.get("gain", 100)) / 100.0, float(C.get("bands", 4)),
				float(tint) / 100.0, float(C.get("most", 140)) / 100.0)
			var c := cpu.get_pixel(x, y)
			worst = maxi(worst, maxi(absi(g.r8 - c.r8), maxi(absi(g.g8 - c.g8), absi(g.b8 - c.b8))))
	ok(worst <= 1, "the floor under the orb shaded by the shader's maths and by FolkLight.shade: within %d of 255" % worst)
	var img := t.render()
	var gp := FolkLight.glow_px(t.current)
	var shaded := FolkLight.shade(img, t.position, L, amb, gp, -1, -1, 0)
	var boost := float(C.get("glow_boost", 125)) / 100.0
	var orb_same := not gp.is_empty()
	for k: Vector2i in _layer(t.current, "offhand")["px"]:
		var c := img.get_pixelv(k)
		var want := Color(minf(c.r * boost, 1.0), minf(c.g * boost, 1.0), minf(c.b * boost, 1.0), c.a)
		orb_same = orb_same and gp.has(k) and shaded.get_pixelv(k).is_equal_approx(want)
	ok(orb_same, "the orb drawn full-bright (the glow material's maths) on both paths")
	t.free()
	rig.free()


# folk_lit.gdshader's fragment for the map (rim 0, no moon), from its uniforms.
static func _shader_map(c: Color, p: Vector2, A: PackedVector4Array, B: PackedVector4Array, count: int, amb: Color, gain: float, bands: float, tint: float, most: float) -> Color:
	var q := p.floor() + Vector2(0.5, 0.5)
	var L := Vector3(amb.r, amb.g, amb.b)
	var T := Vector3.ZERO
	for i in count:
		var dv := Vector2(A[i].x, A[i].y) - q
		var d := dv.length()
		var r := A[i].z
		if d >= r:
			continue
		var f := ceilf((1.0 - d / r) * bands - 1e-4) / bands
		var k := f * f * A[i].w * gain
		L += Vector3(k, k, k) if k < 0.0 else Vector3(B[i].x, B[i].y, B[i].z) * k
		if k > 0.0:
			T += Vector3(B[i].x, B[i].y, B[i].z) * k
	return Color(minf(c.r * clampf(L.x, 0.0, most) + T.x * tint, 1.0), minf(c.g * clampf(L.y, 0.0, most) + T.y * tint, 1.0), minf(c.b * clampf(L.z, 0.0, most) + T.z * tint, 1.0), c.a)


# The Starnest demo (docs/folk/demo.md): the rogue carries a radiant light, the wizard a flame; the rogue walks, its pool with it.
func test_demo_orbs_and_walk() -> void:
	var demo: FolkDemoDark = load(FolkDemoDark.SCENE).instantiate()
	demo.manual = true
	tree.root.add_child(demo)
	demo.advance(1.0 / 24.0)
	var rog: FolkTree = demo.units["rogue"]["tree"]
	var wiz: FolkTree = demo.units["wizard"]["tree"]
	ok(FolkLightOrb.element_of(String(rog.fig.get("offhand", ""))) == "radiant" and FolkLightOrb.element_of(String(wiz.fig.get("offhand", ""))) == "flame",
		"the rogue holds a radiant light, the wizard a flame")
	var at0 := rog.position
	var l0 := {}
	for l: Dictionary in demo.rig.lights_now():
		if l.get("owner", -1) == demo.rig.trees.find(rog) and String(l["part"]) == "off":
			l0 = l
	for i in 72:  # to 3.0 s: mid-walk
		demo.advance(1.0 / 24.0)
	var l1 := {}
	for l: Dictionary in demo.rig.lights_now():
		if l.get("owner", -1) == demo.rig.trees.find(rog) and String(l["part"]) == "off":
			l1 = l
	ok(not l0.is_empty() and not l1.is_empty() and rog.position.x > at0.x + 16 and (l1["at"] as Vector2).x > (l0["at"] as Vector2).x + 16,
		"the rogue walks east and its light goes with it (%s -> %s)" % [l0.get("at"), l1.get("at")])
	for i in 120:  # past 8 s: walked back
		demo.advance(1.0 / 24.0)
	ok(rog.position.distance_to(at0) < 1.0, "and back where it started by the loop's end (%s, %s)" % [rog.position, at0])
	demo.free()
