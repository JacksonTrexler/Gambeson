extends Test

# The Set piece and Map tabs' verbs (WorldOps over Ops, docs/plans/tileparts.md 2.2, 2.7; docs/plans/wt3-worldops.md). One test a seam: `god map`'s
# lines and the same clicks on the Map tab (a drag, a line, a 2-brush height, a stamp, both anchors) make the same map with the same recipe, its
# titles the tab's own; a recipe written before the verbs ("Temple": ["Stone", "Large"], "Moat": ["Stone"]) replays as it did; a resize crops the
# ground (and a side off the map goes back to the ring) and stays cropped when its recipe replays, because every stroke and resize is a line of its own.

# An agent's words, not canonical on purpose (a run split in two, the piece by its name): the verbs say them as the clicks do.
const SAID := ["paint", "stone", "3,4-6,4", "7,4", "8,4", "line", "stone", "2,10", "9,14", "height", "3", "14,10", "brush", "2",
		"stamp", "Shrine", "10,2", "anchor", "1", "4,20", "anchor", "nemes", "20,6"]


func _said() -> ScenarioBuilder:
	var b := ScenarioBuilder.new()
	ok(b.rebuild(JSON.stringify({kind = "scenario", say = Array(WorldOps.lines_for("Moat", SAID))})) and b.refused.is_empty(), "god map's lines replay with nothing refused (%s)" % [b.refused])
	return b


func test_god_map_and_the_same_clicks_make_one_map_and_one_recipe() -> void:
	var cli := _said()
	var s: ForgeShell = load("res://Scenes/Forges/worldforge.tscn").instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	s.select(2)
	var bl: ScenarioBuilder = s.current
	bl.new_item()  # (blank, whatever an earlier test left in the autosave)
	await tree.process_frame
	bl.name_box.text_changed.emit("Moat")
	bl.brush = load("res://Terrain/stone.tres")
	bl._press(Vector2i(3, 4))
	for x in range(4, 9):
		bl._put(Vector2i(x, 4))
	bl._release()
	bl.stroke.shape = &"line"
	bl._press(Vector2i(2, 10))
	bl._put(Vector2i(5, 12))
	bl._put(Vector2i(9, 14))
	bl._release()
	bl._use_tool(&"height")
	bl.level = 3
	bl.stroke.shape = &"brush"
	bl.stroke.size = 2
	bl._press(Vector2i(14, 10))
	bl._release()
	bl._use_tool(&"stamp")
	bl.stamp = WorldOps.piece_of("shrine")
	bl._press(Vector2i(10, 2))
	bl._use_tool(&"anchor")
	for i in 2:
		bl.side = i
		bl._press([Vector2i(4, 20), Vector2i(20, 6)][i])
	var tab: ArenaSetup = bl.item
	ok(tab.ground.rows[4].substr(3, 6) == "######" and tab.ground.height_at(Vector2i(15, 11)) == 3 and tab.ground.height_at(Vector2i(16, 10)) < 0, "the clicks painted: a run, a 2x2 height")
	ok(ForgeLog.same_state(cli.item, tab), "the words and the clicks make the same map")
	ok(cli.history.recipe_text("scenario") == bl.history.recipe_text("scenario"), "and the same recipe, line for line")
	var titles: Array = bl.history.events.map(func(e: Dictionary) -> String: return e.t)
	ok(titles == ["Name", "Moat", "Moat", "Moat", "Stamp", "Anchor", "Anchor"], "titled as the tab always titled them: by the map, Stamp, Anchor (got %s)" % [titles])
	ok(bl.history.events[2].v == ["Stone", "Line"] and bl.history.events[3].v == ["Height 3", "Brush 2"] and bl.history.events[4].v == ["Shrine", "10,2"], "a shape is a word after the value")
	var o := WorldOps.new(tab, bl.history)
	var r := o.run(&"paint", ["ston", "3,4"])
	ok(not r.ok and r.why == &"bad_word" and "stone" in r.near and bl.history.events.size() == 7, "a ground that names nothing is refused with the nearest, and nothing is recorded")
	bl.undo()
	ok(tab.sides[1].anchor.x < 0 and tab.sides[0].anchor == Vector2i(4, 20), "undo takes back one verb")
	s.free()
	cli.free()


# Recipes the tabs wrote before the verbs: plain events by path, replayed exactly.
func test_old_recipes_replay_unchanged() -> void:
	var stone: Terrain = load("res://Terrain/stone.tres")
	var l := Locale.new()
	l.name = "Temple"
	l.rows = PackedStringArray([" ### ", "     "])
	l.key = {"#": stone}
	var piece := SetPieceBuilder.new()
	ok(piece.rebuild(JSON.stringify({kind = "setpiece", events = [{t = "Temple", v = ["Stone", "Large"], p = "locale", a = ForgeLog.encode(l)}]})), "an old piece recipe reads")
	ok(ForgeLog.same_state((piece.item as SetPiece).locale, l) and piece.history.events[0].t == "Temple", "and lays its rows as written")
	var g := Locale.new()
	g.area = Rect2i(0, 0, 32, 24)
	g.rows = PackedStringArray(["", "  ##"])
	g.key = {"#": stone}
	var map := ScenarioBuilder.new()
	ok(map.rebuild(JSON.stringify({kind = "scenario", events = [{t = "Moat", v = ["Stone"], p = "ground", a = ForgeLog.encode(g)}]})), "an old map recipe reads")
	ok(ForgeLog.same_state((map.item as ArenaSetup).ground, g), "and paints its ground as written")
	piece.free()
	map.free()


func test_a_resize_crops_and_its_recipe_stays_cropped() -> void:
	var b := ScenarioBuilder.new()
	b.item = b.blank()
	b.history = ForgeLog.new()
	var o := WorldOps.new(b.item, b.history)
	for line in ["paint stone 30,5 2,2", "anchor 2 28,20", "size 20 24", "size 32 24"]:
		ok(o.say(line).ok, line)
	var s: ArenaSetup = b.item
	ok(s.ground.rows[5].strip_edges() == "" and s.ground.rows[2][2] == "#" and s.sides[1].anchor.x < 0, "the crop took the far tile and sent the side off the map back to the ring; the near tile stays")
	var again := ScenarioBuilder.new()
	ok(again.rebuild(b.history.recipe_text("scenario")) and ForgeLog.same_state(again.item, s), "the recipe replays it cropped (each stroke and resize its own line)")
	b.history.undo(b.item)
	b.history.undo(b.item)
	ok((b.item as ArenaSetup).ground.rows[5][30] == "#" and (b.item as ArenaSetup).sides[1].anchor == Vector2i(28, 20), "undo gives the cropped ground and the side back")
	var p := SetPieceBuilder.new()
	p.item = p.blank()
	p.history = ForgeLog.new()
	var po := WorldOps.new(p.item, p.history)
	ok(po.say("size 3 9").ok and (p.item as SetPiece).locale.footprint() == Vector2i(3, 9) and p.history.events[-1].v == ["Medium"], "a piece is padded and cut to its size, valued by its size word")
	b.free()
	again.free()
	p.free()
