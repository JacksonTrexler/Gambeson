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
#
# Problems are signals (check(): ContentCheck's, one rule set): a red or amber mark beside the field, a count on Save, Add to game and Try it, and
# Try it and Add to game wait while any is bad; the word shows on hover or focus, the status line holds only the count and the last action.
# Expanded options (expanded(): the props behind the forge's key, Expanded.open()) are greyed behind a lock; a save with one off its default is Keyed.
# In a ForgeShell the bars (top, bottom) are the shell's, one set for every tab (`shell`); each builder keeps only its body.

const HISTORY_ROWS := 60  # most events the History card lists (the latest)

@export_file("*.tscn") var back_scene := "res://Scenes/entry.tscn"
@export_file("*.tscn") var play_scene := Scenario.ARENA_MAP  # a map: Play.go lays it with its HUD (the *_play wrappers are gone, w97-scenarios)

var shell: Control  # (a ForgeShell: typed Control, since ForgeShell names Builder back) the shell hosting this builder (set before it enters the tree): the bars and the way back are shared
var item: Object  # what's being built: a copy, never a shipped file itself, until it's saved
var form: Form
var start: StartButton
var name_box: LineEdit
var preview: VBoxContainer
var note: Label
var body: BoxContainer
var form_scroll: ScrollContainer
var preview_card: PanelContainer
var try_button: Button
var project_button: Button
var save_button: Button
var title_label: Label
var name_mark: Label
var top: Control
var bottom: Control
var entries: Array[Catalogue.Entry] = []
var history := ForgeLog.new()  # every edit of item, in order (undo, redo, rewind, the recipe)
var refused: Array[Dictionary] = []  # the words a rebuild's recipe said that its verbs refused ({line, why, near})
var undo_button: Button
var redo_button: Button
var history_list: ItemList
var history_filter: LineEdit
var _dirty := false
var _save_timer: Timer
var _unsaved := false  # an edit the autosave hasn't taken yet
var _last := ""  # the last action, as the status line says it ("Saved")
var _found: Array = []  # check()'s problems as of the last drawing
var _bad_was := {}  # prop -> true: the bad marks as of the drawing before (a new one sounds forge_bad, the last one going forge_good)
var _judged := false
var _start_at := 0  # what Start from holds for this builder
var author := "person"  # who is making it: an agent driving the forge passes ForgeEditor.AGENT (ai = true, ?? on the shown name); a person's name stays as typed
var _tool_bad := 0  # what the Util tool's `check` found after the last Add to game (ForgeEditor.verify): added to the Add to game badge until the next edit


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


# What the autosave remembers of where the thing was copied from ({} when it was not: Drafts.ref_path), and the restoring of it on resume.
func draft_ref() -> Dictionary:
	return {}


func resume_ref(_ref: Dictionary) -> void:
	pass


# The thing an autosave holds, as the thing to edit now (a unit saved as a scene is instanced again; the rest are used as loaded).
func resume_item(o: Resource) -> Object:
	return adopt(o) if o is PackedScene else o


# A copy of what was picked to start from, to edit freely (the file it came from stays as it was).
func adopt(o: Object) -> Object:
	return ForgeLog.deep(o) if o is Resource else o


func form_options() -> Dictionary:
	return {}


# What the form edits: the thing, or (a tab of a forge editing a part of one thing) a resource it holds (Soulforge's Persona: the unit's bio).
func form_target() -> Object:
	return item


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


# The forge this builder belongs to (the expanded options' gate, Expanded.open()); a shell that names one overrides it.
func forge_id() -> StringName:
	return shell.forge if shell and shell.forge != &"" else &""


# The props behind the forge's key: greyed with a lock until Expanded.open(), and a save with one off its default is Keyed.
func expanded() -> Array[StringName]:
	return []


# What ContentCheck calls what is being built ("skill", "unit"...; "" if it has no rules of its own: only a name is wanted) and the path it would be filed at
# (user:// a player's, res:// the game's).
func check_kind() -> String:
	return ""


func check_path() -> String:
	return "%s/%s.tres" % [Content.user_dir(StringName(kind())), Catalogue.id_of(item_name())] if Content.KINDS.has(StringName(kind())) else ""


# The shown names of other player content to stay unique against (ContentCheck.problems' `others`).
func others() -> Array:
	return []


# What is wrong with it, as ContentCheck.Problem (prop, level bad or warn, a word or two): a mark beside the field, a count on the buttons. A builder
# adds its own to the rules for what it builds.
func check() -> Array:
	if check_kind() != "":
		return ContentCheck.problems(check_kind(), item, check_path(), others())
	var out: Array = []
	if item_name().strip_edges() == "":
		out.append(ContentCheck.Problem.new("name", "no name"))
	return out


# The words of the bad problems: what Try it and Add to game wait on.
func problems() -> PackedStringArray:
	var out := PackedStringArray()
	for p: ContentCheck.Problem in check():
		if p.level == "bad":
			out.append(p.word)
	return out


# Saves it as a draft (user://builders/<kind>s): returns the path, or "".
func save_draft() -> String:
	return ""


# Saves it into the game's own folders (a run from the source), or publishes it as the player's own content (in a game): the path, or "".
func add_to_project() -> String:
	return ""


# What the Icon tab draws for this thing: {kind, id, tags, mark} as IconBuilder.open() takes them, {} for a builder with no icon (or no name yet).
func icon_owner() -> Dictionary:
	return {}


# Whether Add to game does anything here: by default only a run from the source, a forge that publishes to user:// says yes.
func can_add() -> bool:
	return Catalogue.source_run()


func try_it() -> void:
	pass


# --- The shell

func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.name = &"Column"
	column.add_theme_constant_override(&"separation", 3)
	if shell:  # the shell's frame holds it, and lends it the bars
		column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(column)
		shell.lend(self)
	else:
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
		margin.add_child(column)
		make_bars()
		column.add_child(top)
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
	Chrome.sweep(form_scroll)  # on a phone every control in it, hand-built or from a helper, has the finger text and tap size
	body.add_child(form_scroll)
	preview_card = PanelContainer.new()
	preview_card.name = &"Preview"
	preview_card.theme_type_variation = &"Card"
	Chrome.keep(preview_card)  # a fixed-height card that scrolls: its text is the phone's size, its taps keep their design sizes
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
	if not shell:
		column.add_child(bottom)
		Pad.watch(self, func() -> Control: return self)
		Chrome.watch(self, func() -> Array: return [top, bottom])
	resized.connect(_relayout)
	_relayout()
	ForgeKeys.register()
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.timeout.connect(flush)
	add_child(_save_timer)
	tree_exiting.connect(flush)
	var was := _resume()
	show_item(was if was != null else blank())
	_history_changed()


# The one that answers the bars: this builder, or the one a shell shows now.
func me() -> Builder:
	return shell.current if shell and shell.current else self


# Makes the top and bottom bars (every control answers `me()`, so a shell's one set serves every tab).
func make_bars() -> void:
	top = _top_bar()
	bottom = _bottom_bar()


# Uses another builder's bars (a shell's: one top, one bottom for every tab).
func share(from: Builder) -> void:
	for prop in [&"top", &"bottom", &"start", &"name_box", &"name_mark", &"title_label", &"save_button", &"project_button", &"undo_button", &"redo_button", &"note", &"try_button"]:
		set(prop, from.get(prop))


# The bars show this builder: its title, Start from, name, history and problems (a shell calls it when a tab comes up).
func present() -> void:
	title_label.text = title()
	project_button.visible = can_add()
	_list_starts()
	name_box.text = item_name()
	_history_changed()
	_judge()


func _top_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.name = &"Top"
	bar.add_theme_constant_override(&"separation", 3)
	title_label = Form.label(title(), &"Title")
	bar.add_child(title_label)
	start = StartButton.new()
	start.tooltip_text = "Start from"
	start.custom_minimum_size.x = 70
	start.pressed.connect(func() -> void: me().open_starts())
	start.item_selected.connect(func(i: int) -> void: me()._start_from(i))
	bar.add_child(start)
	name_box = LineEdit.new()
	name_box.placeholder_text = "Name"
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.custom_minimum_size.x = 60
	name_box.text_changed.connect(func(t: String) -> void:
		me().set_item_name(t)
		me()._changed(&"name"))
	bar.add_child(name_box)
	name_mark = Form.label("", &"")
	name_mark.mouse_filter = Control.MOUSE_FILTER_STOP
	name_mark.visible = false
	name_box.focus_entered.connect(func() -> void: Form.show_word(name_mark, true))
	name_box.focus_exited.connect(func() -> void: Form.show_word(name_mark, false))
	bar.add_child(name_mark)
	save_button = Form.button("Save", func() -> void: me()._save())
	save_button.tooltip_text = "Ctrl+S"
	bar.add_child(save_button)
	project_button = Form.button("Add to game", func() -> void: me()._add())
	project_button.tooltip_text = "Ctrl+Shift+S"
	project_button.visible = can_add()
	bar.add_child(project_button)
	_list_starts()
	return bar


func _bottom_bar() -> Control:
	var bar := HBoxContainer.new()
	bar.name = &"Bottom"  # Try it is the one primary action, last on the right; Back and the status line stay quiet beside it
	bar.add_theme_constant_override(&"separation", 3)
	bar.add_child(Form.button("Back", func() -> void: me().back()))
	undo_button = Form.button("Undo", func() -> void: me().undo())
	undo_button.tooltip_text = "Ctrl+Z"
	bar.add_child(undo_button)
	redo_button = Form.button("Redo", func() -> void: me().redo())
	redo_button.tooltip_text = "Ctrl+Y"
	bar.add_child(redo_button)
	note = Form.label("", &"Muted")
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.clip_text = true
	bar.add_child(note)
	try_button = Form.button("Try it", func() -> void: me()._try())
	try_button.tooltip_text = "Ctrl+Enter"
	try_button.theme_type_variation = &"Primary"
	try_button.set_meta(Pad.FIRST, true)
	bar.add_child(try_button)
	return bar


func _list_starts() -> void:
	start.clear()
	start.add_item(blank_label())
	entries = starts()
	for e in entries:
		start.add_item(e.label)
	start.select(clampi(_start_at, 0, start.item_count - 1))


# The Picker over what Start from offers (the blank first, pinned).
func open_starts() -> Picker:
	var all: Array = []
	var blank_entry := Catalogue.Entry.new(blank_label(), "", func() -> Variant: return null)
	blank_entry.id = "blank"
	blank_entry.pin = true
	all.append(blank_entry)
	all.append_array(entries)
	return Picker.open(start, all, func(e: Catalogue.Entry) -> void:
		var i := entries.find(e) + 1
		start.select(i)
		start.item_selected.emit(i), {scope = &"Start", current = start.get_item_text(start.selected)})


func _start_from(i: int) -> void:
	_start_at = i
	start.select(i)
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
	if not expanded().is_empty():
		opts.expanded = expanded()
		opts.unlocked = Expanded.open(me().forge_id())
	if shell:
		opts.jumps = shell.tools()
	var scroll := 0
	if form:
		opts.open = form.open_headings()
		scroll = form_scroll.scroll_vertical
		form.queue_free()
	form = Form.new(form_target(), opts)
	form.log = history
	extend_form(form)
	form.edited.connect(_changed)
	form.jump.connect(_jump)
	form_scroll.add_child(form)
	if scroll > 0:
		(func() -> void: form_scroll.scroll_vertical = scroll).call_deferred()


# Builds it from a recipe's text with no screen (Util/recipe.gd, `god build <kind> --recipe <file>`): blank(), then each event applied in order.
# False if the text is not a recipe.
# A recipe with words (a verb's `say` line, a words recipe) goes through ops_for(): gates checked, each refusal in `refused` ({line, why, near}).
func rebuild(text: String) -> bool:
	refused.clear()
	if ForgeLog.says(text):
		var fresh := blank()
		var h := ForgeLog.new()
		var ops := ops_for(fresh, h)
		if ops == null or not ForgeLog.apply_recipe(fresh, text, ops):
			if fresh is Node:
				fresh.free()
			return false
		item = fresh
		history = h
		refused.assign(ops.refused)
		return true
	var h := ForgeLog.from_recipe(text)
	if h == null:
		return false
	item = blank()
	h.replay(item)
	history = h
	return true


# Opens a recipe's text in the forge as the thing and its history (a tile god tile made, opened in the Tile tab): undo, redo, rewind and the
# History card walk its events. False, and nothing changed, if it is not a recipe.
func open_recipe(text: String) -> bool:
	var old := history
	if not rebuild(text):
		return false
	if old.changed.is_connected(_history_changed):
		old.changed.disconnect(_history_changed)
	_use(history)
	show_item(item)
	_history_changed()
	return true


# The verbs on o recording into h (Ops: Scripts/Forge/Ops.gd), or null for a builder with none yet.
func ops_for(_o: Object, _h: ForgeLog) -> Ops:
	return null


func _changed(prop: StringName) -> void:
	_tool_bad = 0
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
	_judge()


# Whether this builder is the one the bars show (always, outside a shell).
func _live() -> bool:
	return shell == null or shell.current == self


# Checks it (check()): a mark on each field with a problem, the count on the buttons and the status line, Try it and Add to game waiting on a bad one.
# A new bad mark sounds forge_bad, the last one going forge_good (not when it is first drawn).
func _judge() -> void:
	_found = check()
	if form:
		form.clear_marks()
	var bad := 0
	var warn := 0
	var now := {}
	var name_level := ""
	var name_word := ""
	for p: ContentCheck.Problem in _found:
		if p.level == "bad":
			bad += 1
			now[p.prop + "/" + p.word] = true
		else:
			warn += 1
		if form and form.mark(StringName(p.prop), p.level, p.word):
			continue
		if p.prop == "name" and name_level != "bad":
			name_level = p.level
			name_word = p.word
	if _judged and _live():
		if bad > 0 and now.keys().any(func(k: String) -> bool: return k not in _bad_was):
			Feedback.fire(&"forge_bad")
		elif bad == 0 and not _bad_was.is_empty():
			Feedback.fire(&"forge_good")
	_bad_was = now
	_judged = true
	if not _live():
		return
	name_mark.visible = name_level != ""
	if name_level != "":
		name_mark.set_meta(&"level", name_level)
		name_mark.tooltip_text = name_word
		name_mark.add_theme_color_override(&"font_color", Ui.FOE if name_level == "bad" else Form.WARN)
		Form.show_word(name_mark, name_box.has_focus())
	badge(save_button, "Save", bad)
	badge(project_button, "Add to game", bad + _tool_bad)
	badge(try_button, "Try it", bad)
	save_button.disabled = item_name().strip_edges() == ""
	project_button.disabled = bad > 0
	try_button.disabled = bad > 0
	_status(bad, warn)


# A button's label with the count of problems after it.
static func badge(b: Button, text: String, n: int) -> void:
	b.text = text if n == 0 else "%s (%d)" % [text, n]


# The status line: the count of problems, then the last action.
func _status(bad: int, warn: int) -> void:
	var parts := PackedStringArray()
	if bad + _tool_bad > 0:
		parts.append("%d bad" % (bad + _tool_bad))
	if warn > 0:
		parts.append("%d warn" % warn)
	if _last != "":
		parts.append(_last)
	note.text = "  ".join(parts)
	note.add_theme_color_override(&"font_color", Ui.FOE if bad > 0 else Ui.MUTED)


func say(t: String) -> void:
	_last = t
	if note and _live():
		var bad := _found.filter(func(p: ContentCheck.Problem) -> bool: return p.level == "bad").size()
		_status(bad, _found.size() - bad)


# Whether any expanded option is off what blank() starts it with; such a save is Keyed (R27). It stays Keyed once it is.
func _keyed() -> bool:
	var opened := expanded()
	if opened.is_empty():
		return false
	var fresh := defaults()
	var off := opened.any(func(prop: StringName) -> bool: return not ForgeLog.same(ForgeLog.copy(fresh.get(prop)), item.get(prop)))
	if fresh is Node and fresh != item:
		fresh.free()
	if off:
		Content.mark_keyed(item)
	return off


# What expanded options are compared with: a thing as blank() makes it.
func defaults() -> Object:
	return blank()


func _save() -> void:
	if item_name().strip_edges() == "":
		return
	_keyed()
	var p := save_draft()
	if p:
		Drafts.write_sidecars(p, kind(), item, history)
		Feedback.fire(&"forge_save")
	say("Saved" if p else "Not saved")
	Catalogue.refresh()
	_list_starts()


func _add() -> void:
	if not problems().is_empty():
		return
	var p := add_now()
	if p:
		Feedback.fire(&"forge_save")
	say("Added" if p else "Not added")
	Catalogue.refresh()
	_list_starts()
	_judge()


# Add to game with no screen (a recipe replayed headless, god build --recipe): the path written, or "". The game's own file, a source run or the
# editor: the tool that covers it then checks the project, its problem count the badge's.
func add_now() -> String:
	if not problems().is_empty():
		return ""
	ForgeEditor.credit(item, author)
	_keyed()
	var p := add_to_project()
	if p and not p.contains(" and "):
		Drafts.write_sidecars(p, kind(), item, history)
	_tool_bad = maxi(0, ForgeEditor.verify(kind())) if p != "" and p.begins_with(ForgeEditor.root) and Catalogue.source_run() else 0
	return p


func _try() -> void:
	if problems().is_empty():
		flush()
		Feedback.fire(&"forge_try")
		try_it()


# Something was placed (a tile or a pixel painted): the kit's soft click, no oftener than ForgeTuning.place_gap.
static func placed() -> void:
	var now := Feedback.now()
	if now - _placed_at >= ForgeTuning.current().place_gap:
		_placed_at = now
		Feedback.fire(&"forge_place")


static var _placed_at := -INF


# Plays an arena of this setup, coming back to this builder (with the work as it was: the autosave) from the battle's menu button.
func play(setup: ArenaSetup) -> void:
	flush()
	if play_scene and ForgeEditor.play_try(setup, play_scene):  # (in the editor's own process: the editor plays it, the arena reads user://forge/try.tres)
		return
	Arena.chosen = setup
	if play_scene and is_inside_tree():
		get_tree().scene_changed.connect(_menu_back.bind(shell.scene_file_path if shell else scene_file_path), CONNECT_ONE_SHOT)
		Play.go(get_tree(), play_scene)


static func _menu_back(path: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var hud := tree.get_first_node_in_group(&"hud") if tree else null
	if hud and path:
		hud.set(&"menu_scene", path)


func back() -> void:
	flush()
	if shell:
		shell.back()
	elif back_scene and is_inside_tree():
		get_tree().change_scene_to_file(back_scene)


# A field asked to leave for a tool (a Cue's Sound Lab, an icon's drawing tab): the shell hosts it and returns here.
func _jump(tool: StringName, prop: StringName) -> void:
	if shell:
		flush()
		shell.jump(self, tool, prop)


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
	_start_at = 0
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
	resume_ref(Drafts.load_ref(kind()))  # (after _replays_to: it builds a blank(), which forgets where the thing came from)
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
		_unsaved = not Drafts.save(kind(), item, history, draft_ref())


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
	if _live():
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
	if not is_visible_in_tree():  # (a tab of a shell that isn't showing)
		return
	var k := e as InputEventKey
	if k and k.is_command_or_control_pressed() and _do(ForgeKeys.action_of(e)):
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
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
			open_starts()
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
	if ResourceSaver.save(r, path) != OK:
		return ""
	ForgeEditor.scan(path)  # (the editor looks for it when this is its own process)
	return path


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
