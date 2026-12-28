extends Test

# Tile parts (docs/plans/tileparts.md 2.1, 2.4): TileCompose draws what Util/tileforge.py draws, pixel for pixel; an edge
# profile's 16 dual-grid masks meet with no step; a terrain without art keeps today's path.

const REF := "res://Assets/tiles/ref/%s.png"


func _looks() -> Dictionary:  # terrain id -> its art, for every terrain that has one
	var out := {}
	for f in DirAccess.get_files_at("res://Terrain"):
		if f.ends_with(".tres"):
			var t: Terrain = load("res://Terrain/" + f)
			if t.art:
				out[f.get_basename()] = t.art
	return out


func _png(path: String) -> Image:  # straight from the file: the reference folder isn't imported
	var im := Image.load_from_file(ProjectSettings.globalize_path(path))
	if im:
		im.convert(Image.FORMAT_RGBA8)
	return im


func _differ(a: Image, b: Image) -> int:
	if a == null or b == null or a.get_size() != b.get_size():
		return TileCompose.TILE * TileCompose.TILE
	var n := 0
	var da := a.get_data()
	var db := b.get_data()
	for i in range(0, da.size(), 4):
		if da[i] != db[i] or da[i + 1] != db[i + 1] or da[i + 2] != db[i + 2] or da[i + 3] != db[i + 3]:
			n += 1
	return n


func test_masks_seam() -> void:
	var T := TileCompose.TILE
	for f in DirAccess.get_files_at("res://Assets/tiles/parts"):
		var e: TilePart = load("res://Assets/tiles/parts/" + f)
		if e.kind != &"edge":
			continue
		var ms := TileCompose.masks(e)
		var steps := 0
		for a in 16:
			for c in 16:
				if (a >> 1 & 1) == (c & 1) and (a >> 3 & 1) == (c >> 2 & 1):  # a's right corners are c's left
					for y in T:
						steps += int(ms[a][y * T + T - 1] != ms[c][y * T])
				if (a >> 2 & 1) == (c & 1) and (a >> 3 & 1) == (c >> 1 & 1):  # a's bottom corners are c's top
					for x in T:
						steps += int(ms[a][(T - 1) * T + x] != ms[c][x])
		var inside := 0
		for i in T * T:
			inside += ms[15][i] - ms[0][i]
		ok(steps == 0 and inside == T * T, "%s: its 16 masks meet with no step (%d px differ on shared edges), 0 empty, 15 full" % [e.id, steps])


func test_parity_with_tileforge() -> void:
	var L := _looks()
	ok(L.size() >= 6, "the shipped terrains with art (%d)" % L.size())
	var T := TileCompose.TILE
	var M := TileCompose.macro_size()
	var lines: Array[String] = []
	var total := 0
	for id: String in L:
		var lk: TileLook = L[id]
		var base: TileLook = L.get("water" if id == "grass" else "grass", lk)
		var ref := _png(REF % id)
		var n := _differ(_png("res://Tiles/%s.png" % id), TileCompose.icon_image(lk))
		for i in 16:
			var w := Vector2i(i % 4, i / 4)
			var corners := []
			for k in 4:
				corners.append(lk if i >> k & 1 else base)
			n += _differ(ref.get_region(Rect2i(w * T, Vector2i(T, T))), TileCompose.full(lk, w, i))
			n += _differ(ref.get_region(Rect2i(Vector2i(M * T, 0) + w * T, Vector2i(T, T))), TileCompose.compose(corners, w, i))
			n += _differ(ref.get_region(Rect2i(Vector2i(2 * M * T, 0) + w * T, Vector2i(T, T))), TileCompose.compose([lk, lk, lk, lk], w, i, i))
		for f in TileCompose.frames(lk):
			n += _differ(ref.get_region(Rect2i(Vector2i(3 * M * T + f * T, 0), Vector2i(T, T))), TileCompose.full(lk, Vector2i.ZERO, 0, f))
		total += n
		lines.append("%s: %d px differ" % [id, n])
	print("  tile parity:\n    " + "\n    ".join(lines))
	ok(total == 0, "TileCompose draws every shipped look as tileforge.py does: icon, windows, transitions, heights, frames (%d px differ)" % total)


# wt2-dress: the mask variants (a lone cell's shape by cell hash) and the tag dresser draw as tileforge.py does (ref/_masks.png,
# ref/_dress.png); every variant keeps variant 0's border px, so any two meet with no step.
func test_variants_and_dresser_parity() -> void:
	var T := TileCompose.TILE
	var V := TileCompose.mask_variants()
	var edges: Array[TilePart] = []
	var names := Array(DirAccess.get_files_at("res://Assets/tiles/parts"))
	names.sort()
	for f: String in names:
		if f.ends_with(".tres"):
			var p: TilePart = load("res://Assets/tiles/parts/" + f)
			if p.kind == &"edge":
				edges.append(p)
	var ms := _png(REF % "_masks")
	var n := 0
	var border := 0
	for i in edges.size():
		for v in V:
			for b in 16:
				var m: PackedByteArray = TileCompose.masks_v(edges[i], v)[b]
				var m0: PackedByteArray = TileCompose.masks(edges[i])[b]
				for y in T:
					for x in T:
						var want := ms.get_pixel(b * T + x, (i * V + v) * T + y).r > 0.5
						n += 1 if (m[y * T + x] == 1) != want else 0
						if x == 0 or y == 0 or x == T - 1 or y == T - 1:
							border += 1 if m[y * T + x] != m0[y * T + x] else 0
	var grass: TileLook = load("res://Terrain/grass.tres").art
	var ds := _png(REF % "_dress")
	var tags: Array = TileCompose.knobs()["dress"].keys()
	tags.sort()
	var px := 0
	for j in tags.size():
		var d := TileCompose.dress(grass, [StringName(tags[j])])
		for f in TileCompose.frames(d):
			px += _differ(ds.get_region(Rect2i(f * T, j * T, T, T)), TileCompose.full(d, Vector2i(1, 2), 1, f))
	# wt7-tileparts: a cell's variant is the same on every machine: the 32-bit hash tileforge.h32 gives (literals from it), negative cells too.
	var cells := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(5, 3), Vector2i(-2, 7), Vector2i(13, -4), Vector2i(40, 29), Vector2i(7, 7)]
	var want := [132323229, 4158941632, 3590222473, 3493191544, 4172946082, 3594779686, 2490556207, 2379718260]
	var got := cells.map(func(d: Vector2i) -> int: return TileCompose.h3(0x51ED, d.x, d.y))
	var picks := cells.all(func(d: Vector2i) -> bool: return GroundLayer.mask_variant(d) == TileCompose.h3(LookTuning.current().ground_seed + 0x51ED, d.x, d.y) % V)
	ok(got == want and picks, "a cell's mask variant hash is tileforge's, platform-stable (%s)" % [got])
	ok(V > 1 and n == 0 and border == 0 and px == 0, "mask variants (%d) and the dresser (%d tags) draw as tileforge.py does (%d mask px, %d dressed px differ); variants keep the border (%d px off)" % [V, tags.size(), n, px, border])


func test_terrain_without_art_unchanged() -> void:
	var bare: Array[String] = []  # wt2b-art: every shipped terrain composes from parts (no old square tile left beside the blended ground)
	for f in DirAccess.get_files_at("res://Terrain"):
		if f.ends_with(".tres") and (load("res://Terrain/" + f) as Terrain).art == null:
			bare.append(f)
	ok(bare.is_empty(), "every shipped terrain has art (%s)" % ", ".join(bare))
	var plain := Terrain.new()  # a player's or a test's terrain with no art and no look
	plain.name = "Bare"
	var sources := b.map.tile_set.get_source_count()
	b.paint(Vector2i(2, 2), plain)
	ok(plain.art == null and b.ground_of(Vector2i(2, 2)) == plain and b.map.tile_set.get_source_count() == sources,
		"a terrain without art paints as before: the placeholder tinted, no source of its own")


# Glow (wt2-tileforge): no shipped look glows, so Assets/tiles/ref/glow.png (tileforge.py render) is its reference: Glow at levels 1-3 over frames 0-2, and
# level 1 in a transition over grass. And it has to read at 1x: level 1 lifts the tile's mean light and a good part of its pixels a visible step.
func test_glow_matches_tileforge_and_reads_at_one_x() -> void:
	var T := TileCompose.TILE
	var ref := _png(REF % "glow")
	ok(ref != null and ref.get_width() == 10 * T, "the glow reference sheet is there")
	var loam: TilePart = load("res://Assets/tiles/parts/loam.tres")
	var base := TileLook.new()
	base.parts.append(loam)
	var n := 0
	var lit: Array[TileLook] = []
	for lv in [1, 2, 3]:
		var g: TilePart = ForgeLog.deep(load("res://Assets/tiles/parts/glow.tres"))
		g.glow_level = lv
		g.id = StringName("glow%d" % lv if lv > 1 else "glow")
		var lk := TileLook.new()
		lk.parts.append(loam)
		lk.parts.append(g)
		lit.append(lk)
		for f in 3:
			n += _differ(ref.get_region(Rect2i(((lv - 1) * 3 + f) * T, 0, T, T)), TileCompose.full(lk, Vector2i.ZERO, 0, f))
	var grass: TileLook = (load("res://Terrain/grass.tres") as Terrain).art
	n += _differ(ref.get_region(Rect2i(9 * T, 0, T, T)), TileCompose.compose([lit[0] if 5 >> 0 & 1 else grass, lit[0] if 5 >> 1 & 1 else grass, lit[0] if 5 >> 2 & 1 else grass, lit[0] if 5 >> 3 & 1 else grass], Vector2i.ZERO, 0))
	ok(n == 0, "TileCompose draws Glow (levels 1-3, the pulse frames, a transition) as tileforge.py does (%d px differ)" % n)
	var dark := TileCompose.full(base).get_data()
	var glow := TileCompose.full(lit[0]).get_data()
	var changed := 0
	var lift := 0
	for i in range(0, dark.size(), 4):
		var d := glow[i] + glow[i + 1] + glow[i + 2] - dark[i] - dark[i + 1] - dark[i + 2]
		lift += d
		if d >= 12:
			changed += 1
	ok(lift / (T * T) >= 12 and changed >= 200, "glow 1 reads at 1x: the tile is %d lighter on average and %d px a visible step lighter" % [lift / (T * T), changed])


# wt7-tileparts: the art parts and their sliders draw as tileforge.py does (ref/parts.png, tileforge.PROBE): a decal's one-off at a spot,
# scaled and shifted; alpha; a drawn part's strokes with a wide pen; a scattered prop; a sprite (a decal's, a prop's) in its ramp by luma; a
# ground shifted darker. Columns: the full tile, the four corners its own (props), the icon. The shipped pond and flowing water ride the parity test.
const PROBE := [
	["pebbles", {density = 0, offset = Vector2i(3, -4), size = 2, shift = 1}],
	["cracks", {alpha = 0.5, size = 3}],
	["foam", {density = 0, size = 2, shift = -1, offset = Vector2i(1, 1)}],
	["lilypads", {density = 3, size = 2, alpha = 0.6}],
	["riverstones", {density = 0, shift = -1}],
	["lilypads", {sprite = "res://Assets/tiles/sprites/riverstone.png", pattern = &"", density = 0, size = 3}],
	["loam", {shift = -1}],
	["foam", {pixels = "canvas", offset = Vector2i(2, -3), shift = -1, alpha = 0.8}],  # the canvas: bars by luma, a half-clear px, then the strokes
]


# tileforge.canvas_probe: diagonal bars, grey by position, one px in nine half-clear, the rest clear.
func _canvas() -> Image:
	var T := TileCompose.TILE
	var img := Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
	for y in T:
		for x in T:
			var on := (x * 3 + y * 5) % 11 < 4
			var g := (x * 8 + y * 3) % 256
			img.set_pixel(x, y, Color8(g, g, g, 255 if on and (x + y) % 9 != 0 else (100 if on else 0)))
	return img


func test_part_tunes_match_tileforge() -> void:
	var T := TileCompose.TILE
	var ref := _png(REF % "parts")
	ok(ref != null and ref.get_height() == PROBE.size() * T, "the parts reference sheet is there")
	var n := 0
	var lines: Array[String] = []
	for j in PROBE.size():
		var p: TilePart = ForgeLog.deep(load("res://Assets/tiles/parts/%s.tres" % PROBE[j][0]))
		for f: String in PROBE[j][1]:
			var v: Variant = PROBE[j][1][f]
			p.set(f, load(v) if f == "sprite" else (_canvas() if f == "pixels" else v))
		var lk := TileLook.new()
		if p.kind != &"ground":
			lk.parts.append(load("res://Assets/tiles/parts/loam.tres"))
		lk.parts.append(p)
		var d := _differ(ref.get_region(Rect2i(0, j * T, T, T)), TileCompose.full(lk, Vector2i(1, 2), 1))
		d += _differ(ref.get_region(Rect2i(T, j * T, T, T)), TileCompose.compose([lk, lk, lk, lk], Vector2i(1, 2), 1))
		d += _differ(ref.get_region(Rect2i(2 * T, j * T, T, T)), TileCompose.icon_image(lk))
		n += d
		lines.append("%s %s: %d" % [PROBE[j][0], PROBE[j][1].keys(), d])
	ok(n == 0, "the part sliders draw as tileforge.py does on every kind (%s)" % ", ".join(lines))
	var a: TilePart = ForgeLog.deep(load("res://Assets/tiles/parts/foam.tres"))
	var b: TilePart = ForgeLog.deep(a)
	a.pixels = _canvas()
	b.pixels = _canvas()
	b.pixels.set_pixel(0, 0, Color.WHITE)
	ok(a.token() != b.token() and a.token() != (load("res://Assets/tiles/parts/foam.tres") as TilePart).token() and a.token().ends_with("#" + a.canvas_bytes().hex_encode().md5_text().substr(0, 8)), "a canvas is part of a look's key: an edited canvas is a new look")


# wt9-starsky: a decal with `twinkle` n animates its first n marks a tile (parity with tileforge is test_parity_with_tileforge, which draws every
# shipped frame); a still look is one cached image in every frame.
func test_twinkle_loops_a_few_marks_and_still_looks_stay_still() -> void:
	var sky: TileLook = load("res://Terrain/astral_void.tres").art
	var n := TileCompose.frames(sky)
	ok(n == 4 and sky.animated(), "the void sky loops 4 frames (%d)" % n)
	var glints: TilePart = sky.parts.filter(func(p: TilePart) -> bool: return p.twinkle > 0)[0]
	var worst := 0
	var moved := 0
	for w in 16:  # (a tile has 0 or 1 glints: the hash decides)
		var a := TileCompose.full(sky, Vector2i(w % 4, w / 4), 1, 0)
		for f in range(1, n):
			var d := _differ(a, TileCompose.full(sky, Vector2i(w % 4, w / 4), 1, f))
			moved += d
			worst = maxi(worst, d)
	ok(moved > 0 and worst <= glints.twinkle * 5, "frames differ only in the twinkling marks (%d px at most, %d allowed)" % [worst, glints.twinkle * 5])
	var grass: TileLook = load("res://Terrain/grass.tres").art
	var pre := TileCompose.full_prefix(grass, grass.key(), Vector2i.ZERO, 0)
	ok(TileCompose.frames(grass) == 1 and TileCompose.full_at(grass, pre, Vector2i.ZERO, 0, 3) == TileCompose.full_at(grass, pre, Vector2i.ZERO, 0, 0), "a still look is one image in every frame")


# wt5-powerlook: a powered tile's sigil comes from its effects' sign (Effect.helps()) through tiles.d/25-sigils.json, not a
# per-tile list: helpful, harmful, both (one each), or none (no effect, or a quiet one the ground already shows); the shown
# look carries the sigil part; a concealed tile shows its cover's, so no tell.
func test_power_sigils_by_effect_sign() -> void:
	var on := func(group: StringName, e: Effect) -> Terrain:
		var t := Terrain.new()
		t.art = (load("res://Terrain/grass.tres") as Terrain).art
		t.set(group, [e] as Array[Effect])
		return t
	var fx := func(stat: StringName, amount: float) -> Effect:
		var e := Effect.new()
		e.stat = stat
		e.amount = amount
		return e
	var rows := [  # terrain, words wanted
		[load("res://Terrain/shrine.tres"), [&"heal"]],  # regen +0.1
		[load("res://Terrain/energizing_shrine.tres"), [&"energize"]],  # ap +0.2
		[on.call(&"afflicts", load("res://Effects/venom.tres")), [&"damage"]],  # poison: more is worse
		[on.call(&"at_end", load("res://Effects/dazed.tres")), [&"daze"]],  # ap -0.1
		[on.call(&"effects", fx.call(&"strength", 1.0)), [&"empower"]],  # no key of its own: the sign's
		[on.call(&"effects", fx.call(&"strength", -1.0)), [&"debuff"]],
		[load("res://Terrain/stew.tres"), [&"heal", &"damage"]],  # regen, then poison, sleep, haste: one of each sign
		[load("res://Terrain/foliage.tres"), []],  # concealment: quiet
		[load("res://Terrain/grass.tres"), []],
	]
	var bad := []
	for r: Array in rows:
		var got := TileCompose.power_words(r[0])
		if got != Array(r[1], TYPE_STRING_NAME, "", null):
			bad.append("%s: %s, not %s" % [(r[0] as Terrain).name, got, r[1]])
	var ids := func(lk: TileLook) -> Array: return lk.parts.map(func(p: TilePart) -> StringName: return p.id)
	var shrine := GroundLayer.look_for(load("res://Terrain/shrine.tres"))
	var trap: Terrain = load("res://Terrain/trap.tres").duplicate()
	trap.effects = [fx.call(&"regen", -0.1)] as Array[Effect]
	var hidden := GroundLayer.look_for(trap)
	ok(bad.is_empty() and &"sigil_plus" in ids.call(shrine) and ids.call(hidden).all(func(i: StringName) -> bool: return not String(i).begins_with("sigil")),
		"sigils by effect sign: %s; the shrine shows its plus, a concealed trap none" % ("; ".join(bad) if bad else "all %d rows" % rows.size()))


# The Ground page of Help (TileHelp): a legend of every sigil, shape and side from the table, and a line a tile with effects that
# names its effect and the shape of its mark (Util/help.py check keeps docs/help/generated/ground.md to it).
func test_help_lists_sigils_and_powered_tiles() -> void:
	var all := TileHelp.entries()
	var text := " ".join(all.map(func(e: Array) -> String: return "%s %s" % [e[0], e[2]]))
	var k := TileCompose.knobs()
	var missing: Array = []
	for w: String in k.sigil_helpful + k.sigil_harmful:
		if "%s = %s" % [k.sigil_shape[w], w] not in text:
			missing.append(w)
	var shrine := all.filter(func(e: Array) -> bool: return e[0] == "Shrine")
	var stew := all.filter(func(e: Array) -> bool: return e[0] == "Magic Stew")
	ok(missing.is_empty() and "Bottom-right, cream" in text and "Bottom-left, red" in text, "the legend gives every sigil's shape and word, helpful bottom-right cream, harmful bottom-left red (missing %s)" % [missing])
	ok(shrine.size() == 1 and "Heal" in shrine[0][2] and "mark: plus" in shrine[0][2] and "mark: plus, X" in stew[0][2] and all.any(func(e: Array) -> bool: return e[0] == "Foliage" and "mark" not in e[2]),
		"a tile's line names its effect and its marks, none for the quiet: %s" % [shrine])
