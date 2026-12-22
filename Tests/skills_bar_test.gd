extends Test

# The w35 HUD parts: the segmented bar (SegmentedBar) and the unit card's AP row made of it (HUD.ap_bar(): skill, base, dex AP; the pool
# a plan draws on comes to the front), the skills bar along the bottom (HUD.place_bar()), the Party window, and the skill points
# number on the Skills button (IconButton.badge); the input scheme's two rules (InputScheme, w78): which scheme an input switches to, and where
# Default stands the skills bar.


func test_segmented_bar() -> void:
	var sb := SegmentedBar.new()
	sb.size = Vector2(100.5, 4)
	sb.set_segments([{id = &"a", color = Color.BLUE, value = 2.0, max = 4.0, tip = "A"}, {id = &"b", color = Color.YELLOW, value = 1.0, max = 8.0, tip = "B"},
			{id = &"none", color = Color.RED, value = 0.0, max = 0.0, tip = "C"}], &"a")
	var rs := sb.rects()
	ok(rs.size() == 2 and is_equal_approx(rs[1].size.x, 2.0 * rs[0].size.x) and is_equal_approx(rs[1].end.x, 100.5), "segments share the width by max, and one holding nothing is left out (%s)" % [rs])
	ok(sb.tooltip_text == "A 2/4\nB 1/8", "its tooltip lists what each holds: %s" % sb.tooltip_text)
	# layers: the plain one at the left, the layered ones sharing the rest from one start; the bar as wide as plain + the longest layer
	sb.set_segments([{id = &"base", color = Color.YELLOW, value = 2.0, max = 4.0}, {id = &"dex", color = Color.ORANGE, value = 1.0, max = 2.0, layer = true},
			{id = &"wis", color = Color.BLUE, value = 1.0, max = 4.0, layer = true}], &"")
	rs = sb.rects()
	var dex := sb.lanes(1)
	var wis := sb.lanes(2)
	ok(is_equal_approx(rs[1].position.x, rs[2].position.x) and is_equal_approx(rs[2].end.x, 100.5) and is_equal_approx(rs[2].size.x, rs[0].size.x), "layers start together, and the bar ends where the longest does (base 4 + wis 4)")
	ok(dex.size() == 1 and is_equal_approx(dex[0].size.y, 2.0) and wis.size() == 2 and is_equal_approx(wis[0].size.y, 2.0) and is_equal_approx(wis[1].size.y, 4.0) and wis[0].position.y > dex[0].position.y, "where both reach they split the height (dex above wis), where one reaches alone it takes it all: %s %s" % [dex, wis])
	sb.set_segments(sb.segments, &"dex")
	ok(is_equal_approx(sb.lanes(1)[0].size.y, 4.0), "the front takes the full height")
	sb.free()


func test_ap_bar() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	var h := await hud(v(1))
	var u := v(1)
	var seg := func(id: StringName) -> Dictionary:
		return h.ap_bar(u).segments.filter(func(s: Dictionary): return s.id == id)[0]
	var split := u.ap_split()
	var bar: Dictionary = h.ap_bar(u)
	ok(bar.segments.size() == 3 and bar.front == &"" and bar.segments.all(func(s: Dictionary): return s.drain == 0.0), "idle: three pools, none at the front, nothing draining")
	ok(is_equal_approx(seg.call(&"skill").max + seg.call(&"base").max + seg.call(&"move").max, u.full_ap()), "and together they are all its AP")
	ok(not seg.call(&"base").get("layer", false) and seg.call(&"move").layer and seg.call(&"skill").layer and bar.segments[0].id == &"base", "base AP stands at the left, dex and wis AP layered to its right")
	var dex: float = split[&"move"][0]
	h.hover_cell(Vector2i(4, 5))  # a walk of 2
	var w: float = h.spend.get(&"move", 0.0)
	ok(w > 0.0 and h.ap_bar(u).front == &"move", "planning a move: dex AP at the front")
	ok(is_equal_approx(seg.call(&"move").drain, minf(w, dex)) and is_equal_approx(seg.call(&"base").drain, maxf(w - dex, 0.0) * MoveTuning.current().efficiency[&""]), "it drains dex AP first, then the shared base AP, which pays more a tile")
	var unused: Array = h.ap_bar(u).segments.filter(func(s: Dictionary): return s.id == &"skill")
	ok(unused[0].drain == 0.0, "a pool the walk won't draw on shows no drain")
	h.hover_cell(Vector2i(5, 3))  # the foe, Strike armed
	ok(h.spend.get(&"ap", 0.0) > 0.0 and h.ap_bar(u).front == &"skill", "aiming a skill: skill AP at the front")
	ok(seg.call(&"move").drain == 0.0, "and dex AP, which it won't spend, shows none")
	var rows: Array = h._card_info().rows.filter(func(r): return r[0] == "AP")
	ok(rows.size() == 1 and rows[0].size() == 7 and rows[0][6].front == &"skill", "the card's AP row carries the bar")
	h.hover_cell(Vector2i(-9999, -9999))
	u.ap.append(AP.new(2.0, AP.CON))  # a unit with Con AP: its own whiteish segment, no part of the AP a skill can spend
	ok(h.ap_bar(u).segments.size() == 4 and seg.call(AP.CON).color == ApTuning.current().con_color and seg.call(AP.CON).value == 2.0 and seg.call(AP.CON).layer, "Con AP shows as a fourth segment, a layer beside dex and wis")
	h.free()


func test_bottom_bar() -> void:
	stage(lancin, {v(1): Vector2i(4, 3)})
	var h := await hud(v(1))
	h._refresh()
	var left: Control = h.get_node("Root/Left/Column")
	ok(h.bar.get_parent() == left and not h.bar.horizontal and not h.bottom_bar.visible, "the skills bar stands in the left panel by default (a desktop's 16:9)")
	var opt: OptionButton = h.settings.layout_picker
	opt.select(2)
	opt.item_selected.emit(2)
	h._refresh()
	var n: int = h.bar.get_child_count()
	ok(Prefs.get_pref("hotbar_layout", "") == "bottom" and h.bar.get_parent() == h.get_node("%Box") and h.bar.horizontal, "Settings moves it to the bottom bar, and keeps the choice")
	ok(n > 0 and h.bar.get_children().all(func(s: SkillSlot): return s.square), "each skill a square")
	h.bar.size = Vector2(300, 22)
	h.bar.notification(Container.NOTIFICATION_SORT_CHILDREN)
	var a: Control = h.bar.get_child(0)
	var c: Control = h.bar.get_child(1)
	ok(a.position == Vector2.ZERO and c.position.x > a.position.x and c.position.y == 0.0 and a.size.x == a.size.y, "square, in a row, left to right")
	opt.select(1)
	opt.item_selected.emit(1)
	ok(h.bar.get_parent() == left and not h.bar.horizontal and left.get_child(2) == h.bar and not h.bar.get_child(0).square, "and back to the left panel, in its place")
	h.free()


# The camera's safe rect counts the bottom skills bar (w79): the map's lowest row can be panned clear of it. The pure rule, then the HUD's bar.
func test_bar_in_safe_rect() -> void:
	var safe := Rect2(0, 0, 480, 270)
	var side: Array[Rect2] = [Rect2(0, 0, 77, 270)]
	var bar := Rect2(100, 240, 300, 27)
	var fit := BattleCamera.fit_panels(safe, side, bar)
	ok(fit.position.x == 77.0 + BattleCamera.EDGE and fit.end.y == 240.0 - BattleCamera.EDGE and fit.end.x == 480.0, "the view stays clear of the side bar's columns and the skills bar's rows: %s" % [fit])
	ok(BattleCamera.fit_panels(safe, side) == BattleCamera.fit_panels(safe, side, Rect2()) and BattleCamera.fit_panels(safe, side).end.y == 270.0, "no bar shown: the whole height")
	ok(BattleCamera.fit_panels(safe, side, Rect2(0, 10, 480, 250)) == safe, "a bar that leaves no view is ignored")
	stage(lancin, {v(1): Vector2i(4, 3)})
	var h := await hud(v(1))
	var cam := BattleCamera.new()
	cam.hud = h
	var opt: OptionButton = h.settings.layout_picker
	opt.select(2)
	opt.item_selected.emit(2)
	h._refresh()
	h.bottom_bar.visible = true
	h.bottom_bar.size = Vector2(120, 30)
	ok(cam.bottom_bar().size == h.bottom_bar.get_global_rect().size and cam.bottom_bar().size != Vector2.ZERO, "the camera reads the HUD's bottom bar while it is shown")
	h.bottom_bar.visible = false
	ok(cam.bottom_bar().size == Vector2.ZERO, "and nothing once it is hidden")
	cam.free()
	h.free()


# The bottom bar's height goes by the width it is being placed for (fit_width), not the width it had: 40 squares of 22 in a bar once 100 wide
# (3 rows, shrunk) are one row at 1000.
func test_bar_height_by_fit_width() -> void:
	var sc := SlotColumns.new()
	sc.horizontal = true
	sc.side = 22.0
	for i in 40:
		sc.add_child(Control.new())
	tree.root.add_child(sc)  # (a minimum size is only worked out in the tree)
	sc.size = Vector2(100, 22)
	sc.update_minimum_size()
	var stale := sc.get_combined_minimum_size().y
	sc.fit_width = 1000.0
	sc.update_minimum_size()
	var fit := sc.get_combined_minimum_size().y
	ok(stale > fit and is_equal_approx(fit, 22.0), "planned for 1000 wide: one row of 22, not the %s a 100 wide bar made (%s)" % [stale, fit])
	sc.free()


# The scheme follows the last input that says which: keys and the mouse a desktop, a pad's button or a stick past the deadzone a console, a
# touch mobile; a release, a drift, an emulated mouse say nothing; a number key on a touchscreen keeps it mobile.
func test_scheme_switch() -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_W
	key.pressed = true
	var click := InputEventMouseButton.new()
	click.pressed = true
	var button := InputEventJoypadButton.new()
	button.pressed = true
	var stick := InputEventJoypadMotion.new()
	stick.axis_value = 0.9
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.05
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	var fake := InputEventMouseButton.new()  # the mouse click the OS makes of a touch
	fake.pressed = true
	fake.device = InputEvent.DEVICE_ID_EMULATION
	var number := InputEventKey.new()
	number.keycode = KEY_1
	number.physical_keycode = KEY_1
	number.pressed = true
	var D := InputScheme.DESKTOP
	var C := InputScheme.CONSOLE
	var M := InputScheme.MOBILE
	ok(InputScheme.next(C, key) == D and InputScheme.next(M, click) == D, "a key or a click: desktop")
	ok(InputScheme.next(D, button) == C and InputScheme.next(M, stick) == C and InputScheme.next(D, drift) == D, "a pad's button or a stick past the deadzone: console (a drift: no change)")
	ok(InputScheme.next(D, touch) == M and InputScheme.next(C, touch) == M and InputScheme.next(M, fake) == M, "a touch: mobile, and its emulated click doesn't undo it")
	ok(InputScheme.next(M, number) == M and InputScheme.next(C, number) == D, "a number key keeps a touchscreen mobile (elsewhere a key is a desktop's)")
	ok(InputScheme.start(true) == M and InputScheme.start(false) == D, "it starts on mobile on a touchscreen, else desktop")


# Default stands the bar left on a desktop or a pad at 16:9 or wider, at the bottom on mobile or a narrower screen; Left and Bottom are as said.
func test_default_layout() -> void:
	var L := InputScheme.LEFT
	var B := InputScheme.BOTTOM
	ok(InputScheme.layout("default", InputScheme.DESKTOP, Vector2(1920, 1080)) == L and InputScheme.layout("default", InputScheme.CONSOLE, Vector2(2532, 1170)) == L, "16:9 or wider, not mobile: left")
	ok(InputScheme.layout("default", InputScheme.DESKTOP, Vector2(1024, 768)) == B and InputScheme.layout("default", InputScheme.CONSOLE, Vector2(1170, 2532)) == B, "narrower than 16:9: bottom")
	ok(InputScheme.layout("default", InputScheme.MOBILE, Vector2(2532, 1170)) == B, "mobile, however wide: bottom")
	ok(InputScheme.layout("left", InputScheme.MOBILE, Vector2(1170, 2532)) == L and InputScheme.layout("bottom", InputScheme.DESKTOP, Vector2(1920, 1080)) == B, "Left and Bottom are as set")


func test_party_window() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(2, 2), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	h.command.join(v(2))
	h._refresh()
	ok(not h.party_panel.visible and not h._panel_open(), "the party is a window of its own, closed to begin")
	h.get_node("%PartyIcon").pressed.emit()
	ok(h.party_panel.visible and h._panel_open() and h.roster.get_child_count() >= 2, "the dock's party button opens it, with the leader and its party")
	h.toggle_spellbook()
	ok(h.spellbook.visible and not h.party_panel.visible, "like the others, opening another window closes it")
	h.toggle_party_panel()
	ok(h.party_panel.visible and not h.spellbook.visible, "and it closes them")
	v(2).hit(1, [] as Array[StringName], v(3))  # a party member is hurt: its row tints, muted
	h._refresh()
	var rows: Array = h.roster.get_children().filter(func(r): return r is Button and r.has_node("Flash"))
	var t := HudTuning.current()
	ok(rows.size() == 1 and rows[0].get_node("Flash").color.a <= t.party_flash + 0.001 and rows[0].get_node("Flash").color.a > 0.0, "a party member's damage tints its row, no more than party_flash")
	h._close_panels()
	ok(not h.party_panel.visible, "closing every window closes it too")
	h.free()


func test_skill_points_button() -> void:
	stage(lancin, {v(1): Vector2i(1, 2)})
	var h := await hud(v(1))
	var icon: IconButton = h.get_node("%SkillsIcon")
	v(1).skill_points = 3
	h._refresh()
	ok(icon.badge == 3, "unspent skill points show their number on the Skills button (%d)" % icon.badge)
	ok(not h._info(v(1)).chips.any(func(c): return "skill point" in c[0]), "and no badge under the unit")
	v(1).skill_points = 0
	h._refresh()
	ok(icon.badge == v(1).flex_due() + v(1).free_due(), "none left: the button goes plain")
	h.free()
