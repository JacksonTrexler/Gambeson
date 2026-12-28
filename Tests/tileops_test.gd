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


# Colour words (wt2-tileforge): any name Godot knows (and #hex) goes through the dye path as `tint <name>`; the table's words still win, and a bare hex-lookalike
# word ("bad") or a word that is no colour is refused as before.
func test_any_colour_name_tints_and_the_table_wins() -> void:
	var t := Terrain.new()
	var ops := TileOps.new(t, ForgeLog.new())
	var r := ops.say("purple wet")
	ok(r.ok and t.art.ramps[&"ground"] == &"#a020f0" and &"wet" in t.tags, "purple is the dye of Godot's purple, wet still its own word (%s)" % [t.art.ramps])
	ok(ops.log.events[0].verb == &"tint" and TileOps.lines_for("Mire", ["purple", "wet"]) == PackedStringArray(["name Mire", "purple wet"]) and ForgeLog.line_of(ops.log.events[0]) == "tint purple", "recorded as tint purple")
	var g := TileOps.new(Terrain.new(), ForgeLog.new())
	g.say("green")
	ok(g.terrain().art.ramps[&"ground"] == &"plant.moss", "green is the table's, not Godot's")
	var e := TileOps.new(Terrain.new(), ForgeLog.new())
	var bad := e.say("dad")
	ok(not bad.ok and e.terrain().art == null and not e.say("qqzx").ok, "a word that is hex-shaped or no colour is refused, not dyed")
	ok(TileWords.ramp("#5a8a3a") == &"#5a8a3a" and TileWords.ramp("dark_slate_gray") != &"" and TileWords.line("wet")[0] == "tag wet", "hex works as given, long names too; a word the game means keeps its meaning")


# A recipe stores what each verb changed (wt2-tileforge): the tile's icon once, in the last verb that drew it (the rest regenerate on replay), and a recipe
# from before (an icon on every art verb) still replays to the same tile.
func test_a_recipe_keeps_the_icon_once_and_old_recipes_replay() -> void:
	var said := _said()
	var text: String = said.history.recipe_text("terrain")
	ok(text.count('"look"') == 1 and text.length() < 14000, "one icon in the recipe, not one a verb (%d bytes, %d looks)" % [text.length(), text.count('"look"')])
	var back := TerrainBuilder.new()
	ok(back.rebuild(text) and ForgeLog.same_state(back.item, said.item), "and it replays to the same tile")
	var d: Dictionary = JSON.parse_string(text)
	var icon: Variant = null
	for ev: Dictionary in d.events:
		for w: Array in ev.get("g", []):
			if w[0] == "look":
				icon = w[1]
	for ev: Dictionary in d.events:  # (the old shape: every verb that wrote art wrote its icon too)
		if ev.has("g") and not (ev.g as Array).any(func(w: Array) -> bool: return w[0] == "look"):
			(ev.g as Array).insert(1, ["look", icon])
	var old := TerrainBuilder.new()
	ok(text.length() < JSON.stringify(d).length() and old.rebuild(JSON.stringify(d)) and ForgeLog.same_state(old.item, said.item), "a recipe with an icon on every verb is longer and still replays to the same tile")
	var log := ForgeLog.from_recipe(JSON.stringify(d))
	ok(log != null and log.events.size() == said.history.recipe().size(), "...and reads as a log")
	said.free()
	back.free()
	old.free()


# A tile made from parts alone (Wave 2's card): said through the Tile tab it publishes (its art in the file, composing as it did), replays from its log and
# its recipe, and Try it lays a patch of it (the art, not a flat colour) in the trial arena. The part cards, the ramp chips, the three views and
# Start from a recipe are skins on the same verbs.
func test_a_tile_of_parts_alone_publishes_replays_and_tries() -> void:
	var sb: Array = await _tab()
	var bl: TerrainBuilder = sb[1]
	bl.name_box.text_changed.emit("Test Parts")
	for w in ["ground flagstone", "part pebbles", "tint grey", "glow 2"]:
		ok(bl.say_words(w).ok, "%s is said" % w)
	await tree.process_frame
	var t: Terrain = bl.item
	ok(t.art.ground().id == &"flagstone" and t.art.parts.size() == 3 and t.look != null, "a look of parts (and its icon) is there")
	var cards: Node = bl.form.find_child("Cards", true, false)
	ok(cards != null and cards.get_child_count() == 3 and cards.find_child("Thumb", true, false).texture != null, "a card a part, each with a thumbnail")
	var card := cards.find_child("Card pebbles", true, false)
	ok(card != null and card.find_child("Remove", true, false) != null and cards.find_child("Card flagstone", true, false).find_child("Remove", true, false) == null, "a part has Remove, the ground does not")
	var colour := bl.form.find_child("Colour", true, false).find_child("Grey", true, false) as Button
	var row := bl.form.find_child("Colour", true, false)
	var parts_row := bl.form.find_child("Parts", true, false)
	ok(colour != null and colour.icon != null and row.find_child("Gray", true, false) == null and parts_row.find_children("Mend sigil*", "", true, false).is_empty() and parts_row.find_children("Pebbles*", "", true, false).size() > 0,
		"a ramp chip carries its tones, one chip a ramp (Grey, no Gray); no power sigil to pick (the dresser draws those)")
	var views := bl.preview.find_child("Views", true, false)
	ok(views != null and views.get_child_count() == 4, "the field, island, inlet and 1x views are in the preview")
	var field: TileField = views.get_child(0)
	var one: TileField = views.get_child(3)
	ok(field.image.get_size() == Vector2i(192, 192) and one.image.get_size() == Vector2i(96, 32), "a 6x6 field of tiles and the tile at 1x")
	var isl := TileField.make(TileField.ISLAND, t, bl.neighbour)
	var mid := isl.get_region(Rect2i(80, 80, 32, 32))
	var corner := isl.get_region(Rect2i(0, 0, 32, 32))
	ok(mid.get_data() != corner.get_data() and TileField.make(TileField.FIELD, t, bl.neighbour).get_data() != isl.get_data(), "the island is the tile in the middle of the neighbour, blended by the real masks")
	card.find_child("Remove", true, false).pressed.emit()
	await tree.process_frame
	ok(not bl.item.art.parts.any(func(p: TilePart) -> bool: return p.id == &"pebbles") and bl.history.events[-1].verb == &"unpart", "Remove says unpart: one verb, one event")
	bl.undo()
	await tree.process_frame
	ok(bl.item.art.parts.any(func(p: TilePart) -> bool: return p.id == &"pebbles"), "and undo puts the part back")
	var before := TileCompose.full(bl.item.art).get_data()
	var path := bl.publish()
	var res := Content.find(&"terrain", "user:test_parts") as Terrain
	ok(path != "" and res != null and res.art != null and TileCompose.full(res.art).get_data() == before and Content.safe(path), "published: its art is in the file and composes as it did")
	var again: TerrainBuilder = TerrainBuilder.new()
	ok(again.rebuild(bl.history.recipe_text("terrain")) and again.item.art != null and TileCompose.full(again.item.art).get_data() == before, "its recipe replays to the same pixels")
	var from_log: Terrain = bl.rebuilt(ForgeLog.from_text(bl.history.to_text()))
	ok(TileCompose.full(from_log.art).get_data() == before, "and so does its saved log")
	bl.try_it()
	var piece := SetPieces.trying
	SetPieces.trying = null
	Arena.chosen = null
	var laid: Terrain = piece.locale.key["#"] if piece else null
	ok(laid != null and laid.art != null and TileCompose.full(laid.art).get_data() == before, "Try it lays a patch of the tile with its art")
	if path != "":
		DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(Content.icon_path(&"terrain", "test_parts", true))
		Content.refresh()
		Catalogue.refresh()
	again.free()
	sb[0].free()


# Start from a recipe: a named list of words offered beside the tiles; picked, it is said through the verbs, so it is the tile's history.
func test_start_from_a_recipe_says_its_words() -> void:
	var sb: Array = await _tab()
	var bl: TerrainBuilder = sb[1]
	var at := -1
	for i in bl.entries.size():
		if bl.entries[i].label.begins_with("Glowing Bog"):
			at = i + 1
	ok(at > 0, "a recipe is in Start from")
	bl._start_from(at)
	await tree.process_frame
	var t: Terrain = bl.item
	ok(t.name == "Glowing Bog ??" and t.art != null and &"wet" in t.tags and t.at_end.size() == 1, "it is the tile its words say (%s)" % t.name)
	ok(bl.history.events.all(func(e: Dictionary) -> bool: return e.has("verb")) and bl.history.events.size() >= 4, "its history is the verbs, undoable one at a time")
	sb[0].free()


# The seven power words (wt5-powerwords): each says an effect on a turn-end line and finds the one meant, by file, stem (daze: dazed) or the table's alias
# (damage: venom, not the damage stat's buff Charge!); a word that hurts lands on an effect that does, and each describes itself for the tooltip and Help.
func test_the_power_words_find_their_effects() -> void:
	var want := {heal = "heal", empower = "empower", protect = "protect", energize = "energize", debuff = "debuff", daze = "dazed", damage = "venom", poison = "venom"}
	var hurts := ["debuff", "daze", "damage", "poison"]
	for w: String in want:
		var t := Terrain.new()
		var r := TileOps.new(t, ForgeLog.new()).say("on_turn_end " + w)
		var e: Effect = t.at_end[0] if r.ok and t.at_end.size() == 1 else null
		ok(e != null and e.resource_path == "res://Effects/%s.tres" % want[w], "%s says Effects/%s.tres (%s)" % [w, want[w], e.resource_path if e else r])
		if e:
			ok((e.helps() < 0) == (w in hurts) and e.describe().length() > 3 and not e.describe().contains("{"), "%s %s: %s" % [w, "hurts" if w in hurts else "helps", e.describe()])


# The part sliders (wt7-tileparts): `part <part> <setting> <value>`, one row a setting. Each tunes the part in the look (a copy: its file untouched),
# is one recipe line of its own (two settings of one part both kept), and a setting the part's kind doesn't take, or a value out of range, is
# refused with what it may be. The Tile tab's stepper says the same line.
func test_part_sliders_are_verbs() -> void:
	var rows := [  # line, field, value wanted
		["part cracks density 3", "density", 3],
		["part cracks scale 2", "size", 2],
		["part cracks offset 2,-3", "offset", Vector2i(2, -3)],
		["part cracks shift -1", "shift", -1],
		["part cracks alpha 60", "alpha", 0.6],
		["part loam shift 1", "shift", 1],
	]
	var t := Terrain.new()
	var ops := TileOps.new(t, ForgeLog.new())
	var bad := []
	for r: Array in rows:
		var got := ops.say(r[0])
		var p: TilePart = null
		for q in t.art.parts:
			if String(q.id) == r[0].split(" ")[1]:
				p = q
		if not got.ok or p == null or not ForgeLog.same(p.get(r[1]), r[2]):
			bad.append("%s: %s" % [r[0], p.get(r[1]) if p else got.why])
	var file: TilePart = load("res://Assets/tiles/parts/cracks.tres")
	var lines := ops.log.recipe().map(func(e: Dictionary) -> String: return ForgeLog.line_of(e))
	ok(bad.is_empty() and file.size == 1 and file.shift == 0 and lines.size() == rows.size(), "every slider sets its field, the part file untouched, one recipe line each (%s; %s)" % [bad, lines])
	ok(t.art.key().contains("cracks~"), "a tuned part keys apart from its file (%s)" % t.art.key())
	var no := ops.say("part sheen density 3")
	var far := ops.say("part cracks scale 9")
	ok(not no.ok and no.near.size() == 0 and not far.ok and "3" in far.near, "sheen takes no density, scale 9 is out of range (offers %s)" % [far.near])
	var said := TerrainBuilder.new()
	ok(said.rebuild(JSON.stringify({kind = "terrain", say = ["part cracks", "part cracks density 3"]})), "said as a recipe")
	var sb: Array = await _tab()
	var bl: TerrainBuilder = sb[1]
	bl.say_verb(&"part", ["cracks"])
	await tree.process_frame
	var spin: SpinBox = bl.form.find_child("Card cracks", true, false).find_child("Density", true, false) if bl.form.find_child("Card cracks", true, false) else null
	ok(spin != null, "the cracks card has a Density stepper")
	if spin:
		spin.value = 3
		await tree.process_frame
	ok(ForgeLog.same_state(said.item, bl.item) and said.history.recipe_text("terrain") == bl.history.recipe_text("terrain"), "the stepper says the same line: the same tile and recipe")
	said.free()
	sb[0].free()


# wt10-pixwrite: `px <part> <tone|clear> x,y ...` writes a drawn part's canvas, a stroke one event: the composed tile changes, undo restores it, a
# recipe replays it, and a stroke on the Tile tab's canvas (aimed at the part by Draws) says the very same line.
func test_px_writes_a_drawn_parts_canvas_and_the_canvas_strokes_say_the_same_line() -> void:
	var cells := "3,3 4,3 5,3"
	var ops := TileOps.new(TileDraft.of(Terrain.new()), ForgeLog.new())
	ops.say("ground loam")
	var before := TileCompose.full(ops.terrain().art).get_data()
	ok(ops.say("px foam 3 " + cells).ok and ops.say("px foam 0 3,4").ok, "px says")
	var foam: TilePart = ops.terrain().art.parts[-1]
	var d := foam.canvas_bytes()
	ok(foam.id == &"foam" and d[(3 * 32 + 3) * 4 + 3] == 255 and d[(4 * 32 + 3) * 4 + 3] == 255 and d[(3 * 32 + 6) * 4 + 3] == 0, "the part holds the cells, opaque (and was added)")
	var after := TileCompose.full(ops.terrain().art).get_data()
	ok(after != before and ops.log.events.size() == 3 and ops.log.events[-1].verb == &"px", "the composed tile changes; a line is an event (part, then each stroke)")
	var read := func(t: int) -> int:  # (a tone said, read back as TileCompose.canvas reads it)
		var o := TileOps.new(TileDraft.of(Terrain.new()), ForgeLog.new())
		o.say("px foam %d 7,7" % t)
		var b := (o.terrain().art.parts[-1] as TilePart).canvas_bytes()
		return (b[(7 * 32 + 7) * 4] * 299 + b[(7 * 32 + 7) * 4 + 1] * 587 + b[(7 * 32 + 7) * 4 + 2] * 114) * 4 / 256000
	ok([0, 1, 2, 3].all(func(t: int) -> bool: return read.call(t) == t), "each tone is stored as the grey that reads back as it")
	var tone3 := TileCompose.full(ops.terrain().art).get_data()
	ops.say("px foam clear 3,4")
	ok(TileCompose.full(ops.terrain().art).get_data() != tone3, "clear erases a cell")
	ops.log.undo(ops.target)
	ok(TileCompose.full(ops.terrain().art).get_data() == tone3 and ops.terrain().art.parts[-1].canvas_bytes() == d, "undo restores the stroke's pixels")
	ok(not ops.say("px foam 9 1,1").ok and not ops.say("px foam 1 99,1").ok and not ops.say("px loam 1 1,1").ok and ops.say("px foam 1").ok == false, "a tone past the ramp, a cell off the tile, a part that isn't drawn, a tone with no cell are refused")
	var n := ops.log.events.size()
	ops.say("px foam 3 3,3")
	ok(ops.log.events.size() == n, "a stroke that changes nothing records nothing")
	var back := TerrainBuilder.new()
	ok(back.rebuild(ops.log.recipe_text("terrain")) and TileCompose.full(back.item.art).get_data() == tone3, "a recipe replays the strokes to the same pixels")
	# the tab: the same line from a stroke
	var sb: Array = await _tab()
	var bl: TerrainBuilder = sb[1]
	bl.say_words("part foam")
	await tree.process_frame
	ok(bl.form.find_child("Draws", true, false) != null, "Draws shows once the tile has a drawn part")
	bl.set_target("foam")
	var tones := bl.canvas.palette
	ok(bl.canvas.palette.size() == 5 and bl.target == "foam", "the palette is clear and the ramp's four tones")
	bl.canvas.set_color(tones[4])
	bl.canvas.paint_stroke(&"pencil", [Vector2i(3, 3), Vector2i(5, 3)])
	await tree.process_frame
	var typed := TileOps.new(TileDraft.of(Terrain.new()), ForgeLog.new())
	typed.say("part foam")
	typed.say("px foam 3 3,3 4,3 5,3")
	ok(bl.history.events[-1].verb == &"px" and ForgeLog.line_of(bl.history.events[-1]) == "px foam 3 3,3 4,3 5,3", "the stroke is the typed line (%s)" % [ForgeLog.line_of(bl.history.events[-1])])
	ok(bl.item.art.parts[-1].canvas_bytes() == typed.terrain().art.parts[-1].canvas_bytes(), "and writes the same pixels")
	bl.undo()
	await tree.process_frame
	ok(bl.item.art.parts[-1].pixels == null and bl.canvas.image.get_pixel(3, 3).a == 0.0, "undo takes the stroke off the part and the canvas")
	back.free()
	sb[0].free()

# wt11-pypixels: `python3 Util/tile.py px` writes the same canvas as the Godot verb: the same lines give identical pixel bytes and an identical composed
# tile, every tone, a clear, and a wipe back to no canvas (saved with no pixels).
func test_px_python_writes_what_the_godot_verb_writes() -> void:
	var lines := ["px foam 3 3,3 4,3 5,3 10,10", "px foam 1 4,3 20,31 0,0", "px foam 2 31,31 7,7", "px foam 0 8,8", "px foam clear 5,3 0,0"]
	var ops := TileOps.new(TileDraft.of(Terrain.new()), ForgeLog.new())
	ops.say("ground loam")
	var dir := ProjectSettings.globalize_path("user://") + "pypx/"
	DirAccess.make_dir_recursive_absolute(dir)
	var src := ProjectSettings.globalize_path("res://Assets/tiles/parts/foam.tres")
	var tool := ProjectSettings.globalize_path("res://Util/tile.py")
	var made := dir + "foam_0.tres"
	var cur := src
	var failed := 0
	for i in lines.size():
		var w: Array = Array(lines[i].split(" ")).slice(1)
		ops.say(lines[i])
		made = dir + "foam_%d.tres" % i
		failed += OS.execute("python3", [tool, "px"] + w + ["--src", cur, "--out", made], [], true)
		cur = made
	ok(failed == 0 and FileAccess.file_exists(cur), "the Python px runs on every line")
	var theirs := ResourceLoader.load(cur, "", ResourceLoader.CACHE_MODE_IGNORE) as TilePart
	var mine: TilePart = ops.terrain().art.parts[-1]
	ok(theirs != null and theirs.canvas_bytes() == mine.canvas_bytes() and not mine.canvas_bytes().is_empty(), "the same lines leave the same canvas bytes (Godot's and Python's)")
	var look: TileLook = ForgeLog.deep(ops.terrain().art)
	look.parts[-1] = theirs
	ok(TileCompose.full(look).get_data() == TileCompose.full(ops.terrain().art).get_data(), "and the same composed tile")
	ok(failed == 0 and OS.execute("python3", [tool, "px", "foam", "9", "1,1", "--src", cur, "--out", dir + "bad.tres"], [], true) != 0, "a tone past the ramp is refused")
	var wipe := dir + "wipe.tres"
	OS.execute("python3", [tool, "px", "foam", "clear", "--src", cur, "--out", wipe], [], true)
	var blank := ResourceLoader.load(wipe, "", ResourceLoader.CACHE_MODE_IGNORE) as TilePart
	ops.say("px foam clear")
	ok(blank != null and blank.canvas_bytes().is_empty() and (ops.terrain().art.parts[-1] as TilePart).canvas_bytes().is_empty(), "clear alone wipes it to no canvas in both")
