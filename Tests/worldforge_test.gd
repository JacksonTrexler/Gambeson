extends Test

# Worldforge's Tile and Set piece tabs (w95-worldforge-tiles, docs/plans/w95-worldforge-tiles.md): set pieces are a file each (L5) and SetPieces.all() keeps the
# inline ones first, then the folders' by file name; a piece painted in the builder is one event a stroke ("Temple": "Stone", "Large"), publishes, and is laid by
# its tag; a tile drawn in the builder shares its history with its form, publishes with its look in the file, passes ContentCheck and writes the game's pair of
# files (Terrain/<id>.tres naming Tiles/<id>.png, tile.py's rule) in a folder of the test's own. Tests/run.gd points Content.ROOT at a folder of the run's own.

var SCRATCH := "user://worldforge_test_res_%d/" % OS.get_process_id()  # (a folder per run: concurrent suites share user://)


func _forge() -> ForgeShell:
	var s: ForgeShell = load("res://Scenes/Forges/worldforge.tscn").instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	return s


func _clean() -> void:
	for kind in [&"setpiece", &"terrain"]:
		var d := Content.user_dir(kind)
		if DirAccess.dir_exists_absolute(d):
			for f in DirAccess.get_files_at(d):
				DirAccess.remove_absolute(d + "/" + f)
	var icons := Content.icon_path(&"terrain", "x", true).get_base_dir()
	if DirAccess.dir_exists_absolute(icons):
		for f in DirAccess.get_files_at(icons):
			DirAccess.remove_absolute(icons + "/" + f)
	if DirAccess.dir_exists_absolute(SCRATCH):
		Drafts._remove(SCRATCH)
	Content.refresh()


# The pieces are the inline list, then SetPieces/ by file name, then the player's folder: the same order whatever is added, so a seed lays the same arena.
func test_set_pieces_are_a_file_each_in_a_fixed_order() -> void:
	var sp := SetPieces.current()
	var all := sp.all()
	var files := Array(DirAccess.get_files_at("res://SetPieces")).filter(func(f: String) -> bool: return f.ends_with(".tres"))
	files.sort()
	ok(files.size() >= 2 and all.size() == sp.pieces.size() + files.size(), "the folder's pieces join the inline ones")
	ok(all.slice(0, sp.pieces.size()) == sp.pieces and all.slice(sp.pieces.size()).map(func(p: SetPiece) -> String: return p.resource_path.get_file()) == files, "inline first, then the files by name")
	var mine := SetPiece.new()
	mine.tags.assign([&"zz_order"])
	DirAccess.make_dir_recursive_absolute(Content.user_dir(&"setpiece"))
	ResourceSaver.save(mine, Content.user_dir(&"setpiece") + "/zz_order.tres")
	Content.refresh()
	var more := sp.all()
	ok(more.size() == all.size() + 1 and more[-1].tags == mine.tags and &"zz_order" in sp.known_tags(), "a player's piece comes last, and its tag is known")
	_clean()
	ok(sp.all().size() == all.size() and &"zz_order" not in sp.known_tags(), "taking the file away takes the piece")


# A piece painted in the builder: a stroke is one event titled by the piece, valued by the ground and the size; undo, redo and a replay from the log
# agree; published, it is laid by its tag with its rows.
func test_a_painted_piece_saves_and_is_laid_by_its_tag() -> void:
	var s := await _forge()
	ok(s.page(2) is ScenarioBuilder and s.page(2).forge_id() == &"worldforge" and s.page(2).item is ArenaSetup, "the arena builder is a tab of it")
	s.select(1)
	var bl: SetPieceBuilder = s.current
	ok(s.tabs.get_tab_title(0) == "Tile" and s.tabs.get_tab_title(1) == "Set piece" and s.tabs.tab_count == 3 and s.tabs.get_tab_title(2) == "Map", "the forge's tabs: Tile, Set piece and Map")
	bl.name_box.text_changed.emit("Temple")
	bl.item.tags.assign([&"temple"])
	bl._changed(&"tags")
	bl._resize(Vector2i(12, 12))
	var stone: Terrain = load("res://Terrain/stone.tres")
	bl.brush = stone
	bl._press(Vector2i(1, 1))
	bl._put(Vector2i(2, 1))
	bl._put(Vector2i(3, 1))
	bl._release()
	var e: Dictionary = bl.history.events[-1]
	ok(e.t == "Temple" and e.v == ["Stone", "Large"], "the stroke is one event: \"Temple\": \"Stone\", \"Large\" (got %s %s)" % [e.t, e.v])
	var piece: SetPiece = bl.item
	ok(piece.locale.rows[1].substr(1, 3) == "###" and piece.locale.key.get("#") == stone and piece.locale.rows.size() == 12, "the rows hold the stroke and the key names the ground")
	bl.brush = null
	bl._press(Vector2i(2, 1))
	bl._release()
	ok(bl.item.locale.rows[1].substr(1, 3) == "# #" and bl.item.locale.key.size() == 1, "the clear brush leaves the tile as it was")
	bl.undo()
	ok(bl.item.locale.rows[1].substr(1, 3) == "###", "undo takes back the stroke")
	bl.redo()
	bl.undo()
	var again := bl.rebuilt(ForgeLog.from_text(bl.history.to_text()))
	ok(ForgeLog.same_state(again.locale, bl.item.locale) and again.tags == bl.item.tags, "the saved log, replayed on a blank, makes the piece again")
	bl.redo()
	bl.item.count = Vector2i(1, 1)
	ok(bl.problems().is_empty(), "named, tagged and laying something: nothing is bad (%s)" % [bl.problems()])
	var path := bl.publish()
	ok(path.begins_with(Content.user_dir(&"setpiece")) and path.ends_with("/temple.tres") and Content.safe(path), "published to the player's folder under its id, a file the scan lets load")
	ok(&"temple" in SetPieces.current().known_tags() and Content.gid(Content.load_path(path)) == Content.gid(bl.item), "SetPieces finds it, and the file keeps the thing's hidden id")
	var made := SetPieces.current().make(b, [&"temple"], b.rng, {bounds = Rect2i(0, 0, 40, 30)})
	var at: Rect2i = made.pieces[0].area if not made.pieces.is_empty() else Rect2i()
	ok(made.pieces.size() == 1 and made.pieces[0].name == "Temple" and b.terrain(at.position + Vector2i(1, 1)).name == "Stone" and b.terrain(at.position + Vector2i(2, 1)).name != "Stone", "its tag lays it, as painted")
	var none := SetPieces.current().make(b, [&"nothing_answers"], b.rng, {bounds = Rect2i(0, 0, 40, 30)})
	ok(none.pieces.is_empty(), "and only its tag does")
	SetPieces.trying = bl._made()
	var tried := SetPieces.current().make(b, [&"nothing_answers"], b.rng, {bounds = Rect2i(0, 0, 40, 30)})
	ok(tried.pieces.size() == 1 and SetPieces.trying == null, "a piece tried out is laid once whatever its tags (Try it), then forgotten")
	bl.item.tags.clear()
	ok("no tags" in bl.problems(), "a piece no tag calls for is bad")
	s.free()
	_clean()


# A tile: a stroke and a form edit are one history; published, the look is in the file; it passes the content rules and writes the game's pair of files
# (scratch folder); it is paintable on a battle.
func test_a_tile_publishes_and_passes_the_rules() -> void:
	var s := await _forge()
	var bl: TerrainBuilder = s.page(0)
	bl.name_box.text_changed.emit("Test Slate")
	bl.item.enter = 2
	bl._changed(&"enter")
	bl.canvas.set_color(Color("#e0705a"))
	bl.canvas.paint_stroke(&"pencil", [Vector2i(4, 4), Vector2i(8, 4)])
	var item: TileDraft = bl.item
	ok(item.image().get_pixel(6, 4) == Color("#e0705a") and item.look.get_size() == Vector2(32, 32), "a stroke is on the tile's art")
	ok(bl.history.events.any(func(e: Dictionary) -> bool: return e.p == "pixels") and bl.history.events.any(func(e: Dictionary) -> bool: return e.p == "enter"), "one history holds the stroke and the form's edit")
	bl.name_box.text_changed.emit("Test Slate X")
	ok(bl.history.events.filter(func(e: Dictionary) -> bool: return e.p == "look").is_empty() and bl.history.events[-1].p == "name", "a name edit notes the name and no look change")
	bl.undo()
	ok(bl.item.name == "Test Slate" and bl.item.enter == 2 and bl.item.image().get_pixel(6, 4) == Color("#e0705a"), "undo steps back the last edit first (the name), the stroke stays")
	bl.rewind(0)
	ok(bl.item.image().get_pixel(6, 4) != Color("#e0705a") and bl.item.enter == 1 and bl.canvas.image.get_pixel(6, 4) == bl.item.image().get_pixel(6, 4), "rewinding to the start takes back both, and the canvas follows")
	bl.rewind(bl.history.events.size() - 1)
	ok(bl.item.image().get_pixel(6, 4) == Color("#e0705a") and bl.item.enter == 2 and bl.item.name == "Test Slate", "...and forward again (to before the name edit that was undone)")
	var again: TileDraft = bl.rebuilt(ForgeLog.from_text(bl.history.to_text()))
	ok(again.image().get_data() == bl.item.image().get_data() and again.enter == 2 and again.name == "Test Slate", "the saved log, replayed on a blank, draws the tile again")
	ok(bl.problems().is_empty(), "named and drawn: nothing is bad (%s)" % [bl.problems()])
	var path := bl.publish()
	var res := Content.find(&"terrain", "user:test_slate") as Terrain
	ok(path == Content.user_dir(&"terrain") + "/test_slate.tres" and res != null and res.enter == 2 and Content.safe(path), "published to the player's folder: a Terrain the scan lets load")
	ok(res != null and res.look.get_image().get_pixel(6, 4).is_equal_approx(Color("#e0705a")) and res.look.get_size() == Vector2(32, 32), "its look is drawn in the file")
	ok(res != null and ContentCheck.problems("terrain", res, path).is_empty() and RegEx.create_from_string(TerrainBuilder.ID_SHAPE).search("test_slate") != null, "ContentCheck is content with it, and its id is a file name")
	ok(Content.icon(&"terrain", "user:test_slate") != null and Content.gid(res).length() == 32, "its icon is at the player's path and it has a hidden id")
	bl.item.name = "Grass"
	ok("name taken" in bl.problems(), "a shipped tile's name is taken")
	bl.item.name = "Test Slate"
	TerrainBuilder.res_root = SCRATCH
	var both := bl.add_to_project()
	TerrainBuilder.res_root = "res://"
	var tres := FileAccess.get_file_as_string(SCRATCH + "Terrain/test_slate.tres")
	var png := Image.load_from_file(SCRATCH + "Tiles/test_slate.png")
	ok(both != "" and tres.contains("res://Tiles/test_slate.png") and tres.contains("look = ExtResource") and png != null and png.get_size() == Vector2i(32, 32), "a source run writes the pair tile.py checks: Terrain/<id>.tres naming Tiles/<id>.png (32x32)")
	ok(not FileAccess.file_exists("res://Terrain/test_slate.tres") and not FileAccess.file_exists("res://Tiles/test_slate.png"), "and never the shipped folders")
	b.paint(Vector2i(3, 3), res)
	ok(b.terrain(Vector2i(3, 3)) == res, "the battle paints it")
	s.free()
	_clean()


# L11, the Map tab (w96-worldforge-maps): a map painted in the builder (ground, heights, an anchor) is events titled by the map, saves with its ground, and a battle of
# it has the ground where it was painted, the heights it was given and each side where it was put, the rest of the map the one its seed always gave.
func test_a_painted_map_plays_with_its_ground() -> void:
	var s := await _forge()
	s.select(2)
	var bl: ScenarioBuilder = s.current
	bl.name_box.text_changed.emit("Moat")
	bl.item.seed = 9
	bl._changed(&"seed")
	var stone: Terrain = load("res://Terrain/stone.tres")
	bl.brush = stone
	bl._press(Vector2i(5, 5))
	bl._put(Vector2i(6, 5))
	bl._put(Vector2i(7, 5))
	bl._release()
	var e: Dictionary = bl.history.events[-1]
	ok(e.t == "Moat" and e.v == ["Stone"] and e.p == "ground", "a stroke is one event titled by the map: \"Moat\": \"Stone\" (got %s %s)" % [e.t, e.v])
	bl._use_tool(&"height")
	bl.level = 0
	bl._press(Vector2i(10, 10))
	bl._release()
	bl.level = 6
	bl._press(Vector2i(11, 10))
	bl._release()
	bl._use_tool(&"anchor")
	bl.side = 1
	bl._press(Vector2i(20, 6))
	bl._release()  # (an anchor is dragged: it stands where it is let go)
	ok(bl.history.events[-1].t == "Anchor" and bl.history.events[-1].p == "sides" and bl.history.events[-1].v == ["Nemes"], "an anchor is an event of its own, valued by the side")
	var map: ArenaSetup = bl.item.copy()
	ok(map.ground.rows[5].substr(5, 3) == "###" and map.ground.height_at(Vector2i(11, 10)) == 6 and map.sides[1].anchor == Vector2i(20, 6) and map.sides[0].anchor.x < 0, "the map holds what was painted, and only that side moved")
	# a battle of it
	map.size = Vector2i(32, 24)
	Arena.chosen = null  # (a Try it elsewhere in the run may have left its map for the next arena)
	var n: Node = load("res://Scenes/arena.tscn").instantiate()
	n.get_node("Battle/Arena").setup = map
	tree.root.add_child(n)
	await tree.process_frame
	var arena: Arena = n.get_node("Battle/Arena")
	var battle: Battle = n.get_node("Battle")
	ok([5, 6, 7].all(func(x: int) -> bool: return battle.terrain(Vector2i(x, 5)) == stone) and battle.terrain(Vector2i(8, 5)) != stone and battle.terrain(Vector2i(5, 6)) != stone, "the ground is laid where it was painted")
	var plain := map.copy()
	plain.ground = null
	var bare := Arena.plan(plain, _seeded(9))
	var h: Dictionary = arena.result.heights
	ok(h[Vector2i(10, 10)] == 0 and h[Vector2i(11, 10)] == 6 and battle.heights[Vector2i(11, 10)] == 6, "its heights are the painted ones")
	ok(h.keys().all(func(c: Vector2i) -> bool: return h[c] == bare.heights[c] or c in [Vector2i(10, 10), Vector2i(11, 10)]), "and the rest is the map its seed gives")
	ok(arena.result.anchors[1] == Vector2i(20, 6) and arena.result.anchors[0] == bare.anchors[0], "a side stands where it was put, the other on the ring")
	n.free()
	var clip := map.copy()  # a map narrower than its ground lays only what is on it
	clip.size = Vector2i(7, 24)
	clip.sides[0].anchor = Vector2i(2, 12)
	clip.sides[1].anchor = Vector2i(4, 12)
	Arena.chosen = null
	var small: Node = load("res://Scenes/arena.tscn").instantiate()
	small.get_node("Battle/Arena").setup = clip
	tree.root.add_child(small)
	await tree.process_frame
	var sb: Battle = small.get_node("Battle")
	ok(sb.terrain(Vector2i(6, 5)) == stone and sb.terrain(Vector2i(7, 5)) != stone, "ground past the map's edge is not laid")
	small.free()
	# saved, rebuilt from its log
	var path := Builder.write(bl.item, SCRATCH, "moat")
	var back := load(path) as ArenaSetup
	ok(back != null and back.ground.rows == map.ground.rows and back.ground.heights == map.ground.heights and back.ground.key[back.ground.rows[5][5]] == stone and back.sides[1].anchor == Vector2i(20, 6), "saved, the file holds the ground, the heights and the anchor")
	var again: ArenaSetup = bl.rebuilt(ForgeLog.from_text(bl.history.to_text()))
	ok(ForgeLog.same_state(again.ground, bl.item.ground) and again.sides[1].anchor == Vector2i(20, 6), "the saved log, replayed on a blank, paints the map again")
	bl.rewind(0)
	ok(bl.item.ground == null and bl.item.sides[1].anchor.x < 0, "rewinding to the start takes it all back, ground and all")
	bl.rewind(bl.history.events.size())
	ok(bl.item.ground.height_at(Vector2i(10, 10)) == 0 and bl.item.sides[1].anchor == Vector2i(20, 6), "and forward again")
	bl._use_tool(&"ground")
	bl.brush = stone
	bl._fill()
	ok(bl.item.ground.rows.size() == 24 and Array(bl.item.ground.rows).all(func(r: String) -> bool: return r == "#".repeat(32)) and bl.history.events[-1].v == ["Stone"], "Fill lays the brush on every tile, as one event")
	s.free()
	_clean()


# w95-catalogue-content (docs/plans/wt16-arenas.md): the Map tab's Save writes the Content store (user://content/arenas), where the Catalogue lists it; an arena
# an older build left in user://arenas still loads, and is replaced (not duplicated) when the same map is saved again.
func test_a_saved_map_goes_to_the_content_store_and_an_old_one_is_replaced() -> void:
	var legacy := "user://arenas/zz_wt16_probe.tres"
	DirAccess.make_dir_recursive_absolute("user://arenas")
	var old := (load("res://Arenas/duel.tres") as ArenaSetup).copy()
	old.name = "ZZ WT16 Probe"
	ResourceSaver.save(old, legacy)
	Content.refresh()
	ok(Content.all(&"arena").has(legacy) and Content.find(&"arena", "user:zz_wt16_probe") != null, "an older arena in user://arenas is still listed and loads")
	var s := await _forge()
	s.select(2)
	var bl: ScenarioBuilder = s.current
	bl.name_box.text_changed.emit("ZZ WT16 Probe")
	var path := bl.save_draft()
	var listed := Content.all(&"arena").filter(func(p: String) -> bool: return p.ends_with("/zz_wt16_probe.tres"))
	var cat := Catalogue.of(&"ArenaSetup").filter(func(e: Catalogue.Entry) -> bool: return e.path == path)
	ok(path == Content.user_dir(&"arena") + "/zz_wt16_probe.tres" and listed == [path] and cat.size() == 1, "Save writes user://content/arenas, lists once, and the Catalogue has it (%s %s)" % [path, listed])
	ok(not FileAccess.file_exists(legacy), "...the older copy of the same map is gone")
	DirAccess.remove_absolute(path)
	Content.refresh()
	s.free()


# w94-place-calls (docs/plans/wt16-arenas.md): every paint card (a tile's and the icon's pixels, a piece's and a map's ground) clicks forge_place once per stroke
# through Builder.placed(), the one throttle; the canvas had its own copy of it.
func test_every_paint_card_clicks_place_through_one_entry() -> void:
	var s := await _forge()
	var stone: Terrain = load("res://Terrain/stone.tres")
	var strokes := {
		&"tile": func() -> void: (s.page(0) as TerrainBuilder).canvas.paint_stroke(&"pencil", [Vector2i(1, 1), Vector2i(3, 1)]),
		&"icon": func() -> void:
			var c := PixelCanvas.new()
			tree.root.add_child(c)
			c.setup(null)
			c.paint_stroke(&"pencil", [Vector2i(1, 1)])
			c.free(),
		&"piece": func() -> void:
			var b := s.page(1) as SetPieceBuilder
			b.brush = stone
			b._press(Vector2i(1, 1))
			b._release(),
		&"map": func() -> void:
			var b := s.page(2) as ScenarioBuilder
			b.brush = stone
			b._press(Vector2i(5, 5))
			b._release(),
	}
	for card: StringName in strokes:
		Builder._placed_at = -INF
		Feedback.fired.clear()
		strokes[card].call()
		var n := Feedback.fired.filter(func(f: Dictionary) -> bool: return f.cue == &"forge_place").size()
		ok(n == 1, "%s: a stroke clicks forge_place once (%d)" % [card, n])
		strokes[card].call()
		ok(Feedback.fired.filter(func(f: Dictionary) -> bool: return f.cue == &"forge_place").size() == 1, "%s: a second stroke inside place_gap is the same click" % card)
	s.free()
	_clean()


func _seeded(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r


# A ground's heights stand in for the noise's where it paints them (a space leaves the noise), from its corner on the map; the flood follows them.
func test_heights_are_read_from_the_ground() -> void:
	var s: ArenaSetup = load("res://Arenas/duel.tres").copy()
	s.seed = 4
	s.flood_level = 3
	var bare := Arena.plan(s, _seeded(4))
	var l := Locale.new()
	l.area = Rect2i(2, 1, 3, 2)
	l.heights = PackedStringArray(["0 6", " 9 "])
	s.ground = l
	var p := Arena.plan(s, _seeded(4))
	var max_h := ArenaTuning.current().max_height
	ok(p.heights[Vector2i(2, 1)] == 0 and p.heights[Vector2i(4, 1)] == max_h and p.heights[Vector2i(3, 2)] == max_h, "painted heights replace the noise's, from the ground's corner (a painted 9 stops at the most)")
	ok(p.heights[Vector2i(3, 1)] == bare.heights[Vector2i(3, 2 - 1)] and p.heights[Vector2i(2, 2)] == bare.heights[Vector2i(2, 2)] and p.heights[Vector2i(5, 1)] == bare.heights[Vector2i(5, 1)], "a space, and anywhere beyond it, is the noise's")
	ok(p.depths.get(Vector2i(2, 1), 0) == 3 and not p.depths.has(Vector2i(4, 1)), "the flood runs over the painted heights")
	s.ground = Locale.new()
	var empty := Arena.plan(s, _seeded(4))
	ok(empty.heights == bare.heights and empty.anchors == bare.anchors, "a ground with nothing painted is no change")
