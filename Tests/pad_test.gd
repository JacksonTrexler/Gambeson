extends Test

# The board from a pad: a tile cursor on the mouse's own hover and click code, so the same orders follow; the buttons of
# the input map (LB/RB units, triggers slots, Start end turn); a held direction's repeat and the glyphs a hint shows.


# A face button pressed through the engine's own route (_input everywhere, then the GUI, then _unhandled_input if none handled it); press() calls both by hand.
func push(h: HUD, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	h.get_viewport().push_input(e)


func pushkey(h: HUD, k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = true
	h.get_viewport().push_input(e)


func press(h: HUD, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	h.get_node(^"PadWatch")._input(e)  # (a child hears it first, as in the tree)
	h._input(e)
	h._unhandled_input(e)


# A trigger (a joypad axis) to `value`, as the engine delivers it.
func pull(h: HUD, axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	h.get_viewport().push_input(e)


func release(h: HUD, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = false
	h.get_viewport().push_input(e)


# One step of the d-pad (a release between, so each is a fresh press).
func nudge(h: HUD, dir: Vector2) -> void:
	h.pads.move(Vector2.ZERO, 0.0)
	h.pads.move(dir, 0.0)


func test_pad_orders_match_mouse() -> void:
	var foe := Vector2i(6, 3)
	var cast := func(pad: bool) -> Array:
		stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(4, 3), v(3): foe})
		v(1).charisma = 14  # orders reach two tiles
		v(3).hp = 10
		var h := await hud(v(1))
		if pad:
			press(h, JOY_BUTTON_DPAD_RIGHT)  # the first press shows the cursor, on the selected unit
			ok(h.pads.cell == v(1).cell and h.hover == v(1).cell, "the pad's first press puts the cursor on the selected unit and hovers it")
			nudge(h, Vector2.RIGHT)
			ok(h.pads.cell == Vector2i(4, 3) and h.hover == h.pads.cell, "the d-pad steps it a tile, the hover with it")
			press(h, JOY_BUTTON_A)  # A on an ally: select it, as a click does
			ok(h.selected == v(2) and h.pads.cell == v(2).cell, "A on an ally selects it, the cursor with it")
			nudge(h, Vector2.RIGHT)
			nudge(h, Vector2.RIGHT)
			ok(h.pads.cell == foe, "two more steps reach the foe")
			press(h, JOY_BUTTON_A)  # A on a foe: walk into reach and strike, as a click does
		else:
			h.select(v(2))
			h.click(foe)
		var out := [v(3).hp, v(2).cell, v(2) in h.command.ordered, h.selected]
		Pad.active = false  # (the buttons above made a pad the last input: a static the other tests' hints read)
		h.free()
		return out
	var by_mouse: Array = await cast.call(false)
	var by_pad: Array = await cast.call(true)
	ok(by_mouse[0] < 10 and by_mouse[2], "the click path struck the foe (%s)" % [by_mouse])
	ok(by_pad == by_mouse, "the pad's sequence issues the same order as the mouse (%s vs %s)" % [by_pad, by_mouse])


func test_pad_buttons() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(4, 3), v(3): Vector2i(8, 3)})
	var h := await hud(v(1))
	press(h, JOY_BUTTON_RIGHT_SHOULDER)
	ok(h.selected == v(2), "RB selects the next unit that can act")
	press(h, JOY_BUTTON_LEFT_SHOULDER)
	ok(h.selected == v(1), "LB the one before")
	var first := h.slot
	pull(h, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	ok(h.slot == first, "a trigger pulled steps nothing yet")
	pull(h, JOY_AXIS_TRIGGER_RIGHT, 0.0)  # (a tap steps the bar on its release)
	ok(h.slot != first or h.selected.hotbar.filter(func(s: Skill) -> bool: return s != null and not s.passive).size() < 2, "RT selects the next skill slot")
	press(h, JOY_BUTTON_Y)
	ok(h.spellbook.visible, "Y opens the spellbook")
	press(h, JOY_BUTTON_B)
	ok(not h.spellbook.visible, "B backs out of it")
	h._refresh()
	ok(h.end_button.tooltip_text.ends_with("(Start)"), "the End turn button names the pad's button once a pad was used (%s)" % h.end_button.tooltip_text)
	ok(h.book_button.tooltip_text == "Spellbook  (Y)" and h.auto_button.tooltip_text.contains("hold LT+B"), "button labels follow the pad: Spellbook (Y), Auto battle on the order layer (%s | %s)" % [h.book_button.tooltip_text, h.auto_button.tooltip_text])
	press(h, JOY_BUTTON_START)
	ok(not h.my_turn(), "Start ends the turn")
	Pad.active = false
	h.free()


func test_repeat_and_glyphs() -> void:
	ok(Pad.step_of(Vector2(0.1, 0.0)) == Vector2i.ZERO and Pad.step_of(Vector2(0.9, 0.1)) == Vector2i.RIGHT and Pad.step_of(Vector2(0.7, -0.7)) == Vector2i(1, -1),
			"a stick steps nowhere in its deadzone, along an axis near one, diagonally between")
	var r := Pad.Repeat.new()
	var held := Vector2i.RIGHT
	ok(r.tick(held, 0.0) == held and r.tick(held, 0.1) == Vector2i.ZERO, "a held direction steps at once, then waits")
	ok(r.tick(held, Pad.WAIT - 0.11) == Vector2i.ZERO and r.tick(held, 0.02) == held, "it repeats once the first wait is up")
	ok(r.tick(held, 0.5 / Pad.rate) == Vector2i.ZERO and r.tick(held, 0.6 / Pad.rate) == held, "then at the rate")
	ok(r.tick(Vector2i.ZERO, 0.0) == Vector2i.ZERO and r.tick(held, 0.0) == held, "let go, the next press steps at once")
	Pad.active = true
	ok(Pad.key(&"end_turn") == "Start" and Pad.hint("End turn", &"end_turn") == "End turn  (Start)", "a pad's hint names its button")
	Pad.active = false
	ok(Pad.key(&"end_turn") == KeyBinds.key_of(&"end_turn") and Pad.hint("End turn", &"end_turn") == "End turn  (Space)", "a key's names its key")


# Settings > Controls: the stick deadzone reaches the input map and a held direction's rate, both kept in Prefs.
func test_pad_knobs() -> void:
	stage(lancin, {v(1): Vector2i(3, 3)})
	var h := await hud(v(1))
	h.settings.dead_slider.value = 35
	ok(Pad.dead == 35 and is_equal_approx(InputMap.action_get_deadzone(&"cursor_up"), 0.35) and is_equal_approx(InputMap.action_get_deadzone(&"camera_left"), 0.35) and Prefs.get_pref("pad_dead", -1) == 35,
			"the deadzone slider sets every stick action's, and is saved")
	ok(Pad.step_of(Vector2(0.3, 0.0)) == Vector2i.ZERO and Pad.step_of(Vector2(0.5, 0.0)) == Vector2i.RIGHT, "and a tilt under it steps nowhere")
	h.settings.rate_slider.value = 4
	var r := Pad.Repeat.new()
	r.tick(Vector2i.RIGHT, 0.0)
	r.tick(Vector2i.RIGHT, Pad.WAIT)
	ok(Pad.rate == 4 and r.tick(Vector2i.RIGHT, 0.2) == Vector2i.ZERO and r.tick(Vector2i.RIGHT, 0.1) == Vector2i.RIGHT, "the cursor speed slider sets the repeat: 4 a second is a quarter-second between steps")
	h.settings.dead_slider.value = Pad.DEAD
	h.settings.rate_slider.value = Pad.RATE
	h.free()


func _back() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = &"ui_cancel"
	e.pressed = true
	return e


func _entry() -> Control:
	var e: Control = load("res://Scenes/entry.tscn").instantiate()
	e.next_scene = ""
	tree.root.add_child(e)
	return e


# ui_cancel (Esc, a pad's B) backs out of a screen, as the Escape key did: Settings over the start screen, the Party screen over it, and the HUD's windows.
func test_back_out_of_screens() -> void:
	var e := _entry()
	e.settings.show()
	e._unhandled_input(_back())
	ok(not e.settings.visible, "ui_cancel closes Settings over the start screen")
	Game.reset()
	Game.roster.assign([{faction = e.default_side.resource_path, role = e.default_role.resource_path, name = "Shrike", level = 1, outfit = {}}])
	var p: PartyPanel = e.open_party()
	ok(e.has_node(^"PartyPanel"), "the Party screen is up")
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_B
	b.pressed = true
	p._unhandled_input(b)
	ok(not is_instance_valid(p) or p.is_queued_for_deletion(), "a pad's B closes it")
	Game.reset()
	e.free()
	stage(lancin, {v(1): Vector2i(3, 3)})
	var h := await hud(v(1))
	h.toggle_help()
	ok(h.help.visible and h._window() == h.help, "Help is the window a pad's focus goes into")
	h._unhandled_input(_back())
	ok(not h.help.visible, "ui_cancel closes Help")
	h.free()


# A pad gets a first focus in each screen: the form's Play on the start screen, Done in the Party screen, the tabs in Settings, Close in a window.
func test_first_focus() -> void:
	var e := _entry()
	ok(Pad.first_focus(e.get_node("Scroll")) == e.play, "the start screen's first focus is Play")
	e.settings.show()
	ok(Pad.first_focus(e.settings) == e.settings.get_node("%Tabs").get_tab_bar(), "Settings' is its tabs (not Reset)")
	e.free()


# The order layer: a trigger pulled and a face button gives Hold, Invite, Hurry or Auto battle (Pad.LAYER), which have no button of their own; the
# face button alone is what it was (A confirms), a trigger tapped alone steps the bar, and the glyph names the pair.
func test_order_layer() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(4, 3), v(3): Vector2i(8, 3)})
	v(1).learned.append(slot(load("res://Skills/energy_transfer.tres"), 1))  # (two actives: the bar has somewhere to step)
	v(1).sync_bar()
	var h := await hud(v(1))
	h.select(v(2))
	push(h, JOY_BUTTON_X)  # (a pad is the last input now)
	ok(h.skills.visible, "X alone is the skills screen")
	push(h, JOY_BUTTON_B)
	ok(not h.skills.visible and Pad.glyph(&"hold") == "LT+X" and Pad.glyph(&"party") == "LT+Y" and Pad.glyph(&"hurry") == "LT+A" and Pad.key(&"auto_battle") == "LT+B", "the layer's glyphs name the trigger and the button")
	pull(h, JOY_AXIS_TRIGGER_LEFT, 1.0)
	ok(Pad.modifier, "a trigger pulled is the modifier")
	push(h, JOY_BUTTON_Y)
	ok(v(2) in h.command.party and not h.spellbook.visible, "trigger + Y invites the selected ally, and opens nothing")
	push(h, JOY_BUTTON_X)
	ok(v(2).directive.get("strategy") == Strategy.find(&"hold") and not h.skills.visible, "trigger + X holds it, and opens nothing")
	push(h, JOY_BUTTON_A)
	ok(Pad.layer_held(&"hurry") and h.speed() == HUD.HURRY, "trigger + A held is Hurry")
	release(h, JOY_BUTTON_A)
	ok(not Pad.layer_held(&"hurry") and h.speed() == 1.0, "and let go, it ends")
	push(h, JOY_BUTTON_BACK)  # (no Mindpalace here: refused, but it is the layer's undo and not the log)
	release(h, JOY_BUTTON_BACK)
	ok(Pad.glyph(&"undo") == "LT+Select" and not h.log_panel.visible, "trigger + Select is Undo, and opens no log")
	push(h, JOY_BUTTON_B)
	ok(h._auto_held >= 0.0, "trigger + B held starts Auto battle's hold")
	release(h, JOY_BUTTON_B)
	ok(h._auto_held < 0.0, "let go, it is dropped")
	h.select(v(1))
	var at := h.slot
	pull(h, JOY_AXIS_TRIGGER_LEFT, 0.0)
	ok(not Pad.modifier and h.slot == at, "the trigger let go after an order steps no slot")
	pull(h, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	pull(h, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	ok(h.slot != at, "a trigger tapped alone steps it, on its release (%d)" % h.slot)
	push(h, JOY_BUTTON_X)
	ok(h.skills.visible, "and X alone is X again")
	push(h, JOY_BUTTON_B)
	Pad.active = false
	h.free()


# Help's in-page links from a pad: RB and LB step through a page's links (marked, the page scrolls to it), A follows the marked one, the d-pad lets go;
# the board's unit stepping stays out of it while Help is up.
func test_help_links() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(4, 3), v(3): Vector2i(8, 3)})
	var h := await hud(v(1))
	h.open_guide(Guide.INDEX)
	var text := Guide.text(Guide.INDEX)
	var links := Guide.links(text)
	ok(links.size() >= 3 and links[0].meta.begins_with("page:") and Guide.marked(text, 1, Color.RED).contains("[bgcolor=") and Guide.marked(text, -1, Color.RED) == text, "the contents page's links are found (%d), one markable" % links.size())
	var at := h.selected
	push(h, JOY_BUTTON_RIGHT_SHOULDER)
	ok(h._link == 0 and h.selected == at and h.get_node(^"%Guide").text.contains("[bgcolor="), "RB marks the first link, and steps no unit")
	push(h, JOY_BUTTON_RIGHT_SHOULDER)
	push(h, JOY_BUTTON_LEFT_SHOULDER)
	ok(h._link == 0, "RB then LB: back to the first")
	push(h, JOY_BUTTON_DPAD_DOWN)
	ok(h._link == -1 and h.get_node(^"%Guide").text == text, "the d-pad lets go of it (%d, %s)" % [h._link, h.get_node(^"%Guide").text.length() - text.length()])
	push(h, JOY_BUTTON_LEFT_SHOULDER)
	ok(h._link == links.size() - 1, "LB from none marks the last")
	push(h, JOY_BUTTON_RIGHT_SHOULDER)
	ok(h._link == 0, "and wraps")
	push(h, JOY_BUTTON_RIGHT_SHOULDER)
	push(h, JOY_BUTTON_A)
	ok(h.guide_page == StringName(links[1].meta.trim_prefix("page:")) and h._link == -1 and h.help.visible, "A follows the second: its page opens (%s)" % h.guide_page)
	Pad.active = false
	h.show_guide(Guide.INDEX)
	ok(h._link == -1 and h.get_node(^"%HelpHint").visible and "- / =" in h.get_node(^"%HelpHint").text and "Enter" in h.get_node(^"%HelpHint").text, "the footer names the keys: %s" % h.get_node(^"%HelpHint").text)
	pushkey(h, KEY_EQUAL)
	ok(h._link == 0, "= marks the first link from the keyboard")
	pushkey(h, KEY_EQUAL)
	pushkey(h, KEY_MINUS)
	ok(h._link == 0, "= then -: back to the first")
	pushkey(h, KEY_ENTER)
	ok(h.guide_page == StringName(links[0].meta.trim_prefix("page:")) and h._link == -1, "Enter follows the marked link (%s)" % h.guide_page)
	h.show_guide(Guide.INDEX)
	pushkey(h, KEY_TAB)
	ok(h._link == -1, "Tab is still the focus's: it marks no link")
	h.free()


# The spellbook from a pad: LB and RB pick a slot of the Skills bar (rimmed), A puts the skill shown in that slot, B lets go of the slot first.
func test_spellbook_slot() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(3): Vector2i(8, 3)})
	var transfer: Skill = load("res://Skills/energy_transfer.tres")
	v(1).learned.append(slot(transfer, 1))
	v(1).sync_bar()
	v(1).bar_clear(v(1).hotbar.find(transfer))
	var h := await hud(v(1))
	h.select(v(1))
	h.toggle_spellbook()
	h.spellbook.pick(transfer)
	var free := v(1).hotbar.find(null)
	ok(free >= 0 and transfer not in v(1).hotbar, "a free slot, and the skill off the bar (%d)" % free)
	for i in free + 1:
		push(h, JOY_BUTTON_RIGHT_SHOULDER)
	ok(h._put == free and h.bar.get_child(free).marked and h.bar.get_children().filter(func(s: SkillSlot) -> bool: return s.marked).size() == 1 and h.selected == v(1), "RB steps the pick along the bar, one slot rimmed")
	push(h, JOY_BUTTON_B)
	ok(h._put == -1 and h.spellbook.visible and not h.bar.get_child(free).marked, "B lets the slot go, the book stays")
	for i in free + 1:
		push(h, JOY_BUTTON_RIGHT_SHOULDER)
	push(h, JOY_BUTTON_A)
	ok(v(1).hotbar[free] == transfer and h._put == -1, "A puts it in the picked slot (%s)" % [v(1).hotbar.map(func(s): return s.name if s else "-")])
	Pad.active = false
	h.free()


# Pad rebinds (Settings > Controls, KeyBinds): the next button pressed takes an action, the order layer's face buttons and its trigger are rebindable
# too, all saved in Prefs and loaded back; reset puts the project's buttons back.
func test_pad_rebind() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(4, 3), v(3): Vector2i(8, 3)})
	var h := await hud(v(1))
	h.select(v(2))
	var keys := KeyBinds.new()
	tree.root.add_child(keys)
	var btn := func(i: JoyButton) -> InputEventJoypadButton:
		var e := InputEventJoypadButton.new()
		e.button_index = i
		e.pressed = true
		return e
	ok(Pad.glyph(&"end_turn") == "Start", "Start ends the turn to begin with")
	keys.listen_pad(&"end_turn")
	keys._input(btn.call(JOY_BUTTON_MISC1))
	var end_ev: InputEventJoypadButton = btn.call(JOY_BUTTON_MISC1)
	ok(Pad.glyph(&"end_turn") == "Misc1" or Pad.glyph(&"end_turn") == "button 15", "the next button pressed takes it (%s)" % Pad.glyph(&"end_turn"))
	ok(InputMap.event_is_action(end_ev, &"end_turn") and not InputMap.event_is_action(btn.call(JOY_BUTTON_START), &"end_turn"), "the action fires on the new button, not the old")
	ok(Prefs.get_pref("pad_binds", {}).get("end_turn") == "b:15" and not keys.waiting.visible, "saved in Prefs")
	Pad.bind(&"hold", btn.call(JOY_BUTTON_LEFT_SHOULDER))  # (the layer's Hold moves to LB; LB alone is still the previous unit)
	Pad.bind_modifier(JOY_AXIS_TRIGGER_RIGHT)
	ok(Pad.glyph(&"hold") == "RT+LB" and Pad.mods == [JOY_AXIS_TRIGGER_RIGHT], "the layer's button and its trigger rebind: %s" % Pad.glyph(&"hold"))
	pull(h, JOY_AXIS_TRIGGER_LEFT, 1.0)
	push(h, JOY_BUTTON_LEFT_SHOULDER)
	ok(not Pad.modifier and not (v(2).directive.get("strategy") == Strategy.find(&"hold")), "the old trigger no longer raises the layer")
	pull(h, JOY_AXIS_TRIGGER_LEFT, 0.0)
	h.select(v(2))  # (LB alone stepped to the previous unit)
	pull(h, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	push(h, JOY_BUTTON_LEFT_SHOULDER)
	ok(Pad.modifier and v(2).directive.get("strategy") == Strategy.find(&"hold"), "the new trigger and button hold the ally")
	pull(h, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	Pad.layer = Pad.LAYER.duplicate()  # (a fresh start loads them back from Prefs)
	Pad.mods = Pad.MOD.duplicate()
	Pad.load_saved()
	ok(Pad.glyph(&"hold") == "RT+LB" and InputMap.event_is_action(end_ev, &"end_turn"), "loaded back from Prefs")
	keys.listen_pad(&"hold")
	keys._input(InputEventJoypadMotion.new())  # (a trigger is no layer button: it keeps waiting)
	var trig := InputEventJoypadMotion.new()
	trig.axis = JOY_AXIS_TRIGGER_LEFT
	trig.axis_value = 1.0
	keys._input(trig)
	ok(keys.waiting.visible and Pad.glyph(&"hold") == "RT+LB", "a layered action takes buttons only")
	keys._stop()
	Pad.reset_binds()
	ok(Pad.glyph(&"end_turn") == "Start" and Pad.glyph(&"hold") == "LT+X" and Prefs.get_pref("pad_binds", {}).is_empty(), "reset puts the project's buttons back")
	Pad.active = false
	keys.free()
	h.free()
