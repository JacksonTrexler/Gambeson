extends Test

# The dark demo (docs/folk/demo.md): its presets play on the live tree with nothing detached; the shadow greatsword is the imported
# void-shades dark sword brought in through the catalogue; the float, the energetic idle and the swaying curls; the randomized party is
# valid for every seed; the lighting tags reach the units round them, directionally, and what shines stays full-bright.

const F := "res://Assets/uv/folk/runtime/%s.json"
const PRESETS := ["u-death-knight-ai", "u-spirit-lightning-ai", "u-villager-tired-ai", "u-wizard-classic-ai", "u-paladin-ai", "u-rogue-hooded-ai",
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
	var s := _fig("u-spirit-lightning-ai")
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
	var mid: int = (top + bottom) / 2
	var sw_low: int = shift.call(back2, bottom) - shift.call(back0, bottom)
	ok(sw_low >= 2 and sw_low > shift.call(back2, mid) - shift.call(back0, mid), "the lowest curl swings furthest, 2 px or more (%d: it dangles, docs/folk/facing.md)" % sw_low)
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
	star.build(_fig("u-spirit-lightning-ai"))
	vil.build(_fig("u-villager-tired-ai"))
	star.position = Vector2(192, 122)  # (as the demo stands them: the starman on the cell beside the nest)
	vil.position = Vector2(224, 124)
	var L := star.lights()
	ok(L.size() >= 2, "the starman's tags give off light: its body and its glowing crown (%d)" % L.size())
	ok(_layer(star.current, "hair").get("glow", false) or _layer(star.current, "hair_front").get("glow", false) or _layer(star.current, "hair_back").get("glow", false),
		"its hair shines (glow)")
	var R := FolkLight.reach([{"name": "starman", "at": star.position, "lights": star.current["lights"]},
		{"name": "villager", "at": vil.position, "lights": vil.current.get("lights", [])}])
	ok(not (R["villager"] as Array).is_empty() and (R["villager"] as Array).all(func(r: Array) -> bool: return r[0] == "starman" and float(r[2]) > 0.0),
		"the starman's light reaches the villager beside it (%s)" % [R["villager"]])
	var amb := Color(String(FolkLight.C().get("ambient", "#303452")))
	var img := vil.render()
	var lit := FolkLight.shade(img, vil.position, L, amb)
	var dark := FolkLight.shade(img, vil.position, [], amb)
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
	ok(demo.units.size() == 11 and demo.starmen.size() == 2, "eleven folk units and two starmen on the map (%d, %d)" % [demo.units.size(), demo.starmen.size()])
	var drawn := true
	for nm: String in demo.units:
		var t: FolkTree = demo.units[nm]["tree"]
		drawn = drawn and not (t.current.get("layers", []) as Array).is_empty() and t.lit_material != null
	ok(drawn, "each a live tree drawn with the lighting's materials")
	ok(demo.rig.lights_now().size() >= 8, "lights from the units and the nest (%d)" % demo.rig.lights_now().size())
	ok(not (demo.units["villager"]["tree"] as FolkTree).fx.is_empty(), "the villager dozes (an emote on its tree)")
	ok(demo.map.get_used_cells().size() == FolkDemoDark.CELLS.x * FolkDemoDark.CELLS.y, "a whole map under them")
	ok(not (demo.units["random_2"]["tree"] as FolkTree).fx.is_empty() and not (demo.units["random_1"]["tree"] as FolkTree).fx.is_empty(),
		"the dazed squints and the drained droops (emotes from the tiles they stand on)")
	ok(not (demo.units["random_3"]["tree"] as FolkTree).injury.is_empty(), "the one on the searing tile is wounded")
	demo.free()


# Jackson, 2026-12-27: "use gambeson starnest scenario: its in space, uses star tiles". The map is a Starnest laid by the Nexus's own rules.
func test_scene_stands_on_a_starnest() -> void:
	var m := FolkDemoDark.space_map()
	var count := func(t: Terrain) -> int: return m.values().filter(func(x: Terrain) -> bool: return x == t).size()
	ok(count.call(AstralNexus.GENERATOR) == 3, "three generators: the nest's and the two it grew (%d)" % count.call(AstralNexus.GENERATOR))
	ok(m[FolkDemoDark.NEST_CELL] == AstralNexus.GENERATOR, "the villager's nest sits on the first generator")
	ok(count.call(Battle.STARTILE) >= 30 and count.call(Battle.STARPANE) >= 3, "startile platforms and starpane wires (%d, %d)" %
		[count.call(Battle.STARTILE), count.call(Battle.STARPANE)])
	var space: Terrain = load("res://Terrain/astral_void.tres")
	ok(count.call(space) > m.size() / 4, "void round it and between the rock chunks (%d of %d cells)" % [count.call(space), m.size()])
	for c: Vector2i in AstralNexus.diamond(FolkDemoDark.NEST_CELL + Vector2i(6, 0), AstralNexus.PLATFORM, func(_c: Vector2i) -> bool: return true):
		ok(m[c] != space, "the east generator's platform is floor (%s)" % c)
	ok(JSON.stringify(FolkDemoDark.space_map().keys()) == JSON.stringify(m.keys()) and FolkDemoDark.space_map().values() == m.values(), "the same map every run")
	var demo: FolkDemoDark = load(FolkDemoDark.SCENE).instantiate()
	demo.manual = true
	tree.root.add_child(demo)
	var off := 0
	for nm: String in demo.units:
		if nm != "villager" and not nm.begins_with("starman"):  # (the starmen float; the villager sits in its nest)
			off += 1 if demo.cells[demo.units[nm]["cell"]] == space else 0
	ok(off == 0, "every unit stands on star floor (%d over the void)" % off)
	ok(demo.rig.statics.size() >= 1 + 2 + 7, "the nest, the two open generators and the seven glowing tiles give off light (%d)" % demo.rig.statics.size())
	demo.free()


# Jackson, Dec 27: "artificial star tiles / circuits are a little bit like boardgame tiles ... Include chunks of plain purple rock the
# circuits embed into: they bleed into the rocks the tiles infest but freestanding / next to one another clean boundaries of grid tile system."
func test_starnest_style_rock_and_circuits() -> void:
	var m := FolkDemoDark.space_map()
	var rock: Terrain = load(FolkDemoDark.ROCK)
	var space: Terrain = load("res://Terrain/astral_void.tres")
	var rocks := m.values().filter(func(x: Terrain) -> bool: return x == rock).size()
	ok(rocks >= 30, "chunks of purple rock (%d cells)" % rocks)
	var embedded := 0
	var free := 0
	for c: Vector2i in m:
		if m[c] == Battle.STARTILE or m[c] == Battle.STARPANE:
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				embedded += 1 if m.get(c + d) == rock else 0
				free += 1 if m.get(c + d) == space else 0
	ok(embedded >= 10 and free >= 4, "circuits embedded in the rock (%d edges) and freestanding over the void (%d edges)" % [embedded, free])
	ok(m[FolkDemoDark.NEST_CELL + Vector2i(-3, 0)] == Battle.STARPANE and m[FolkDemoDark.NEST_CELL + Vector2i(3, 0)] == Battle.STARPANE,
		"the generators wired by starpanes across the void between the chunks")
	var demo: FolkDemoDark = load(FolkDemoDark.SCENE).instantiate()
	demo.manual = true
	tree.root.add_child(demo)
	ok(demo.cells[FolkDemoDark.NEST_CELL + Vector2i(-3, 0)] == Battle.STARPANE and demo.cells[FolkDemoDark.NEST_CELL + Vector2i(3, 0)] == Battle.STARPANE,
		"no powered tile lies over a wire")
	demo.free()
	# the blends, as the Ground layer composes them (corners TL TR BL BR)
	var tile := GroundLayer.look_for(Battle.STARTILE)
	var heal := GroundLayer.look_for(load("res://Terrain/healing_star.tres"))
	var stone := GroundLayer.look_for(rock)
	var sky := GroundLayer.look_for(space)
	var quad := func(img: Image, k: int, want: Image) -> int:  # px of quadrant k that differ from `want`
		var n := 0
		for y in 16:
			for x in 16:
				var p := Vector2i((k & 1) * 16 + x, (k >> 1) * 16 + y)
				n += 0 if img.get_pixelv(p) == want.get_pixelv(p) else 1
		return n
	var creep := TileCompose.compose([tile, stone, stone, stone])
	var face := TileCompose.full(tile)
	var crept := 0
	for k in [1, 2, 3]:
		crept += 256 - quad.call(creep, k, face)
	ok(crept >= 20, "a circuit inside the rock creeps into it (%d of its px in the rock's cells)" % crept)
	ok(quad.call(creep, 0, TileCompose.compose([tile, tile, tile, tile])) == 0, "...while its own cell stays a whole board-game tile")
	var over := TileCompose.compose([tile, sky, sky, sky])
	var spill := 0
	for k in [1, 2, 3]:
		spill += 256 - quad.call(over, k, face)
	ok(spill == 0 and quad.call(over, 0, TileCompose.compose([tile, tile, tile, tile])) == 0, "freestanding over the void: a clean grid edge (%d px over)" % spill)
	var side := TileCompose.compose([tile, heal, tile, heal])
	ok(quad.call(side, 0, TileCompose.compose([tile, tile, tile, tile])) == 0 and quad.call(side, 1, TileCompose.compose([heal, heal, heal, heal])) == 0,
		"two circuits side by side: each a whole tile, a clean grid line between")
	var rim := TileCompose.compose([stone, sky, sky, sky])
	ok(quad.call(rim, 1, TileCompose.compose([sky, sky, sky, sky])) > 0, "the rock itself meets the void with a rough edge (not the grid)")


# The grid edges' blends draw in Godot exactly as the Python reference does (Util/starnest_style.py BLENDS, ref/_starnest.png).
func test_starnest_blends_match_the_reference() -> void:
	var key := {".": "astral_void", "r": "purple_rock", "s": "startile", "p": "starpane", "g": "generator", "H": "healing_star", "X": "searing_star"}
	var blends := ["srrr", "rssr", "s...", "sHsH", ".srs", "prrp", "gsrr", "Xr.r"]
	var ref := Image.load_from_file(ProjectSettings.globalize_path("res://Assets/tiles/ref/_starnest.png"))
	ok(ref != null and ref.get_width() == blends.size() * 32, "the reference blends are there (python3 Util/starnest_style.py ref)")
	if ref == null:
		return
	ref.convert(Image.FORMAT_RGBA8)
	for i in blends.size():
		var cs := []
		for ch in String(blends[i]):
			cs.append(GroundLayer.look_for(load("res://Terrain/%s.tres" % key[ch])))
		var img := TileCompose.compose(cs, Vector2i(1, 2), 3)
		var bad := 0
		for y in 32:
			for x in 32:
				bad += 0 if img.get_pixel(x, y) == ref.get_pixel(i * 32 + x, y) else 1
		ok(bad == 0, "blend %s: TileCompose draws it as tileforge (%d px differ)" % [blends[i], bad])


# The tile QA gate (docs/tile-qa.md) holds with the Starnest tiles: no new error against the baseline.
func test_tile_qa_gate() -> void:
	var out := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://Util/tile_qa.py"), "check", "--gate"], out, true)
	if code == -1 or code == 127:
		print("folk_demo_test: no python3, tile_qa skipped")
		return
	ok(code == 0 and "0 new errors" in "".join(out), "tile_qa check --gate: 0 new errors (%s)" % "".join(out).strip_edges().right(160))


# "use tile creator to spin up a few powered tiles: heal, empower, protect, energize, / negative: debuff, daze, damage": made with
# `Util/god tile <Name> <look words> --on-turn-end <word> --agent` with the seven words themselves (wt5-powerwords); each carries its
# effect at turn end, shows its power sigil (wt5-powerlook) and lies under its unit.
func test_seven_powered_tiles() -> void:
	var want := {"heal": "heal", "empower": "empower", "protect": "protect", "energize": "energize", "debuff": "debuff", "daze": "dazed", "damage": "venom"}
	var demo: FolkDemoDark = load(FolkDemoDark.SCENE).instantiate()
	demo.manual = true
	tree.root.add_child(demo)
	for w: String in FolkDemoDark.POWERED:
		var path := String(FolkDemoDark.POWERED[w][0])
		var t: Terrain = load(path)
		ok(t != null and t.name.ends_with(" ??"), "%s: %s exists, credited to an agent (%s)" % [w, path, t.name if t else "none"])
		if t == null:
			continue
		ok(t.at_end.size() == 1 and t.at_end[0].resource_path == "res://Effects/%s.tres" % want[w], "%s: its turn-end effect is Effects/%s (%s)" % [w, want[w],
			t.at_end.map(func(e: Effect) -> String: return e.resource_path)])
		ok((t.at_end[0].helps() > 0) == (w in ["heal", "empower", "protect", "energize"]), "%s: helps or harms as its word says" % w)
		ok(TileCompose.power_words(t) == [StringName(w)], "%s: its power sigil is %s (%s)" % [w, w, TileCompose.power_words(t)])
		ok(t.art != null and t.art.ground() != null and String(t.art.ground().id) == "circuitface" and t.art.edge_part().grid,
			"%s: a board-game circuit tile (the circuit face, a grid edge)" % w)
		var sym: Array = TileCompose.knobs().get("sigil_shown", {}).get(w, [])
		ok(not sym.is_empty() and t.art.parts.any(func(p: TilePart) -> bool: return p and String(p.id) == String(sym[0])), "%s: its own bold symbol (%s)" % [w, sym])
		var dressed := TileCompose.dress_terrain(t, t.tags)
		ok(dressed.parts.size() == t.art.parts.size(), "%s: no corner sigil over its own symbol (%d parts dressed, %d its own)" % [w, dressed.parts.size(), t.art.parts.size()])
		ok(not FolkDemoDark.tile_light(t).is_empty(), "%s: it glows, so it lights the units on it" % w)
		ok(FileAccess.file_exists(path.get_basename() + ".recipe.json"), "%s: its recipe beside it (the words that made it)" % w)
		var nm := String(FolkDemoDark.POWERED[w][1])
		ok(demo.cells[demo.units[nm]["cell"]] == t, "%s: %s stands on it" % [w, nm])
	ok(Color(String(FolkDemoDark.tile_light(load("res://Terrain/healing_star.tres"))["color"])).g > Color(String(FolkDemoDark.tile_light(load("res://Terrain/searing_star.tres"))["color"])).g,
		"a tile's light takes its own colour (the healing star's greener than the searing star's)")
	demo.free()


# "tone down darkness in demoscene slightly, unlit units should still be fairly visible, as if at night": light.ambient is the knob.
func test_night_is_moonlit() -> void:
	var amb := Color(String(FolkLight.C()["ambient"]))
	var old := Color("#303452")  # the first dark demo's night
	var sum := 0.0
	var sum_old := 0.0
	var n := 0
	for p: String in ["u-rogue-hooded-ai", "u-barbarian-greataxe-ai", "u-paladin-ai", "u-death-knight-ai", "u-villager-tired-ai"]:
		var t := FolkTree.new()
		tree.root.add_child(t)
		t.build(_fig(p))
		var img := t.render()
		var lit := FolkLight.shade(img, Vector2.ZERO, [], amb, FolkLight.glow_px(t.current))
		var dim := FolkLight.shade(img, Vector2.ZERO, [], old, FolkLight.glow_px(t.current))
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a8 > 0:
					sum += lit.get_pixel(x, y).get_luminance()
					sum_old += dim.get_pixel(x, y).get_luminance()
					n += 1
		t.free()
	var avg := sum / maxi(n, 1)
	ok(avg > 0.17, "unlit units read clearly by moonlight: average brightness %.3f (the old night's %.3f)" % [avg, sum_old / maxi(n, 1)])
	ok(avg < 0.45, "and it is still night (%.3f)" % avg)


# "light pools should take a share of the light's own colour": pool_tint adds each light's colour over the lit ground, so a warm light on
# green ground reads warm, not greener.
func test_pools_take_their_lights_colour() -> void:
	var img := Image.create_empty(9, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color8(70, 120, 60))  # grass
	var l := {"at": Vector2(0.5, 0.5), "color": "#ffb040", "radius": 30, "power": 100}
	var amb := Color(String(FolkLight.C()["ambient"]))
	var plain := FolkLight.shade(img, Vector2.ZERO, [l], amb, {}, 0, 0, -2, 0)
	var tinted := FolkLight.shade(img, Vector2.ZERO, [l], amb, {}, 0, 0, -2, int(FolkLight.C()["pool_tint"]))
	var p := plain.get_pixel(0, 0)
	var q := tinted.get_pixel(0, 0)
	ok(int(FolkLight.C()["pool_tint"]) > 0 and q.r - p.r > q.b - p.b and q.r > p.r, "the pool's centre leans to the light's own colour (%s -> %s)" % [p, q])
	ok(tinted.get_pixel(8, 0).is_equal_approx(plain.get_pixel(8, 0)) or tinted.get_pixel(8, 0).r >= plain.get_pixel(8, 0).r, "and fades with it")
	var unit := FolkLight.shade(img, Vector2.ZERO, [], amb, {}, 0, 0, -2, int(FolkLight.C()["pool_tint"]))
	ok(unit.get_pixel(0, 0).is_equal_approx(FolkLight.shade(img, Vector2.ZERO, [], amb, {}, 0, 0, -2, 0).get_pixel(0, 0)), "no light, no tint")
