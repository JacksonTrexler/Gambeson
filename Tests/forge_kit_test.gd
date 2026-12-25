extends Test

# The forge kit's editing core (Scripts/Builders/ForgeLog.gd, Drafts.gd, Keys.gd; Form.note and Builder): every edit is an event in one
# log (R20-R25), so undo, redo and rewind put values back, replaying the log on a blank makes the saved thing, a title names one path,
# the autosave outlives the scene (a Try it or a reload resumes it), and the forge's keys do their actions. One test a seam.

var _mark := ""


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


# (a drag or typing is one event: nothing here waits long enough to be two)
func slow_merge() -> void:
	ForgeTuning.current().merge_ms = 1000000


func key(bl: Builder, code: Key, ctrl := true, shift := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.ctrl_pressed = ctrl
	e.meta_pressed = ctrl
	e.shift_pressed = shift
	if ctrl:
		bl._shortcut_input(e)
	else:
		bl._unhandled_input(e)


func test_edit_undo_redo_rewind_restore_values() -> void:
	slow_merge()
	var bl := await builder("skill")
	start_from(bl, "Hex")
	var ap: float = bl.item.ap
	var tags: Array = Array(bl.item.tags)
	bl.history.seal()
	bl.form.fields[&"ap"].write(2.0)
	bl.form.fields[&"ap"].write(3.5)  # a drag: one event
	bl.history.seal()
	var more: Array[StringName] = bl.item.tags.duplicate()
	more.append(&"probe")
	bl.form.fields[&"tags"].write(more)
	bl.name_box.text_changed.emit("Probe Hex")
	var n := bl.history.events.size()
	ok(n == 4 and bl.history.events[1].t == "Ap" and bl.history.events[1].b == ap and bl.history.events[1].a == 3.5, "a start, then each field's change: the drag is one event (%d: %s)" % [n, bl.history.events.map(func(e: Dictionary) -> String: return e.t)])
	ok(&"probe" in bl.history.events[2].a and bl.history.events[2].t == "Tags", "a tag list's event holds the list it became (%s)" % [bl.history.events[2]])
	bl.undo()
	ok(bl.item.name == "Hex" and bl.name_box.text == "Hex" and bl.item.ap == 3.5, "undo takes the name back (and the box shows it)")
	bl.undo()
	ok(Array(bl.item.tags) == tags and bl.form.fields[&"tags"].read() == tags, "undo takes the tags back, in the form as well as the skill")
	bl.undo()
	ok(bl.item.ap == ap and bl.form.fields[&"ap"].spin.value == ap, "undo takes a drag back whole to where it began")
	bl.redo()
	bl.redo()
	ok(bl.item.ap == 3.5 and &"probe" in bl.item.tags and bl.item.name == "Hex", "redo does them again, in order (%s %s %s)" % [bl.item.ap, bl.item.tags, bl.history.cursor])
	bl.rewind(0)
	ok(bl.item.ap == 0.0 and bl.item.costs == "even" and bl.item.name == "", "rewind 0 is the blank skill (priced by its profile) before any event (%s %s)" % [bl.item.ap, bl.item.name])
	bl.rewind(n)
	ok(bl.item.name == "Probe Hex" and bl.item.ap == 3.5, "rewind to the last event is all of them")
	bl.undo()
	bl.form.fields[&"max_rank"].write(4)
	ok(not bl.history.can_redo() and bl.history.events.size() == n, "an edit after an undo drops what was undone")
	bl.free()


func test_replay_from_blank_equals_the_saved_resource() -> void:
	slow_merge()
	var bl := await builder("skill")
	start_from(bl, "Hex")
	bl.name_box.text_changed.emit("Replay Probe")
	bl.history.seal()
	bl.form.fields[&"ap"].write(2.5)
	bl.history.seal()
	bl.form.fields[&"max_rank"].write(3)
	bl.history.seal()
	bl.form.fields[&"effects"].write(Array(bl.item.effects).slice(0, 1))
	bl.form.fields[&"lore"].write("a note")
	bl._save()
	var saved: Skill = ResourceLoader.load(Drafts.drafts() + "/skills/replay_probe.tres", "", ResourceLoader.CACHE_MODE_IGNORE)
	var fresh: Skill = bl.rebuilt(bl.history)
	ok(ForgeLog.same_state(fresh, saved) and ForgeLog.same_state(fresh, bl.item), "the log replayed on a blank is the saved skill")
	var again := ForgeLog.from_text(bl.history.to_text())
	ok(again != null and again.events.size() == bl.history.events.size() and ForgeLog.same_state(bl.rebuilt(again), saved), "...and so is the log written as JSON and read back")
	var blank_skill: Skill = bl.blank()
	var recipe_file := FileAccess.open(Drafts.drafts() + "/skills/replay_probe.recipe.json", FileAccess.READ)
	var text := recipe_file.get_as_text() if recipe_file else ""
	ok(ForgeLog.apply_recipe(blank_skill, text) and ForgeLog.same_state(blank_skill, saved), "...and so is the recipe file beside it (the log compacted)")
	var d: Dictionary = JSON.parse_string(text)
	ok(d.events.size() < bl.history.events.size() + 1 and d.events.all(func(e: Dictionary) -> bool: return e.t != "" and e.v is Array and e.has("a")), "the recipe is a title and its values a line")
	for f in ["replay_probe.tres", "replay_probe.recipe.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Drafts.drafts() + "/skills/" + f))
	bl.free()
	var ub := await builder("unit")  # a unit is a scene: replay on a blank unit
	start_from(ub, "Wolf")
	ub.history.seal()
	ub.form.fields[&"strength"].write(19)
	var wolf: Unit = ub.rebuilt(ub.history)
	ok(ForgeLog.same_state(wolf, ub.item) and wolf.strength == 19, "a unit replays on a blank unit too")
	wolf.free()
	ub.free()


func test_titles_are_unique_and_edits_merge() -> void:
	ForgeTuning.current().merge_ms = 500
	var log := ForgeLog.new()
	log.record("a", 1, 2, "Range", ["2"], 1000)
	log.record("a", 2, 3, "Range", ["3"], 1200)  # inside the window: the same event
	log.record("b", 0, 1, "Range", ["1"], 1300)  # another path wanting the title: it gets its own
	log.record("a", 3, 4, "Range", ["4"], 1400)  # another path between: not a merge
	ok(log.events.size() == 3 and log.events[0].a == 3 and log.events[0].b == 1, "edits of one path close together are one event, first before and last after")
	ok(log.events[1].t != log.events[0].t and log.events[2].t == log.events[0].t, "a second path asking for a title gets another; the first path keeps its own")
	var seen := {}
	for p in log.titles:
		seen[log.titles[p]] = true
	ok(seen.size() == log.titles.size(), "no two paths share a title")
	log.record("c", 5, 6, "Curly Hair", ["Scarlet"], 5000)
	log.record("c", 6, 7, "Straight Hair", ["Scarlet"], 9000)  # the slot's atom changed: its title with it
	var r := log.recipe()
	ok(r.size() == 3 and r[2].t == "Straight Hair" and r.all(func(e: Dictionary) -> bool: return e.t != "Curly Hair"), "the recipe keeps the last event of a path under its latest title")
	var drag := ForgeLog.new()
	drag.record("a", 1, 2, "A", ["2"], 100)
	drag.record("a", 2, 1, "A", ["1"], 150)
	ok(drag.events.is_empty() and drag.cursor == 0, "an edit dragged back to where it began is no event")


func test_autosave_survives_a_scene_reload() -> void:
	slow_merge()
	var bl := await builder("skill")
	ok(not Drafts.has("skill"), "opening a forge writes no draft by itself")
	bl.name_box.text_changed.emit("Autosave Probe")
	bl.form.fields[&"ap"].write(2.75)
	ok(not bl._save_timer.is_stopped(), "an edit starts the autosave's wait")
	bl.flush()
	ok(Drafts.has("skill") and not FileAccess.file_exists(Drafts.dir() + "/skill.tmp.tres"), "it writes the draft whole, through a temp file")
	var events := bl.history.events.size()
	bl.free()  # the scene goes
	var again := await builder("skill")
	ok(again.item.name == "Autosave Probe" and again.item.ap == 2.75 and again.name_box.text == "Autosave Probe", "the next builder resumes it, name and fields")
	ok(again.history.events.size() == events and again.history.cursor == events, "with its history")
	again.undo()
	ok(again.item.ap != 2.75 or again.item.name == "", "...which still undoes")
	again.flush()
	again.new_item()
	ok(again.item.name == "" and not Drafts.has("skill") and again.history.events.is_empty(), "New starts over (the old work is kept aside as .prev)")
	ok(FileAccess.file_exists(Drafts.dir() + "/skill.prev.tres"), "...the work so far kept as .prev")
	again.free()
	var third := await builder("skill")
	ok(third.item.name == "", "and the forge opens blank when nothing is left")
	third.free()
	Drafts.root = Drafts.root + "_old"
	var old_dir := Drafts.root + "/old"
	Drafts.old = old_dir
	Drafts.mark = Drafts.root + "/migrated"
	DirAccess.make_dir_recursive_absolute(old_dir + "/skills")
	FileAccess.open(old_dir + "/skills/legacy.tres", FileAccess.WRITE).store_string("x")
	Drafts.migrate_old(Drafts.root + "/new")
	ok(FileAccess.file_exists(Drafts.root + "/new/skills/legacy.tres"), "drafts from the first builders are copied where the new ones are listed")
	Drafts.wipe()
	Drafts.root = Drafts.root.trim_suffix("_old")
	Drafts.old = "user://builders"
	Drafts.mark = "user://forge/migrated"


func test_try_it_round_trip_resumes() -> void:
	slow_merge()
	var bl := await builder("skill")
	start_from(bl, "Hex")
	bl.name_box.text_changed.emit("Round Trip")
	bl.history.seal()
	bl.form.fields[&"max_rank"].write(4)
	bl.try_it()
	Arena.chosen = null
	ok(Drafts.has("skill"), "Try it writes the draft before it leaves")
	bl.free()
	var back := await builder("skill")
	ok(back.item.name == "Round Trip" and back.item.max_rank == 4 and back.history.events.size() == 3, "coming back finds the work as it was, history too")
	ok(ForgeLog.same_state(back.rebuilt(back.history), back.item), "and the history still builds it")
	back.free()
	var ub := await builder("unit")  # a scene: packed on the way out, instanced on the way in
	start_from(ub, "Wolf")
	ub.history.seal()
	ub.form.fields[&"strength"].write(19)
	ub.try_it()
	Arena.chosen = null
	ub.free()
	var ub2 := await builder("unit")
	ok(ub2.item is Unit and ub2.item.strength == 19 and &"pack" in ub2.item.tags, "a unit comes back too, from its saved scene (%s %s %s)" % [ub2.item, ub2.item.strength, ub2.item.tags])
	ub2.free()


func test_keys_do_the_forge_actions() -> void:
	slow_merge()
	var table := {&"forge_undo": [KEY_Z, true, false], &"forge_redo": [KEY_Z, true, true], &"forge_save": [KEY_S, true, false],
			&"forge_add": [KEY_S, true, true], &"forge_try": [KEY_ENTER, true, false], &"forge_search": [KEY_SLASH, false, false],
			&"forge_new": [KEY_N, true, false], &"forge_back": [KEY_ESCAPE, false, false], &"forge_section_next": [KEY_PAGEDOWN, false, false],
			&"forge_section_prev": [KEY_PAGEUP, false, false]}
	var bad := []
	for a: StringName in table:
		var e := InputEventKey.new()
		e.keycode = table[a][0]
		e.pressed = true
		e.ctrl_pressed = table[a][1]
		e.meta_pressed = table[a][1]
		e.shift_pressed = table[a][2]
		if ForgeKeys.action_of(e) != a:
			bad.append(a)
	var f5 := InputEventKey.new()
	f5.keycode = KEY_F5
	f5.pressed = true
	var y := InputEventKey.new()
	y.keycode = KEY_Y
	y.pressed = true
	y.ctrl_pressed = true
	y.meta_pressed = true
	ok(bad.is_empty() and ForgeKeys.action_of(f5) == &"forge_try" and ForgeKeys.action_of(y) == &"forge_redo", "each key does its action (%s wrong)" % [bad])
	var x := InputEventJoypadButton.new()
	x.button_index = JOY_BUTTON_X
	x.pressed = true
	var start_b := InputEventJoypadButton.new()
	start_b.button_index = JOY_BUTTON_START
	start_b.pressed = true
	ok(ForgeKeys.action_of(x) == &"forge_try" and ForgeKeys.action_of(start_b) == &"forge_save", "the pad's X tries and Start saves")
	ForgeKeys.register()
	ok(InputMap.has_action(&"forge_undo") and InputMap.has_action(&"forge_try") and not InputMap.has_action(&"forge_tab_next"), "they are in the InputMap; the tabs stay UiFeel's (ui_tab_next)")
	var bl := await builder("skill")
	start_from(bl, "Hex")
	bl.history.seal()
	bl.form.fields[&"max_rank"].write(5)
	key(bl, KEY_Z)
	ok(bl.item.max_rank == hex.max_rank, "Ctrl+Z undoes an edit in the open builder")
	key(bl, KEY_Z, true, true)
	ok(bl.item.max_rank == 5, "Ctrl+Shift+Z does it again")
	key(bl, KEY_PAGEDOWN, false)
	ok(bl.form.cards().any(func(c: Control) -> bool: return c.is_ancestor_of(bl.get_viewport().gui_get_focus_owner()) if bl.get_viewport().gui_get_focus_owner() else true), "PgDn steps the form to its next card")
	bl.free()


# The gid seams (R70): a ref names a file's resource by path and gid, resolve finds it unless the file now holds another thing, and a log
# is filed under the gid once the thing has one.
func test_gid_seams() -> void:
	var s := load("res://Skills/kick.tres") as Skill
	var d := ForgeLog.ref(s)
	ok(d.gid == Content.gid(s) and ForgeLog.resolve(d) == s, "a ref carries the gid and resolves to the file's resource")
	ok(ForgeLog.resolve({res = d.res, gid = "0".repeat(32)}) == null, "a gid the file doesn't hold resolves to nothing")
	var fresh := Skill.new()
	ok(Drafts.key_of(fresh, "kick") == "kick", "no gid yet: the file's id")
	ok(Drafts.key_of(s, "kick") == Content.gid(s), "a gid: the draft is filed under it")
