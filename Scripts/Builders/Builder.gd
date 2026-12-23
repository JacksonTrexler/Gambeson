class_name Builder
extends Control

# The screen every builder shares (skills, units, scenarios, UI: Scenes/Builders/, started by ./gskill, ./gunit, ./gscenario,
# ./gui or `Util/god build <kind>`). Across the top: what to start from, the name, Save and Add to game. On the left, the form
# for the thing (Form: every exported field, grouped, each explained by its script's own comment); on the right, a live
# preview; along the bottom: Back, a status line and Try it, the one primary action. Each builder says only what differs
# (the virtual functions below): what it builds, where it starts from, how it draws, saves and tries the thing.
# In portrait the preview sits above the form.

const DRAFTS := Catalogue.DRAFTS

@export_file("*.tscn") var back_scene := "res://Scenes/entry.tscn"
@export_file("*.tscn") var play_scene := "res://Scenes/arena_play.tscn"

static var kept := {}  # kind -> the thing being built, kept while Try it plays it, so coming back finds the work as it was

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
var _dirty := false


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


# A copy of what was picked to start from, to edit freely (the file it came from stays as it was).
func adopt(o: Object) -> Object:
	return (o as Resource).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) if o is Resource else o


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
	preview = VBoxContainer.new()
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.add_theme_constant_override(&"separation", 3)
	pscroll.add_child(preview)
	body.add_child(preview_card)
	column.add_child(_bottom_bar())
	resized.connect(_relayout)
	_relayout()
	Pad.watch(self, func() -> Control: return self)
	var was: Variant = kept.get(kind())
	kept.erase(kind())
	show_item(was if was != null else blank())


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
	show_item(blank() if i == 0 else adopt(entries[i - 1].get_value()))


# Puts o in the form and the preview.
func show_item(o: Object) -> void:
	item = o
	name_box.text = item_name()
	if form:
		form.queue_free()
	form = Form.new(item, form_options())
	extend_form(form)
	form.edited.connect(_changed)
	form_scroll.add_child(form)
	_redraw()


func _changed(prop: StringName) -> void:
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
	say("Saved " + p if p else "Couldn't save")
	Catalogue.refresh()
	_list_starts()


func _add() -> void:
	if not problems().is_empty():
		return
	var p := add_to_project()
	say("Added " + p if p else "Couldn't add it to the game")
	Catalogue.refresh()
	_list_starts()


func _try() -> void:
	if problems().is_empty():
		try_it()


# Plays an arena of this setup, coming back to this builder (with the work as it was) from the battle's menu button.
func play(setup: ArenaSetup) -> void:
	kept[kind()] = item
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
	if back_scene and is_inside_tree():
		get_tree().change_scene_to_file(back_scene)


# Ctrl (Cmd on a Mac) with S saves a draft, with Shift adds it to the game; with Enter tries it. Typing in the name or a field
# doesn't stop them (shortcut input comes before the focused control sees a key).
func _shortcut_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not k.is_command_or_control_pressed():
		return
	match k.keycode:
		KEY_S:
			if k.shift_pressed:
				if project_button.visible:
					_add()
			else:
				_save()
		KEY_ENTER, KEY_KP_ENTER:
			_try()
		_:
			return
	get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if Pad.back(e):
		get_viewport().set_input_as_handled()
		back()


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
