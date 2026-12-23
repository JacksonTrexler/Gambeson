class_name Builder
extends Control

# The screen every builder shares (skills, units, scenarios, UI: Scenes/Builders/, started by ./gskill, ./gunit, ./gscenario,
# ./gui or `Util/god build <kind>`). Across the top: what to start from, the name, Save and Add to game. On the left, the form
# for the thing (Form: every exported field, grouped, each explained by its script's own comment); on the right, a live
# preview; along the bottom: Back, a status line and Try it, the one primary action. Each builder says only what differs
# (the virtual functions below): what it builds, where it starts from, how it draws, saves and tries the thing.
# In portrait the preview sits above the form.
#
# History and drafts (the forge kit): every edit goes into one ForgeLog (history), so Ctrl+Z / Ctrl+Y (the pad: Select with LB / RB)
# undo and redo, and the History card rewinds to any event. What is being built is written to an autosave a moment after each edit
# and when Try it, Back or closing leaves, and the next time the builder opens it resumes there (Drafts). The keys are ForgeKeys' (Keys.gd).

const DRAFTS := Catalogue.DRAFTS
const HISTORY_ROWS := 60  # most events the History card lists (the latest)

@export_file("*.tscn") var back_scene := "res://Scenes/entry.tscn"
@export_file("*.tscn") var play_scene := "res://Scenes/arena_play.tscn"

var item: Object  # what's being built: a copy, never a shipped file itself, until it's saved
var form: Form
var start: OptionButton
var name_box: LineEdit
var preview: VBoxContainer
var note: Label
var body: BoxContainer
var form_scroll: ScrollContainer
var preview_card: PanelContainer
var try_button: Button
var project_button: Button
var entries: Array[Catalogue.Entry] = []
var history := ForgeLog.new()  # every edit of item, in order (undo, redo, rewind, the recipe)
var undo_button: Button
var redo_button: Button
var history_list: ItemList
var history_filter: LineEdit
var _dirty := false
var _save_timer: Timer
var _unsaved := false  # an edit the autosave hasn't taken yet


# --- What each builder says

func kind() -> String:
	return "thing"


func title() -> String:
	return "%s builder" % kind().capitalize()


# What Start from's first entry (blank()) is called.
func blank_label() -> String:
	return "Blank"


# What Start from offers, after blank_label().
func starts() -> Array[Catalogue.Entry]:
	return []


func blank() -> Object:
	return null


# Whether what's being built is written to the autosave and resumed (not for a builder that edits the game's live settings).
func keeps_drafts() -> bool:
	return true


# The thing an autosave holds, as the thing to edit now (a unit saved as a scene is instanced again; the rest are used as loaded).
func resume_item(o: Resource) -> Object:
	return adopt(o) if o is PackedScene else o


# A copy of what was picked to start from, to edit freely (the file it came from stays as it was).
func adopt(o: Object) -> Object:
	return ForgeLog.deep(o) if o is Resource else o


func form_options() -> Dictionary:
	return {}


# Whether an edit to prop redraws the preview (the UI builder's theme edits show live without one).
func redraws_on(_prop: StringName) -> bool:
	return true


# Adds what the generic form can't say well to it (a builder's own section), after it's built.
func extend_form(_f: Form) -> void:
	pass


func item_name() -> String:
	return str(item.get("name")) if item and "name" in item else ""


func set_item_name(t: String) -> void:
	if item and "name" in item:
		item.set("name", t)


# The preview, drawn afresh into `box` after each edit.
func draw_preview(_box: VBoxContainer) -> void:
	pass


# What would stop it working or saving, one short line each (shown in the status line; Try it and Save wait on none).
func problems() -> PackedStringArray:
	return PackedStringArray() if item_name().strip_edges() != "" else PackedStringArray(["Needs a name"])


# Saves it as a draft (user://builders/<kind>s): returns the path, or "".
func save_draft() -> String:
	return ""


# Saves it into the game's own folders (a run from the source only): returns the path, or "".
func add_to_project() -> String:
	return ""


func try_it() -> void:
	pass


# --- The shell

func _ready() -> void:
	theme = Ui.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Ui.BACKDROP
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.name = &"Frame"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 4)
	add_child(margin)
	var column := VBoxContainer.new()
	column.name = &"Column"
	column.add_theme_constant_override(&"separation", 3)
	margin.add_child(column)
	column.add_child(_top_bar())
	body = BoxContainer.new()
	body.name = &"Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 4)
	column.add_child(body)
	form_scroll = ScrollContainer.new()
	form_scroll.name = &"Form"
	form_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	form_scroll.size_flags_stretch_ratio = 1.4
	form_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	form_scroll.follow_focus = true  # a pad or Tab walking the form brings each field into view
	body.add_child(form_scroll)
	preview_card = PanelContainer.new()
	preview_card.name = &"Preview"
	preview_card.theme_type_variation = &"Card"
	preview_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pscroll := ScrollContainer.new()
	pscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pscroll.follow_focus = true
	preview_card.add_child(pscroll)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override(&"separation", 3)
	pscroll.add_child(side)
	preview = VBoxContainer.new()
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.add_theme_constant_override(&"separation", 3)
	side.add_child(preview)
	_history_card(side)
	body.add_child(preview_card)
	column.add_child(_bottom_bar())
	resized.connect(_relayout)
	_relayout()
	Pad.watch(self, func() -> Control: return self)
	ForgeKeys.register()
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.timeout.connect(flush)
	add_child(_save_timer)
	tree_exiting.connect(flush)
	var was := _resume()
	show_item(was if was != null else blank())
	_history_changed()


func _top_bar() -> Control:
	var top := HBoxContainer.new()
	top.name = &"Top"
	top.add_theme_constant_override(&"separation", 3)
	top.add_child(Form.label(title(), &"Title"))
	start = OptionButton.new()
	start.tooltip_text = "Start from"
	start.custom_minimum_size.x = 70
	start.fit_to_longest_item = false
	start.item_selected.connect(_start_from)
	top.add_child(start)
	name_box = LineEdit.new()
	name_box.placeholder_text = "Name"
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.custom_minimum_size.x = 60
	name_box.text_changed.connect(func(t: String) -> void:
		set_item_name(t)
		_changed(&"name"))
	top.add_child(name_box)
	var save_button := Form.button("Save", _save)
	save_button.tooltip_text = "Save a draft (Ctrl+S)"
	top.add_child(save_button)
	project_button = Form.button("Add to game", _add)
	project_button.tooltip_text = "Write it into the game's own folders (Ctrl+Shift+S)"
	project_button.visible = Catalogue.source_run()
	top.add_child(project_button)
	_list_starts()
	return top


func _bottom_bar() -> Control:
	var bottom := HBoxContainer.new()
	bottom.name = &"Bottom"  # Try it is the one primary action, last on the right; Back and the status line stay quiet beside it
	bottom.add_theme_constant_override(&"separation", 3)
	bottom.add_child(Form.button("Back", back))
	undo_button = Form.button("Undo", undo)
	undo_button.tooltip_text = "Ctrl+Z"
	bottom.add_child(undo_button)
	redo_button = Form.button("Redo", redo)
	redo_button.tooltip_text = "Ctrl+Y"
	bottom.add_child(redo_button)
	note = Form.label("", &"Muted")
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.clip_text = true
	bottom.add_child(note)
	try_button = Form.button("Try it", _try)
	try_button.tooltip_text = "Ctrl+Enter"
	try_button.theme_type_variation = &"Primary"
	try_button.set_meta(Pad.FIRST, true)
	bottom.add_child(try_button)
	return bottom


func _list_starts() -> void:
	start.clear()
	start.add_item(blank_label())
	entries = starts()
	for e in entries:
		start.add_item(e.label)


func _start_from(i: int) -> void:
	var before := ForgeLog.state(item)
	show_item(blank() if i == 0 else adopt(entries[i - 1].get_value()))
	_new_base(before, start.get_item_text(i))


# The whole thing replaced (Start from): one event holding all of it, so undo brings the old one back.
func _new_base(before: Dictionary, label: String) -> void:
	history.seal()
	history.record(ForgeLog.BASE, before, ForgeLog.state(item), "Start from", [label])
	_autosave_soon()


# Puts o in the form and the preview.
func show_item(o: Object) -> void:
	item = o
	name_box.text = item_name()
	_make_form()
	_redraw()


# The form for item, as the builder lays it out (open cards kept when there was a form before).
func _make_form() -> void:
	var opts := form_options()
	var scroll := 0
	if form:
		opts.open = form.open_headings()
		scroll = form_scroll.scroll_vertical
		form.queue_free()
	form = Form.new(item, opts)
	form.log = history
	extend_form(form)
	form.edited.connect(_changed)
	form_scroll.add_child(form)
	if scroll > 0:
		(func() -> void: form_scroll.scroll_vertical = scroll).call_deferred()


func _changed(prop: StringName) -> void:
	if form:
		if prop == &"name":
			form.note_all()  # (the name box: whichever field a builder keeps the name in)
		else:
			form.note(prop)  # (an edit made outside the form's own fields: the history hears of it here)
	_autosave_soon()
	if not redraws_on(prop):
		return
	if not _dirty:
		_dirty = true
		_redraw.call_deferred()


func _redraw() -> void:
	_dirty = false
	for c in preview.get_children():
		c.queue_free()
	draw_preview(preview)
	var bad := problems()
	note.text = bad[0] if not bad.is_empty() else ""
	note.add_theme_color_override(&"font_color", Ui.FOE if not bad.is_empty() else Ui.MUTED)
	try_button.disabled = not bad.is_empty()


func say(t: String) -> void:
	note.text = t
	note.add_theme_color_override(&"font_color", Ui.MUTED)


func _save() -> void:
	if not problems().is_empty():
		return
	var p := save_draft()
	if p:
		Drafts.write_sidecars(p, kind(), item, history)
	say("Saved " + p if p else "Couldn't save")
	Catalogue.refresh()
	_list_starts()


func _add() -> void:
	if not problems().is_empty():
		return
	var p := add_to_project()
	if p and not p.contains(" and "):
		Drafts.write_sidecars(p, kind(), item, history)
	say("Added " + p if p else "Couldn't add it to the game")
	Catalogue.refresh()
	_list_starts()


func _try() -> void:
	if problems().is_empty():
		flush()
		try_it()


# Plays an arena of this setup, coming back to this builder (with the work as it was: the autosave) from the battle's menu button.
func play(setup: ArenaSetup) -> void:
	flush()
	Arena.chosen = setup
	if play_scene and is_inside_tree():
		get_tree().scene_changed.connect(_menu_back.bind(scene_file_path), CONNECT_ONE_SHOT)
		get_tree().change_scene_to_file(play_scene)


static func _menu_back(path: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var hud := tree.get_first_node_in_group(&"hud") if tree else null
	if hud and path:
		hud.set(&"menu_scene", path)


func back() -> void:
	flush()
	if back_scene and is_inside_tree():
		get_tree().change_scene_to_file(back_scene)


# --- History and drafts

# Takes back the last edit, or does it again.
func undo() -> void:
	_travelled(history.undo(item), "Undid")


func redo() -> void:
	_travelled(history.redo(item), "Redid")


# Goes to the state after `to` events (0: as it started).
func rewind(to: int) -> void:
	var from := history.cursor
	history.rewind(item, to)
	if history.cursor != from:
		_after_history()
		say("Back to %s" % history.events[history.cursor - 1].t if history.cursor > 0 else "Back to the start")


func _travelled(e: Dictionary, verb: String) -> void:
	if e.is_empty():
		return
	_after_history()
	say("%s %s" % [verb, e.t])


# The form, name, preview and drafts as the thing is now (the history wrote its values back).
func _after_history() -> void:
	set_item_name(item_name())  # (a name kept in two places is put right in both)
	name_box.text = item_name()
	_make_form()
	_redraw()
	_autosave_soon()


# Starts over from blank; the work so far stays as the autosave's .prev.
func new_item() -> void:
	flush()
	Drafts.retire(kind())
	_use(ForgeLog.new())
	start.select(0)
	show_item(blank())
	_history_changed()
	say("New")


# The history this builder keeps now.
func _use(h: ForgeLog) -> void:
	if history.changed.is_connected(_history_changed):
		history.changed.disconnect(_history_changed)
	history = h
	history.changed.connect(_history_changed)


# What was left in the autosave, as the thing to edit, its history made current (or begun from it when the history doesn't replay to it).
func _resume() -> Object:
	_use(history)
	if not keeps_drafts():
		return null
	Drafts.migrate_old()
	var res := Drafts.load_item(kind())
	var o := resume_item(res) if res else null
	if o == null:
		return null
	var h := Drafts.load_log(kind())
	if h == null or not _replays_to(h, o):
		h = ForgeLog.new()
		h.record(ForgeLog.BASE, ForgeLog.state(o), ForgeLog.state(o), "Start from", ["Draft"])
	_use(h)
	return o


# Whether h, replayed on a blank, makes o.
func _replays_to(h: ForgeLog, o: Object) -> bool:
	var fresh := rebuilt(h)
	var same := ForgeLog.same_state(fresh, o)
	if fresh is Node and fresh != o:
		fresh.free()
	return same


# A thing made again from a log's events on blank(): what replaying builds.
func rebuilt(h: ForgeLog) -> Object:
	var fresh := blank()
	h.replay(fresh)
	return fresh


func _autosave_soon() -> void:
	if keeps_drafts() and not history.events.is_empty() and _save_timer and is_inside_tree():
		_unsaved = true
		_save_timer.start(ForgeTuning.current().autosave_delay)


# Writes the autosave now, if an edit is waiting to be (Try it, Back and closing do).
func flush() -> void:
	if _save_timer:
		_save_timer.stop()
	if _unsaved and keeps_drafts() and item != null and is_instance_valid(item):
		_unsaved = not Drafts.save(kind(), item, history)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush()


# The History card: each event a row (its title and values); a row picks where to rewind to, Start the beginning.
func _history_card(into: Control) -> void:
	var box := Form.section(into, "History", false)
	history_filter = LineEdit.new()
	history_filter.placeholder_text = "Filter"
	history_filter.clear_button_enabled = true
	history_filter.text_changed.connect(func(_t: String) -> void: _history_changed())
	box.add_child(history_filter)
	history_list = ItemList.new()
	history_list.auto_height = true
	history_list.max_text_lines = 1
	history_list.allow_reselect = true
	history_list.item_selected.connect(func(i: int) -> void: rewind(int(history_list.get_item_metadata(i))))
	box.add_child(history_list)


func _history_changed() -> void:
	if history_list == null:
		return
	undo_button.disabled = not history.can_undo()
	redo_button.disabled = not history.can_redo()
	history_list.clear()
	var words := history_filter.text.strip_edges().to_lower()
	history_list.add_item("Start")
	history_list.set_item_metadata(0, 0)
	for i in range(maxi(0, history.events.size() - HISTORY_ROWS), history.events.size()):
		var e := history.events[i]
		var text := "%s: %s" % [e.t, ", ".join(PackedStringArray(e.v))] if not e.v.is_empty() else str(e.t)
		if words != "" and not text.to_lower().contains(words):
			continue
		var at := history_list.add_item(text)
		history_list.set_item_metadata(at, i + 1)
		history_list.set_item_tooltip(at, text)
		if i >= history.cursor:
			history_list.set_item_custom_fg_color(at, Ui.MUTED)  # undone: redo brings it back


# The forge's keys (ForgeKeys, Scripts/Builders/Keys.gd): the Ctrl (Cmd) chords are heard before the focused field, so typing doesn't stop them; the rest (a bare key, a pad
# button) only when no field took it.
func _shortcut_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k and k.is_command_or_control_pressed() and _do(ForgeKeys.action_of(e)):
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if Pad.back(e):
		get_viewport().set_input_as_handled()
		back()
	elif _do(ForgeKeys.action_of(e)):
		get_viewport().set_input_as_handled()


# Does a forge action: whether it was one.
func _do(action: StringName) -> bool:
	match action:
		&"forge_save":
			_save()
		&"forge_add":
			if project_button.visible:
				_add()
		&"forge_try":
			_try()
		&"forge_undo":
			undo()
		&"forge_redo":
			redo()
		&"forge_new":
			new_item()
		&"forge_back":
			back()
		&"forge_search":
			start.show_popup()
		&"forge_section_next":
			step_section(1)
		&"forge_section_prev":
			step_section(-1)
		_:
			return false
	return true


# Opens the next (or previous) card of the form and brings it into view, the focus on its heading.
func step_section(dir: int) -> void:
	var cards := form.cards()
	if cards.is_empty():
		return
	var at := -1
	var held := get_viewport().gui_get_focus_owner()
	for i in cards.size():
		if held != null and cards[i].is_ancestor_of(held):
			at = i
	var card := cards[posmod(at + dir, cards.size())] if at >= 0 else cards[0 if dir > 0 else cards.size() - 1]
	for head: Button in card.find_children("*", "Button", true, false):
		if head.toggle_mode:
			head.button_pressed = true
			head.grab_focus()
		break
	form_scroll.ensure_control_visible(card)


func _relayout() -> void:
	if body:
		body.vertical = size.y > size.x
		preview_card.size_flags_stretch_ratio = 0.7 if body.vertical else 1.0  # portrait: a third of the height, the form the rest
		if body.vertical:  # portrait: the preview above the form
			body.move_child(preview_card, 0)
		else:
			body.move_child(form_scroll, 0)


# Writes r to dir/<id>.<ext> (making the folder): the path, or "" if it couldn't.
static func write(r: Resource, dir: String, id: String, ext := "tres") -> String:
	if id == "":
		return ""
	DirAccess.make_dir_recursive_absolute(dir)
	var path := "%s/%s.%s" % [dir, id, ext]
	return path if ResourceSaver.save(r, path) == OK else ""


# A small flat arena: a player side and a foe side, for Try it.
static func trial(player: Array[PackedScene], foes: ArenaSide, size := Vector2i(18, 12)) -> ArenaSetup:
	var s := ArenaSetup.new()
	s.name = "Trial"
	s.size = size
	s.seed = 7
	var me := ArenaSide.new()
	me.faction = load("res://Factions/lancin.tres")
	me.scenes = player
	me.count = player.size()
	me.player = true
	s.sides.assign([me, foes])
	return s
