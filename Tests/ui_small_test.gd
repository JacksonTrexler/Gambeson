extends Test

# Small UI things: Settings kept between runs (Prefs), floating numbers hurried with the walks, the Guide
# naming the Hurry key as bound, high contrast's heavier faction trim, a mark on a modified skill's slot.


func test_prefs() -> void:
	ok(Prefs.SAVE != "user://settings.cfg", "the suite keeps its own settings file")
	var h := await hud(v(1))
	var picker: OptionButton = h.find_child("AllyGlow", true, false)
	ok(h.ally_glow == HUD.ALLY_GLOW and not h.high_contrast, "nothing saved: the defaults")
	picker.select(2)
	picker.item_selected.emit(2)
	h.settings.get_node("%HighContrast").toggled.emit(true)
	ok(Prefs.get_pref("ally_glow", "") == "Sky" and Prefs.get_pref("high_contrast", false), "a change is saved")
	h.free()
	h = await hud(v(1))
	picker = h.find_child("AllyGlow", true, false)
	ok(h.ally_glow == HUD.ALLY_GLOWS["Sky"] and picker.selected == 2 and h.high_contrast and h.settings.get_node("%HighContrast").button_pressed,
			"and back on the next run")
	h.free()


# Settings' tabs and "Reset tab": a tab's controls go back to a new player's values (and are saved so), the other tabs are left alone.
func test_settings_reset() -> void:
	var h := await hud(v(1))
	var tabs := h.settings.get_node("%Tabs") as TabContainer
	ok(tabs.get_tab_count() >= 4 and tabs.get_node("Camera").is_ancestor_of(h.settings.get_node("%PanSens")) and tabs.get_node("Display").is_ancestor_of(h.settings.get_node("%HighContrast")), "controls sit on their tabs")
	var feel := CameraTuning.current()
	h.settings.get_node("%PanSens").value = 3.0
	h.settings.get_node("%HighContrast").button_pressed = true
	h.settings.get_node("%Hard").button_pressed = true
	ok(Prefs.get_pref("pan_sens", -1) == 3 and h.high_contrast, "changes take and are saved")
	tabs.current_tab = tabs.get_node("Camera").get_index()
	ok(h.settings.reset_settings() == &"Camera" and h.settings.get_node("%PanSens").value == feel.pan_default and Prefs.get_pref("pan_sens", -1) == feel.pan_default, "Reset tab: the Camera tab's slider is back, and saved so")
	ok(h.high_contrast and Unit.hard, "the other tabs are left as they were")
	h.settings.reset_settings(&"Display")
	h.settings.reset_settings(&"Gameplay")
	ok(not h.high_contrast and not Unit.hard, "a named tab resets too")
	var none := tabs.get_node("Stats").get_index()
	tabs.current_tab = none
	h.settings._show_reset()
	ok(not h.settings.get_node("%SettingsReset").visible, "Stats has nothing to reset: no button")
	h.free()


# The Entry screen's Options is the one Settings panel the HUD's cog opens (one scene): its Pan slider applies live and is kept for the next screen.
func test_entry_options() -> void:
	var e: Control = load("res://Scenes/entry.tscn").instantiate()
	e.next_scene = ""
	tree.root.add_child(e)
	var h := await hud(v(1))
	ok(e.settings.scene_file_path == h.settings.scene_file_path and not e.settings.visible, "Entry's Settings is the HUD's scene, shut at first")
	e.get_node("%Options").pressed.emit()
	ok(e.settings.visible, "Options opens it")
	var tabs := e.settings.get_node("%Tabs") as TabContainer
	ok(tabs.get_node("Camera").is_ancestor_of(e.settings.get_node("%PanSens")), "the Camera tab holds Pan")
	e.settings.get_node("%PanSens").value = 31.0
	ok(BattleCamera.pan_slider == 31 and Prefs.get_pref("pan_sens", -1) == 31, "Pan applies live and is saved")
	e.free()
	var e2: Control = load("res://Scenes/entry.tscn").instantiate()
	e2.next_scene = ""
	tree.root.add_child(e2)
	ok(e2.settings.get_node("%PanSens").value == 31.0 and e2.settings.get_node("%PanValue").text == "31", "the next screen shows it")
	e2.settings.reset_settings(&"Camera")
	ok(BattleCamera.pan_slider == CameraTuning.current().pan_default, "Reset tab puts it back")
	e2.free()
	h.free()


func test_floats_hurry() -> void:
	var h := await hud(v(1))
	var ref := Node2D.new()  # a rise at plain speed, to compare with
	tree.root.add_child(ref)
	ref.create_tween().tween_property(ref, "position:y", -10.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	h.overlay.float_text(v(1), "-3", Color.RED)
	var label: Label = h.overlay.top.get_child(h.overlay.top.get_child_count() - 1)
	var y0 := label.position.y
	Input.action_press(&"hurry")  # the HUD hurries what's under way every frame while it's held
	ok(h.overlay._floats.size() >= 1, "the floater is tracked")
	for i in 6:
		await tree.process_frame
	var rose := y0 - label.position.y
	ok(rose > 0.0 and rose > 1.8 * -ref.position.y, "hurried, it rises faster than a plain one (%.2f vs %.2f)" % [rose, -ref.position.y])
	Input.action_release(&"hurry")
	ref.free()
	h.free()


# Floating text over units in a tight column: a burst stacks a line each, its climb bounded by the unit above's bars and own floats, and
# what doesn't fit goes to a column beside. Rects are the text's (FLOAT_LINE tall) at the start of the climb and at its end.
func test_floats_keep_clear() -> void:
	stage(lancin, {v(1): Vector2i(2, 3), v(3): Vector2i(2, 4)})  # v(1) directly above v(3)
	var h := await hud(v(1))
	var o: Overlay = h.overlay
	var rects := func(u: Unit, texts: Array) -> Array:
		var first: int = o.top.get_child_count()
		for t: String in texts:
			o.float_text(u, t, Color.RED)
		var out := []
		for i in range(first, o.top.get_child_count()):
			var l: Label = o.top.get_child(i)
			var w := ThemeDB.fallback_font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.SIZE_TITLE).x
			var r := Rect2(l.position.x + (l.size.x - w) / 2.0, l.position.y, w, Overlay.FLOAT_LINE)
			var up := float(l.get_meta(&"rise"))
			out.append([r, Rect2(r.position - Vector2(0, up), r.size), float(l.get_meta(&"wait"))])  # (what waits shows later, apart)
		return out
	var low: Array = rects.call(v(3), ["-7", "-8", "-9", "-10", "-11", "-12"])
	var high: Array = rects.call(v(1), ["Hit!", "-3"])
	var bars := Rect2(v(1).position + v(1).trim.position, v(1).trim.size)
	ok(v(1).trim.visible, "the unit above shows its bars")
	var clear := true
	var apart := true
	var all := low + high
	for i in all.size():
		for ph in 2:
			if ph == 0 or all[i] in low:
				var span: Rect2 = all[i][0].merge(all[i][1])
				if all[i] in low and span.intersects(bars):
					clear = false
			for j in range(i + 1, all.size()):
				if all[i][2] == all[j][2] and all[i][ph].intersects(all[j][ph]):
					apart = false

	ok(clear, "a burst over the unit below never climbs over the bars above it")
	ok(apart, "no two floats showing together overlap, over one unit or across two")
	ok(low.any(func(r: Array) -> bool: return r[2] > 0.0) and high.all(func(r: Array) -> bool: return r[2] == 0.0), "the burst's overflow waits its turn")
	ok(low.any(func(r: Array) -> bool: return r[0].position.x + r[0].size.x / 2.0 > v(3).position.x + 8.0), "what does not fit a line goes to a column beside")
	h.free()


func test_near_miss_scale() -> void:
	var r0 := b.skill_range(v(1), hex, v(2))
	v(2).afflict(effect("size", 4.0), 9)
	ok(is_equal_approx(b.skill_range(v(1), hex, v(2)) - r0, Overlay.TARGET_SIZE * 4.0), "the target's circle: the size it adds to the range")
	v(1).afflict(effect("size", 4.0), 9)
	ok(is_equal_approx(b.skill_range(v(1), hex, v(2)) - r0, (Overlay.TARGET_SIZE + Overlay.CASTER_SIZE) * 4.0), "and the caster's")


func test_guide_key() -> void:
	ok("Hold F " in Guide.text(&"play"), "the Hurry key as bound (F)")
	KeyBinds.bind(&"hurry", KEY_G)
	ok("Hold G " in Guide.text(&"play") and not "Hold F " in Guide.text(&"play"), "rebound, the Guide follows")
	KeyBinds.bind(&"hurry", KEY_F)
	var play := Guide.text(&"play")
	ok("%s invites one" % KeyBinds.key_of(&"party") in play and "%s ends the turn" % KeyBinds.key_of(&"end_turn") in play and not "{" in play,
			"P, H, Space and Tab read as bound, no placeholder left")
	KeyBinds.bind(&"end_turn", KEY_J)
	ok("J ends the turn" in Guide.text(&"play"), "rebound")
	KeyBinds.bind(&"end_turn", KEY_SPACE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KeyBinds.SAVE))


func test_heavy_trim() -> void:
	var u := v(1)
	var box := u.trim.get_theme_stylebox("panel") as StyleBoxFlat
	ok(box.border_width_left == 1, "plain trim is one pixel")
	u.set_glow(-1, true)
	ok(box.border_width_left == 2 and u.trim.size.x == Unit.BAR_WIDTH + 4.0, "high contrast: two, standing out the further")
	u.set_glow(-1, false)
	ok(box.border_width_left == 1 and u.trim.size.x == Unit.BAR_WIDTH + 2.0, "and back")


func test_modded_mark() -> void:
	var slot_ui := SkillSlot.new()
	tree.root.add_child(slot_ui)
	slot_ui.set_state(0, load("res://Skills/strike.tres"), 1, false, false, true, true, false, 2, "")
	ok(not slot_ui.modded, "no modifier: no mark")
	slot_ui.set_state(0, load("res://Skills/strike.tres"), 1, false, false, true, true, false, 2, "F")
	ok(slot_ui.modded, "a worn emblem's modifier marks the slot")
	slot_ui.free()


# A name cut off even at the smallest size reads a page of whole words at a time (MarqueeLabel): no frame is cut on the left. One that fits is drawn as ever.
func test_marquee_names() -> void:
	var f := ThemeDB.fallback_font
	var ps := MarqueeLabel.pages(f, 6, "Working Knowledge of Things", f.get_string_size("Working Knowledge", HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x + 1.0)
	ok(ps.size() == 2 and ps[0] == "Working Knowledge" and ps[1] == "of Things", "pages are runs of whole words that fit")
	ok(" ".join(ps) == "Working Knowledge of Things" and MarqueeLabel.pages(f, 6, "Short", 100.0).size() == 1, "nothing is lost, and a short name is one page")
	ok(MarqueeLabel.page_at(3, 0.5, 2.0, 1.0) == 0 and MarqueeLabel.page_at(3, 2.5, 2.0, 1.0) == 1 and MarqueeLabel.page_at(3, 3.5, 2.0, 1.0) == 2 and MarqueeLabel.page_at(3, 4.5, 2.0, 1.0) == 0, "the first waits longest, then each in turn, then round again")
	var slot_ui := SkillSlot.new()
	slot_ui.size = Vector2(40, 13)
	tree.root.add_child(slot_ui)
	var long_name: Skill = load("res://Skills/strike.tres").duplicate()
	long_name.name = "A Name Far Too Long For This Slot"
	slot_ui.set_state(0, long_name, 1, false, false, true, true, false, 2, "")
	await tree.process_frame
	await tree.process_frame
	ok(slot_ui._marquee.visible and slot_ui._marquee.text == long_name.name and slot_ui._marquee.overflowing() and slot_ui._marquee.is_processing(), "a name cut off even shrunk scrolls")
	slot_ui.size = Vector2(300, 13)
	await tree.process_frame
	await tree.process_frame
	ok(not slot_ui._marquee.visible and not slot_ui._marquee.is_processing(), "room enough: no marquee, and nothing runs")
	slot_ui.free()


# The left card's pane (VScroll rows) shows whole rows: as tall as the rows that fit from the first one showing, which the wheel moves a row
# at a time and which never leaves the last row out of reach; the HUD's card pane is one, and its kind sits under the head, a row of its own.
func test_rows_pane() -> void:
	var pane := VScroll.new()
	pane._edges = [Vector2(0, 10), Vector2(10, 20), Vector2(20, 50), Vector2(50, 60)]
	ok(pane._window(60.0, 70.0) == 60.0 and pane._top == 0, "room for all: the content's height, nothing to scroll")
	ok(pane._window(60.0, 35.0) == 20.0, "rows 0 and 1 (20 px): the third would be cut")
	pane._top = 1
	ok(pane._window(60.0, 35.0) == 10.0, "from the second row: 10 px, the third (30 px) still does not fit")
	pane._top = 9
	ok(pane._window(60.0, 35.0) == 10.0 and pane._top == 3, "too far down: the first row from which the last still fits (the fourth)")
	pane.free()
	var h := await hud(v(1))
	var scroll: VScroll = h.find_child("CardScroll", true, false)
	ok(scroll.rows and scroll.beside, "the unit card's pane scrolls whole rows")
	ok(h.card.sub.get_parent() == h.card and h.card.get_child(1) == h.card.sub_marquee, "the kind has the card's width, under the head")
	h.free()


# What each strategy the picker offers means is written under its button, not left to a hover (Blitz, Haunt and Quash say little to choose by).
func test_strategy_picker_says_what() -> void:
	var order: Skill = load("res://Skills/order.tres")
	v(1).learned.append(slot(order, 1))
	v(1).sync_bar()
	var h := await hud(v(1))
	var panel: PanelContainer = h._pick_strategies(v(1), order)
	var options: Array = h.battle.strategies_of(v(1), order)
	var texts: Array = panel.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	ok(not options.is_empty() and options.all(func(o: Strategy) -> bool: return o.text in texts), "every option's text is on screen (%d options)" % options.size())
	h.free()


# A primed status (a Chant's) is a chip with its tags on its own side's card, not a two-letter status icon.
func test_primed_chip() -> void:
	var h := await hud(v(1))
	v(1).prime([&"warlock"] as Array[StringName], 1)
	var info: Dictionary = h._info(v(1))
	var texts: Array = info.chips.map(func(c: Array) -> String: return c[0])
	ok(texts.any(func(t: String) -> bool: return t.begins_with("Primed") and t.ends_with("Warlock")), "a chip names what it is primed for (%s)" % [texts])
	ok(info.effects.is_empty() or not info.effects.any(func(e: Array) -> bool: return "Primed" in e[2]), "and it is not also an icon")
	h.free()


# A long stash scrolls inside the character sheet: the sheet is never taller than the screen (it ran off the top and bottom with its Close out of reach).
func test_sheet_fits_the_screen() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	var heart: Item = load("res://Items/heart.tres")
	var saved := Game.stash.duplicate()
	Game.stash.clear()
	for i in 40:
		Game.stash.append(heart)
	h.select(v(1))
	h.toggle_sheet()
	await tree.process_frame
	var screen_h: float = h.sheet.get_viewport_rect().size.y
	var scroll: ScrollContainer = h.sheet.find_child("StashScroll", true, false)
	ok(scroll != null and h.sheet.size.y <= screen_h and scroll.size.y >= 60.0, "40 stashed items: the sheet is %d high in a %d screen, its stash %d" % [h.sheet.size.y, screen_h, scroll.size.y if scroll else 0])
	Game.stash.assign(saved)
	h.free()


# The card pane's fade and chevron are top level, so they drew over an open window; a window's scrim hides them.
func test_scroll_hints_keep_off_windows() -> void:
	var h := await hud(v(1))
	var scroll: VScroll = h.find_child("CardScroll", true, false)
	ok(not scroll._under_a_window(), "no window: the hints may show")
	h.toggle_help()
	await tree.process_frame
	ok(scroll._under_a_window(), "a window is up: they keep off it")
	h.free()
