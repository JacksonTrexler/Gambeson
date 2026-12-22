extends Test

# Adjust UI (the user, 2026-12-22): sections dragged where the player likes, snapped to an edge or centre line near one, kept by their
# nearest edges across window sizes; the lock and the Settings toggle; the left bar's width; UI opacity and section spacing; Reset.


func test_snap() -> void:
	var view := Vector2(480, 270)
	var size := Vector2(60, 40)
	ok(HudLayout.snap(Rect2(Vector2(9, 100), size), view, 10.0) == Vector2(3, 100), "near the left edge: onto it, 3 px in")
	ok(HudLayout.snap(Rect2(Vector2(100, 100), size), view, 10.0) == Vector2(100, 100), "far from every line: where it was dropped")
	ok(HudLayout.snap(Rect2(Vector2(600, -50), size), view, 10.0) == Vector2(417, 3), "dropped off screen: back on, in the corner")
	ok(HudLayout.snap(Rect2(Vector2(206, 112), size), view, 10.0) == Vector2(210, 115), "near the centre lines: centred")


func test_kept_by_edges() -> void:
	var size := Vector2(60, 40)
	var a := HudLayout.anchor_of(Rect2(Vector2(417, 227), size), Vector2(480, 270))
	ok(a == [true, 3.0, true, 3.0], "a section in the bottom right is kept as 3 px from the right and the bottom (%s)" % [a])
	ok(HudLayout.position_of(a, size, Vector2(585, 1266)) == Vector2(522, 1223), "and stays in that corner on a phone upright")
	ok(HudLayout.position_of([false, 900.0, false, 10.0], size, Vector2(480, 270)) == Vector2(417, 10), "a place too far for a smaller screen is held on it")


func test_drag_and_lock() -> void:
	var h := await hud(v(1))
	var lay: HudLayout = h.layout
	h.settings.adjust_box.button_pressed = true
	ok(lay.adjusting and Prefs.get_pref("adjust_ui", false), "the Settings toggle turns Adjust UI on, and it's kept")
	var col := h.get_node("Root/Left/Column") as Control
	ok(col.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED, "meanwhile the bar's buttons rest: a press drags")
	var left := lay.section("left")
	var view := h.get_viewport().get_visible_rect().size
	lay.begin_drag("left", left.position + Vector2(5, 5))
	lay.move_to(Vector2(view.x - 8, 60))
	lay.drop(Vector2(view.x - 8, 60))
	ok(lay.placed.get("left", [false])[0] == true and Prefs.get_pref("layout_left", null) == lay.placed["left"], "dropped on the right, it is kept by the right edge (%s)" % [lay.placed.get("left")])
	lay.lock.pressed.emit()
	ok(not lay.adjusting and not h.settings.adjust_box.button_pressed and not Prefs.get_pref("adjust_ui", true), "the lock turns it off, and the toggle shows it")
	ok(col.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_INHERITED, "the buttons work again")
	h.settings.reset_settings(&"Display")
	ok(lay.placed.is_empty() and Prefs.get_pref("layout_left", null) == null, "Reset tab on Display puts every section back where the HUD puts it")
	h.free()


func test_width_opacity_spacing() -> void:
	var h := await hud(v(1))
	var lay: HudLayout = h.layout
	var t := HudTuning.current()
	lay.resize(1000.0)
	lay.place()
	ok(lay.width == t.bar_width_max and (h.get_node("Root/Left/Column") as Control).custom_minimum_size.x == t.bar_width_max, "the bar widens up to its limit")
	(h.settings.opacity_slider as HSlider).value = 10.0
	(h.settings.gap_slider as HSlider).value = 7.0
	lay.place()
	var left := h.get_node("Root/Left") as CanvasItem
	ok(is_equal_approx(left.self_modulate.a, t.opacity_min) and (h.get_node("Root/Left/Column") as BoxContainer).get_theme_constant(&"separation") == 7,
			"UI opacity fades the panels, never under its floor (%s); Section spacing spaces the bar's groups" % left.self_modulate.a)
	ok((h.get_node("Root/Left/Column/Hotbar") as CanvasItem).self_modulate.a == 1.0, "what's on the panels stays solid")
	h.settings.reset_settings(&"Display")
	ok(lay.width == t.bar_width and is_equal_approx(lay.opacity, 1.0) and lay.gap == t.section_gap, "Reset tab: width, opacity and spacing back")
	h.free()
