extends Test

# The Tile tab's verbs (TileOps over Ops, docs/plans/tileparts.md 2.2; docs/plans/wt1-verbs.md). One test a seam: `god tile Bog green wet glowy
# --on-turn-end poison` (its lines, TileOps.lines_for) and the same picks in the Tile tab make the same tile with the same recipe, poison resolved
# to venom in at_end; a word that names nothing is refused with the nearest words, in the CLI's path and the Words box alike; a recipe opened in the
# forge undoes and rewinds a verb at a time.

const WORDS := ["green", "wet", "glowy"]


func _said() -> TerrainBuilder:
	var b := TerrainBuilder.new()
	ok(b.rebuild(JSON.stringify({kind = "terrain", say = Array(TileOps.lines_for("Bog", WORDS, "", "poison"))})) and b.refused.is_empty(), "god tile's lines replay with nothing refused (%s)" % [b.refused])
	return b


func _tab() -> Array:
	var s: ForgeShell = load("res://Scenes/Forges/worldforge.tscn").instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	var bl: TerrainBuilder = s.page(0)
	bl.new_item()  # (blank, whatever an earlier test left in the autosave)
	await tree.process_frame
	return [s, bl]


func _press(bl: TerrainBuilder, row: String, word: String) -> void:
	var r := bl.form.find_child(row, true, false)
	var b: Button = r.find_child(word, true, false) if r else null
	ok(b != null, "the %s chip %s is there" % [row, word])
	if b:
		b.pressed.emit()
	await tree.process_frame


func test_words_and_the_tile_tab_make_the_same_tile() -> void:
	var said := _said()
	var sb: Array = await _tab()
	var bl: TerrainBuilder = sb[1]
	bl.name_box.text_changed.emit("Bo")
	bl.name_box.text_changed.emit("Bog")  # (typed: one name event)
	await _press(bl, "Colour", "Green")
	await _press(bl, "Tags", "Wet")
	await _press(bl, "Parts", "Sheen ??")
	await _press(bl, "Glow", "1")
	var pick: OptionButton = bl.form.find_child("On turn end", true, false).find_child("Pick", true, false)
	for i in pick.item_count:
		if pick.get_item_metadata(i) == "venom":
			pick.select(i)
			pick.item_selected.emit(i)
	await tree.process_frame
	ok(ForgeLog.same_state(said.item, bl.item), "the same tile, said or picked")
	ok(said.history.recipe_text("terrain") == bl.history.recipe_text("terrain"), "and the same recipe (%s)" % [bl.history.recipe().map(func(e: Dictionary) -> String: return ForgeLog.line_of(e) if e.has("verb") else e.t)])
	var t: Terrain = said.item
	ok(t.at_end.size() == 1 and t.at_end[0].resource_path == "res://Effects/venom.tres" and &"wet" in t.tags and &"light" in t.tags and t.art.ramps[&"ground"] == &"plant.moss", "poison is venom in at_end; wet and light; the ground green")
	said.free()
	sb[0].free()


func test_a_word_that_names_nothing_is_refused_with_the_nearest() -> void:
	var t := Terrain.new()
	var log := ForgeLog.new()
	var ops := TileOps.new(t, log)
	var r := ops.say("greeen glowy")
	ok(not r.ok and r.why == &"bad_word" and "green" in r.near and t.art.ramps.is_empty(), "greeen is refused with green near (%s), nothing invented" % [r.near])
	ok(log.events.size() == 1 and log.events[0].verb == &"glow", "the words beside it still go (glowy: glow 1)")
	r = ops.say("on_turn_end qqzx")
	ok(not r.ok and not r.near.is_empty() and t.at_end.is_empty(), "nothing near: some effects anyway (%s)" % [r.near])
	var sb: Array = await _tab()
	var bl: TerrainBuilder = sb[1]
	bl.say_words("greeen")
	ok(bl._words_label.visible and bl._words_label.text.contains("green"), "the Words box shows the same refusal (%s)" % bl._words_label.text)
	sb[0].free()


func test_a_recipe_opened_in_the_forge_undoes_a_verb_at_a_time() -> void:
	var said := _said()
	var text := said.history.recipe_text("terrain")
	var sb: Array = await _tab()
	var bl: TerrainBuilder = sb[1]
	ok(bl.open_recipe(text) and ForgeLog.same_state(bl.item, said.item), "the recipe opens as the tile")
	bl.undo()
	ok(bl.item.at_end.is_empty() and &"light" in bl.item.tags, "undo takes back the last verb only (on turn end)")
	bl.undo()
	ok(not bl.item.art.parts.any(func(p: TilePart) -> bool: return p.kind == &"glow") and &"light" not in bl.item.tags, "then the glow, part and tag together")
	bl.rewind(0)
	ok(bl.item.name == "" and bl.item.art == null and bl.item.tags.is_empty(), "rewound to blank")
	bl.rewind(bl.history.events.size())
	ok(ForgeLog.same_state(bl.item, said.item), "and forward to the tile again")
	said.free()
	sb[0].free()
