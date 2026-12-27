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
		var n := _differ(_png("res://Tiles/%s.png" % id), TileCompose.full(lk))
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


func test_terrain_without_art_unchanged() -> void:
	var bare := 0
	var loaded: Array[String] = []
	for f in DirAccess.get_files_at("res://Terrain"):
		if not f.ends_with(".tres"):
			continue
		var t: Terrain = load("res://Terrain/" + f)
		if FileAccess.get_file_as_string("res://Terrain/" + f).contains("TileLook"):
			continue
		bare += 1
		if t.art != null:
			loaded.append(f)
	ok(loaded.is_empty(), "no art in its file, none loaded (%s)" % ", ".join(loaded))
	var pond: Terrain = load("res://Terrain/pond.tres")
	var sources := b.map.tile_set.get_source_count()
	b.paint(Vector2i(2, 2), pond)
	ok(bare > 20 and b.ground_of(Vector2i(2, 2)) == pond and b.map.tile_set.get_source_count() == sources,
		"a terrain without art paints as before: the placeholder tinted, no source of its own (%d bare terrains)" % bare)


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
