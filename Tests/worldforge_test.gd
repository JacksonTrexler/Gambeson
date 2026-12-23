extends Test

# Worldforge's Tile and Set piece tabs (w95-worldforge-tiles, docs/plans/w95-worldforge-tiles.md): set pieces are a file each (L5) and SetPieces.all() keeps the
# inline ones first, then the folders' by file name; a piece painted in the builder is one event a stroke ("Temple": "Stone", "Large"), publishes, and is laid by
# its tag; a tile drawn in the builder shares its history with its form, publishes with its look in the file, passes ContentCheck and writes the game's pair of
# files (Terrain/<id>.tres naming Tiles/<id>.png, tile.py's rule) in a folder of the test's own. Tests/run.gd points Content.ROOT at a folder of the run's own.

const SCRATCH := "user://worldforge_test_res/"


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
	ok(s.page(2) is ScenarioBuilder and s.page(2).forge_id() == &"worldforge" and s.page(2).item is ArenaSetup, "the scenario builder is still a tab of it")
	s.select(1)
	var bl: SetPieceBuilder = s.current
	ok(s.tabs.get_tab_title(0) == "Tile" and s.tabs.get_tab_title(1) == "Set piece" and s.tabs.tab_count == 3, "the forge's tabs: Tile, Set piece and the scenario builder")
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
