extends Test

# Arena (Arena.generate(), ArenaSetup, Tuning/arena.tres, SetPieces): a flood level fills the tiles below it to the depth of the gap, never the
# sides' ground; modifier tags place what pieces answer to them, a set piece as a Locale a unit remembers.


func arena(mods: Array[StringName], flood := 0) -> Dictionary:
	var s: ArenaSetup = load("res://Arenas/duel.tres").copy()
	s.modifiers = mods
	s.flood_level = flood
	s.seed = 9
	var n: Node = load("res://Scenes/arena.tscn").instantiate()
	n.get_node("Battle/Arena").setup = s
	tree.root.add_child(n)
	await tree.process_frame
	return {node = n, battle = n.get_node("Battle"), arena = n.get_node("Battle/Arena")}


func test_flood_level() -> void:
	var dry := await arena([])
	var wet := await arena([], 4)
	var res: Dictionary = wet.arena.result
	var hb: Battle = wet.battle
	var deep := 0
	var bad := 0
	for c: Vector2i in res.heights:
		var gap: int = 4 - res.heights[c]
		if hb.depth(c) != clampi(gap, 0, ArenaTuning.current().max_depth):
			bad += 1
		deep += 1 if hb.depth(c) > 0 else 0
	ok(bad == 0 and deep > 0, "each tile below the level floods as deep as the gap (%d tiles wet, %d wrong)" % [deep, bad])
	ok(res.anchors.all(func(a: Vector2i) -> bool: return hb.depth(a) == 0), "a side's anchor stays dry")
	ok(dry.battle.layers.is_empty() and dry.arena.result.heights.keys().all(func(c: Vector2i) -> bool: return dry.battle.depth(c) == 0), "level 0: dry")
	dry.node.free()
	wet.node.free()


func test_modifier_pieces() -> void:
	var a := await arena([&"ruin", &"rough"])
	var pieces: Array = a.arena.result.pieces
	var b: Battle = a.battle
	ok(pieces.size() >= 1 and pieces.all(func(l: Locale) -> bool: return &"ruin" in l.tags and b.locale_at(l.center()) == l), "the ruin tag places its set piece as a Locale")
	ok(pieces.all(func(l: Locale) -> bool: return b.terrain(l.area.position).name == "Stone" or b.terrain(l.area.position + Vector2i(1, 1)).name == "Stone"), "its rows are laid")
	ok(a.arena.result.scatters > 0, "rough scatters ground")
	var none := await arena([&"nothing_answers_this"])
	ok(none.arena.result.pieces.is_empty() and none.arena.result.scatters == 0, "an unanswered tag places nothing")
	ok(a.battle.members(a.arena.setup.sides[0].faction).size() == 4 and a.battle.members(a.arena.setup.sides[1].faction).size() == 4, "each side fields its count")
	a.node.free()
	none.node.free()


func test_shared_generator() -> void:
	var a := await arena([&"poi", &"danger"])
	var b: Battle = a.battle
	var pois: Array = a.arena.result.pieces.filter(func(l: Locale) -> bool: return &"poi" in l.tags and l.rows.is_empty())
	ok(pois.size() >= 2 and pois.all(func(l: Locale) -> bool: return b.locale_at(l.center()) == l), "a modifier tag places a Point of Interest through SetPieces.make(), the generator Danger Zone uses")
	var zones: Array = pois.filter(func(l: Locale) -> bool: return &"danger" in l.tags)
	ok(zones.size() >= 1 and zones.all(func(l: Locale) -> bool: return Array(SetPieces.current()._cells(l.area)).any(func(c: Vector2i) -> bool: return not Mirage.mirages(b, c).is_empty())), "a danger piece sows its own place with illusory traps (Mirage tiles)")
	var direct := SetPieces.current().make(b, [&"poi"], b.rng, {at = Vector2i(20, 15), size = Vector2i(3, 3), bounds = Rect2i(0, 0, 40, 30)})
	ok(direct.pieces.size() == 1 and direct.pieces[0].area == Rect2i(19, 14, 3, 3), "called on its own, it centres a piece on a cell at a given size")
	a.node.free()


func test_heights_shown() -> void:
	var a := await arena([])
	ok(a.battle.heights == a.arena.result.heights and not a.battle.heights.is_empty(), "the battle keeps the arena's heights for the overlay")
	var flat := LookTuning.current().height_flat
	ok(Overlay.height_shade(flat).a == 0.0 and Overlay.height_shade(flat + 2).r == 1.0 and Overlay.height_shade(flat - 2).r == 0.0 and Overlay.height_shade(flat + 2).a > Overlay.height_shade(flat + 1).a, "higher ground washes whiter, lower darker, flat clear")
	a.node.free()
