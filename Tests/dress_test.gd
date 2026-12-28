extends Test

# wt2-dress (docs/plans/wt2-dress.md; tileparts 2.3, 2.5): one tag drives visuals and rules. A tile made wet mid-battle (a Flood laid on
# it) is dressed with Sheen by the tag dresser; the Flood itself draws on the Over layer through the masks, animated as TileSet frames
# (nothing per frame on the CPU); ground carrying `light` sheds glare (a light Zone) and stops when the ground goes.


func arena(preset := "duel") -> Dictionary:
	var s: ArenaSetup = load("res://Arenas/%s.tres" % preset).copy()
	s.seed = 9
	var n: Node = load("res://Scenes/arena.tscn").instantiate()
	n.get_node("Battle/Arena").setup = s
	tree.root.add_child(n)
	await tree.process_frame
	return {node = n, battle = n.get_node("Battle")}


func _grass_cell(b: Battle) -> Vector2i:  # a cell with grass and no layers all around it
	var grass: Terrain = load("res://Terrain/grass.tres")
	for c: Vector2i in b.map.get_used_cells():
		var all := true
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				all = all and b.terrain(c + Vector2i(dx, dy)) == grass
		if all:
			return c
	return Vector2i(-99, -99)


func test_wet_mid_battle_sheen_and_over() -> void:
	var a := await arena()
	var b: Battle = a.battle
	var g := GroundLayer.over(b.map, b.heights, b.layers)
	b.painted.connect(g.repaint)
	var c := _grass_cell(b)
	var sheen := func(lk: TileLook) -> bool: return lk.parts.any(func(p: TilePart) -> bool: return p.id == &"sheen")
	var dry := g.look_of(c)
	var before := g.signature(c)
	var soak: Terrain = load("res://Terrain/flood.tres").duplicate()  # a wet layer with no art of its own (a soaking)
	soak.art = null
	soak.look = null
	var l := b.lay_layer(c, soak)
	g.flush()
	ok(c.x > -99 and not sheen.call(dry) and sheen.call(g.look_of(c)) and g.signature(c) != before, "grass made wet mid-battle (a wet layer laid on it) is dressed with Sheen and its display cells recompose")
	b._lift(c, l, &"test")
	g.flush()
	ok(not sheen.call(g.look_of(c)) and g.signature(c) == before, "dried, it is the same tile as before")
	b.flood(c, 2, 3)
	g.flush()
	var src := g.over_layer.get_cell_source_id(c)
	var at := g.over_layer.get_cell_atlas_coords(c)
	var frames := (g.tile_set.get_source(src) as TileSetAtlasSource).get_tile_animation_frames_count(at) if src >= 0 else 0
	var ripple: TilePart = load("res://Assets/tiles/parts/ripple.tres")
	var drawn := 0
	for t in GroundLayer.TOUCH:
		drawn += 1 if g.over_layer.get_cell_source_id(c + t) >= 0 else 0
	ok(drawn == 4 and frames == ripple.frames and not g.is_processing() and not g.has_method("_process"), "a Flood draws on Over's 4 display cells around it, %d frames played by the TileSet (no _process: no CPU a frame)" % frames)
	ok(not sheen.call(g.look_of(c)), "under a Flood (art of its own, already wet: Ripple) the ground isn't dressed twice")
	var alt := g.over_layer.get_cell_alternative_tile(c)
	var mod := (g.tile_set.get_source(src) as TileSetAtlasSource).get_tile_data(at, alt).modulate.a if src >= 0 else -1.0
	var lt := LookTuning.current()
	var want := roundi(minf(lt.over_alpha + lt.over_step, lt.over_max) * 32) / 32.0
	ok(absf(mod - want) < 0.001, "a rank 2 Flood alone is drawn at its depth's alpha (%.3f, want %.3f)" % [mod, want])
	for k in b.layers[c].duplicate():
		b._lift(c, k, &"test")
	g.flush()
	ok(g.over_layer.get_cell_source_id(c) < 0 and g.signature(c) == before, "drained: no Over, the same ground")
	a.node.free()


func test_light_ground_sheds_glare() -> void:
	var a := await arena()
	var b: Battle = a.battle
	var c := _grass_cell(b)
	var lit: Terrain = load("res://Terrain/grass.tres").duplicate()
	lit.tags = lit.tags.duplicate()
	lit.tags.append(&"light")
	lit.level = 2
	ok(b.light_zone == null or b.light_zone not in b.zones, "no shipped ground sheds light here")
	b.paint(c, lit)
	var lv: Dictionary = Perception._levels(b, c)
	ok(b.light_zone in b.zones and b.light_zone.levels.get(c) == 2 and b.light_zone.levels.get(c + Vector2i.RIGHT) == 1 and not b.light_zone.levels.has(c + Vector2i(2, 0)) and lv.get(&"light") == 2,
		"light ground (level 2) sheds glare: Perception's light kind 2 on it, 1 a tile out, none past")
	b.paint(c, load("res://Terrain/grass.tres"))
	ok(b.light_zone not in b.zones, "painted over, the glare goes with it")
	a.node.free()


# The flooded 40x30 arena (heights, ruins, a third of it under water) composes its Ground, Over, wash and rims inside the load budget
# (groundlayer_test's, on the M3; the composer's caches warm, as after a run's first battle).
func test_flooded_load_budget() -> void:
	var a := await arena("flooded_ruins")
	var b: Battle = a.battle
	GroundLayer.disk = false
	GroundLayer.forget()
	var g := GroundLayer.over(b.map, b.heights, b.layers)  # warms the composer
	var held := [g, 0, 0]  # [layer, compose_frames calls, dressed-look builds of the last run]; the best of eight, each from an empty atlas, scaled by the load right beside it (timed())
	var ms := timed(func() -> void:
		var c0 := TileCompose.composes
		var d0 := TileCompose.dress_builds
		held[0] = GroundLayer.over(b.map, b.heights, b.layers)
		held[1] = TileCompose.composes - c0
		held[2] = TileCompose.dress_builds - d0, func() -> void:
		held[0].free()
		GroundLayer.forget(), 8)
	g = held[0]
	var sigs := GroundLayer.slots()
	var water := g.over_layer.get_used_cells().size()
	print("    flooded_ruins 40x30: %d signatures, %d compose calls, %d dress builds, %d Over cells, composing %.1f ms" % [sigs, held[1], held[2], water, ms])
	GroundLayer.forget()  # the atlas starts over under a live layer (a capture, or the slot cap): its child layers must follow it
	g.setup(b.map, b.heights, b.layers)
	var composes: int = held[1]
	var builds: int = held[2]
	var same := [g.wash, g.rims, g.over_layer].all(func(l: TileMapLayer) -> bool: return l.tile_set == g.tile_set)
	ok(same, "after the atlas starts over, Wash, Rims and Over draw from the new atlas (a stale one drew whole ground tiles as squares)")
	g.free()
	GroundLayer.forget()
	GroundLayer.disk = true
	ok(composes > 0 and composes <= sigs and builds == 0, "flooded arena: %d compose_frames calls for the signatures it holds, %d dressed-look builds (0: cached); counts, not time, so load can't hide a regression" % [composes, builds])
	ok(water > 100 and ms < 75.0, "a flooded 40x30 arena composes in %.1f ms (best of 8, idle-equivalent: scaled by the load beside each run; budget 75 ms on the M3), %d Over cells" % [ms, water])
	a.node.free()
