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
	var plain: Terrain = load("res://Terrain/trap.tres").duplicate()  # a terrain with no art that looks like nothing
	plain.looks_like = &""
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
	g.free()
	GroundLayer.forget()
	t0 = Time.get_ticks_usec()
	g = GroundLayer.over(b.map, b.heights)
	var atlas := (Time.get_ticks_usec() - t0) / 1000.0  # composing every signature, the composer's caches warm
	var n := GroundLayer.slots()
	g.free()
	GroundLayer.save_cache()
	GroundLayer.forget()
	for cache in [TileCompose._lattice, TileCompose._macro, TileCompose._masks, TileCompose._mask_images, TileCompose._full]:
		cache.clear()
	GroundLayer.disk = true
	t0 = Time.get_ticks_usec()
	g = GroundLayer.over(b.map, b.heights)
	var cold := (Time.get_ticks_usec() - t0) / 1000.0  # a run's first battle, the atlas on disk
	var hit := g.composed == 0
	g.free()
	t0 = Time.get_ticks_usec()
	g = GroundLayer.over(b.map, b.heights)
	var warm := (Time.get_ticks_usec() - t0) / 1000.0
	print("    ground 40x30: %d display cells, %d signatures, no disk %.1f ms, composing %.1f ms, from disk %.1f ms, warm %.1f ms" % [g.get_used_cells().size(), n, first, atlas, cold, warm])
	ok(g.get_used_cells().size() >= 41 * 31 and hit and cold < BUDGET_MS and atlas < BUDGET_MS, "a 40x30 arena's Ground layer loads in %.1f ms in a fresh run (atlas on disk) and composes in %.1f ms (budget %d ms on the M3)" % [cold, atlas, BUDGET_MS])
	a.node.free()
