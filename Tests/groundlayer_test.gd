extends Test

# The Ground layer (Scripts/Tiles/GroundLayer.gd; docs/plans/wt1-dualgrid.md): a concealed trap draws as what it looks like; a
# repaint recomposes the 4 display cells around it and nothing else; a 40x30 arena composes inside its load budget; ground
# with no art leaves the layer empty (the map's own tiles, as before).

const BUDGET_MS := 75.0  # a 40x30 arena's compose, cold, on the M3 (target device about 4x: 300 ms, tileparts 3)


func arena(size := Vector2i(40, 30)) -> Dictionary:
	var s: ArenaSetup = load("res://Arenas/duel.tres").copy()
	s.size = size
	s.seed = 9
	var n: Node = load("res://Scenes/arena.tscn").instantiate()
	n.get_node("Battle/Arena").setup = s
	tree.root.add_child(n)
	await tree.process_frame
	return {node = n, battle = n.get_node("Battle")}


func _grass_cell(b: Battle) -> Vector2i:  # a cell with grass all around it
	var grass: Terrain = load("res://Terrain/grass.tres")
	for c: Vector2i in b.map.get_used_cells():
		var all := true
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				all = all and b.terrain(c + Vector2i(dx, dy)) == grass
		if all:
			return c
	return Vector2i(-99, -99)


func test_trap_looks_like() -> void:
	var a := await arena()
	var b: Battle = a.battle
	var g := GroundLayer.over(b.map, b.heights)
	b.painted.connect(g.repaint)
	var c := _grass_cell(b)
	var before := []
	for t in GroundLayer.TOUCH:
		before.append(g.signature(c + t))
	b.paint(c, load("res://Terrain/trap.tres"))
	g.flush()
	var after := []
	for t in GroundLayer.TOUCH:
		after.append(g.signature(c + t))
	ok(c.x > -99 and before == after, "a concealed trap draws as the grass it looks like: its 4 display cells keep their signatures (no tell)")
	a.node.free()


func test_repaint_touches_four() -> void:
	var a := await arena()
	var b: Battle = a.battle
	var g := GroundLayer.over(b.map, b.heights)
	b.painted.connect(g.repaint)
	var c := _grass_cell(b)
	var sigs := {}
	for d in g.get_used_cells():
		sigs[d] = g.signature(d)
	b.paint(c, load("res://Terrain/stone.tres"))
	g.flush()
	var changed := []
	for d in g.get_used_cells():
		if g.signature(d) != sigs.get(d):
			changed.append(d)
	changed.sort()
	var want := []
	for t in GroundLayer.TOUCH:
		want.append(c + t)
	want.sort()
	ok(g.touched == 4 and changed == want, "painting stone into grass recomposes its 4 display cells only (%d touched, %d changed)" % [g.touched, changed.size()])
	var plain := Terrain.new()  # a terrain with no art that looks like nothing
	for d in g.get_used_cells():
		b.paint(d, plain)
	g.flush()
	ok(g.get_used_cells().is_empty(), "ground with no art leaves the layer empty: the map's own tiles show, as before")
	a.node.free()


func test_load_budget() -> void:
	var a := await arena()
	var b: Battle = a.battle
	GroundLayer.disk = false
	GroundLayer.forget()
	for cache in [TileCompose._lattice, TileCompose._macro, TileCompose._masks, TileCompose._mask_images, TileCompose._full]:
		cache.clear()  # a run's first battle with no atlas on disk: macro textures and masks built too
	var t0 := Time.get_ticks_usec()
	var g := GroundLayer.over(b.map, b.heights)
	var first := (Time.get_ticks_usec() - t0) / 1000.0
	var held := [g, 0, 0]  # [layer, compose_frames calls and dress builds of the last run: work counts, load-proof]
	var atlas := timed(func() -> void:
		var c0 := TileCompose.composes
		var d0 := TileCompose.dress_builds
		held[0] = GroundLayer.over(b.map, b.heights)
		held[1] = TileCompose.composes - c0
		held[2] = TileCompose.dress_builds - d0, func() -> void:
		held[0].free()
		GroundLayer.forget(), 8)  # composing every signature, the composer's caches warm: idle-equivalent ms, best of 8 (Test.timed)
	g = held[0]
	var n := GroundLayer.slots()
	var composes: int = held[1]
	var builds: int = held[2]
	g.free()
	GroundLayer.save_cache()
	GroundLayer.forget()
	for cache in [TileCompose._lattice, TileCompose._macro, TileCompose._masks, TileCompose._mask_images, TileCompose._full]:
		cache.clear()
	GroundLayer.disk = true
	var cold := timed(func() -> void: held[0] = GroundLayer.over(b.map, b.heights), Callable(), 1)  # a run's first battle, the atlas on disk
	g = held[0]
	var hit := g.composed == 0
	g.free()
	t0 = Time.get_ticks_usec()
	g = GroundLayer.over(b.map, b.heights)
	var warm := (Time.get_ticks_usec() - t0) / 1000.0
	print("    ground 40x30: %d compose calls, %d dress builds; %d display cells, %d signatures, no disk %.1f ms, composing %.1f ms, from disk %.1f ms, warm %.1f ms" % [composes, builds, g.get_used_cells().size(), n, first, atlas, cold, warm])
	# work counts: a signature composes once (not per cell), and the dressed looks stay cached across runs; a regression fails at any load
	ok(composes > 0 and composes <= n and builds == 0, "composing %d signatures took %d compose_frames calls (at most one each) and %d dressed-look builds (0: cached)" % [n, composes, builds])
	ok(g.get_used_cells().size() >= 41 * 31 and hit and cold < BUDGET_MS and atlas < BUDGET_MS, "a 40x30 arena's Ground layer loads in %.1f ms in a fresh run (atlas on disk) and composes in %.1f ms (idle-equivalent: scaled by the load beside each run; budget %d ms on the M3)" % [cold, atlas, BUDGET_MS])
	a.node.free()


# The Meadows' chunks stream in (docs/plans/wt4-scale.md): the Ground layer draws each as it is laid, a few cells a frame (queue()), and what
# it has drawn once the chunks are done is what one compose of the whole map draws: no seam at a chunk border (the cells of an older chunk
# beside a new one recompose too), whatever the slicing.
func test_chunks_stream_seamless() -> void:
	Game.starter = {faction = load("res://Factions/lancin.tres"), role = load("res://Roles/fighter.tres"), name = "Brick"}
	var m: Node = load("res://Scenes/meadows.tscn").instantiate()
	m.get_node("Battle/Meadows").seed = 7
	tree.root.add_child(m)
	await tree.process_frame
	var b: Battle = m.get_node("Battle")
	var md: Meadows = b.get_node("Meadows")
	var g := GroundLayer.over(b.map, b.heights, b.layers)  # (headless runs draw none: this is the layer a screen would have)
	b.ground = g
	var before := b.map.get_used_cells().size()
	md.ensure_around(Vector2i(3 * Meadows.CHUNK, 2 * Meadows.CHUNK))  # chunks far from the landing, in a diagonal
	ok(b.map.get_used_cells().size() > before and not g._pending.is_empty(), "chunks laid as the party walks are queued on the Ground layer")
	var slices := 0
	while not g._pending.is_empty():
		g.flush(0.001)  # a slice spent after one cell: the worst slicing
		slices += 1
	ok(slices > 100, "the queue is drawn over many slices, not at once (%d)" % slices)
	var whole := GroundLayer.over(b.map, b.heights, b.layers)
	var bad := 0
	for d in whole.get_used_cells():
		if g.get_cell_source_id(d) != whole.get_cell_source_id(d) or g.get_cell_atlas_coords(d) != whole.get_cell_atlas_coords(d):
			bad += 1
	ok(bad == 0 and g.get_used_cells().size() == whole.get_used_cells().size(), "streamed chunks draw what the whole map composes in one go (%d of %d cells differ)" % [bad, whole.get_used_cells().size()])
	m.free()


func test_warm_first() -> void:  # the prewarm takes the picked way to play's ground (Scenario.terrains_in) right after Grass, most wanted first (wt21-loadmem, wt22-warmrt)
	var named := Scenario.terrains_in(Play.MUSEUM)
	var grass: Terrain = load("res://Terrain/grass.tres")
	var pond: Terrain = load("res://Terrain/pond.tres")
	var water: Terrain = load("res://Terrain/water.tres")
	var reeds: Terrain = load("res://Terrain/reeds.tres")
	GroundLayer.warm_first(named)
	var a := GroundLayer._next_warm([grass, pond, water] as Array[Terrain])
	var b := GroundLayer._next_warm([pond, water] as Array[Terrain])
	GroundLayer.warm_first([])
	var c := GroundLayer._next_warm([pond, water] as Array[Terrain])
	ok("res://Terrain/water.tres" in named and not "res://Terrain/pond.tres" in named, "a scene's terrains are read from its dependencies: %s" % [named])
	ok(a == 0 and b == 1 and c == 0, "Grass first, then a named terrain before the rest, else file order (%d %d %d)" % [a, b, c])
	GroundLayer.warm_first(PackedStringArray(["res://Terrain/reeds.tres", "res://Terrain/water.tres"]))
	var d := GroundLayer._next_warm([pond, water, reeds] as Array[Terrain])
	GroundLayer.warm_first([])
	ok(d == 2, "of the named, the one asked for first goes first, not the one first in file order (%d)" % d)
	# what a scene's scripts lay at run time (Starnest's generator and stardust), not Battle.gd's (every battle's: the flood)
	var nexus := Scenario.terrains_in("res://Scenes/astral_nexus.tscn")
	ok("res://Terrain/stardust.tres" in nexus and "res://Terrain/generator.tres" in nexus and not "res://Terrain/flood.tres" in nexus, "a scene's scripts name the ground they lay: %s" % [nexus])
	# a binary scene (.scn: an export's form) reads the same as its text
	var bin := "user://warm_first_museum.scn"
	ResourceSaver.save(ResourceLoader.load(Play.MUSEUM, "", ResourceLoader.CACHE_MODE_IGNORE), bin)  # (the file as it is: an earlier test may have changed the cached scene)
	var from_bin := Scenario.terrains_in(bin)
	DirAccess.remove_absolute(bin)
	ok(named.size() > 0 and _same(from_bin, named), "a binary scene names the same ground as its text (%s vs %s)" % [from_bin, named])
	# a generated arena: its painted ground, its modifiers' pieces and the flood, in that order; a Scenario adds its arena to its scene
	var setup := ArenaSetup.new()
	setup.flood_level = 2
	setup.modifiers = [&"reeds"]
	var pieces := SetPieces.current().terrains_for([&"reeds"])
	var lot := Scenario.terrains_in(setup)
	var own := Scenario.new()
	own.arena = setup
	ok(not pieces.is_empty() and lot[0] == "res://Terrain/flood.tres" and _same(lot.slice(1), pieces), "an arena's flood then its modifiers' pieces: %s from %s" % [lot, pieces])
	ok(Scenario.terrains_in(own) == lot, "a scenario with an arena names its arena's ground")
	var dry := ArenaSetup.new()
	ok(Scenario.terrains_in(dry).is_empty(), "a plain dry arena names none (grass is warmed first anyway)")
	Arena.chosen = setup  # (the setter: every way into an arena asks the prewarm)
	var e := GroundLayer._next_warm([water, reeds] as Array[Terrain])
	Arena.chosen = null
	GroundLayer.warm_first([])
	ok("res://Terrain/reeds.tres" in lot and e == 1, "choosing an arena asks the prewarm for its ground (%d)" % e)


func _same(x: PackedStringArray, y: PackedStringArray) -> bool:
	var a := Array(x)
	var b := Array(y)
	a.sort()
	b.sort()
	return a == b
