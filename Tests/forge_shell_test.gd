extends Test

# The forge shell and the kit's signals (w94-kit-shell, docs/plans/w94-kit-shell.md): a problem is a mark on its field and a count on the buttons, Try it
# waits on a bad one, and the kit's moments sound; an expanded option is greyed in a release build and open in a debug one, and a save with one off its
# default is Keyed; a forge is tabs on one set of bars that the shoulder buttons switch; a tool left for returns to the same tab and field; the Crucible
# lists the last five drafts. One test a seam.

const SHELL := "res://Tests/forge_shell.tscn"
var KEPT := "user://forge_shell_test_%d/" % OS.get_process_id()  # (a folder per run: concurrent suites share user://)

var _debug := Expanded.debug


func _shell() -> ForgeShell:
	var s: ForgeShell = load(SHELL).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	return s


func _skill() -> Builder:
	var bl: Builder = load("res://Scenes/Builders/skill_builder.tscn").instantiate()
	bl.play_scene = ""
	bl.back_scene = ""
	tree.root.add_child(bl)
	await tree.process_frame
	return bl


func _start(bl: Builder, label: String) -> void:
	for i in bl.start.item_count:
		if bl.start.get_item_text(i) == label:
			bl._start_from(i)
			return


func _fired() -> Array:
	return Feedback.fired.map(func(f: Dictionary) -> StringName: return f.cue)


# A bad problem is a red mark on its own field, a count on Save, Add to game and Try it, and Try it waits; a word shows beside the mark when the row has the
# focus; the status line is the count and nothing more. The first one to turn bad sounds forge_bad, the last one clearing forge_good; Try it sounds forge_try.
func test_a_bad_field_marks_itself_and_blocks_try() -> void:
	var bl := await _skill()
	_start(bl, "Hex")
	bl._redraw()
	ok(bl.problems().is_empty() and not bl.try_button.disabled and bl.try_button.text == "Try it" and bl.form.marked().is_empty(), "a copy of Hex has nothing wrong (%s)" % [bl.check()])
	Feedback.fired.clear()
	bl.item.costs = ""
	bl.item.ap = 0.0
	bl.item.cost = 0
	bl._redraw()
	var mark: Label = bl.form._marks[&"cost"]
	ok(bl.form.marked().get(&"cost") == "bad" and mark.visible and mark.tooltip_text == "no cost", "no cost: a red mark on the cost row, its word on hover (%s)" % [bl.form.marked()])
	ok(bl.try_button.disabled and bl.project_button.disabled and bl.try_button.text == "Try it (1)" and bl.save_button.text == "Save (1)", "...a count on the three buttons, Try it waiting (%s)" % bl.try_button.text)
	ok(bl.note.text == "1 bad  1 warn", "...and the status line only the counts (%s)" % bl.note.text)
	ok(_fired().has(&"forge_bad") and not _fired().has(&"forge_good"), "...the mark sounds forge_bad (%s)" % [_fired()])
	bl.form._focus_moved(bl.form.fields[&"cost"].find_children("*", "LineEdit", true, false)[0])
	ok(mark.text == "! no cost", "with the row's focus the word sits beside the mark (%s)" % mark.text)
	Feedback.fired.clear()
	bl._try()
	ok(not _fired().has(&"forge_try"), "Try it does nothing while a problem is bad")
	bl.item.ap = 1.0
	bl._redraw()
	ok(bl.form.marked().is_empty() and not bl.try_button.disabled and bl.try_button.text == "Try it" and _fired().has(&"forge_good"), "fixed: the mark goes, Try it comes back, forge_good sounds (%s)" % [_fired()])
	bl._try()
	Arena.chosen = null
	ok(_fired().has(&"forge_try"), "Try it sounds forge_try")
	bl.name_box.text_changed.emit("")
	bl._redraw()
	ok(bl.name_mark.visible and bl.name_mark.tooltip_text == "no name" and bl.try_button.disabled, "no name marks the name box (the form has no row for it)")
	Feedback.fired.clear()
	Builder.placed()
	Builder.placed()
	ok(_fired().count(&"forge_place") == 1, "forge_place is throttled (%s)" % [_fired()])
	bl.free()


# An expanded option sits behind a lock, greyed and unreachable, until Expanded.open(): a release build keeps it shut, a debug build opens it.
func test_expanded_is_greyed_in_release_and_open_in_debug() -> void:
	var s := await _shell()
	var bl: Builder = s.current
	Expanded.debug = false
	bl._make_form()
	var power: Fields.Field = bl.form.fields[&"power"]
	var spin := power.find_children("*", "SpinBox", true, false)[0] as SpinBox
	ok(not Expanded.open(&"skillforge") and power.modulate.a < 1.0 and not spin.editable and spin.focus_mode == Control.FOCUS_NONE, "release: greyed, read-only, out of the focus walk")
	var lock := power.get_parent().find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is Form.Lock)
	ok(lock.size() == 1 and not lock[0].open, "...beside a shut lock")
	var plain: Fields.Field = bl.form.fields[&"name"]
	ok(plain.modulate.a == 1.0 and plain.get_parent().find_children("*", "Control", true, false).all(func(c: Node) -> bool: return not c is Form.Lock), "a plain option is untouched")
	Expanded.debug = true
	bl._make_form()
	power = bl.form.fields[&"power"]
	spin = power.find_children("*", "SpinBox", true, false)[0] as SpinBox
	ok(Expanded.open(&"skillforge") and power.modulate.a == 1.0 and spin.editable, "debug: open")
	Expanded.debug = _debug
	s.free()


# A save with an expanded option off its default is Keyed (R27); one with every option at its default is not.
func test_a_save_with_an_expanded_option_off_default_is_keyed() -> void:
	var s := await _shell()
	var bl: Builder = s.current
	Feedback.fired.clear()
	bl.name_box.text_changed.emit("Keyed Plain")
	bl._save()
	var path: String = Drafts.drafts() + "/probes/" + Catalogue.id_of("Keyed Plain") + ".tres"
	var plain := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	ok(plain != null and not Content.is_keyed(plain) and _fired().has(&"forge_save"), "defaults: saved, not Keyed, forge_save sounds")
	bl.name_box.text_changed.emit("Keyed Off")
	bl.item.power = 2.5
	bl._save()
	var off := ResourceLoader.load(Drafts.drafts() + "/probes/" + Catalogue.id_of("Keyed Off") + ".tres", "", ResourceLoader.CACHE_MODE_IGNORE)
	ok(off != null and Content.is_keyed(off), "power off its default: the saved file is Keyed")
	for f in DirAccess.get_files_at(Drafts.drafts() + "/probes"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Drafts.drafts() + "/probes/" + f))
	s.free()


# LB and RB switch the tabs (UiFeel's tab actions drive the strip); the one top bar and bottom bar follow the tab (its title, its Start from); Select with a
# shoulder button is the section step, not a tab switch.
func test_tabs_switch_with_the_tab_actions() -> void:
	var s := await _shell()
	await tree.process_frame  # (UiFeel moves itself last to hear an input first)
	var bars := func() -> int: return s.column.get_children().filter(func(c: Node) -> bool: return c.name == &"Top" or c.name == &"Bottom").size()
	ok(s.tabs.tab_count == 2 and s.current.kind() == "probe" and bars.call() == 2, "two tabs on one top and one bottom bar")
	var push := func(button: JoyButton) -> void:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = true
		tree.root.push_input(e)
	push.call(JOY_BUTTON_RIGHT_SHOULDER)
	ok(s.tabs.current_tab == 1 and s.current is SkillBuilder and s.pages[0].visible == false and s.current.visible, "RB: the next tab, the other page hidden")
	ok(s.donor.title_label.text == "Skill builder" and s.donor.start.item_count > 10 and s.donor.name_box == s.current.name_box and bars.call() == 2, "...the shared bars show it: its title and its Start from")
	push.call(JOY_BUTTON_LEFT_SHOULDER)
	ok(s.tabs.current_tab == 0 and s.donor.title_label.text == "Probe builder", "LB: back")
	UiFeel.select_down = true
	var held := UiFeel.select_held(_joy(JOY_BUTTON_RIGHT_SHOULDER, true))
	push.call(JOY_BUTTON_RIGHT_SHOULDER)
	UiFeel.select_down = false
	ok(held and s.tabs.current_tab == 0, "Select held: RB is the section step, the tab stays")
	s.free()


# On the mobile scheme the forge's tab strip and bars fit a finger (Chrome: text to chrome_text_pt, buttons to chrome_tap_pt within chrome_share of the
# height, by the device's points); the tab bodies' controls too, hand-built ones as well (text 8 pt and a 44 pt tap; the Preview card: the text only; a SpinBox as tall as a tap);
# on the desktop scheme they are as built.
func test_the_chrome_fits_a_finger_on_the_mobile_scheme() -> void:
	var s := await _shell()
	var controls := tree.root.get_node("Controls")
	var fitter := tree.root.get_node("ScreenFit")
	var back: Button = s.donor.bottom.get_child(0)
	var made: Array = s.current.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_in_group(Chrome.BODY))  # (a body helper's: Form's chips, Fields' pick buttons)
	var body: Button = made.filter(func(b: Button) -> bool: return not Chrome._kept(b))[0]
	var card := Chrome.body(Button.new()) as Button  # (one in the Preview card, which keeps its design taps)
	s.current.preview_card.add_child(card)
	var note := Label.new()  # (hand-built text in the Preview)
	note.text = "Preview"
	s.current.preview_card.add_child(note)
	var swept := Button.new()  # (hand-built, in the form: not through a helper)
	var spin := SpinBox.new()
	s.current.form_scroll.add_child(swept)
	s.current.form_scroll.add_child(spin)
	var plain := Button.new()  # (one a tab builds by hand, not through a helper)
	s.current.add_child(plain)
	var own := [back.custom_minimum_size, back.get_theme_font_size(&"font_size"), body.custom_minimum_size, body.get_theme_font_size(&"font_size"), card.custom_minimum_size, plain.custom_minimum_size, note.get_theme_font_size(&"font_size"), swept.custom_minimum_size, spin.custom_minimum_size]
	var was: StringName = controls.scheme
	fitter.ppp = 1.0  # (a window under the design size is drawn as designed: a design px is a point; 8 pt text is 8 px, a tap is capped by the share)
	controls.scheme = InputScheme.MOBILE
	controls.changed.emit(InputScheme.MOBILE)
	var share := floori(HudTuning.current().chrome_share * 270.0 / 3.0)
	ok(back.get_theme_font_size(&"font_size") >= 8 and back.custom_minimum_size.x >= share and back.custom_minimum_size.y >= share and s.tabs.custom_minimum_size.y >= share,
			"mobile: the bars' text is 8 pt, their buttons and the tab strip as tall as the share allows")
	ok(body.get_theme_font_size(&"font_size") >= 8 and body.custom_minimum_size.y >= 44.0 and body.custom_minimum_size.x >= 44.0, "mobile: a button a body helper made has 8 pt text and a 44 pt tap")
	ok(card.get_theme_font_size(&"font_size") >= 8 and card.custom_minimum_size == own[4] and note.get_theme_font_size(&"font_size") >= 8, "...the Preview card's text is 8 pt, hand-built too, its tap as designed")
	ok(swept.get_theme_font_size(&"font_size") >= 8 and swept.custom_minimum_size.y >= 44.0 and spin.custom_minimum_size.y >= 44.0 and spin.get_theme_constant(&"buttons_width") >= 20, "...a hand-built button in the form has the 44 pt tap, a SpinBox is as tall with arrows as wide")
	ok(plain.custom_minimum_size == own[5], "...a control outside the form and the Preview is left alone")
	ok(s.donor.top.get_parent() == s.head or s.get_viewport_rect().size.x <= s.get_viewport_rect().size.y, "mobile: held wide the top bar shares the tab strip's row (one row of chrome, not two)")
	controls.scheme = InputScheme.DESKTOP
	controls.changed.emit(InputScheme.DESKTOP)
	fitter.ppp = 0.0
	controls.scheme = was
	ok(back.custom_minimum_size == own[0] and back.get_theme_font_size(&"font_size") == own[1] and s.donor.top.get_parent() == s.column, "desktop: put back as built, the top bar in its own row")
	ok(body.custom_minimum_size == own[2] and body.get_theme_font_size(&"font_size") == own[3] and note.get_theme_font_size(&"font_size") == own[6] and swept.custom_minimum_size == own[7] and spin.custom_minimum_size == own[8], "desktop: the body helper's button, the Preview's text and the hand-built controls are put back too")
	s.free()


# The icon editor's tool buttons and the Crucible's Back and recent drafts get the finger tap on the mobile scheme (w-forge-other-taps, ?980).
func test_the_icon_tools_and_the_crucible_fit_a_finger() -> void:
	var controls := tree.root.get_node("Controls")
	var fitter := tree.root.get_node("ScreenFit")
	var icons := IconBuilder.new()
	icons.embedded = true
	tree.root.add_child(icons)
	var solo := IconBuilder.new()  # (a lone editor fits its own top bar)
	tree.root.add_child(solo)
	var c: Crucible = load(Crucible.SCENE).instantiate()
	tree.root.add_child(c)
	await tree.process_frame
	await tree.process_frame
	var pen: Button = icons.canvas.find_children("*", "Button", true, false)[0]
	var was: StringName = controls.scheme
	fitter.ppp = 1.0
	controls.scheme = InputScheme.MOBILE
	var smaller: Theme = solo.theme.duplicate()  # (the theme's text scales with the window: after a first fit it is smaller than the fit found)
	smaller.set_font_size(&"font_size", &"Button", 5)
	solo.theme = smaller
	controls.changed.emit(InputScheme.MOBILE)
	ok(solo.undo_button.get_theme_font_size(&"font_size") >= 8, "mobile: the lone icon editor's top bar text is 8 pt")
	ok(pen.custom_minimum_size.y >= 44.0 and pen.get_theme_font_size(&"font_size") >= 8 and c._back.custom_minimum_size.y >= 44.0, "mobile: the icon editor's tools and the Crucible's Back have the 44 pt tap and 8 pt text")
	controls.scheme = InputScheme.DESKTOP
	controls.changed.emit(InputScheme.DESKTOP)
	fitter.ppp = 0.0
	controls.scheme = was
	ok(pen.custom_minimum_size.y < 44.0 and c._back.custom_minimum_size.y < 44.0, "desktop: put back as built")
	icons.free()
	solo.free()
	c.free()


# A phone held wide puts the tab up's top bar in the tab strip's row (the icon editor's canvas needs the height); held tall, or off the mobile scheme, it has its own row.
func test_the_top_bar_joins_the_tab_strip_on_a_phone_held_wide() -> void:
	var controls := tree.root.get_node("Controls")
	var was: StringName = controls.scheme
	var rows: Array[bool] = []
	for size in [Vector2i(800, 400), Vector2i(400, 800)]:
		var port := SubViewport.new()  # (the shell's own viewport: its shape is what decides, whatever the test window is)
		port.size = size
		tree.root.add_child(port)
		var s: ForgeShell = load(SHELL).instantiate()
		s.back_scene = ""
		s.play_scene = ""
		port.add_child(s)
		await tree.process_frame
		controls.scheme = InputScheme.MOBILE
		controls.changed.emit(InputScheme.MOBILE)
		rows.append(s.donor.top.get_parent() == s.head and s.tabs.get_parent() == s.head)
		controls.scheme = InputScheme.DESKTOP
		controls.changed.emit(InputScheme.DESKTOP)
		rows.append(s.donor.top.get_parent() == s.column)
		port.free()
	controls.scheme = was
	ok(rows == [true, true, false, true], "mobile, wide: tabs and top bar share a row; tall or desktop: the top bar has its own (%s)" % [rows])


func _joy(button: JoyButton, down: bool) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	return e


# A Cue field's Lab button leaves for the Sound Lab (saved first, hosted over the forge); closing it returns to the tab and field it left.
func test_a_cue_jump_returns_to_its_field() -> void:
	var s := await _shell()
	var bl: Builder = s.current
	var go: Button
	for b: Button in bl.form.fields[&"sound"].get_parent().find_children("*", "Button", true, false):
		if b.text == "Lab":
			go = b
	ok(go != null and bl.form.fields[&"icon"].get_parent().find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text != "Icon") == not s.tools().has(&"icon"),
			"a Cue field has a Lab button; an icon field has an Icon one only when the icon tab exists")
	go.pressed.emit()
	ok(s.lab is SoundLab and not s.column.visible, "the Sound Lab is up over the forge")
	s.tabs.current_tab = 1
	s.close_lab()
	await tree.process_frame
	await tree.process_frame
	var held := tree.root.gui_get_focus_owner()
	ok(s.lab == null and s.column.visible and s.tabs.current_tab == 0 and s.current == bl and held != null and bl.form.fields[&"sound"].is_ancestor_of(held), "closed: the same tab, the focus on the same field (%s)" % held)
	s.free()


# The Crucible lists the last five drafts of any forge, newest first, and a saved draft resumed takes the autosave's place.
func test_the_crucible_lists_the_last_five_drafts() -> void:
	var made: Array[String] = []
	for i in 6:
		var sk := Skill.new()
		sk.name = "Recent %d" % i
		made.append(Builder.write(sk, Drafts.drafts() + "/skills", "recent_probe_%d" % i))
	OS.delay_msec(1100)  # (a file's time is in whole seconds)
	var auto := Skill.new()
	auto.name = "Recent Auto"
	Drafts.save("skill", auto, ForgeLog.new())
	var c: Crucible = load(Crucible.SCENE).instantiate()
	c.travels = false
	tree.root.add_child(c)
	var rows := Crucible.recent_drafts()
	ok(rows.size() == 5 and rows[0].auto and rows[0].kind == "skill" and rows[0].forge == &"skillforge", "five drafts, the autosave first (%d)" % rows.size())
	ok(c.recent.get_child_count() == 5 and (c.recent.get_child(0) as Button).text == "Recent Auto · Skillforge", "a button each, by name and forge (%s)" % (c.recent.get_child(0) as Button).text)
	var saved: Dictionary = rows.filter(func(e: Dictionary) -> bool: return not e.auto)[0]
	(c.recent.get_child(0) as Button).pressed.emit()
	ok(c.went == "res://Scenes/Forges/skillforge.tscn", "pressing one opens its forge (%s)" % c.went)
	c.resume(saved)
	var now := Drafts.load_item("skill") as Skill
	ok(now != null and now.name == (ResourceLoader.load(saved.path, "", ResourceLoader.CACHE_MODE_IGNORE) as Skill).name and FileAccess.file_exists(Drafts.dir() + "/skill.prev.tres"), "a saved draft takes the autosave's place, the old one kept as .prev (%s)" % [now.name if now else null])
	c.free()
	for p in made:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
