class_name IconBuilder
extends Control

# The icon editor (R4; docs/plans/w94-pixel.md): a PixelCanvas on the icon of one thing (a skill, an item, an effect, a unit, a tile), with
# the icon as the game shows it beside it (IconView) and its strokes in a list that rewinds. Any forge mounts it as a tab:
#
#   var tab := IconBuilder.new()
#   tab.embedded = true               # no Back, no owner button: the forge's own shell has them
#   tab.open(&"skill", "hex")         # kind and id as Content knows them ("user:" before a player's); tags and mark are read off the thing
#   tab.saved.connect(func(path: String) -> void: ...)
#
# Run alone: `Util/god build icon` (Scenes/Builders/icon_builder.tscn) opens a Picker on the skills. It starts from the thing's icon, else
# the placeholder Util/icon.py would draw for its mark. Save writes the PNG to Content.icon_path(): the game's fixed path in a run from the
# source (the editor build), the player's folder in a built game, whatever the thing's id says for a player's own ("user:..."). A shipped
# icon in a built game is read, and saved as the player's copy. Each stroke is a ForgeLog event on the canvas; the log is the draft
# (user://forge/autosave/icon_<kind>_<id>.log.json), written a moment after each stroke and kept when the screen closes, so the next open resumes.

signal saved(path: String)

const DEFAULT_SIZE := Vector2i(32, 32)
const SIZES := {&"unit": Vector2i(20, 25)}  # a kind's icon size when it has none yet (Units/*.png are figures)
const HISTORY_ROWS := 40
const OWNER_KINDS: Array[StringName] = [&"skill", &"effect", &"item", &"unit", &"terrain"]  # the Content kinds that have an icon file (Content.KINDS); the owner picker's chips
const OWNER_CLASSES := {&"skill": &"Skill", &"effect": &"Effect", &"item": &"Item", &"terrain": &"Terrain"}  # kind -> Catalogue class (unit: Catalogue.units())

static var source := OS.has_feature("editor")  # a run that may write the game's own folders (a test sets it either way)
static var res_root := "res://"  # where "res://" paths are written (a test points it at a folder of its own: never a shipped icon)

@export_file("*.tscn") var back_scene := "res://Scenes/Forges/crucible.tscn"
var embedded := false
var kind: StringName = &""
var id := ""
var tags: Array = []
var mark := ""
var canvas: PixelCanvas
var view: IconView
var who: Button
var note: Label
var top: HBoxContainer  # Pick, Undo, Redo, the note, Save (a forge on a phone held wide lifts it into its tab row)
var history_list: ItemList
var undo_button: Button
var redo_button: Button
var save_button: Button
var body: BoxContainer
var back_button: Button
var owner_box: VBoxContainer  # embedded in a forge: the kind chips of the owner picker (who is its id button)
var _pick_kind: StringName = &"skill"  # the kind the chips show, and `who` lists
var _by_hand := false  # the owner was picked here, so a forge's tab switch (clear()) leaves it
var _timer: Timer
var _dirty := false


func _init() -> void:
	var column := VBoxContainer.new()
	column.name = &"Column"
	column.add_theme_constant_override(&"separation", 3)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 4
	column.offset_top = 4
	column.offset_right = -4
	column.offset_bottom = -4
	add_child(column)
	top = HBoxContainer.new()
	top.name = &"Top"
	top.add_theme_constant_override(&"separation", 3)
	back_button = Form.button("Back", back)
	top.add_child(back_button)
	who = Form.button("Pick", _choose)
	top.add_child(who)
	undo_button = Form.button("Undo", func() -> void: canvas.undo())
	undo_button.tooltip_text = "Ctrl+Z"
	redo_button = Form.button("Redo", func() -> void: canvas.redo())
	redo_button.tooltip_text = "Ctrl+Y"
	top.add_child(undo_button)
	top.add_child(redo_button)
	note = Form.label("", &"Muted")
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.clip_text = true
	top.add_child(note)
	save_button = Form.button("Save", save)
	save_button.theme_type_variation = &"Primary"
	save_button.tooltip_text = "Ctrl+S"
	top.add_child(save_button)
	column.add_child(top)
	owner_box = VBoxContainer.new()
	owner_box.name = &"Owner"
	column.add_child(owner_box)
	body = BoxContainer.new()
	body.name = &"Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 4)
	column.add_child(body)
	canvas = PixelCanvas.new()
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.changed.connect(_changed)
	canvas.stroked.connect(_stroked)
	body.add_child(canvas)
	Chrome.sweep(canvas)  # on a phone its tool buttons (Pen, Fill, Undo...) have the finger text and tap size; the palette's swatches are drawn, not controls
	var side := VBoxContainer.new()
	side.add_theme_constant_override(&"separation", 3)
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view = IconView.new()
	view.follow(canvas)
	side.add_child(view)
	history_list = ItemList.new()
	history_list.name = &"History"
	history_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_list.custom_minimum_size = Vector2(80, 30)
	history_list.item_selected.connect(func(i: int) -> void: canvas.rewind(int(history_list.get_item_metadata(i))))
	side.add_child(history_list)
	body.add_child(side)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(flush)
	add_child(_timer)
	_changed()


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Ui.BACKDROP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	move_child(bg, 0)
	back_button.visible = not embedded and back_scene != ""
	if not embedded:  # (in a forge, the forge's Chrome fits this top bar with its own)
		Chrome.watch(self, func() -> Array: return [get_node(^"Column/Top")])
	_kind_chips()
	ForgeKeys.register()
	resized.connect(_relayout)
	_relayout()
	tree_exiting.connect(flush)
	if not embedded:
		Pad.watch(self, func() -> Control: return self)
		if kind == &"":
			_choose.call_deferred()
	canvas.view.grab_focus.call_deferred()


func _relayout() -> void:
	var room := get_parent_area_size()  # (the space it is given, not its own size: its content's minimum would turn it portrait for good)
	body.vertical = room.y > room.x
	canvas.size_flags_vertical = Control.SIZE_FILL if body.vertical else Control.SIZE_EXPAND_FILL  # portrait: the canvas takes what it needs, the strokes the rest


# --- The owner

# Where an icon of `kind` and `id` is written: Content.icon_path() (the game's fixed path in a source run, else the player's folder),
# under res_root. "" for a kind with no icons.
static func path_for(of: StringName, owner_id: String) -> String:
	var p := Content.icon_path(of, owner_id, not source)
	return res_root + p.trim_prefix("res://") if p.begins_with("res://") else p


# A thing's icon goes out with it (Add to game, publish): the Icon tab's art when `shell` holds that tab on this thing (saved now, so no Save is needed
# first), else its mark as a placeholder when there is no file yet (the tool's check wants one). Skills and items share this.
static func publish_for(shell: ForgeShell, of: StringName, owner_id: String, mark_text: String) -> void:
	if shell:
		for p in shell.pages:
			if p is IconBuilder and p.kind == of and p.id.trim_prefix(Content.PREFIX) == owner_id and p.canvas.image != null:
				p.save()
				return
	var icon := path_for(of, owner_id)
	if icon != "" and not FileAccess.file_exists(icon):
		DirAccess.make_dir_recursive_absolute(icon.get_base_dir())
		placeholder(mark_text).save_png(icon)


# The icon an owner has now, as an Image: the file it saves to, else the shipped one (a built game reads it through the importer);
# null when it has none.
static func read(of: StringName, owner_id: String) -> Image:
	var p := path_for(of, owner_id)
	if p != "" and FileAccess.file_exists(p):
		return Image.load_from_file(p)
	var shipped := Content.icon_path(of, owner_id, false) if not owner_id.begins_with(Content.PREFIX) else ""
	if shipped != "" and ResourceLoader.exists(shipped):
		var t := load(shipped) as Texture2D
		return t.get_image() if t else null
	return null


# What an icon with no art is: its mark (at most two characters) in white pixel letters with a translucent black edge, centred, as Util/icon.py
# draws a skill's (the letters are PixelFont's).
static func placeholder(text: String, px := DEFAULT_SIZE) -> Image:
	var img := Image.create_empty(px.x, px.y, false, Image.FORMAT_RGBA8)
	text = text.left(2)
	if text == "":
		return img
	var scale := 3 if text.length() == 1 else 2
	while scale > 1 and (text.length() * 6 * scale - scale > px.x or 7 * scale > px.y):
		scale -= 1
	var x0 := (px.x - (text.length() * 6 * scale - scale)) / 2
	var y0 := (px.y - 7 * scale) / 2
	var dots := {}
	for k in text.length():
		var rows := String(PixelFont.GLYPHS.get(text[k], PixelFont.GLYPHS["?"])).split(" ")
		for r in rows.size():
			for c in rows[r].length():
				if rows[r][c] == "#":
					for i in scale:
						for j in scale:
							dots[Vector2i(x0 + k * 6 * scale + c * scale + i, y0 + r * scale + j)] = true
	for d: Vector2i in dots:
		for n in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var q: Vector2i = d + n
			if not dots.has(q) and Rect2i(Vector2i.ZERO, px).has_point(q):
				img.set_pixelv(q, Color(0, 0, 0, 150.0 / 255.0))
	for d: Vector2i in dots:
		if Rect2i(Vector2i.ZERO, px).has_point(d):
			img.set_pixelv(d, Color.WHITE)
	return img


# Opens the icon of a thing: its tags (the palette's own colours, the states' tone) and mark (the placeholder's letters) are read off
# the resource unless given. Resumes the draft of the last session on it (unless `fresh`).
func open(of: StringName, owner_id: String, for_tags: Array = [], for_mark := "", fresh := false) -> void:
	flush()
	_by_hand = false
	kind = of
	id = owner_id
	if of in OWNER_KINDS:
		_pick_kind = of
	_kind_chips()
	var res: Resource = Content.find(of, owner_id)
	tags = for_tags if not for_tags.is_empty() else (Array(res.get("tags")) if res and "tags" in res else [])
	mark = for_mark if for_mark != "" else (res.call("mark") if res and res.has_method("mark") else owner_id.trim_prefix(Content.PREFIX).capitalize())
	var img := read(of, owner_id)
	canvas.setup(img if img else placeholder(mark, SIZES.get(of, DEFAULT_SIZE)), tags)
	view.tone = Tags.color(StringName(tags[0])) if not tags.is_empty() else Ui.MUTED
	var draft: ForgeLog = null if fresh else _draft()  # (fresh: a headless recipe starts from the icon, not the last session's draft)
	if draft:
		canvas.resume(draft)
	who.text = "%s  %s" % [str(of).capitalize(), owner_id.trim_prefix(Content.PREFIX).capitalize()]
	save_button.disabled = false
	_dirty = false
	_changed()


# The tab is up on a tab that makes no icon (nothing named yet, or a Look): no owner, so nothing to draw or save, and the last owner's art is not left to be drawn on.
func clear() -> void:
	if _by_hand:
		return
	flush()
	kind = &""
	id = ""
	canvas.setup(null)
	who.text = "Pick"
	save_button.disabled = true
	_dirty = false
	_kind_chips()
	_changed()
	say("Name it first, or pick one ??")


# The owner picker (a forge's Icon tab with nothing named, or to draw another thing's icon): chips of the kinds, then `who` lists that kind's content.
func _kind_chips() -> void:
	for c in owner_box.get_children():
		owner_box.remove_child(c)
		c.queue_free()
	var entries: Array[Dictionary] = []
	for k in OWNER_KINDS:
		entries.append({label = String(k).capitalize(), on = k == _pick_kind, pick = _kind_picked.bind(k)})
	Form.chips(owner_box, "Owner ??", entries)
	owner_box.visible = embedded and (kind == &"" or _by_hand)  # (a forge-given owner is what its tab makes: no picker, no height for it)
	who.visible = not embedded or owner_box.visible


func _kind_picked(k: StringName) -> void:
	_pick_kind = k
	_kind_chips()
	_choose()


func _choose() -> void:
	var of: Array = Catalogue.units() if _pick_kind == &"unit" else Catalogue.of(OWNER_CLASSES[_pick_kind])
	of = of.filter(func(e: Catalogue.Entry) -> bool: return not e.path.begins_with(Drafts.drafts()))  # (a draft has no icon of its own yet)
	Picker.open(who, of, _picked, {scope = &"Icon", current = id})


func _picked(e: Catalogue.Entry) -> void:
	open(_pick_kind, (Content.PREFIX if e.path.begins_with("user://") else "") + e.id)
	_by_hand = true
	_kind_chips()


# The Ops on the canvas (IconOps): the strokes' verbs, as a recipe or an agent says them.
func ops() -> IconOps:
	return IconOps.new(canvas, canvas.history)


# --- Saving and the draft

# Writes the PNG to its path: the path, or "" (no owner, or no icons for the kind).
func save() -> String:
	var p := path_for(kind, id) if kind != &"" else ""
	if p == "" or canvas.image == null:
		say("No icon to save")
		return ""
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	if canvas.image.save_png(p) != OK:
		say("Couldn't save")
		return ""
	Content.refresh()
	Drafts.write_text("%s/logs/%s.json" % [Drafts.root, _key()], canvas.history.to_text())
	Drafts.clear(_key())
	_dirty = false
	say("Saved")
	saved.emit(p)
	return p


func _key() -> String:
	return "icon_%s_%s" % [kind, id.replace(":", "_")]


# The autosaved log of this owner, or null.
func _draft() -> ForgeLog:
	var f := FileAccess.open(Drafts.log_path(_key()), FileAccess.READ)
	return ForgeLog.from_text(f.get_as_text()) if f else null


# Writes the draft now (a moment after each stroke, and when the screen leaves).
func flush() -> void:
	if _dirty and kind != &"":
		Drafts.write_text(Drafts.log_path(_key()), canvas.history.to_text())
		_dirty = false


func _stroked() -> void:
	_dirty = true
	_timer.start(ForgeTuning.current().autosave_delay)


func back() -> void:
	flush()
	if back_scene and is_inside_tree():
		get_tree().change_scene_to_file(back_scene)


func say(t: String) -> void:
	note.text = t


func _changed() -> void:
	undo_button.disabled = not canvas.history.can_undo()
	redo_button.disabled = not canvas.history.can_redo()
	history_list.clear()
	var h := canvas.history
	for i in range(h.events.size() - 1, maxi(h.events.size() - 1 - HISTORY_ROWS, -1), -1):
		var e := h.events[i]
		var at := history_list.add_item("%s  %s" % [e.t, " ".join(e.v)])
		history_list.set_item_metadata(at, i + 1)
		if i >= h.cursor:
			history_list.set_item_custom_fg_color(at, Ui.MUTED)  # undone: redo brings it back


# Ctrl+S before a focused field; Start (the pad) when none took it. Back is the screen's own.
func _shortcut_input(e: InputEvent) -> void:
	if e is InputEventKey and is_visible_in_tree() and e.is_command_or_control_pressed() and ForgeKeys.action_of(e) == &"forge_save":
		save()
		get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventJoypadButton and ForgeKeys.action_of(e) == &"forge_save":
		save()
		get_viewport().set_input_as_handled()
	elif not embedded and Pad.back(e):
		get_viewport().set_input_as_handled()
		back()
