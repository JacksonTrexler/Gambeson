extends Test

# The dark demo (docs/folk/demo.md): its presets play on the live tree with nothing detached; the shadow greatsword is the imported
# void-shades dark sword brought in through the catalogue; the float, the energetic idle and the swaying curls; the randomized party is
# valid for every seed; the lighting tags reach the units round them, directionally, and what shines stays full-bright.

const F := "res://Assets/uv/folk/runtime/%s.json"
const PRESETS := ["u-death-knight-ai", "u-starman-ai", "u-villager-tired-ai", "u-wizard-classic-ai", "u-paladin-ai", "u-rogue-hooded-ai",
	"u-barbarian-greataxe-ai", "u-fighter-curly-ai"]


static func _fig(n: String) -> Dictionary:
	return UvFigure.json(F % n)


static func _layer(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L
	return {}


# The 8-connected pieces of a cut's drawing, overlays that may fly (energy, specks, auras, glints) aside: 1 when nothing is detached.
static func pieces(c: Dictionary) -> int:
	var on := {}
	for L: Dictionary in c["layers"]:
		var nm := String(L["name"])
		if nm.begins_with("energy@") or nm == "gleam" or nm.begins_with("materials@") or nm.begins_with("ptags@") or nm.begins_with("aura@") \
				or nm.begins_with("shine@"):
			continue
		for k: Vector2i in L["px"]:
			on[k] = true
	var seen := {}
	var n := 0
	var ks: Array = on.keys()
	ks.sort()
	for k: Vector2i in ks:
		if seen.has(k):
			continue
		n += 1
		var stack: Array = [k]
		seen[k] = true
		while not stack.is_empty():
			var q: Vector2i = stack.pop_back()
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var r := q + Vector2i(dx, dy)
					if on.has(r) and not seen.has(r):
						seen[r] = true
						stack.append(r)
	return n


func test_presets_play_whole() -> void:
	for n: String in PRESETS:
		var fig := _fig(n)
		var ctx := UvFolk.prepare(fig)
		for an: String in ["idle", "walk", "attack", "cast"]:
			var K := FolkTreePose.table_keys(fig, an)
			var worst := 0
			var holds := true
			for f: Array in FolkTreePose.table_timeline(fig, K, FolkTreePose.table_frames_at(K, 16.0)):
				var c := FolkTreePose.cut(fig, ctx, f[0], f[1])
				worst = maxi(worst, pieces(c))
				holds = holds and (not fig.get("weapon") or not (_layer(c, "weapon").get("px", {}) as Dictionary).is_empty())
			ok(worst == 1, "%s %s: one piece every frame, in-betweens and all (most pieces: %d)" % [n, an, worst])
			ok(holds, "%s %s: its main item drawn every frame" % [n, an])


func test_shadow_greatsword_from_the_import() -> void:
	var e := FolkItems.entry("res://Assets/parts/weapon/shadow-greatsword-nne-ai.png")
	ok(String(e.get("id", "")) == "shadow-greatsword" and (e["tags"] as Array).has("two_hand") and (e["tags"] as Array).has("glint"),
		"in the catalogue: two-handed, it glints (%s)" % [str(e.get("tags"))])
	var icon := (load("res://Assets/sorted/sheet-base-sprites-void-shades-monsters-auto/weapon-dark-sword.png") as Texture2D).get_image()
	icon.convert(Image.FORMAT_RGBA8)
	var ne := (load("res://Assets/parts/weapon/shadow-greatsword-ne-ai.png") as Texture2D).get_image()
	ne.convert(Image.FORMAT_RGBA8)
	var same := true
	for y in icon.get_height():
		for x in icon.get_width():
			same = same and icon.get_pixel(x, y).to_rgba32() == ne.get_pixel(x + 8, y).to_rgba32()
	ok(same, "its 45-degree drawing is the imported dark sword itself, its wrap at the hand")
	var dk := _fig("u-death-knight-ai")
	var ps := FolkItems.preset_of_tags(FolkItems.tags(dk["weapon"]))
	ok(ps == "twohand", "the death knight holds it in both hands (preset %s)" % ps)
	ok(int(FolkBuild.build_of(dk).get("torso_w", 0)) < 0 and String(dk["body"]) == "tall", "gaunt: tall and thin")
	var t := FolkTree.new()
	tree.root.add_child(t)
	t.build(dk)
	ok(int(t.current["pose"].get("lid", -1)) == 1 and int(t.current["pose"].get("bags", -1)) == 2, "sunken eyes: its own lid and bags under every pose")
	var aura := _layer(t.current, "aura@main")
	ok(not (aura.get("px", {}) as Dictionary).is_empty() and aura.get("glow", false), "the sword wears a violet aura that shines")
	ok(_layer(t.current, "eyes").get("glow", false), "its eyes glow")
	var tg: Dictionary = FolkRuntime.part_tags(dk).get("main", {})
	ok(tg.has("shadow") and tg.has("after_image"), "the sword is tagged shadow and after_image")
	t.free()


func test_greataxe() -> void:
	var b := _fig("u-barbarian-greataxe-ai")
	ok(FolkItems.has(b["weapon"], "two_hand") and FolkItems.preset_of_tags(FolkItems.tags(b["weapon"])) == "maul", "a two-handed axe: swung as the maul set")
	ok(not FolkItems.fits(b, "offhand", "Assets/parts/weapon/buckler-nne-ai.png"), "nothing beside it")


func test_float() -> void:
	var s := _fig("u-starman-ai")
	var airs := {}
	var bent := true
	for k in 8:
		var p := UvFolk.pose_of(s, {"a": "idle", "k": k})
		airs[int(p.get("air", 0))] = true
		bent = bent and float((p.get("ll", [0, 0]) as Array)[1]) != 0.0
	ok(airs.keys().all(func(a: int) -> bool: return a >= 3) and airs.size() >= 2, "the starman hovers 3 px or more and bobs (%s)" % [airs.keys()])
	ok(bent, "its legs hang with the knees bent")


func test_energetic_idle_and_curls() -> void:
	var f := _fig("u-fighter-curly-ai")
	var calm := f.duplicate(true)
	calm.erase("modifiers")
	var moved := 0
	var airs := {}
	var xs := {}
	for k in 8:
		var a := UvFolk.pose_of(f, {"a": "idle", "k": k})
		var b := UvFolk.pose_of(calm, {"a": "idle", "k": k})
		airs[int(a.get("air", 0))] = true
		xs[int(a.get("x", 0))] = true
		if a.get("ll") != b.get("ll"):
			moved += 1
	ok(airs.size() >= 2 and xs.size() >= 3, "the energetic idle bounces and shifts its weight (air %s, x %s)" % [airs.keys(), xs.keys()])
	ok(moved >= 2, "its knees dip on the low beats (%d of 8 frames)" % moved)
	var w := UvFolk.pose_of(f, {"a": "walk", "k": 0})
	var wc := UvFolk.pose_of(calm, {"a": "walk", "k": 0})
	ok(w == wc, "the walk is its own (the bounce is the idle's)")
	var ctx := UvFolk.prepare(f)
	var side: Dictionary = ctx["hair_side"]
	ok(int(side.get("sway", 0)) == 2 and int(side.get("seg", 0)) == 3, "long curls that sway, curl by curl (sway %s, seg %s)" % [side.get("sway"), side.get("seg")])
	var p0 := UvFolk.pose_of(f, {"a": "idle", "k": 0})
	var back0: Dictionary = _layer(FolkTreePose.cut(f, ctx, p0.merged({"sway": 0}, true)), "hair_back")["px"]
	var back2: Dictionary = _layer(FolkTreePose.cut(f, ctx, p0.merged({"sway": 2}, true)), "hair_back")["px"]
	var top := 999
	var bottom := -999
	for k: Vector2i in back0:
		top = mini(top, k.y)
		bottom = maxi(bottom, k.y)
	var shift := func(px: Dictionary, row: int) -> int:
		var m := 999
		for k: Vector2i in px:
			if k.y == row:
				m = mini(m, k.x)
		return m
	ok(shift.call(back0, top) == shift.call(back2, top), "the top curl holds")
	ok(shift.call(back2, bottom) - shift.call(back0, bottom) == 2, "the lowest curl swings 2 px")
	ok(back0.size() - back2.size() <= 2 and back2.size() - back0.size() <= 2, "each curl moves whole (no pixels lost: %d vs %d)" % [back0.size(), back2.size()])
	var sides := {}
	for k in 8:
		var p := UvFolk.pose_of(f, {"a": "idle", "k": k})
		sides[FolkHair.sway_amount(p, side)] = true
	ok(sides.has(2) and sides.has(-2), "the energetic idle swings the curls both ways (%s)" % [sides.keys()])


func test_random_party_valid() -> void:
	var looks := {}
	var bad: Array = []
	for seed in 50:
		for m: Dictionary in FolkParty.party(seed, 4):
			var pr := FolkParty.problems(m)
			if not pr.is_empty():
				bad.append("%d: %s" % [seed, pr])
			looks[JSON.stringify(m, "", true)] = true
	ok(bad.is_empty(), "every randomized adventurer across 50 seeds is valid (%s)" % [bad.slice(0, 3)])
	ok(looks.size() >= 190, "and different (%d distinct of 200)" % looks.size())
	ok(JSON.stringify(FolkParty.party(7, 4)) == JSON.stringify(FolkParty.party(7, 4)), "the same seed, the same party")
	ok(JSON.stringify(FolkParty.party(7, 4)) != JSON.stringify(FolkParty.party(8, 4)), "another seed, another party")
	for seed in [0, 13, 26, 39]:
		for m: Dictionary in FolkParty.party(seed, 4):
			var ctx := UvFolk.prepare(m)
			var c := FolkTreePose.cut(m, ctx, UvFolk.pose_of(m, {"a": "idle", "k": 0}))
			ok(pieces(c) == 1 and FolkTreePose.render(c).get_used_rect().size.y > 12, "seed %d: %s draws whole" % [seed, m["title"]])


func test_lighting_reaches_neighbours() -> void:
	var star := FolkTree.new()
	var vil := FolkTree.new()
	tree.root.add_child(star)
	tree.root.add_child(vil)
	star.build(_fig("u-starman-ai"))
	vil.build(_fig("u-villager-tired-ai"))
	star.position = Vector2(176, 104)
	vil.position = Vector2(224, 114)
	var L := star.lights()
	ok(L.size() >= 2, "the starman's tags give off light: its body and its glowing crown (%d)" % L.size())
	ok(_layer(star.current, "hair").get("glow", false) or _layer(star.current, "hair_front").get("glow", false) or _layer(star.current, "hair_back").get("glow", false),
		"its hair shines (glow)")
	var R := FolkLight.reach([{"name": "starman", "at": star.position, "lights": star.current["lights"]},
		{"name": "villager", "at": vil.position, "lights": vil.current.get("lights", [])}])
	ok(not (R["villager"] as Array).is_empty() and (R["villager"] as Array).all(func(r: Array) -> bool: return r[0] == "starman" and float(r[2]) > 0.0),
		"the starman's light reaches the villager beside it (%s)" % [R["villager"]])
	var amb := FolkLight.unit_ambient()
	var img := vil.render()
	var lit := FolkLight.shade(img, vil.position, L, amb)
	var dark := FolkLight.shade(img, vil.position, [], amb)
	var raw := 0.0
	var night := 0.0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a8 > 0:
				raw += img.get_pixel(x, y).get_luminance()
				night += dark.get_pixel(x, y).get_luminance()
	ok(night >= raw * 0.4, "a unit outside every light still reads, as by moonlight (%.0f %% of its colours; the user: \"unlit units should still be fairly visible\")" % (100.0 * night / maxf(raw, 0.01)))
	var grey := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
	grey.fill(Color(0.4, 0.4, 0.4))
	var violet := [{"at": Vector2(4.5, 4.5), "color": "#a070ff", "radius": 20, "power": 80}]
	var tinted := FolkLight.shade(grey, Vector2.ZERO, violet, amb, {}, 0, 0, -2, int(FolkLight.C().get("tint", 0))).get_pixel(4, 4)
	var plain := FolkLight.shade(grey, Vector2.ZERO, violet, amb, {}, 0, 0, -2, 0).get_pixel(4, 4)
	ok(tinted.b - tinted.g > plain.b - plain.g + 0.02, "a pool carries its light's own hue (tint), not only the ground's colours brighter")
	var near := 0.0
	var far := 0.0
	var nn := 0
	var nf := 0
	var brighter := 0
	for y in img.get_height():
		var xs: Array = []
		for x in img.get_width():
			if img.get_pixel(x, y).a8 > 0:
				xs.append(x)
				if lit.get_pixel(x, y).get_luminance() > dark.get_pixel(x, y).get_luminance() + 0.01:
					brighter += 1
		if xs.size() >= 4:
			near += lit.get_pixel(xs[0], y).get_luminance() / maxf(img.get_pixel(xs[0], y).get_luminance(), 0.01)
			far += lit.get_pixel(xs[-1], y).get_luminance() / maxf(img.get_pixel(xs[-1], y).get_luminance(), 0.01)
			nn += 1
			nf += 1
	ok(brighter > 40, "its light brightens the villager's pixels (%d)" % brighter)
	ok(near / maxi(nn, 1) > far / maxi(nf, 1) * 1.15, "directionally: the edge facing the starman is lit more than the far edge (%.2f vs %.2f)" % [near / maxi(nn, 1), far / maxi(nf, 1)])
	var simg := star.render()
	var gp := FolkLight.glow_px(star.current)
	var sh := FolkLight.shade(simg, star.position, [], amb, gp)
	var full := true
	for k: Vector2i in gp:
		if k.x >= 0 and k.y >= 0 and k.x < simg.get_width() and k.y < simg.get_height() and simg.get_pixelv(k).a8 > 0:
			full = full and sh.get_pixelv(k).get_luminance() >= simg.get_pixelv(k).get_luminance() - 0.001
	ok(not gp.is_empty() and full, "what shines stays full-bright in the dark (%d px)" % gp.size())
	var sp := FolkLight.spec({"aura": "#9a4cff", "shadow": "", "light_power": "30"})
	ok(bool(sp["aura"]) and int(sp["power"]) == 30 and String(sp["color"]) == "#9a4cff", "light_power overrides; the first lighting tag sets the kind")
	ok(int(FolkLight.spec({"shadow": ""})["power"]) < 0, "shadow drinks the light round it")
	star.free()
	vil.free()


func test_demo_scene_runs() -> void:
	var demo: FolkDemoDark = load(FolkDemoDark.SCENE).instantiate()
	demo.manual = true
	tree.root.add_child(demo)
	for i in 36:
		demo.advance(1.0 / 24.0)
	ok(demo.units.size() == 12, "twelve units on the map (%d)" % demo.units.size())
	var drawn := true
	for nm: String in demo.units:
		var t: FolkTree = demo.units[nm]["tree"]
		drawn = drawn and not (t.current.get("layers", []) as Array).is_empty() and t.lit_material != null
	ok(drawn, "each a live tree drawn with the lighting's materials")
	ok(demo.rig.lights_now().size() >= 8, "lights from the units and the nest (%d)" % demo.rig.lights_now().size())
	ok(not (demo.units["villager"]["tree"] as FolkTree).fx.is_empty(), "the villager dozes (an emote on its tree)")
	ok(demo.map.get_used_cells().size() == 15 * 9, "a whole map under them")
	demo.free()
