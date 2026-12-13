extends Test

# The board from a pad: a tile cursor on the mouse's own hover and click code, so the same orders follow; the buttons of
# the input map (LB/RB units, triggers slots, Start end turn); a held direction's repeat and the glyphs a hint shows.


func press(h: HUD, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	h.get_node(^"PadWatch")._input(e)  # (a child hears it first, as in the tree)
	h._input(e)
	h._unhandled_input(e)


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
	var rt := InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 1.0
	h._unhandled_input(rt)
	ok(h.slot != first or h.selected.hotbar.filter(func(s: Skill) -> bool: return s != null and not s.passive).size() < 2, "RT selects the next skill slot")
	press(h, JOY_BUTTON_Y)
	ok(h.spellbook.visible, "Y opens the spellbook")
	press(h, JOY_BUTTON_B)
	ok(not h.spellbook.visible, "B backs out of it")
	h._refresh()
	ok(h.end_button.text == "End turn  (Start)", "the End turn button names the pad's button once a pad was used (%s)" % h.end_button.text)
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
