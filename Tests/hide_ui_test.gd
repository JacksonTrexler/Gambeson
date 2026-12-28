extends Test

# The hide_ui key (the user, 2026-12-27): off for 30 s, back by itself; twice quickly: off until pressed again; a press brings it back;
# the key is the input map's (a rebind is respected); a choice panel open: nothing hides.


func press(h: HUD, k: Key) -> bool:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	return h.ui_key(e)


func test_hide_ui() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	var seen: Array[bool] = []
	h.ui_hidden_changed.connect(func(x: bool): seen.append(x))
	ok(press(h, KEY_DELETE) and h.ui_hidden and not h.visible and not h.overlay.visible, "Delete hides the HUD and the overlay")
	h.tick_ui(29.0)
	ok(h.ui_hidden, "still hidden before the timeout")
	h.tick_ui(1.5)
	ok(not h.ui_hidden and h.visible and h.overlay.visible and seen == [true, false], "it returns by itself after 30 s, with signals")
	press(h, KEY_DELETE)
	h.tick_ui(1.0)
	ok(press(h, KEY_A) and not h.ui_hidden, "any press while hidden brings it back (and is spent)")
	h.tick_ui(5.0)
	press(h, KEY_DELETE)
	h.tick_ui(0.2)
	press(h, KEY_DELETE)
	h.tick_ui(100.0)
	ok(h.ui_hidden, "pressed twice quickly: it stays hidden past 30 s")
	ok(not press(h, KEY_A) and h.ui_hidden, "a sticky hide ignores other keys")
	press(h, KEY_DELETE)
	ok(not h.ui_hidden, "Delete again brings it back")
	h.hide_ui(2.0)
	h.tick_ui(2.1)
	ok(not h.ui_hidden, "hide_ui(seconds) for scripts")
	var popup := PanelContainer.new()
	popup.add_to_group(HUD.POPUP)
	h.add_child(popup)
	ok(not press(h, KEY_DELETE) and not h.ui_hidden, "a choice panel open: Delete does nothing")
	popup.free()
	KeyBinds.bind(&"hide_ui", KEY_F9)
	ok(not press(h, KEY_DELETE) and press(h, KEY_F9) and h.ui_hidden, "rebound: the new key hides, Delete no longer")
	KeyBinds.bind(&"hide_ui", KEY_DELETE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KeyBinds.SAVE))
	h.free()
