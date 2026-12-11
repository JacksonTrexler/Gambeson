extends Test

# The w35 HUD parts: the segmented bar (SegmentedBar) and the unit card's AP row made of it (HUD.ap_bar(): skill, base, dex AP; the pool
# a plan draws on comes to the front), the skills bar along the bottom (HUD.place_bar()), the Party window, and the skill points
# number on the Skills button (IconButton.badge).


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
	ok(h.bar.get_parent() == left and not h.bar.horizontal and not h.bottom_bar.visible, "the skills bar stands in the left panel by default")
	var opt: CheckButton = h.settings.get_node("%SkillsBottom")
	opt.button_pressed = true
	h._refresh()
	var n: int = h.bar.get_child_count()
	ok(Prefs.get_pref("skills_bottom", false) == true and h.bar.get_parent() == h.get_node("%Box") and h.bar.horizontal, "Settings moves it to the bottom bar, and keeps the choice")
	ok(n > 0 and h.bar.get_children().all(func(s: SkillSlot): return s.card), "each skill a card")
	h.bar.size = Vector2(300, 34)
	h.bar.notification(Container.NOTIFICATION_SORT_CHILDREN)
	var a: Control = h.bar.get_child(0)
	var c: Control = h.bar.get_child(1)
	ok(a.position == Vector2.ZERO and c.position.x > a.position.x and c.position.y == 0.0 and a.size.y == c.size.y, "in one row, left to right")
	opt.button_pressed = false
	ok(h.bar.get_parent() == left and not h.bar.horizontal and left.get_child(3) == h.bar and not h.bar.get_child(0).card, "and back to the left panel, in its place")
	h.free()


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
