class_name Form
extends VBoxContainer

# A form for any object: a row per exported property (its name, and the editor Fields.make() picks for its kind), grouped by
# the script's own export groups, each group a card that opens and closes. Each row's tooltip is the comment written beside
# the export in the script, so a field explains itself in the code's own words. The form edits the object in place and
# says so (edited); it holds no copy.
#
#   var f := Form.new(skill, {open = [&"", &"Active"], skip = [&"terms_read"]})
#   f.edited.connect(func(prop): preview.redraw())
#
# Options: only (property names in order, and "# Heading" strings starting a card: a hand-picked layout), skip, open (groups
# shown open; the rest start closed), nested (compact: no cards, for a form inside a field), labels ({prop: "Shown name"}).
# The static helpers (label, section, button, spin) are the small pieces screens built in code share (ArenaScreen, the builders).

signal edited(prop: StringName)

var target: Object
var opts := {}
var fields: Dictionary[StringName, Fields.Field] = {}
var groups: Dictionary[String, VBoxContainer] = {}  # heading -> its rows


func _init(o: Object, options := {}) -> void:
	target = o
	opts = options
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 1 if opts.get("nested", false) else 3)
	if o != null:
		build()


func build() -> void:
	for c in get_children():
		c.queue_free()
	fields.clear()
	groups.clear()
	var tips := comments(target)
	var props := properties(target)
	var skip: Array = opts.get("skip", [])
	if opts.has("only"):
		var by_name := {}
		for p in props:
			by_name[p.name] = p
		var heading := ""
		for entry: Variant in opts.only:
			if entry is String and entry.begins_with("# "):
				heading = entry.substr(2)
			elif StringName(entry) in by_name:
				_row(self if opts.get("nested", false) else _group(heading), by_name[StringName(entry)], tips)
		return
	for p in props:
		if StringName(p.name) in skip:
			continue
		var box: Control = self if opts.get("nested", false) else _group(p.group)
		_row(box, p, tips)


# The exported script properties of o, each with the export group it sits in ({name, type, hint, hint_string, group...}).
static func properties(o: Object) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if o == null or o.get_script() == null:
		return out
	var script_groups := _script_groups(o.get_script())
	var group := ""
	for p in o.get_property_list():
		if p.usage & PROPERTY_USAGE_GROUP:
			if p.name in script_groups or p.name == "":
				group = p.name
			continue
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.usage & PROPERTY_USAGE_EDITOR:
			var d: Dictionary = p.duplicate()
			d.group = group
			out.append(d)
	return out


static func _script_groups(s: Script) -> Array[String]:
	var out: Array[String] = []
	while s:
		for line in s.source_code.split("\n"):
			var at := line.find("@export_group(\"")
			if at >= 0:
				out.append(line.substr(at + 15).get_slice("\"", 0))
		s = s.get_base_script()
	return out


# The comment beside each export in o's script (and the scripts it extends): {prop: "what it is"}. Empty in an exported build,
# which keeps no source.
static func comments(o: Object) -> Dictionary:
	var out := {}
	var s: Script = o.get_script() if o else null
	while s:
		for line in s.source_code.split("\n"):
			if not line.begins_with("@export"):
				continue
			var at := line.find(" var ")
			var hash := line.find("  # ")
			if at < 0 or hash < 0:
				continue
			var prop := line.substr(at + 5).get_slice(" ", 0).get_slice(":", 0)
			if prop not in out:
				out[prop] = line.substr(hash + 4).strip_edges()
		s = s.get_base_script()
	return out


# "max_rank" -> "Max rank".
static func title_of(prop: String) -> String:
	var t := prop.replace("_", " ")
	return t.left(1).to_upper() + t.substr(1)


func _group(heading: String) -> VBoxContainer:
	if heading in groups:
		return groups[heading]
	var open: Array = opts.get("open", [""])
	var box := section(self, heading if heading else "", heading in open)
	groups[heading] = box
	return box


func _row(into: Control, p: Dictionary, tips: Dictionary) -> void:
	var prop := StringName(p.name)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	var l := label(opts.get("labels", {}).get(prop, title_of(p.name)), &"Muted")
	l.custom_minimum_size.x = 58
	l.clip_text = true
	l.tooltip_text = tips.get(String(prop), "")
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(l)
	var f := Fields.of(target, prop, p)
	f.tooltip_text = l.tooltip_text
	f.edited.connect(func() -> void: edited.emit(prop))
	row.add_child(f)
	into.add_child(row)
	fields[prop] = f


# Re-reads every field from the object (after a change made elsewhere).
func refresh() -> void:
	for f: Fields.Field in fields.values():
		f.refresh()


# --- Shared pieces for screens built in code

static func label(t: String, variation := &"") -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = variation
	return l


# A titled group: a card with its heading (a button that opens and closes it when `open` is given), the box returned for its
# rows. An empty heading makes a card with no heading.
static func section(into: Control, heading: String, open: Variant = null) -> VBoxContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	into.add_child(card)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override(&"separation", 3)
	card.add_child(outer)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 3)
	if heading != "" and open != null:
		var head := Button.new()
		head.flat = true
		head.alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.theme_type_variation = &"Title"
		head.toggle_mode = true
		head.button_pressed = bool(open)
		head.text = ("- " if open else "+ ") + heading
		head.toggled.connect(func(on: bool) -> void:
			box.visible = on
			head.text = ("- " if on else "+ ") + heading)
		outer.add_child(head)
		box.visible = bool(open)
	elif heading != "":
		outer.add_child(label(heading, &"Title"))
	outer.add_child(box)
	return box


static func button(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.pressed.connect(f)
	return b


static func spin(into: Control, lo: float, hi: float, f: Callable) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.value_changed.connect(f)
	into.add_child(s)
	return s
