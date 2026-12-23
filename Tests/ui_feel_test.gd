extends Test

# UiFeel (w92): every control's sound and the pad's reach, from one hook on the tree. A press fires ui_press, a control (or a parent) marked
# silent fires nothing, a slider's steps are rate-limited by its cue's cooldown, and the shoulder buttons / Ctrl+Tab switch the nearest tab bar.
# Headless plays no sound: these read what Feedback.fired holds. The hub is made here (a headless run has no autoloads) and sits last in the root.


# The running hub (the UiFeelHub autoload, which a headless run has too), else one made here.
func hub_up() -> UiFeel:
	var h := UiFeel.hub
	if h == null:
		h = UiFeel.new()
		h.set_meta(&"mine", true)
		tree.root.add_child(h)
	h._at.clear()
	h._nav_frame = -10
	Feedback.fired.clear()
	return h


func hub_down(h: UiFeel) -> void:
	if h.has_meta(&"mine"):
		h.free()


func fired() -> Array:
	return Feedback.fired.map(func(f: Dictionary) -> StringName: return f.cue)


func action(name: StringName) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = name
	e.pressed = true
	return e


# A button pressed fires ui_press; a toggle fires ui_toggle with its new state; Back and Close fire ui_back; its own cue (meta) wins; hovered, a click on a
# disabled one is an error; a control marked silent, or under one that is, fires nothing, and neither does a skill slot (its cast fill sounds for it).
func test_press_and_silent() -> void:
	var h := hub_up()
	var root := Control.new()
	tree.root.add_child(root)
	var plain := Button.new()
	var check := CheckButton.new()
	var back := Button.new()
	back.text = "Back"
	var own := Button.new()
	own.set_meta(UiFeel.CUE, &"ui_pick")
	var off := Button.new()
	off.disabled = true
	var quiet := Button.new()
	quiet.set_meta(UiFeel.SILENT, true)
	var shelf := Control.new()
	shelf.set_meta(UiFeel.SILENT, true)
	var under := Button.new()
	shelf.add_child(under)
	for c: Control in [plain, check, back, own, off, quiet, shelf]:
		root.add_child(c)
	plain.pressed.emit()
	ok(fired() == [&"ui_press"], "a press: ui_press (%s)" % [fired()])
	h._at.clear()
	Feedback.fired.clear()
	check.button_pressed = true
	check.pressed.emit()
	check.button_pressed = false
	h._at.clear()
	check.pressed.emit()
	ok(Feedback.fired.map(func(f: Dictionary) -> Variant: return f.ctx.on) == [1, 0] and fired() == [&"ui_toggle", &"ui_toggle"], "a toggle: ui_toggle, on then off")
	for c: Array in [[back, &"ui_back"], [own, &"ui_pick"]]:
		h._at.clear()
		Feedback.fired.clear()
		c[0].pressed.emit()
		ok(fired() == [c[1]], "%s: %s (%s)" % [c[0].text, c[1], fired()])
	h._at.clear()
	Feedback.fired.clear()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	off.gui_input.emit(click)
	ok(fired() == [&"ui_error"], "a click on a disabled control: ui_error")
	Feedback.fired.clear()
	h._at.clear()
	quiet.pressed.emit()
	quiet.mouse_entered.emit()
	under.pressed.emit()
	under.mouse_entered.emit()
	ok(fired().is_empty(), "silent (itself or a parent): nothing (%s)" % [fired()])
	ok(UiFeel.silent(SkillSlot.new()), "a skill slot is silent")
	h._at.clear()
	plain.mouse_entered.emit()
	ok(fired() == [&"ui_hover"], "a hover: ui_hover")
	root.free()
	hub_down(h)


# Focus sounds only when the keys or a pad moved it (a nav press this frame), never when the mouse or a screen's own grab did.
func test_focus_by_keys() -> void:
	var h := hub_up()
	var b := Button.new()
	tree.root.add_child(b)
	b.grab_focus()
	ok(fired().is_empty(), "a grab with no key: silent")
	b.release_focus()
	h._input(action(&"ui_down"))
	b.grab_focus()
	ok(fired() == [&"ui_focus"], "a grab as a nav key goes by: ui_focus (%s)" % [fired()])
	b.free()
	hub_down(h)


# A slider's steps sound only when it is held or focused (a screen setting its value is silent), pitched by where it stands, and no oftener than the cue's cooldown.
func test_slider_steps_rate_limited() -> void:
	var h := hub_up()
	var s := HSlider.new()
	tree.root.add_child(s)
	s.value = 40.0
	ok(fired().is_empty(), "set by code, not held: silent")
	s.grab_focus()
	for v in [10.0, 20.0, 30.0, 75.0]:
		s.value = v
	ok(fired() == [&"ui_slide"] and is_equal_approx(Feedback.fired[0].ctx.ratio, 0.1), "four steps in a burst: one tone, at its ratio (%s)" % [Feedback.fired])
	h._at[&"ui_slide"] -= 1.0
	s.value = 50.0
	ok(fired() == [&"ui_slide", &"ui_slide"] and is_equal_approx(Feedback.fired[1].ctx.ratio, 0.5), "past the cooldown: the next")
	s.free()
	hub_down(h)


# The tab actions (a pad's shoulders, Ctrl+Tab and Ctrl+Shift+Tab, through the real input map) switch the nearest visible tab bar, wrapping past hidden tabs;
# with none showing they do nothing, so the board's own LB/RB (units) stay theirs.
func test_tab_actions() -> void:
	var h := hub_up()
	tree.root.gui_release_focus()
	var page := Control.new()
	tree.root.add_child(page)
	await tree.process_frame  # (the hub moves itself last, to hear it first)
	var tabs := TabContainer.new()
	for i in 4:
		var t := Control.new()
		t.name = "T%d" % i
		tabs.add_child(t)
	page.add_child(tabs)
	tabs.set_tab_hidden(1, true)
	var push := func(button: JoyButton) -> void:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = true
		tree.root.push_input(e)
		h._at.clear()
	push.call(JOY_BUTTON_RIGHT_SHOULDER)
	ok(tabs.current_tab == 2, "RB: the next tab, past the hidden one (%d)" % tabs.current_tab)
	push.call(JOY_BUTTON_RIGHT_SHOULDER)
	push.call(JOY_BUTTON_RIGHT_SHOULDER)
	ok(tabs.current_tab == 0, "RB twice more: wraps to the first (%d)" % tabs.current_tab)
	push.call(JOY_BUTTON_LEFT_SHOULDER)
	ok(tabs.current_tab == 3, "LB: back, wrapping (%d)" % tabs.current_tab)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_TAB
	key.keycode = KEY_TAB
	key.ctrl_pressed = true
	key.pressed = true
	tree.root.push_input(key)
	ok(tabs.current_tab == 0, "Ctrl+Tab: forward (%d)" % tabs.current_tab)
	h._at.clear()
	key.shift_pressed = true
	tree.root.push_input(key)
	ok(tabs.current_tab == 3, "Ctrl+Shift+Tab: back (%d)" % tabs.current_tab)
	ok(fired().count(&"ui_tab") == 6, "a tab sound for each (%s)" % [fired()])
	tabs.hide()
	h._at.clear()
	push.call(JOY_BUTTON_RIGHT_SHOULDER)
	ok(tabs.current_tab == 3, "tabs hidden: nothing switches")
	tabs.show()
	tabs.set_meta(UiFeel.SILENT, true)
	push.call(JOY_BUTTON_RIGHT_SHOULDER)
	ok(tabs.current_tab == 3, "a silent bar is left alone (it handles its own)")
	page.free()
	hub_down(h)


# The hub hears every input first (the last node of the root), and a screen with none focused gets its first control focused by a nav key or a pad.
func test_hub_first_and_lands_focus() -> void:
	var h := hub_up()
	var late := Node.new()
	tree.root.add_child(late)
	await tree.process_frame
	await tree.process_frame
	ok(tree.root.get_child(tree.root.get_child_count() - 1) == h, "the hub is the root's last child: it hears an input before the screen")
	var screen := Control.new()
	var one := Button.new()
	var two := Button.new()
	screen.add_child(one)
	screen.add_child(two)
	tree.root.add_child(screen)
	tree.current_scene = screen
	ok(h.land() and tree.root.gui_get_focus_owner() == one, "a screen with nothing focused: its first control takes it")
	one.release_focus()
	var watch := Pad.watch(screen, func() -> Control: return screen)
	ok(not h.land(), "a screen that lands its own (a PadWatch) is left to it")
	tree.current_scene = null
	screen.free()
	late.free()
	hub_down(h)
