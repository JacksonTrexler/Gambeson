extends Test

# Soulforge (w95-soulforge, docs/plans/w95-soulforge.md): a ForgeShell of Unit, Persona and Look tabs on one unit and one history. A unit with a persona is
# published as a scene of the player's, passes ContentCheck and joins Army.scenes(); every pick is an event titled by its atom and the recipe replays to
# the same unit, across the tabs; expanded options (stats, level, a body) wait for the key and Key what they change; the Look tab asks only LookSeam.
# One test a seam.

const SOULFORGE := "res://Scenes/Forges/soulforge.tscn"

var _debug := Expanded.debug


func _forge() -> ForgeShell:
	var s: ForgeShell = load(SOULFORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	s.current.to_project = false  # Add to game is the player's: user://content/units
	return s


func _tab(s: ForgeShell, i: int) -> UnitBuilder:
	s.select(i)
	await tree.process_frame
	return s.current


func _start(bl: Builder, label: String) -> void:
	for i in bl.start.item_count:
		if bl.start.get_item_text(i) == label:
			bl._start_from(i)
			return


func _words(a: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(a)
	return out


# A unit made across the three tabs: a class and a stat, a persona, a look; published, it passes ContentCheck and is in the pool as an instance of unit.tscn.
func _hob(s: ForgeShell) -> UnitBuilder:
	var unit: UnitBuilder = s.current
	unit.name_box.text_changed.emit("Hob Warden")
	unit.form.fields[&"role"].write(load("res://Roles/fighter.tres"))
	unit.form.fields[&"strength"].write(14)
	var persona := await _tab(s, 1)
	persona._give()
	persona.form.fields[&"behaviour"].write(&"brave")
	persona.form.fields[&"appearance"].write("Warden")
	persona.form.fields[&"adjectives"].write(_words(["Weathered"]))
	var look := await _tab(s, 2)
	look.form.fields[&"look"].write(load("res://Units/Bellows.png"))
	return unit


func test_a_unit_with_a_persona_publishes_checks_and_joins_the_pool() -> void:
	ok(load(SOULFORGE).instantiate().get("back_scene") == Crucible.SCENE and Crucible.FORGES.any(func(f: Dictionary) -> bool: return f.id == &"soulforge" and f.scene == SOULFORGE), "Soulforge is the Crucible's row, and its Back returns to the hub")
	var s := await _forge()
	var unit := await _hob(s)
	var live := await _tab(s, 1)
	ok(live.item == unit.item and live.history == unit.history, "the tabs edit one unit and one history")
	var line: RichTextLabel = live.preview.get_node("Afoereads") if live.preview.has_node("Afoereads") else null
	ok(line != null and line.text.contains("Brave") and line.text.contains("Weathered Warden"), "the persona line as a foe reads it, live: %s" % [line.text if line else "none"])
	ok(unit.problems().is_empty(), "nothing is wrong with it (%s)" % [unit.check()])
	unit._add()
	var path := Content.user_dir(&"unit") + "/hob_warden.tscn"
	ok(FileAccess.file_exists(path) and FileAccess.file_exists(path.get_basename() + ".recipe.json"), "Add to game publishes it to the player's content, its recipe beside it")
	var st := (load(path) as PackedScene).get_state()
	ok(st.get_node_instance(0) != null and st.get_node_instance(0).resource_path == "res://Scenes/unit.tscn", "written as an instance of unit.tscn")
	ok(ContentCheck.problems("unit", load(path), path).is_empty(), "it passes ContentCheck")
	ok(Army.scenes().any(func(p: PackedScene) -> bool: return p.resource_path == path), "and it joins Army.scenes()")
	var u: Unit = load(path).instantiate()
	ok(u.bio.behaviour == &"brave" and u.bio.appearance == "Warden" and u.strength == 14 and u.role.name == "Fighter" and str(u.get_meta(&"gid", "")).length() == 32, "with what it was given, and a hidden id")
	u.free()
	s.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path.get_basename() + ".recipe.json")
	Content.refresh()


func test_every_pick_is_an_event_and_the_recipe_replays_to_the_same_unit() -> void:
	var s := await _forge()
	var unit := await _hob(s)
	var titles: Array = unit.history.events.map(func(e: Dictionary) -> String: return e.t)
	var temper := unit.history.events.filter(func(e: Dictionary) -> bool: return e.t == "Temper")
	ok(temper.size() == 1 and temper[0].v == ["Brave"] and temper[0].p == "bio/behaviour", "a pick is titled by its atom: \"Temper\": \"Brave\" (%s)" % [titles])
	for t in ["Name", "Class", "Strength", "Persona", "Appearance", "Adjective Weathered", "Look"]:
		ok(t in titles, "%s is an event" % t)
	var text := unit.history.recipe_text("unit")
	var fresh := unit.blank()
	ForgeLog.apply_recipe(fresh, text)
	ok(ForgeLog.same_state(fresh, unit.item), "its recipe replays on a blank to the same unit")
	var again := unit.rebuilt(unit.history)
	ok(ForgeLog.same_state(again, unit.item), "and so does the whole log")
	fresh.free()
	again.free()
	var persona := await _tab(s, 1)
	persona.undo()  # (the last event, the look's, from a tab that did not make it)
	ok(unit.item.look == null and persona.history.cursor == unit.history.cursor, "undo from another tab takes back the same history")
	persona.history.rewind(persona.item, titles.find("Persona"))
	ok(unit.item.bio == null and unit.item.strength == 14, "rewind goes to any event: before the persona, the stat stays")
	s.free()


func test_expanded_options_wait_for_the_key_and_key_what_they_change() -> void:
	Expanded.debug = false
	var shut := await _forge()
	var frozen: Fields.Field = shut.current.form.fields[&"strength"]
	ok(frozen.modulate.a < 1.0 and shut.current.form.fields[&"level"].modulate.a < 1.0 and shut.current.form.fields[&"nick" if false else &"god"].modulate.a == 1.0, "stats and level are greyed behind the key, the rest is open")
	shut.free()
	Expanded.debug = true
	var s := await _forge()
	var unit: UnitBuilder = s.current
	_start(unit, "Wolf")
	unit.name_box.text_changed.emit("Wolf Twin")
	ok(unit.form.fields[&"strength"].modulate.a == 1.0 and not unit._keyed(), "open in a debug build; a copy of Wolf with its own name is no more than Wolf")
	unit.form.fields[&"level"].write(unit.item.level + 3)
	ok(unit._keyed(), "a level off where it started is Keyed")
	unit._add()
	var path := Content.user_dir(&"unit") + "/wolf_twin.tscn"
	var u: Unit = load(path).instantiate()
	ok(Content.is_keyed(u), "and the published unit is marked Keyed")
	u.free()
	s.free()
	Expanded.debug = _debug
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path.get_basename() + ".recipe.json")
	Content.refresh()


func test_the_look_tab_asks_only_the_seam() -> void:
	Expanded.debug = true
	var human: Race = load("res://Races/human.tres")
	var halfling: Race = load("res://Races/halfling.tres")
	var u := Unit.new()
	u.race = human
	ok(LookSeam.body_of(u) == &"medium" and LookSeam.default_body(halfling) == &"small" and LookSeam.bodies() == [&"small", &"medium", &"stout", &"lanky", &"large"], "a species' body by its size; the body types by name")
	Expanded.debug = false
	ok(LookSeam.beard(u) == &"locked" and not LookSeam.beard_allowed(u), "facial hair is locked without a rule, a tag or the key")
	u.tags.append(&"beard")
	ok(LookSeam.beard(u) == &"free", "a `beard` tag opens it")
	u.tags.clear()
	Expanded.debug = true
	ok(LookSeam.beard(u) == &"open", "the key opens it past the rule")
	u.free()
	var mounted := []
	var probe := func(_box: Control, unit: Unit, _b: LookBuilder) -> void: mounted.append(unit)
	LookSeam.mounts.append(probe)
	var s := await _forge()
	_start(s.current, "Prefab Duelist")
	var look: UnitBuilder = await _tab(s, 2)
	ok(mounted.size() >= 1 and look.item.doll.resource_path == "", "a mounted panel is called with the unit; a unit's doll is its own copy")
	look.form.find_child("Body", true, false).find_child("Stout", true, false).pressed.emit()  # (the Body chips: the body verb)
	var ev: Dictionary = look.history.events[-1]
	ok(look.item.doll.body == &"stout" and ev.t == "Body" and ev.v == ["Stout"] and ev.p == "doll/body", "a body is picked by name, an event \"Body\": \"Stout\" (%s)" % [ev])
	ok(load("res://Dolls/prefab_duelist.tres").body != &"stout", "the shared doll file is not edited")
	look.undo()
	ok(look.item.doll.body != &"stout", "undo puts the body back")
	LookSeam.mounts.erase(probe)  # (only its own: the dresser's mount stays)
	Expanded.debug = _debug
	s.free()


func _stage(b: UnitBuilder) -> UnitStage:
	for c in b.preview.get_children():
		if c is UnitStage and not c.is_queued_for_deletion():
			return c
	return null


# The stage (UnitStage ??): a copy of the edited folk dwarf plays its real animations (baked, then on the live part tree); rebuilt as the body changes, the edited unit never in the tree.
func test_the_stage_plays_a_copy_of_the_unit_anew_as_it_changes() -> void:
	Expanded.debug = true
	var live: Variant = ProjectSettings.get_setting("gambeson/folk/live_tree", false)
	for on in [false, true]:
		ProjectSettings.set_setting("gambeson/folk/live_tree", on)
		var s := await _forge()
		_start(s.current, "Prefab Duelist")
		var look: UnitBuilder = await _tab(s, 2)
		for pick in [["Species", "Dwarf"], ["Figure", "Folk"]]:
			look.form.find_child(pick[0], true, false).find_child(pick[1], true, false).pressed.emit()
			look = await _tab(s, 2)
		(look as LookBuilder).say_verb(&"figure", ["folk", "dwarf-warrior"])  # (the Presets chip: a folk dwarf)
		await tree.process_frame
		await tree.process_frame
		var st := _stage(look)
		st.build()
		var first := st.unit
		ok(first != null and first != look.item and not look.item.is_inside_tree() and first.is_inside_tree() and first.doll.body == &"stout" and (first.folk_tree != null) == on, "the stage plays a copy of the folk dwarf (live tree %s); the edited unit is never in the tree" % on)
		(look as LookBuilder).say_verb(&"body", ["medium"])
		await tree.process_frame
		await tree.process_frame
		st = _stage(look)
		st.build()
		ok(st.unit != first and st.unit.doll.body == &"medium" and not look.item.is_inside_tree(), "after a body change the stage's unit is a new instance with the new body")
		st.pick(&"walk")
		var seen := {st.unit.sprite.frame: true}
		var t := 0.0
		while t < 0.5:
			await tree.process_frame
			t += tree.root.get_process_delta_time()
			seen[st.unit.sprite.frame] = true
		ok(st.unit.sprite.animation.begins_with("walk") and seen.size() > 1, "animate(walk) plays the walk and its frames advance (%s, %s)" % [st.unit.sprite.animation, seen.keys()])
		s.free()
	ProjectSettings.set_setting("gambeson/folk/live_tree", live)
	Expanded.debug = _debug


# The Persona tab's tag lists hold words from their own vocabularies: a pick writes one (a temper, a god, a skill tag), a word outside is refused, and one a
# bio holds already but the vocabulary lacks is marked.
func test_persona_tag_lists_take_only_their_vocabulary() -> void:
	var s := await _forge()
	await _tab(s, 0)
	var persona := await _tab(s, 1)
	persona._give()
	var bio: Bio = persona.item.bio
	var also: Fields.TagList = persona.form.fields[&"also"]
	var favours: Fields.TagList = persona.form.fields[&"favours"]
	var prefers: Fields.TagList = persona.form.fields[&"prefers"]
	var p := also.open_picker()
	ok(p.entries.size() == Bio.BEHAVIOURS.size() and not p.allow_new, "also offers the tempers and no word of your own")
	p.take(p.shown.map(func(r) -> String: return r.id).find("loyal"))
	ok(bio.also == [&"loyal"], "a pick writes the temper")
	p.free()
	also.put(&"zesty")
	ok(bio.also == [&"loyal"], "a word outside the tempers is refused")
	var gods: Array[String] = []
	gods.assign(God.all().map(func(g: God) -> String: return String(g.id)))
	favours.put(StringName(gods[0]))
	favours.put(&"nobody")
	ok(bio.favours == [StringName(gods[0])], "favours takes a god's id and no other word")
	prefers.put(&"fire")
	prefers.put(&"offensive")
	prefers.put(&"gibberish")
	ok(bio.prefers == [&"fire", &"offensive"], "prefers takes a skill tag or a posture and no other word")
	bio.also.append(&"zesty")  # (a kept unit from before the vocabulary)
	also.refresh()
	ok(also.chips.get_children().any(func(b: Button) -> bool: return b.text == "zesty" and b.tooltip_text.begins_with("Not a known")), "a held word outside is marked")
	s.free()
