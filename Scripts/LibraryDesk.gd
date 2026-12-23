class_name LibraryDesk
extends Control

# The Library's build desk (Library.open_desk(); builds in Builds): one box listing a button to plan for each roster member and the
# saved builds, each with its class, level, hotbar and a Load button per roster member it fits; and the plan screen, the standard skills
# screen (SkillTree, taken out of the HUD's scene) on a bare unit of that member's class at its level, with the build's name,
# Save and Reset in its heading row, and its Close as Back. Planning never touches the roster: only Load does (Builds.load_onto()), and it saves.

signal closed

const TITLE := "Plan"
const ICON := 20.0
const FIT := 0.9  # the plan screen's scale, so its heading row stays on screen
const HOTBAR := 22.0  # a plan hotbar slot's side
const WIDE := 430.0  # the list's width: inside the 480 screen

static var _screen: PackedScene  # the HUD scene's skills screen alone, packed once (the HUD, not this, owns its look)

var plan: Unit  # the unit being planned, in the tree while the plan screen is up
var member := -1  # the roster entry it is for
var letter := -1  # the lettered build (Builds.gd) it is for, or -1 for a named one
var skills: SkillTree
var title_edit: LineEdit
var hotbar: HBoxContainer  # the plan's hotbar under the skills screen: drag a skill in, between slots, or off to clear (Unit.bar_place(), bar_clear())
var _box: Control  # the list's, or the plan's
var _thinking := {}  # roster member -> {run: Ideas.Run, into, mark, shown} while its ideas are being thought up
var _was := ""  # the name of the build being edited (saving under it replaces it)


func _ready() -> void:
	name = &"LibraryDesk"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	show_list()


# The skills screen of the HUD's scene, alone: a new copy each call.
static func skill_screen() -> SkillTree:
	if _screen == null:
		var hud: Node = load("res://Scenes/UI/hud.tscn").instantiate()
		var s: Node = hud.get_node("Root/Skills")
		s.owner = null
		for n in s.find_children("*", "", true, false):
			n.owner = s
		var p := PackedScene.new()
		p.pack(s)
		hud.free()
		_screen = p
	return _screen.instantiate()


# A centred panel filling `into`, titled, and its column to fill: what each of the desk's pages is built on.
static func frame(into: Control, title: String) -> VBoxContainer:
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = WIDE
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	panel.add_child(col)
	var head := Label.new()
	head.text = title
	head.theme_type_variation = &"Title"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	into.add_child(centre)
	return col


# A picture of a fixed size (a null texture: an empty space of it).
static func icon_rect(t: Texture2D, size: float) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = t
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(size, size)
	return pic


func _clear() -> void:
	if plan:
		plan.queue_free()
		plan = null
	member = -1
	letter = -1
	if _box:
		_box.queue_free()
		_box = null


# --- The list

func show_list() -> void:
	_clear()
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = WIDE
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	panel.add_child(col)
	var head := Label.new()
	head.text = "Library"
	head.theme_type_variation = &"Title"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	col.add_child(_tabs())
	var row := HFlowContainer.new()  # (a roster of a dozen wraps)
	row.name = "Plans"
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	var plan_label := Label.new()
	plan_label.text = TITLE
	plan_label.theme_type_variation = &"Muted"
	row.add_child(plan_label)
	for i in Game.roster.size():
		var b := _member_button(i)
		b.name = "Plan%d" % i
		b.pressed.connect(open_plan.bind(i))
		row.add_child(b)
	col.add_child(row)
	var list := VBoxContainer.new()
	list.name = "Builds"
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 150)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	col.add_child(scroll)
	for i in Game.roster.size():
		list.add_child(_letters_row(i))
	var saved := Builds.all()
	for i in saved.size():
		list.add_child(_build_row(i, saved[i]))
	if saved.is_empty():
		var none := Label.new()
		none.theme_type_variation = &"Muted"
		none.text = "None"
		list.add_child(none)
	var back := Button.new()
	back.name = "Back"
	back.text = "Back"
	back.pressed.connect(closed.emit)
	col.add_child(back)
	_box = centre
	add_child(centre)
	(row.get_child(1) if row.get_child_count() > 1 else back).grab_focus.call_deferred()


# A roster member's lettered builds (Builds.gd) as a row: its picture, then a button for each letter it may hold (int mod + the Library's level):
# the letter it is in lit, a letter not made dim; pressing one plans it. Last, an Ideas button, whose press lays out the member's own ideas
# (Ideas.gd) as a row of hotbars beneath; one picked is planned in the first letter not made (the last, if all are).
func _letters_row(i: int) -> Control:
	var e: Dictionary = Game.roster[i]
	var whole := VBoxContainer.new()
	whole.name = "Member%d" % i
	whole.add_theme_constant_override(&"separation", 2)
	var row := HBoxContainer.new()
	row.name = "Letters%d" % i
	row.add_theme_constant_override(&"separation", 3)
	var role: Role = load(e.role) if ResourceLoader.exists(str(e.get("role", ""))) else null
	var who := icon_rect(role.look if role else null, ICON)
	who.tooltip_text = "%s, %s, Lv %d" % [str(e.get("name", "")), role.name if role else "", int(e.get("level", 1))]
	who.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(who)
	var all := Builds.letters(e)
	for k in Builds.slots(i):
		var b := Button.new()
		b.name = "Letter%d_%d" % [i, k]
		b.text = Builds.letter(k)
		b.toggle_mode = true
		b.set_pressed_no_signal(k == Builds.at(e))
		var made: bool = k < all.size() and not all[k].is_empty()
		b.modulate.a = 1.0 if made else 0.5
		if made and k == Builds.at(e):
			b.add_theme_color_override(&"font_pressed_color", Ui.GOLD)
		b.pressed.connect(open_plan.bind(i, all[k] if made else {}, k))
		row.add_child(b)
	var ideas := HFlowContainer.new()
	ideas.name = "Ideas%d" % i
	ideas.visible = false
	var think := Button.new()
	think.name = "Think%d" % i
	think.text = "Ideas"
	think.toggle_mode = true
	think.toggled.connect(func(on: bool) -> void:
		if on and not _thinking.has(i) and ideas.get_child_count() == 0:
			_think(think, ideas, i)
		ideas.visible = on)
	row.add_child(think)
	whole.add_child(row)
	whole.add_child(ideas)
	return whole


# Member i's ideas start (Ideas.start()): thought up a slice of each frame (_process), the best so far laid out as it goes, a thin mark along the foot
# of the Ideas button showing how far it has come (gone when done).
func _think(think: Button, into: Container, i: int) -> void:
	var mark := ColorRect.new()
	mark.name = "Mark%d" % i
	mark.color = Ui.GOLD
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	mark.offset_top = -3
	mark.anchor_right = 0.0
	think.add_child(mark)
	_thinking[i] = {run = Ideas.start(i, self), into = into, mark = mark, shown = -1}


func _process(_dt: float) -> void:
	if _thinking.is_empty():
		return
	var i: int = _thinking.keys()[0]  # one at a time: the frame's budget is shared
	var w: Dictionary = _thinking[i]
	var run: Ideas.Run = w.run
	if not is_instance_valid(w.into):  # its row went (the list was laid out again): give up
		_thinking.erase(i)
		run.owned.free()
		return
	var more := run.step(LibraryTuning.current().ideas_ms)
	w.mark.anchor_right = run.progress()
	if run.found.size() != w.shown:
		w.shown = run.found.size()
		_show_ideas(w.into, i, run.best())
	if not more:
		_thinking.erase(i)
		w.mark.free()
		run.owned.free()


# Runs every idea search to its end now (a test's, or leaving nothing half done).
func finish_ideas() -> void:
	while not _thinking.is_empty():
		var w: Dictionary = _thinking.values()[0]
		w.run.step(1.0e9)
		_process(0.0)


func _exit_tree() -> void:
	for w: Dictionary in _thinking.values():
		if is_instance_valid(w.run.owned):
			w.run.owned.free()
	_thinking.clear()


# Ideas (Ideas.Run.best(): [{build, score}]) as a button each holding its hotbar's icons; pressing one plans it in the member's first letter not made.
func _show_ideas(into: Container, i: int, list: Array) -> void:
	for c in into.get_children():
		into.remove_child(c)
		c.queue_free()
	var e: Dictionary = Game.roster[i]
	var all := Builds.letters(e)
	var to := Builds.slots(i) - 1
	for k in Builds.slots(i):
		if k >= all.size() or all[k].is_empty():
			to = k
			break
	for n in list:
		var idea: Dictionary = n.build
		var b := Button.new()
		b.name = "Idea%d_%d" % [i, into.get_child_count()]
		b.custom_minimum_size = Vector2(0, ICON)
		b.tooltip_text = "%.0f" % n.score
		var bar := HBoxContainer.new()
		bar.add_theme_constant_override(&"separation", 1)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for id in idea.get("bar", []):
			var s := Skill.by_id(id)
			if s and s.icon():
				var pic := icon_rect(s.icon(), 12.0)
				pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				bar.add_child(pic)
		b.add_child(bar)
		b.custom_minimum_size.x = maxf(bar.get_combined_minimum_size().x + 8.0, 24.0)
		bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_KEEP_SIZE, 4)
		b.pressed.connect(open_plan.bind(i, idea, to))
		into.add_child(b)


# The desk's other pages and its upgrade: Bestiary, Sims (locked below the Library level that opens it), and the next level's cost in Libranium
# (none at the top).
func _tabs() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Tabs"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 6)
	var dex := Button.new()
	dex.name = "Bestiary"
	dex.text = "Bestiary"
	dex.pressed.connect(show_bestiary)
	row.add_child(dex)
	var sims := Button.new()
	sims.name = "Sims"
	sims.text = "Sims"
	sims.disabled = not Builds.sims()
	sims.tooltip_text = "" if Builds.sims() else "Needs an upgrade"
	sims.pressed.connect(show_sims)
	row.add_child(sims)
	var cost := Builds.upgrade_cost()
	if cost >= 0:
		var up := Button.new()
		up.name = "Upgrade"
		up.text = "Upgrade  %d / %d" % [Builds.libranium(), cost]
		up.icon = (load(Builds.LIBRANIUM) as Item).icon()
		up.add_theme_constant_override(&"icon_max_width", 16)
		up.disabled = Builds.libranium() < cost
		up.pressed.connect(upgrade)
		row.add_child(up)
	return row


# Spends the next level's Libranium (Builds.upgrade()), saves, and back to the list with what it opened.
func upgrade() -> bool:
	if not Builds.upgrade():
		return false
	Save.save()
	show_list()
	return true


func show_bestiary() -> void:
	_page(LibraryBestiary.new())


func show_sims() -> void:
	_page(LibrarySims.new())


func _page(p: Control) -> void:
	_clear()
	p.closed.connect(show_list)
	_box = p
	add_child(p)


# A roster member as a button: its sprite and level.
func _member_button(i: int) -> Button:
	var e: Dictionary = Game.roster[i]
	var role: Role = load(e.role) if ResourceLoader.exists(str(e.get("role", ""))) else null
	var b := Button.new()
	b.icon = role.look if role else null
	b.text = "Lv %d" % int(e.get("level", 1))
	b.tooltip_text = "%s, %s" % [str(e.get("name", "")), role.name if role else ""]
	return b


func _build_row(i: int, b: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.name = "Build%d" % i
	row.add_theme_constant_override(&"separation", 4)
	var role: Role = load(b.role) if ResourceLoader.exists(str(b.get("role", ""))) else null
	var pic := TextureRect.new()
	pic.texture = role.look if role else null
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(ICON, ICON)
	row.add_child(pic)
	var nm := Label.new()
	nm.name = "Name"
	nm.text = str(b.get("name", ""))
	nm.custom_minimum_size.x = 90
	row.add_child(nm)
	var lv := Label.new()
	lv.text = "Lv %d · %d" % [int(b.get("level", 1)), Builds.spent(b)]
	lv.tooltip_text = "Level, skill points spent"
	row.add_child(lv)
	var bar := HBoxContainer.new()
	bar.name = "Bar"
	bar.add_theme_constant_override(&"separation", 1)
	for id in b.get("bar", []):
		var s := Skill.by_id(id)
		if s and s.icon():
			var t := TextureRect.new()
			t.texture = s.icon()
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.custom_minimum_size = Vector2(12, 12)
			t.tooltip_text = s.title()
			bar.add_child(t)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bar)
	for m in Game.roster.size():
		if Game.roster[m].get("role", "") == b.get("role", "x"):
			var go := _member_button(m)
			go.name = "Load%d" % m
			go.disabled = not Builds.fits(b, m)
			go.tooltip_text = "Load onto " + go.tooltip_text
			go.pressed.connect(func() -> void:
				if Builds.load_onto(b, m):
					Save.save()
					show_list())
			row.add_child(go)
	var edit := Button.new()
	edit.name = "Edit"
	edit.text = "Edit"
	edit.disabled = role == null
	edit.pressed.connect(func() -> void:
		var at := _first_of(b)
		if at >= 0:
			open_plan(at, b))
	row.add_child(edit)
	var del := Button.new()
	del.name = "Delete"
	del.text = "X"
	del.tooltip_text = "Delete"
	del.pressed.connect(func() -> void:
		Builds.forget(i)
		Save.save()
		show_list())
	row.add_child(del)
	return row


# The first roster member of b's class, or -1.
func _first_of(b: Dictionary) -> int:
	for m in Game.roster.size():
		if Game.roster[m].get("role", "") == b.get("role", "x"):
			return m
	return -1


# --- The plan

# The plan screen for roster member i: bare, or holding build b (edited under its name; or, for lettered build k, kept as that letter).
func open_plan(i: int, b: Dictionary = {}, k := -1) -> void:
	_clear()
	member = i
	letter = k
	_was = str(b.get("name", ""))
	plan = Builds.plan_unit(i, b)
	plan.hide()
	add_child(plan)
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skills = skill_screen()
	skills.pivot_offset_ratio = Vector2(0.5, 0.5)
	skills.scale = Vector2.ONE * FIT  # (the screen is a little taller than the HUD's room for it with the name row)
	screen.add_child(skills)
	add_child(screen)  # (in the tree, its nodes are ready)
	var bar := skills.heading.get_parent()  # its heading row (the copy's, not the HUD's) holds the name and Save, Reset; Close is Back
	title_edit = LineEdit.new()
	title_edit.name = "Title"
	title_edit.custom_minimum_size.x = 110
	title_edit.max_length = 24
	for st in [&"normal", &"focus", &"read_only"]:  # no taller than the buttons beside it: the screen has no height to spare
		var box: StyleBox = title_edit.get_theme_stylebox(st).duplicate()
		box.content_margin_top = 1.0
		box.content_margin_bottom = 1.0
		title_edit.add_theme_stylebox_override(st, box)
	title_edit.text = _was if _was else _next_name(plan)
	if k >= 0:  # a letter has no name: its letter
		title_edit.text = Builds.letter(k)
		title_edit.editable = false
		title_edit.custom_minimum_size.x = 28
	bar.add_child(title_edit)
	var pairs := [["Save", save_plan], ["Reset", reset_plan]]
	if k >= 0:
		pairs.insert(1, ["Use", use_plan])  # saved, and the build the member is in
	for pair in pairs:
		var btn := Button.new()
		btn.name = pair[0]
		btn.text = pair[0]
		btn.pressed.connect(pair[1])
		bar.add_child(btn)
	bar.move_child(skills.get_node("%SkillsClose"), -1)
	skills.unlocked.connect(func(s: Skill) -> void:
		if plan and plan.unlock(s):
			_refill())
	skills.raised.connect(func(s: Skill) -> void:
		if plan and plan.raise(s):
			_refill())
	skills.auto_specced.connect(func() -> void:
		if plan:
			plan.auto_spec()
			_refill())
	skills.visibility_changed.connect(func() -> void:
		if not skills.visible and not skills.aside and _box == screen:
			show_list.call_deferred())
	_box = screen
	hotbar = HBoxContainer.new()
	hotbar.name = "Hotbar"
	hotbar.add_theme_constant_override(&"separation", 1)
	hotbar.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hotbar.offset_top = -HOTBAR - 5.0
	hotbar.offset_bottom = -5.0
	screen.add_child(hotbar)
	skills.open(plan, plan.nick, true)
	skills.level_button.hide()  # (the debug level-up: a plan keeps its member's level)
	_fill_bar()


func _refill() -> void:
	skills.fill(plan.nick, true)
	skills.level_button.hide()
	_fill_bar()


# The plan's hotbar as slots (rebuilt as the plan's slots change): the build keeps its arrangement (Builds.KEYS "bar").
func _fill_bar() -> void:
	plan.sync_bar()  # (what it has newly learned takes a slot)
	var n := plan.bar_size()
	if hotbar.get_child_count() != n:
		for c in hotbar.get_children():
			hotbar.remove_child(c)
			c.queue_free()
		for i in n:
			var slot := SkillSlot.new()
			slot.name = "Slot%d" % i
			slot.set_square(true)
			slot.custom_minimum_size = Vector2.ONE * HOTBAR
			slot.dropped.connect(_on_slot_dropped)
			slot.cleared.connect(_on_slot_cleared)
			hotbar.add_child(slot)
	for slot: SkillSlot in hotbar.get_children():
		var i := slot.get_index()
		var s: Skill = plan.hotbar[i] if i < plan.hotbar.size() else null
		slot.set_state(i, s, plan.rank(s) if s else 0, false, false, false, not (s and s.pillar()), false, 2, plan.mods(s).label() if s else "", plan)
		var span: Skill = plan.skill_at(i) if not s else null
		slot.set_cover(span, span.slots_taken() if span else 0)
		slot.set_kind(plan.slot_kind(i), plan.slot_works(i))


func _on_slot_dropped(i: int, s: Skill, _from: int) -> void:
	if plan:
		plan.bar_place(s, i)
		_fill_bar()


func _on_slot_cleared(i: int) -> void:
	if plan:
		plan.bar_clear(i)
		_fill_bar()


# "<Class> <n>": the first not taken.
func _next_name(u: Unit) -> String:
	var base := u.role.name if u.role else "Build"
	var taken := Builds.all().map(func(b: Dictionary) -> String: return str(b.get("name", "")))
	var n := 1
	while "%s %d" % [base, n] in taken:
		n += 1
	return "%s %d" % [base, n]


# Saves the plan as a build, under the name in the box (replacing one of that name), and back to the list.
func save_plan() -> Dictionary:
	if letter >= 0:
		var made := Builds.record(plan.to_dict(), Builds.letter(letter))
		Builds.make(member, letter, made)
		Save.save()
		show_list()
		return made
	var title := title_edit.text.strip_edges()
	if title == "":
		title = _next_name(plan)
	var b := Builds.record(plan.to_dict(), title)
	if _was != "" and _was != title:  # renamed: the old one goes
		var old := Builds.all().map(func(x: Dictionary) -> String: return str(x.get("name", ""))).find(_was)
		Builds.forget(old)
	Builds.keep(b)
	Save.save()
	show_list()
	return b


# The lettered plan saved and its member put in it (Builds.swap_member()). False where the member's level can't pay for it.
func use_plan() -> bool:
	var m := member
	var k := letter
	var made := save_plan()
	return Builds.swap_member(m, k) and not made.is_empty()


# Every purchase taken back: the member's points to spend again.
func reset_plan() -> void:
	while plan.unspend() > 0:
		pass
	_refill()


func _unhandled_input(e: InputEvent) -> void:
	if Pad.back(e) and plan:
		get_viewport().set_input_as_handled()
		show_list()
