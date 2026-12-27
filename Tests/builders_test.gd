extends Test

# The builders (Scenes/Builders/, Scripts/Builders/): a field editor picked by a value's kind, a form editing its object in place
# with its script's comments as tips, each builder making what it says (a skill a unit holds in Try it, a unit saved as a unit
# scene), and the pieces they stand on: Arena.plan() as the ground a battle gets, a player side with no starter led by its own
# first unit, one screen-size rule (ScreenFit.design_size()), the UI builder's edits on the live theme.


func builder(kind: String) -> Builder:
	var bl: Builder = load("res://Scenes/Builders/%s_builder.tscn" % kind).instantiate()
	bl.play_scene = ""  # Try it sets up the arena and stays
	bl.back_scene = ""
	tree.root.add_child(bl)
	await tree.process_frame
	return bl


func start_from(bl: Builder, label: String) -> void:
	for i in bl.start.item_count:
		if bl.start.get_item_text(i) == label:
			bl._start_from(i)
			return


func test_field_by_kind() -> void:
	var kinds := {}
	for p in Form.properties(Skill.new()):
		kinds[p.name] = Fields.kind_of(p).kind
	for p in Form.properties(Effect.new()):
		kinds["effect." + p.name] = Fields.kind_of(p).kind
	ok(kinds.passive == &"bool" and kinds.ap == &"float" and kinds.max_rank == &"int" and kinds.lore == &"prose", "a bool, a number and prose each get their own editor")
	ok(kinds.tags == &"tags" and kinds.effects == &"list" and kinds.ap_with == &"map" and kinds.needs == &"pick", "typed arrays, dictionaries and resources too: tags, a list of effects, reserve factors, a reserve")
	ok(kinds["effect.stat"] == &"enum" and kinds["effect.dice"] == &"pair", "an enum is a choice; a Vector2i a pair")
	ok(Fields.make(func() -> Variant: return 1, func(_v: Variant) -> void: pass, {type = TYPE_INT}) is Fields.Number, "make() returns the editor its kind names")


func test_form_edits_in_place() -> void:
	var s: Skill = hex.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var f := Form.new(s, {open = [""]})
	tree.root.add_child(f)
	var said := []
	f.edited.connect(func(p: StringName) -> void: said.append(p))
	f.fields[&"ap"].write(3.5)
	ok(s.ap == 3.5 and said == [&"ap"] and hex.ap != 3.5, "a field writes to its object (a copy: the file's skill stays) and the form says which")
	ok(&"Active" in f.groups and f.groups[&"Active"].visible == false, "export groups are cards, closed unless opened")
	ok(Form.comments(s).get("passive", "").begins_with("works while its slot is on"), "a field's tip is the comment beside its export")
	f.free()


# The Picker (Scripts/Builders/Picker.gd): a word typed in its box keeps the rows whose name, id or tag has it (every word must), best
# match first; and at the size of the real lists (375 skills, 212 behaviours) it opens and filters without a stall.
func test_picker_filters_by_name_id_and_tag() -> void:
	var mk := func(label: String, id: String, tags: Array) -> Catalogue.Entry:
		var e := Catalogue.Entry.new(label, "", func() -> Variant: return label)
		e.id = id
		return e.set_tags(tags)
	var all: Array[Catalogue.Entry] = [mk.call("Ember Lash", "whip_7", [&"fire"]), mk.call("Frost Nova", "nova", [&"ice"]), mk.call("Gust", "ember_wind", [&"air"])]
	var anchor := Button.new()
	tree.root.add_child(anchor)
	var p := Picker.open(anchor, all, func(_e: Catalogue.Entry) -> void: pass)
	var typed := func(text: String) -> Array:
		p.filter.text = text
		p.filter.text_changed.emit(text)
		return p.shown.map(func(r: Picker.Row) -> String: return r.entry.label)
	ok(typed.call("") == ["Ember Lash", "Frost Nova", "Gust"], "an empty box shows every row, in the list's order")
	ok(typed.call("frost") == ["Frost Nova"], "a name's words match, any case")
	ok(typed.call("whip_7") == ["Ember Lash"], "an id matches (a name that isn't it)")
	ok(typed.call("ice") == ["Frost Nova"] and typed.call("AIR") == ["Gust"], "a tag matches")
	ok(typed.call("ember") == ["Ember Lash", "Gust"], "a name before an id when both match")
	ok(typed.call("fire lash") == ["Ember Lash"] and typed.call("fire nova").is_empty(), "every word must match something")
	p.close()
	p.free()  # close() only queues the free: a test that ends this frame would leave it on the root
	var real: Array[Catalogue.Entry] = Catalogue.of(&"Skill")
	real.append_array(Catalogue.behaviours())
	var t0 := Time.get_ticks_usec()
	var big := Picker.open(anchor, real, func(_e: Catalogue.Entry) -> void: pass)
	big.filter.text = "a"
	big.filter.text_changed.emit("a")
	big.filter.text = "hex"
	big.filter.text_changed.emit("hex")
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	ok(real.size() >= 400 and big.rows.size() == real.size() and big.shown[0].entry.id == "hex", "every skill and behaviour is a row; Hex tops its own name (%d rows, %s)" % [real.size(), big.shown.slice(0, 3).map(func(r: Picker.Row) -> String: return r.entry.id)])
	ok(ms < 1500.0 * load_factor(), "%d rows open and filter in %.0f ms" % [real.size(), ms])
	big.close()
	big.free()
	anchor.free()


# A pick writes the field through its Form (and says which), the recent pick comes first next time, a typed word makes a tag.
func test_picker_pick_writes_the_field() -> void:
	Picker.reset("user://picker_test_%d.json" % OS.get_process_id())
	var s: Skill = hex.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var f := Form.new(s, {open = [""]})
	tree.root.add_child(f)
	var said := []
	f.edited.connect(func(p: StringName) -> void: said.append(p))
	var effects: Fields.List = f.fields[&"effects"]
	var before := s.effects.size()
	var p := effects.open_picker()
	p.filter.text = "blinded"
	p.filter.text_changed.emit("blinded")
	p.filter.text_submitted.emit("blinded")
	ok(s.effects.size() == before + 1 and s.effects[-1].resource_path == "res://Effects/blinded.tres" and said == [&"effects"], "Enter takes the top row: the effect is on the skill, and the form says it")
	ok(p.is_queued_for_deletion() and Picker.recent("Effect")[0] == "res://Effects/blinded.tres", "the picker closes and remembers the pick")
	var again := effects.open_picker()
	ok(again.shown[0].entry.pin and again.shown[1].entry.path == "res://Effects/blinded.tres", "next time the recent pick comes first, after the New row")
	again.close()
	again.free()
	p.free()
	var needs: Fields.Pick = f.fields[&"needs"]
	var reserve := needs.choices()[1]
	needs._picked(reserve)
	ok(s.needs != null and needs.button.text == Catalogue.label_of(s.needs), "a Pick shows what it holds")
	needs._picked(needs.choices()[0])
	ok(s.needs == null and needs.button.text == Fields.PICK_NONE, "None clears it")
	var tags := Fields.of(s, &"tags") as Fields.TagList
	tree.root.add_child(tags)
	var tp := tags.open_picker()
	tp.filter.text = "Fresh Tag"
	tp.filter.text_changed.emit("Fresh Tag")
	ok(tp.shown.size() == 1 and tp.shown[0].button.text == "+ Fresh Tag", "a word nothing is called is a row of its own")
	tp.take(0)
	ok(&"fresh_tag" in s.tags, "...and picking it puts it on, as a tag id")
	tp.free()
	tags.free()
	f.free()
	DirAccess.remove_absolute(Picker.recent_path)
	Picker.reset("user://forge_recent.json")


func test_skill_builder_tries_its_skill() -> void:
	var bl := await builder("skill")
	ok(bl.problems().has("no name"), "a blank skill needs a name first (%s)" % [bl.problems()])
	start_from(bl, "Hex")
	ok(bl.problems().is_empty(), "a copy of Hex may keep its name (it's Hex, edited)...")
	bl.name_box.text_changed.emit("Strike")
	ok(bl.problems() == PackedStringArray(["name taken"]), "...but not take another skill's (%s)" % [bl.problems()])
	bl.name_box.text_changed.emit("Ember Hex")
	await tree.process_frame
	ok(bl.problems().is_empty() and bl.item.name == "Ember Hex" and hex.name == "Hex", "...a new one is fine, and Hex itself is untouched")
	bl.rank = 2
	bl.try_it()
	var s: ArenaSetup = Arena.chosen
	Arena.chosen = null
	var u: Unit = s.sides[0].scenes[0].instantiate()
	var slot: Slot = u.learned[0]
	ok(s.sides[0].player and slot.skill.name == "Ember Hex" and slot.rank == 2 and u.role == bl.role, "Try it fields a unit of the trial class holding it at the rank shown, on the player's side")
	ok(s.sides[1].count == bl.foes and s.sides[1].faction == bl.foe_side, "against the foes picked")
	u.free()
	bl.free()


# Ctrl+S saves a draft, Ctrl+Enter tries it, even typing in the name box; a key without Ctrl does neither.
func test_shortcuts() -> void:
	var bl := await builder("skill")
	start_from(bl, "Hex")
	bl.name_box.text_changed.emit("Shortcut Probe")
	var key := func(code: Key, ctrl := true, shift := false) -> void:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = true
		e.ctrl_pressed = ctrl  # (and Cmd: the shortcut is Ctrl, or Cmd on a Mac)
		e.meta_pressed = ctrl
		e.shift_pressed = shift
		bl._shortcut_input(e)
	var draft := Drafts.drafts() + "/skills/shortcut_probe.tres"
	key.call(KEY_S, false)
	key.call(KEY_ENTER, false)
	ok(not FileAccess.file_exists(draft) and Arena.chosen == null, "S and Enter alone do nothing")
	key.call(KEY_S)
	ok(FileAccess.file_exists(draft), "Ctrl+S saves the draft")
	DirAccess.remove_absolute(draft)
	key.call(KEY_ENTER)
	ok(Arena.chosen != null and Arena.chosen.sides[0].player, "Ctrl+Enter tries it")
	Arena.chosen = null
	bl.free()


func test_unit_builder_saves_a_unit_scene() -> void:
	var bl := await builder("unit")
	start_from(bl, "Wolf")
	bl.form.fields[&"strength"].write(19)
	var p: PackedScene = bl.packed()
	var st := p.get_state()
	ok(st.get_node_instance(0) and st.get_node_instance(0).resource_path == "res://Scenes/unit.tscn", "a built unit is written as every unit scene is: an instance of unit.tscn (so Army.scenes() finds it)")
	var u: Unit = p.instantiate()
	ok(u.strength == 19 and &"pack" in u.tags and u.bio != null and u.learned.size() == 2, "with its changes and what it started from")
	u.free()
	start_from(bl, "Class: Fighter")
	var fighter: SceneState = bl.packed().get_state()
	ok(bl.item.role.name == "Fighter" and fighter.get_node_instance(0).resource_path == "res://Scenes/unit.tscn", "a class start is a class unit (Battle.from_role(), on a unit made to be saved as a scene)")
	bl.free()


func test_arena_plan_is_the_battles_ground() -> void:
	var s: ArenaSetup = load("res://Arenas/duel.tres").copy()
	s.seed = 9
	s.flood_level = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var plan := Arena.plan(s, rng)
	var n: Node = load("res://Scenes/arena.tscn").instantiate()
	n.get_node("Battle/Arena").setup = s
	tree.root.add_child(n)
	await tree.process_frame
	var res: Dictionary = n.get_node("Battle/Arena").result
	var hb: Battle = n.get_node("Battle")
	ok(plan.heights == res.heights and plan.anchors == res.anchors, "plan() draws the heights and anchors a battle of the same seed gets")
	ok(plan.depths.keys().all(func(c: Vector2i) -> bool: return hb.depth(c) == plan.depths[c]) and not plan.depths.is_empty(), "and the water it lays")
	n.free()


func test_player_side_without_starter() -> void:
	var s: ArenaSetup = load("res://Arenas/duel.tres").copy()
	s.seed = 3
	var wolf: PackedScene = load("res://Scenes/wolf.tscn")
	s.sides[0].scenes.assign([wolf])
	Game.starter = {}
	var n: Node = load("res://Scenes/arena.tscn").instantiate()
	n.get_node("Battle/Arena").setup = s
	tree.root.add_child(n)
	await tree.process_frame
	var mine: Array = n.get_node("Battle/Arena").fielded[s.sides[0]]
	ok(mine[0].player_unit and mine.slice(1).all(func(u: Unit) -> bool: return not u.player_unit), "a player side with no starter is led by its first unit, the named one")
	n.free()
	var low: Unit = v(1)
	low.player_unit = true
	var h := await hud()
	ok(h.command.leader == low, "the HUD leads the unit marked the player's own when there's no starter")
	low.player_unit = false


func test_scenario_builder_previews_its_ground() -> void:
	var bl := await builder("scenario")
	start_from(bl, "Duel")
	var img: Image = bl.map_image(bl.item)
	ok(img.get_size() == Vector2i(bl.item.size), "the map image (the Scenario tab's marks) is a pixel a tile")
	bl.draw_preview(bl.preview)
	var mini := bl.preview.find_child("Map", true, false) as RowsView
	ok(mini != null and mini.readonly and mini.span == bl.item.size and mini.under != null, "the map preview is the composed ground, view-only, the map's size")
	bl.item.sides.resize(1)
	ok("two sides" in bl.problems(), "one side is not a scenario")
	bl.free()


func test_ui_builder_edits_the_live_theme() -> void:
	var bl := await builder("ui")
	var was := Ui.theme().get_color(&"font_color", &"Button")
	var row: HBoxContainer = bl._type_box.get_child(0)
	(row.get_child(1) as Fields.Field).write(Color.RED)
	ok(Ui.theme().get_color(&"font_color", &"Button") == Color.RED, "a theme field edits the theme every screen draws with")
	start_from(bl, "As shipped")
	ok(Ui.theme().get_color(&"font_color", &"Button") == was, "As shipped reloads it from the file")
	bl.free()


func test_screen_fit_rule() -> void:
	ok(ScreenFit.design_size(Vector2(1170, 2532)) == Vector2i(585, 1266) and ScreenFit.design_size(Vector2(1920, 1080)) == Vector2i(480, 270),
			"one rule for a window's design size: the phone in portrait at 2x, 1080p at 4x")
	ok(ScreenFit.TARGETS.size() == 8, "the eight sizes the layout must hold up at")
