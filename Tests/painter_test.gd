extends Test

# The painters' ground (Scripts/Builders/RowsView.gd, GroundLayer.tile_of; docs/plans/wt3-painter-preview.md): a painted patch composes, tile for
# tile, the signatures a battle's Ground layer lays for the same neighbourhood; a stroke recomposes only the display cells touching the tiles it
# changed; and that recompose on a 40x30 map is far inside a redraw's budget.

const STROKE_BUDGET_MS := 8.0  # a 40x30 painter's redraw after one stroke, on the M3 (the sync here; the draw is measured in the plan)


func arena() -> Dictionary:
	var s: ArenaSetup = load("res://Arenas/duel.tres").copy()
	s.size = Vector2i(40, 30)
	s.seed = 9
	var n: Node = load("res://Scenes/arena.tscn").instantiate()
	n.get_node("Battle/Arena").setup = s
	tree.root.add_child(n)
	await tree.process_frame
	return {node = n, battle = n.get_node("Battle")}


# The terrains of the map's cells in `area`, as a Locale (a character a terrain).
func patch(m: TileMapLayer, area: Rect2i) -> Locale:
	var l := Locale.new()
	l.area = area
	var chars := {}
	for y in area.size.y:
		var row := ""
		for x in area.size.x:
			var d := m.get_cell_tile_data(area.position + Vector2i(x, y))
			var t: Terrain = d.get_custom_data("terrain") if d else null
			if t == null:
				row += " "
				continue
			if not chars.has(t):
				chars[t] = char(65 + chars.size())
				l.key[chars[t]] = t
			row += chars[t]
		l.rows.append(row)
	return l


func test_painter_signatures_match_the_battle_and_a_stroke_touches_four() -> void:
	var a := await arena()
	var b: Battle = a.battle
	var g := GroundLayer.over(b.map, b.heights)
	var at := Vector2i(10, 8)  # (a patch of the battle, its display cells meet the painter's own at the same positions)
	var l := patch(b.map, Rect2i(at, Vector2i(10, 8)))
	var p := RowsView.new(l, true)
	p.origin = at
	var mixed := {}
	var same := true
	for y in range(1, 8):
		for x in range(1, 10):
			var d := Vector2i(x, y)
			mixed[g.signature(d + at).split("|")[0]] = true
			same = same and p.signature(d) == g.signature(d + at)
	ok(same and mixed.size() > 1, "a painted patch composes the signatures the battle's Ground layer lays for it (%d corner mixes)" % mixed.size())
	var tex: Array = p._gl.tile_of(p._corners(Vector2i(3, 3)), Vector2i(3, 3) + at)
	ok(tex[0] is Texture2D and tex[1].size == Vector2(TileCompose.TILE, TileCompose.TILE), "tile_of hands a drawable tile of the shared atlas")
	var sigs := {}
	for y in range(0, 9):
		for x in range(0, 11):
			sigs[Vector2i(x, y)] = p.signature(Vector2i(x, y))
	var row := l.rows[4]
	l.rows[4] = row.substr(0, 4) + ("~" if row[4] != "~" else "#") + row.substr(5)
	l.key[l.rows[4][4]] = load("res://Terrain/stone.tres")
	p._sync()
	var recomposed: int = p.composed
	var changed := []
	for d: Vector2i in sigs:
		if p.signature(d) != sigs[d]:
			changed.append(d)
	changed.sort()
	var want := []
	for t in GroundLayer.TOUCH:
		want.append(Vector2i(4, 4) + t)
	ok(recomposed == 4 and changed.size() <= 4 and changed.all(func(d: Vector2i) -> bool: return d in want), "a stroke recomposes its 4 display cells only (%d recomposed, %d changed)" % [recomposed, changed.size()])
	p.free()
	g.free()
	a.node.free()


func test_a_stroke_on_a_40_by_30_map_recomposes_inside_the_budget() -> void:
	var grass: Terrain = load("res://Terrain/grass.tres")
	var l := Locale.new()
	l.area = Rect2i(0, 0, 40, 30)
	l.key["g"] = grass
	l.key["s"] = load("res://Terrain/stone.tres")
	for y in 30:
		l.rows.append("g".repeat(40))
	var p := RowsView.new(l, true)
	p.size = Vector2(800, 600)
	p._sync()  # (the first compose: the whole map, as a battle's load)
	var best := 1e9
	for k in 6:
		var row := l.rows[10 + k]
		l.rows[10 + k] = row.substr(0, 12) + ("s" if k % 2 == 0 else "g") + row.substr(13)
		var t0 := Time.get_ticks_usec()
		p._sync()
		best = minf(best, (Time.get_ticks_usec() - t0) / 1000.0)
	print("    painter 40x30 stroke recompose: %.2f ms" % best)
	ok(best <= STROKE_BUDGET_MS, "one stroke on a 40x30 painter recomposes in %.2f ms (<= %.0f)" % [best, STROKE_BUDGET_MS])
	p.free()


# The Set piece and Map tabs' Words boxes say lines through WorldOps as a click does; a bad word is refused with the nearest, nothing recorded.
func test_words_boxes_say_the_tabs_verbs() -> void:
	var s: ForgeShell = load("res://Scenes/Forges/worldforge.tscn").instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	s.select(1)
	var p: SetPieceBuilder = s.current
	p.new_item()
	await tree.process_frame
	var r := p.say_words("paint stone 0,0-2,0")
	ok(r.ok and p.history.events.size() == 1 and (p.item as SetPiece).locale.rows[0].substr(0, 3).count(" ") == 0, "the Set piece Words box paints (one event)")
	var n := p.history.events.size()
	p.say_words("paint ston 0,1")
	ok(p._words_note.begins_with("paint ston 0,1? ") and p.history.events.size() == n and p._words_label.visible, "a bad word is refused with the nearest words and records nothing")
	s.select(2)
	var m: ScenarioBuilder = s.current
	m.new_item()
	await tree.process_frame
	ok(m.say_words("paint stone 3,4-8,4").ok and (m.item as ArenaSetup).ground.rows[4].substr(3, 6).count(" ") == 0, "the Map Words box paints too")
	s.free()
