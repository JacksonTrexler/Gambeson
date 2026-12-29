class_name ArenaScreen
extends Control

# The Arena's setup screen (from Entry): edits an ArenaSetup (a copy of a preset), saves it as a preset (Arenas/*.tres, else user://content/arenas)
# and starts the battle. Built in code: the form is the resource's fields, nothing more.

@export_file("*.tscn") var next_scene := Scenario.ARENA_MAP
@export_file("*.tscn") var entry_scene := "res://Scenes/entry.tscn"  # Back
@export var start_preset: ArenaSetup
const SCENE := "res://Scenes/arena_setup.tscn"
static var back_to := ""  # where Back goes, if not the entry screen (set by who opened it: Home's banner), used up by back() or start()

var setup: ArenaSetup
var presets := {}  # file path -> ArenaSetup
var pick: OptionButton
var title: LineEdit
var size_x: SpinBox
var size_y: SpinBox
var seed_box: SpinBox
var flood: SpinBox
var tag_boxes := {}  # tag -> CheckBox
var extra_tags: LineEdit
var sides_box: VBoxContainer
var note: Label
var factions: Array[Faction] = []


func _ready() -> void:
	theme = Ui.theme()
	for f in DirAccess.get_files_at("res://Factions"):
		if f.ends_with(".tres"):
			factions.append(load("res://Factions/" + f))
	var bg := ColorRect.new()
	bg.color = Ui.BACKDROP
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var form := VBoxContainer.new()
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_theme_constant_override("separation", 4)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 6)
	scroll.add_child(margin)
	margin.add_child(form)
	form.add_child(Form.label("Arena", &"Display"))
	var top := HBoxContainer.new()
	form.add_child(top)
	pick = OptionButton.new()
	pick.item_selected.connect(_load_preset)
	top.add_child(pick)
	title = LineEdit.new()
	title.custom_minimum_size.x = 120
	title.text_changed.connect(func(t: String) -> void: setup.name = t)
	top.add_child(title)
	top.add_child(Form.button("Save preset", _save))
	var map := Form.section(form, "Map")
	var row := HBoxContainer.new()
	map.add_child(row)
	row.add_child(Form.label("Size"))
	size_x = Form.spin(row, 12, 96, func(v: float) -> void: setup.size.x = int(v))
	size_y = Form.spin(row, 12, 96, func(v: float) -> void: setup.size.y = int(v))
	row.add_child(Form.label("Seed (0 random)"))
	seed_box = Form.spin(row, 0, 999999, func(v: float) -> void: setup.seed = int(v))
	row.add_child(Form.label("Flood level"))
	flood = Form.spin(row, 0, ArenaTuning.current().max_height + ArenaTuning.current().max_depth, func(v: float) -> void: setup.flood_level = int(v))
	var mods := Form.section(form, "Modifiers")
	var tags := HFlowContainer.new()
	mods.add_child(tags)
	for t in SetPieces.current().known_tags():
		var cb := CheckBox.new()
		cb.text = String(t)
		cb.toggled.connect(_tag_toggled.bind(t))
		tags.add_child(cb)
		tag_boxes[t] = cb
	extra_tags = LineEdit.new()
	extra_tags.placeholder_text = "other tags"
	extra_tags.text_changed.connect(func(_t: String) -> void: _read_extra())
	mods.add_child(extra_tags)
	var sides := Form.section(form, "Sides")
	sides_box = VBoxContainer.new()
	sides.add_child(sides_box)
	var add := Form.button("Add side", _add_side)
	add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	sides.add_child(add)
	var bottom := HBoxContainer.new()  # Start is the one primary action, last on the right; Back and the note stay quiet beside it
	form.add_child(bottom)
	bottom.add_child(Form.button("Back", back))
	note = Form.label("", &"Muted")
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bottom.add_child(note)
	var go := Form.button("Start", start)
	go.theme_type_variation = &"Primary"
	go.set_meta(Pad.FIRST, true)  # a pad's focus starts on it
	bottom.add_child(go)
	Pad.watch(self, func() -> Control: return self)
	_list_presets()
	var first: ArenaSetup = start_preset if start_preset else (presets.values()[0] if not presets.is_empty() else ArenaSetup.new())
	show_setup(first)


func _list_presets() -> void:
	presets = ArenaSetup.presets()
	pick.clear()
	for p: String in presets:
		pick.add_item(presets[p].name + ("" if p.begins_with("res") else " (mine)"))
		pick.set_item_metadata(pick.item_count - 1, p)


func _load_preset(i: int) -> void:
	show_setup(presets[pick.get_item_metadata(i)])


# Shows (a copy of) `s` in the form.
func show_setup(s: ArenaSetup) -> void:
	setup = s.copy()
	GroundLayer.warm_first(Scenario.terrains_in(setup))  # (a preset looked at is likely the one played)
	title.text = setup.name
	size_x.set_value_no_signal(setup.size.x)
	size_y.set_value_no_signal(setup.size.y)
	seed_box.set_value_no_signal(setup.seed)
	flood.set_value_no_signal(setup.flood_level)
	var other: Array[String] = []
	for t in tag_boxes:
		tag_boxes[t].set_pressed_no_signal(t in setup.modifiers)
	for t in setup.modifiers:
		if t not in tag_boxes:
			other.append(String(t))
	extra_tags.text = ", ".join(other)
	_show_sides()


func _tag_toggled(on: bool, t: StringName) -> void:
	if on and t not in setup.modifiers:
		setup.modifiers.append(t)
	elif not on:
		setup.modifiers.erase(t)


func _read_extra() -> void:
	setup.modifiers = setup.modifiers.filter(func(t: StringName) -> bool: return t in tag_boxes)
	for w in extra_tags.text.split(",", false):
		var t := StringName(w.strip_edges())
		if t != &"" and t not in setup.modifiers:
			setup.modifiers.append(t)


func _show_sides() -> void:
	for c in sides_box.get_children():
		c.queue_free()
	for side in setup.sides:
		var row := HFlowContainer.new()
		sides_box.add_child(row)
		var f := OptionButton.new()
		for k in factions.size():
			f.add_item(factions[k].name)
			if factions[k].name == (side.faction.name if side.faction else ""):
				f.select(k)
		f.item_selected.connect(func(k: int) -> void: side.faction = factions[k])
		if side.faction == null and not factions.is_empty():
			side.faction = factions[f.selected]
		row.add_child(f)
		var tg := LineEdit.new()
		tg.placeholder_text = "tags"
		tg.custom_minimum_size.x = 90
		tg.text = ", ".join(side.tags)
		tg.text_changed.connect(func(t: String) -> void:
			side.tags.clear()
			for w in t.split(",", false):
				side.tags.append(StringName(w.strip_edges())))
		row.add_child(tg)
		row.add_child(Form.label("x"))
		Form.spin(row, 1, 40, func(v: float) -> void: side.count = int(v)).set_value_no_signal(side.count)
		row.add_child(Form.label("lv"))
		Form.spin(row, 1, Unit.MAX_LEVEL, func(v: float) -> void: side.level = int(v)).set_value_no_signal(side.level)
		var pl := CheckBox.new()
		pl.text = "You"
		pl.button_pressed = side.player
		pl.toggled.connect(func(on: bool) -> void:
			for o in setup.sides:
				o.player = false
			side.player = on
			if on:
				_show_sides())
		row.add_child(pl)
		row.add_child(Form.button("Remove", func() -> void:
			setup.sides.erase(side)
			_show_sides()))


func _add_side() -> void:
	var s := ArenaSide.new()
	s.faction = factions[0] if not factions.is_empty() else null
	setup.sides.append(s)
	_show_sides()


func _save() -> void:
	var path := setup.save_preset()
	if path == "":
		return
	note.text = "Saved " + path
	_list_presets()


# Esc or Back: the start screen again.
func back() -> void:
	var to := back_to if back_to else entry_scene
	back_to = ""
	if to:
		get_tree().change_scene_to_file(to)


func _unhandled_input(e: InputEvent) -> void:
	if Pad.back(e):
		get_viewport().set_input_as_handled()
		back()


func start() -> void:
	if setup.sides.size() < 2:
		note.text = "Needs two sides"
		return
	Arena.chosen = setup
	back_to = ""
	if next_scene:
		Play.go(get_tree(), next_scene)
