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
# shown open; the rest start closed), nested (compact: no cards, for a form inside a field), labels ({prop: "Shown name"}),
# title (a Callable (prop, value) -> the event's title, "" for the row's label: Soulforge's "Curly Hair"), expanded (props behind the
# forge's key: a lock glyph beside each, the field greyed unless `unlocked`), jumps (tools a Cue or icon field can leave for: &"sound",
# &"icon"; a button beside the field emits `jump`), at (a path prefix for the events of a form on a sub-resource: "bio/" makes "bio/behaviour",
# which ForgeLog writes back through the unit's bio), enums ({prop: [words]}: a text property picked from those words, "" the first), shown
# (a Callable (prop, value) -> the words an event shows, [] for the default: Soulforge's skill slots by name), vocab ({prop: Array[Catalogue.Entry]}:
# a tag list that holds only those words, picked from them; one held outside is marked), ops ({prop: verb}: a property a verb owns; its edit is
# put back and said through `via`, a Callable (verb: StringName, value: Variant) -> Ops.run's result, so its title, gate and event are the verb's:
# Soulforge's Class row is the `class` verb).
#
# History: a form with a ForgeLog (`log`) keeps a copy of each property as it last was, and each edit (note()) is an event in it:
# the row's label as the title, the value in words, what it was and what it is. Undo, redo and rewind write the log's values back
# (the builder then makes the form again from the object).
# Problems: mark(prop, level, word) puts a red (bad) or amber (warn) mark beside a row, its word on hover and, while the row has the focus, beside
# the mark (two or three words, never a sentence); clear_marks() takes them all off.
# The static helpers (label, section, button, spin) are the small pieces screens built in code share (ArenaScreen, the builders).

signal edited(prop: StringName)
signal jump(tool: StringName, prop: StringName)  # a field's button asked to leave for a tool (the shell hosts it, then returns here)

const WARN := Color("#f0a030")  # an amber mark (Ui.FOE is the red)
const TOOLS := {&"sound": ["Cue", "Lab"], &"icon": ["Texture2D", "Icon"]}  # tool -> the field class it serves, the jump button's word

var log: ForgeLog  # the history this form's edits go into (none: edits are only announced)
var target: Object
var opts := {}
var fields: Dictionary[StringName, Fields.Field] = {}
var groups: Dictionary[String, VBoxContainer] = {}  # heading -> its rows
var _seen := {}  # prop -> a copy of its value as the log last knew it
var _marks := {}  # prop -> its mark label (every row has one, hidden until a problem names it)
var _words := {}  # prop -> the word its mark carries


func _init(o: Object, options := {}) -> void:
	target = o
	opts = options
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 1 if opts.get("nested", false) else 3)
	if o != null:
		build()
		snapshot()


func build() -> void:
	for c in get_children():
		c.queue_free()
	fields.clear()
	groups.clear()
	_marks.clear()
	_words.clear()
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
	var info := p
	if opts.get("enums", {}).has(prop):
		info = p.duplicate()
		info.hint = PROPERTY_HINT_ENUM
		info.hint_string = ",".join(PackedStringArray(opts.enums[prop]))
	var f := Fields.of(target, prop, info)
	f.tooltip_text = l.tooltip_text
	if f is Fields.TagList and opts.get("vocab", {}).has(prop):
		f.vocab.assign(opts.vocab[prop])
		f.refresh()
	f.edited.connect(func() -> void:
		note(prop)
		edited.emit(prop))
	row.add_child(f)
	var tool := _tool_of(p)
	if tool != &"":
		var go := button(TOOLS[tool][1], func() -> void: jump.emit(tool, prop))
		go.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(go)
	var mark := label("", &"")
	mark.mouse_filter = Control.MOUSE_FILTER_STOP
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mark.visible = false
	row.add_child(mark)
	_marks[prop] = mark
	if prop in opts.get("expanded", []):
		var lock := Lock.new()
		lock.open = opts.get("unlocked", false)
		lock.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(lock)
		if not lock.open:
			freeze(f)
	into.add_child(row)
	fields[prop] = f


# The tool a field can leave for (opts.jumps lists those on offer), or &"".
func _tool_of(p: Dictionary) -> StringName:
	if p.type != TYPE_OBJECT:
		return &""
	for t: StringName in opts.get("jumps", []):
		if t in TOOLS and p.hint_string == TOOLS[t][0]:
			return t
	return &""


# Greys c and everything in it: buttons off, editors read-only, nothing takes the focus (an expanded option behind its key).
static func freeze(c: Control) -> void:
	for n: Node in [c] + c.find_children("*", "", true, false):
		if n is Control:
			n.focus_mode = Control.FOCUS_NONE
		if "disabled" in n:
			n.set("disabled", true)
		if "editable" in n:
			n.set("editable", false)
	c.modulate.a = 0.4


# --- Problems

# Puts a mark on prop's row: level "bad" (red) or "warn" (amber), the word two or three words. Whether the form has that row.
func mark(prop: StringName, level: String, word: String) -> bool:
	var m: Label = _marks.get(prop)
	if m == null:
		return false
	var shown := String(_words.get(prop, ""))
	if shown != "" and level == "warn" and m.get_meta(&"level", "") == "bad":
		return true  # (a bad mark stays when a warning follows it)
	_words[prop] = word
	m.set_meta(&"level", level)
	m.add_theme_color_override(&"font_color", Ui.FOE if level == "bad" else WARN)
	m.tooltip_text = word
	m.visible = true
	show_word(m, false)
	return true


func clear_marks() -> void:
	for prop: StringName in _marks:
		_marks[prop].visible = false
		_marks[prop].remove_meta(&"level")
	_words.clear()


# Each marked prop and its level.
func marked() -> Dictionary:
	var out := {}
	for prop: StringName in _words:
		out[prop] = _marks[prop].get_meta(&"level")
	return out


# The word beside the mark while its row holds the focus, the bare glyph otherwise.
static func show_word(m: Label, focused: bool) -> void:
	var glyph := "!" if m.get_meta(&"level", "bad") == "bad" else "?"
	m.text = "%s %s" % [glyph, m.tooltip_text] if focused else glyph


func _enter_tree() -> void:
	var v := get_viewport()
	if v and not v.gui_focus_changed.is_connected(_focus_moved):
		v.gui_focus_changed.connect(_focus_moved)


func _exit_tree() -> void:
	var v := get_viewport()
	if v and v.gui_focus_changed.is_connected(_focus_moved):
		v.gui_focus_changed.disconnect(_focus_moved)


func _focus_moved(to: Control) -> void:
	for prop: StringName in _words:
		var m: Label = _marks[prop]
		show_word(m, m.get_parent().is_ancestor_of(to))


# A padlock beside an expanded option: shut (muted) while the forge's key is wanted, gold once it is open.
class Lock extends Control:
	var open := false

	func _init() -> void:
		custom_minimum_size = Vector2(12, 12)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Crucible.draw_glyph(self, &"lock", Rect2(Vector2.ZERO, size), Ui.GOLD if open else Ui.MUTED)


# Remembers every exported property as it is now (a nested form leaves the history to the form that holds it, unless it was given a log of its own).
func snapshot() -> void:
	_seen.clear()
	if target == null or (opts.get("nested", false) and log == null):
		return
	for p in properties(target):
		_seen[StringName(p.name)] = ForgeLog.copy(target.get(p.name))


# Records prop's change since the last note as an event (nothing if it is the same, or the form has no history or doesn't know prop).
func note(prop: StringName, now := -1) -> void:
	if target == null or prop not in _seen:
		return
	var after: Variant = target.get(prop)
	if ForgeLog.same(_seen[prop], after):
		return
	if opts.get("ops", {}).has(prop) and opts.has("via"):
		target.set(prop, ForgeLog.copy(_seen[prop]))
		opts.via.call(opts.ops[prop], after)
		snapshot()  # (a verb may write more than this row)
		if prop in fields:
			fields[prop].refresh()
		return
	if log:
		var label: String = title_for(prop, after)
		var words: Array = opts.shown.call(prop, after) if opts.has("shown") else []
		log.record(str(opts.get("at", "")) + String(prop), _seen[prop], after, label, words if not words.is_empty() else ForgeLog.shown(after), now)
	_seen[prop] = ForgeLog.copy(after)


# A pick made outside the form's own rows (a chip, a preview's click) as one event: prop's change since the last note, titled by the atom
# picked ("Damage type") with the values as a person reads them. The form says it was edited, as a row's field does.
func atom(prop: StringName, title: String, values: Array, now := -1) -> void:
	if target == null or prop not in _seen:
		return
	var after: Variant = target.get(prop)
	if not ForgeLog.same(_seen[prop], after) and log:
		log.record(String(prop), _seen[prop], after, title, values, now)
	_seen[prop] = ForgeLog.copy(after)
	if prop in fields:
		fields[prop].refresh()
	edited.emit(prop)


# A mark's place for a row the builder made itself (an icon row): hidden until a problem names prop. The label to put beside it.
func mark_for(prop: StringName) -> Label:
	var m := label("", &"")
	m.mouse_filter = Control.MOUSE_FILTER_STOP
	m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	m.visible = false
	_marks[prop] = m
	return m


# Records every property's change (an edit made somewhere the form can't see, as the name box's).
func note_all(now := -1) -> void:
	for prop: StringName in _seen.keys():
		note(prop, now)


# The title of prop's event: opts.title's word for it, else the row's label.
func title_for(prop: StringName, value: Variant = null) -> String:
	var t := ""
	if opts.has("title"):
		t = opts.title.call(prop, value)
	return t if t != "" else str(opts.get("labels", {}).get(prop, title_of(prop)))


# The headings of the cards that are open now (to make the form again as it was left).
func open_headings() -> Array:
	var out := []
	for h in groups:
		if groups[h].visible:
			out.append(h)
	return out


# The cards, top to bottom, each with the button that opens it ("" heading: none).
func cards() -> Array[Control]:
	var out: Array[Control] = []
	for c in get_children():
		if c is PanelContainer:
			out.append(c)
	return out


# Re-reads every field from the object (after a change made elsewhere).
func refresh() -> void:
	for f: Fields.Field in fields.values():
		f.refresh()


# --- Shared pieces for screens built in code

static func label(t: String, variation := &"") -> Label:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = variation
	return Chrome.body(l) as Label


# A row of choices under a title (the verb builders' chips: Tile, Look, Starter): each entry {label, on, pick, ok?, icon?} a toggle,
# pressed when `on`, saying `pick` when pressed; one with `ok` false is greyed with a lock beside it; `icon` beside its word (a ramp's tones).
static func chips(into: Control, title: String, entries: Array[Dictionary]) -> void:
	var row := HBoxContainer.new()
	row.name = title
	row.add_theme_constant_override(&"separation", 3)
	var l := label(title, &"Muted")
	l.custom_minimum_size.x = 58
	l.clip_text = true
	row.add_child(l)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override(&"h_separation", 2)
	flow.add_theme_constant_override(&"v_separation", 1)
	row.add_child(flow)
	for e in entries:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override(&"separation", 1)
		var b := Button.new()
		b.name = String(e.label).validate_node_name()
		b.text = e.label
		b.toggle_mode = true
		b.icon = e.get("icon")
		b.button_pressed = e.on
		Chrome.body(b)
		cell.add_child(b)
		if e.get("ok", true):
			b.pressed.connect(e.pick)
		else:
			freeze(b)
			var lock := Lock.new()
			lock.name = &"Lock"
			cell.add_child(lock)
		flow.add_child(cell)
	into.add_child(row)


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
		Chrome.body(head)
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
	return Chrome.body(b) as Button


static func spin(into: Control, lo: float, hi: float, f: Callable) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.value_changed.connect(f)
	into.add_child(Chrome.body(s))
	return s
