extends Test

# The pad's focus walk over every window and screen (w56): a d-pad has only focus to go by, so each window must hand it a first control (Pad.first_focus),
# every control in it must be reachable by the d-pad's steps (focus neighbours) from there, and none may be a dead end (a control with no way out when
# there are others). Stuck focus is a failure.


# The controls of `root` a pad can land on: visible, focusable, not greyed.
func focusables(root: Control) -> Array[Control]:
	var out: Array[Control] = []
	var all: Array[Control] = []
	Pad._collect(root, all)
	for c in all:
		if c.name == &"LevelUp":
			continue  # (the skills screen's debug-only cheat button)
		if c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not (c is BaseButton and c.disabled) and not (c is LineEdit and not c.editable):
			out.append(c)
	return out


# Walks `root` from its first focus by d-pad steps (a flood over the four focus neighbours); the problems found, as lines.
func walk(root: Control) -> Array[String]:
	var bad: Array[String] = []
	var all := focusables(root)
	var first := Pad.first_focus(root)
	if all.is_empty():
		return ["no control takes the focus"]
	if first == null or not Pad.focus_into(root) or root.get_viewport().gui_get_focus_owner() != first:
		return ["no first focus (%s)" % first]
	var seen := {first: true}
	var todo: Array[Control] = [first]
	while not todo.is_empty():
		var c: Control = todo.pop_back()
		var exits := 0
		for side: Side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
			var n := c.find_valid_focus_neighbor(side)
			if n != null and n != c and root.is_ancestor_of(n):
				exits += 1
				if not seen.has(n):
					seen[n] = true
					todo.append(n)
		if exits == 0 and all.size() > 1:
			bad.append("dead end at %s" % c.get_path())
	for c in all:
		if not seen.has(c):
			bad.append("unreachable %s" % c.get_path())
	return bad


func test_hud_windows() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(4, 3), v(3): Vector2i(8, 3)})
	var personify: Skill = load("res://Skills/persona.tres")
	var h := await hud(v(1))
	h.select(v(1))
	var opens := {
		"spellbook": func() -> void: h.toggle_spellbook(),
		"skills": func() -> void: h.toggle_skills(),
		"settings": func() -> void: h.toggle_settings(),
		"help": func() -> void: h.toggle_help(),
		"sheet": func() -> void: h.toggle_sheet(),
		"persona": func() -> void:
			h._close_panels()
			h.persona.open(v(1), personify, 3),
		"choice": func() -> void:
			h._close_panels()
			h._choose("Pick", [["One", func() -> void: pass], ["Two", func() -> void: pass]]),
	}
	for name: String in opens:
		opens[name].call()
		await tree.process_frame
		await tree.process_frame
		var w: Control = h._window()  # (the party panel is a read-out beside the card, not a window a pad's focus goes into: it lists, and B closes it)
		ok(w != null, "%s is a window a pad's focus goes into" % name)
		if w:
			var bad := walk(w)
			ok(bad.is_empty(), "%s: %s" % [name, bad])
		h._close_panels()
		for p in tree.get_nodes_in_group(HUD.POPUP):
			p.free()
	h.free()


# w57: the in-battle Party drawer is a read-out, not a window, but a pad's focus goes into its roster: each member is a row it can land on and press (select).
func test_party_drawer() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(4, 3), v(3): Vector2i(8, 3)})
	var h := await hud(v(1))
	h.select(v(1))
	h.command.join(v(2))
	h.toggle_party_panel()
	await tree.process_frame
	ok(h._window() == null and h._pad_target() == h.party_panel, "the drawer is no window (the board keeps the pad), but it is where the pad's focus goes")
	var rows := focusables(h.party_panel)
	ok(rows.size() == 2, "a row for the leader and the member (%d)" % rows.size())
	var bad := walk(h.party_panel)
	ok(bad.is_empty(), "the roster: %s" % [bad])
	rows[1].grab_focus()
	h.select(v(1))
	h._refresh()
	await tree.process_frame
	await tree.process_frame
	ok(h.get_viewport().gui_get_focus_owner() == h.roster.get_child(1), "a refresh keeps the pad's focus on its row")
	h.roster.get_child(1).pressed.emit()
	ok(h.selected == v(2), "pressing a member's row selects it")
	h.free()


func test_screens() -> void:
	var e: Control = load("res://Scenes/entry.tscn").instantiate()
	e.next_scene = ""
	tree.root.add_child(e)
	await tree.process_frame
	var bad := walk(e.get_node("Scroll"))
	ok(bad.is_empty(), "the start screen: %s" % [bad])
	e.settings.show()
	await tree.process_frame
	bad = walk(e.settings)
	ok(bad.is_empty(), "Settings: %s" % [bad])
	e.settings.hide()
	Game.reset()
	Game.roster.assign([{faction = e.default_side.resource_path, role = e.default_role.resource_path, name = "Shrike", level = 1, outfit = {}}])
	var p: PartyPanel = e.open_party()
	await tree.process_frame
	await tree.process_frame
	bad = walk(p)
	ok(bad.is_empty(), "the Party screen: %s" % [bad])
	p.free()
	Game.reset()
	e.free()
	var a: Control = load("res://Scenes/arena_setup.tscn").instantiate()
	tree.root.add_child(a)
	await tree.process_frame
	await tree.process_frame
	bad = walk(a)
	ok(bad.is_empty(), "the Arena screen: %s" % [bad])
	a.free()


# The walked halls' menus (Home's bench, the Library's gate and desk): a first focus, every control reachable, no dead ends.
func test_halls() -> void:
	Game.hero = {faction = lancin, role = load("res://Roles/fighter.tres"), name = "Brann"}
	Game.library = {}
	var h: Home = load("res://Scenes/home.tscn").instantiate()
	h.travels = false
	tree.root.add_child(h)
	h.pace = 0.0
	h.place(Home.BENCH + Vector2i(-1, 0))
	h.step(Vector2i.RIGHT)
	await tree.process_frame
	await tree.process_frame
	ok(h.menu != null, "the bench opens its menu")
	if h.menu:
		var bad := walk(h.menu)
		ok(bad.is_empty(), "Home's bench: %s" % [bad])
	h.free()
	var lib: Library = load("res://Scenes/library.tscn").instantiate()
	lib.travels = false
	tree.root.add_child(lib)
	lib.pace = 0.0
	lib.place(Library.LECTERN + Vector2i(0, 1))
	lib.step(Vector2i.UP)
	await tree.process_frame
	await tree.process_frame
	ok(lib.menu is LibraryDesk, "the lectern opens the desk")
	if lib.menu:
		var bad := walk(lib.menu)
		ok(bad.is_empty(), "the Library's desk: %s" % [bad])
	lib.close_menu()
	LibraryTuning.current().locked = true
	lib.open_gate()
	await tree.process_frame
	await tree.process_frame
	if lib.menu:
		var bad := walk(lib.menu)
		ok(bad.is_empty(), "the Library's gate: %s" % [bad])
	LibraryTuning.current().locked = false
	lib.free()
