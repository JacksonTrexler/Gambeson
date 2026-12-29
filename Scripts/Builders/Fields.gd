class_name Fields
extends RefCounted

# Field editors, one per kind of value. A field edits one value through a getter and a setter, so the same editors serve an
# object's exported property (Form), a theme item (the UI builder) or a dictionary entry. make() picks the editor from the
# value's property info (type, hint, class): adding a kind of value is one class here and one line in make(), and every
# builder and form gets it.
#
#   var f := Fields.make(func(): return skill.ap, func(v): skill.ap = v, {type = TYPE_FLOAT, name = "ap"})
#   f.edited.connect(_redraw)

const PICK_NONE := "None"


# What a property's info says it holds: {kind: StringName, cls: element/value class, elem: element type, key, val}.
# kind: bool, int, float, enum, text, prose, color, pair, tags, words, pick, list, map, fixed.
static func kind_of(info: Dictionary) -> Dictionary:
	var t: int = info.get("type", TYPE_NIL)
	var hint: int = info.get("hint", PROPERTY_HINT_NONE)
	var hs: String = info.get("hint_string", "")
	match t:
		TYPE_BOOL:
			return {kind = &"bool"}
		TYPE_INT, TYPE_FLOAT:
			if hint == PROPERTY_HINT_ENUM:
				return {kind = &"enum", options = _options(hs), numeric = true}
			return {kind = &"int" if t == TYPE_INT else &"float"}
		TYPE_STRING, TYPE_STRING_NAME:
			if hint == PROPERTY_HINT_ENUM:
				return {kind = &"enum", options = _options(hs), numeric = false}
			if hint == PROPERTY_HINT_MULTILINE_TEXT:
				return {kind = &"prose"}
			return {kind = &"text"}
		TYPE_COLOR:
			return {kind = &"color"}
		TYPE_VECTOR2I, TYPE_VECTOR2:
			return {kind = &"pair"}
		TYPE_OBJECT:
			var cls := StringName(hs if hs else info.get("class_name", ""))
			return {kind = &"pick", cls = cls} if cls != &"" else {kind = &"fixed"}
		TYPE_ARRAY:
			var e := _elem(hs) if hint in [PROPERTY_HINT_ARRAY_TYPE, PROPERTY_HINT_TYPE_STRING] and hs != "" else {}
			match e.get("type", TYPE_NIL):
				TYPE_STRING_NAME:
					return {kind = &"tags"}
				TYPE_STRING:
					return {kind = &"words"}
				TYPE_OBJECT:
					return {kind = &"list", cls = e.cls}
			return {kind = &"fixed"}
		TYPE_DICTIONARY:
			if hint in [PROPERTY_HINT_DICTIONARY_TYPE, PROPERTY_HINT_TYPE_STRING] and hs.contains(";"):
				var kv := hs.split(";")
				var k := _elem(kv[0])
				var v := _elem(kv[1])
				if k.type in [TYPE_STRING_NAME, TYPE_STRING, TYPE_OBJECT] and v.type in [TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME]:
					return {kind = &"map", key = k, val = v}
			return {kind = &"fixed"}
	return {kind = &"fixed"}


# "24/17:Effect" -> {type: 24, cls: &"Effect"}; "21:" -> {type: 21} (a typed array's or dictionary's element).
static func _elem(hs: String) -> Dictionary:
	var head := hs.get_slice(":", 0)
	var cls := hs.substr(head.length() + 1) if hs.contains(":") else ""
	return {type = int(head.get_slice("/", 0)), cls = StringName(cls)}


# "add,mul" or "Small:2,Medium:3" -> [[label, value]...].
static func _options(hs: String) -> Array:
	var out := []
	var i := 0
	for part in hs.split(","):
		if part.contains(":"):
			out.append([part.get_slice(":", 0), int(part.get_slice(":", 1))])
			i = int(part.get_slice(":", 1)) + 1
		else:
			out.append([part, i])
			i += 1
	return out


# The editor for a value of this info.
static func make(getter: Callable, setter: Callable, info: Dictionary) -> Field:
	var k := kind_of(info)
	var f: Field
	match k.kind:
		&"bool": f = Toggle.new()
		&"int", &"float": f = Number.new()
		&"enum": f = Options.new()
		&"text": f = Text.new()
		&"prose": f = Prose.new()
		&"color": f = Colour.new()
		&"pair": f = Pair.new()
		&"tags": f = TagList.new()
		&"words": f = Words.new()
		&"pick": f = Pick.new()
		&"list": f = List.new()
		&"map": f = Map.new()
		_: f = Fixed.new()
	f.setup(getter, setter, info, k)
	return f


# An object's property as a field.
static func of(o: Object, prop: StringName, info: Dictionary = {}) -> Field:
	if info.is_empty():
		for p in o.get_property_list():
			if p.name == prop:
				info = p
				break
	return make(func() -> Variant: return o.get(prop), func(v: Variant) -> void: o.set(prop, v), info)


static func _spin(lo: float, hi: float, step: float) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.allow_greater = true
	s.allow_lesser = true
	s.custom_minimum_size.x = 44
	return Chrome.body(s) as SpinBox


# The button that opens a Picker: its text is what is held (or "+ Add"), left-aligned and clipped to its room.
static func _trigger(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size.x = 50
	return Chrome.body(b) as Button


static func _small_button(text: String, tip: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(f)
	return Chrome.body(b) as Button


# --- The editors

# One value's editor: a row (`line`) and room under it for what opens (a nested form, a list's rows).
class Field extends VBoxContainer:
	signal edited
	var getter: Callable
	var setter: Callable
	var info := {}
	var k := {}
	var line := HBoxContainer.new()

	func setup(g: Callable, s: Callable, i: Dictionary, kind: Dictionary) -> void:
		getter = g
		setter = s
		info = i
		k = kind
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_constant_override(&"separation", 1)
		line.add_theme_constant_override(&"separation", 2)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(line)
		build()
		refresh()

	func read() -> Variant:
		return getter.call()

	func write(v: Variant) -> void:
		setter.call(v)
		edited.emit()

	func build() -> void:
		pass

	# Shows the value as it is now (after an outside change: a template loaded, a reset).
	func refresh() -> void:
		pass


class Toggle extends Field:
	var box := CheckBox.new()

	func build() -> void:
		box.toggled.connect(write)
		line.add_child(box)

	func refresh() -> void:
		box.set_pressed_no_signal(bool(read()))


class Number extends Field:
	var spin: SpinBox

	func build() -> void:
		var whole: bool = k.kind == &"int"
		spin = Fields._spin(-9999, 9999, 1.0 if whole else 0.05)
		if info.get("hint", 0) == PROPERTY_HINT_RANGE:
			var r: PackedStringArray = String(info.hint_string).split(",")
			spin.min_value = float(r[0])
			spin.max_value = float(r[1])
			if r.size() > 2 and r[2].is_valid_float():
				spin.step = float(r[2])
		spin.value_changed.connect(func(v: float) -> void: write(int(v) if whole else v))
		line.add_child(spin)

	func refresh() -> void:
		spin.set_value_no_signal(float(read()))


class Options extends Field:
	var pick := OptionButton.new()

	func build() -> void:
		for o: Array in k.options:
			pick.add_item(Fields.PICK_NONE if o[0] == "" else String(o[0]).capitalize() if not k.numeric else String(o[0]))
			pick.set_item_metadata(pick.item_count - 1, o[1] if k.numeric else o[0])
		pick.item_selected.connect(func(i: int) -> void:
			var v: Variant = pick.get_item_metadata(i)
			write(StringName(v) if info.get("type") == TYPE_STRING_NAME else v))
		line.add_child(Chrome.body(pick))

	func refresh() -> void:
		var now: Variant = read()
		for i in pick.item_count:
			if str(pick.get_item_metadata(i)) == str(now):
				pick.select(i)
				return


class Text extends Field:
	var edit := LineEdit.new()

	func build() -> void:
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.custom_minimum_size.x = 70
		edit.text_changed.connect(func(t: String) -> void: write(StringName(t) if info.get("type") == TYPE_STRING_NAME else t))
		line.add_child(Chrome.body(edit))

	func refresh() -> void:
		if edit.text != str(read()):
			edit.text = str(read())


class Prose extends Field:
	var edit := TextEdit.new()

	func build() -> void:
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.custom_minimum_size = Vector2(70, 30)
		edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		edit.text_changed.connect(func() -> void: write(edit.text))
		line.add_child(edit)

	func refresh() -> void:
		if edit.text != str(read()):
			edit.text = str(read())


class Colour extends Field:
	var button := ColorPickerButton.new()

	func build() -> void:
		button.custom_minimum_size = Vector2(28, 10)
		button.color_changed.connect(write)
		line.add_child(button)

	func refresh() -> void:
		button.color = read()


class Pair extends Field:
	var x: SpinBox
	var y: SpinBox

	func build() -> void:
		var whole: bool = info.get("type") == TYPE_VECTOR2I
		x = Fields._spin(-9999, 9999, 1.0 if whole else 0.05)
		y = Fields._spin(-9999, 9999, 1.0 if whole else 0.05)
		for s: SpinBox in [x, y]:
			s.value_changed.connect(func(_v: float) -> void: write(Vector2i(int(x.value), int(y.value)) if whole else Vector2(x.value, y.value)))
			line.add_child(s)

	func refresh() -> void:
		var v: Variant = read()
		x.set_value_no_signal(v.x)
		y.set_value_no_signal(v.y)


# Array[StringName]: each tag a chip in its colour (Tags.color()), a click takes it off; "+ tag" opens the known tags (and a word of
# your own) to put one on.
class TagList extends Field:
	var vocab: Array[Catalogue.Entry] = []  # the words it may hold, when it is not free (a bio's tempers, gods): a pick is one of them, a held word outside is marked
	var chips := HFlowContainer.new()
	var add := Fields._trigger("+ tag")

	func build() -> void:
		chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chips.add_theme_constant_override(&"h_separation", 2)
		chips.add_theme_constant_override(&"v_separation", 1)
		line.add_child(chips)
		add.pressed.connect(open_picker)
		line.add_child(add)

	func open_picker() -> Picker:
		var entries: Array[Catalogue.Entry] = vocab.duplicate()
		if vocab.is_empty():
			for t in Catalogue.tags():
				entries.append(Catalogue.word_entry(t))
		return Picker.open(add, entries, func(e: Catalogue.Entry) -> void: put(StringName(e.id)), {scope = &"tags" if vocab.is_empty() else StringName("tags/" + ",".join(vocab.slice(0, 2).map(func(e: Catalogue.Entry) -> String: return e.id))), new = vocab.is_empty(), skip = read()})

	# Whether word is one it may hold (any, when it has no vocabulary).
	func allows(word: StringName) -> bool:
		return vocab.is_empty() or vocab.any(func(e: Catalogue.Entry) -> bool: return e.id == String(word))

	# Puts a tag on (a typed word as a tag id: lower case, underscores).
	func put(word: StringName) -> void:
		var tag := StringName(String(word).strip_edges().to_lower().replace(" ", "_"))
		var arr: Array = read()
		if tag != &"" and tag not in arr and allows(tag):
			arr.append(tag)
			write(arr)
			refresh()

	func refresh() -> void:
		add.text = "+ tag" if vocab.is_empty() else "+ Add"
		for c in chips.get_children():
			c.queue_free()
		for t: StringName in read():
			var b := Button.new()
			b.text = String(t)
			b.flat = true
			var known := allows(t)
			b.add_theme_color_override(&"font_color", Tags.color(t) if known else Ui.FOE)
			b.tooltip_text = "Remove %s" % t if known else "Not a known word: remove %s" % t
			b.pressed.connect(func() -> void:
				var arr: Array = read()
				arr.erase(t)
				write(arr)
				refresh())
			chips.add_child(b)


# Array[String]: one line, comma between entries.
class Words extends Field:
	var edit := LineEdit.new()

	func build() -> void:
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.placeholder_text = "a, b"
		edit.text_changed.connect(func(t: String) -> void:
			var arr: Array = read()
			arr.clear()
			for w in t.split(",", false):
				if w.strip_edges() != "":
					arr.append(w.strip_edges())
			write(arr))
		line.add_child(edit)

	func refresh() -> void:
		var t := ", ".join(PackedStringArray(read()))
		if edit.text != t:
			edit.text = t


# A resource of a class: picked from the files of that class (Catalogue.of()), none, or (for small records) a new one of its
# own, opened below as a form.
class Pick extends Field:
	var button := Fields._trigger("")
	var open_button: Button
	var below: Form = null

	func build() -> void:
		button.custom_minimum_size.x = 70
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(open_picker)
		line.add_child(button)
		if Catalogue.inline(k.cls):
			open_button = Fields._small_button("Edit", "Show its fields", _toggle)
			line.add_child(open_button)

	# None, a new one of its own (a small record), then the class's files.
	func choices() -> Array[Catalogue.Entry]:
		var cls: StringName = k.cls
		var out: Array[Catalogue.Entry] = [Catalogue.Entry.new(Fields.PICK_NONE, "", func() -> Variant: return null)]
		if Catalogue.inline(cls):
			out.append(Catalogue.Entry.new("New %s" % String(cls).capitalize(), "", func() -> Variant: return Catalogue.blank(cls)))
		for e in out:
			e.pin = true
		out.append_array(Catalogue.of(cls))
		return out

	func open_picker() -> Picker:
		var v: Variant = read()
		var held: String = v.resource_path if v is Resource else ""
		return Picker.open(button, choices(), _picked, {scope = k.cls, current = held})

	func _picked(e: Catalogue.Entry) -> void:
		var v: Variant = e.get_value()
		write(v)
		if v != null and e.path == "":  # a new one of its own: its fields open
			_open(true)
		refresh()

	func _toggle() -> void:
		_open(below == null)

	func _open(on: bool) -> void:
		if below:
			below.queue_free()
			below = null
		var v: Variant = read()
		if on and v is Object:
			below = Form.new(v, {nested = true})
			below.edited.connect(func(_p: StringName) -> void: edited.emit())
			add_child(below)

	func refresh() -> void:
		var v: Variant = read()
		if v == null:
			button.text = Fields.PICK_NONE
		else:
			var own: bool = not (v is Resource and v.resource_path != "" and not v.resource_path.contains("::"))
			button.text = Catalogue.label_of(v) + (" (own)" if own and Catalogue.inline(k.cls) else "")


# Array[Resource]: a row each (its name; Edit opens its fields; x takes it out), and an Add button (the class's files, or a new one).
class List extends Field:
	var rows := VBoxContainer.new()
	var add := Fields._trigger("+ Add")

	func build() -> void:
		add.pressed.connect(open_picker)
		line.add_child(add)
		rows.add_theme_constant_override(&"separation", 1)
		add_child(rows)

	# A new one of its own (a small record; not a behaviour, which is picked by script), then the class's files.
	func choices() -> Array[Catalogue.Entry]:
		var cls: StringName = k.cls
		var out: Array[Catalogue.Entry] = []
		if Catalogue.inline(cls) and cls != &"Behaviour":
			var e := Catalogue.Entry.new("New %s" % String(cls).capitalize(), "", func() -> Variant: return Catalogue.blank(cls))
			e.pin = true
			out.append(e)
		out.append_array(Catalogue.of(cls))
		return out

	func open_picker() -> Picker:
		return Picker.open(add, choices(), _add, {scope = k.cls})

	func _add(e: Catalogue.Entry) -> void:
		var v: Variant = e.get_value()
		if v == null:
			return
		var arr: Array = read()
		arr.append(v)
		write(arr)
		refresh()

	func refresh() -> void:
		for c in rows.get_children():
			c.queue_free()
		var arr: Array = read()
		for i in arr.size():
			rows.add_child(_row(arr, i))

	func _row(arr: Array, i: int) -> Control:
		var item: Variant = arr[i]
		var box := VBoxContainer.new()
		var head := HBoxContainer.new()
		box.add_child(head)
		var name := Label.new()
		name.text = Fields.describe(item)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.clip_text = true
		head.add_child(name)
		var own: bool = item is Resource and (item.resource_path == "" or item.resource_path.contains("::"))
		if own or item is Slot:
			head.add_child(Fields._small_button("Edit", "Show its fields", func() -> void:
				if box.get_child_count() > 1:
					box.get_child(1).queue_free()
					return
				var f := Form.new(item, {nested = true})
				f.edited.connect(func(_p: StringName) -> void:
					name.text = Fields.describe(item)
					edited.emit())
				box.add_child(f)))
		head.add_child(Fields._small_button("x", "Take it out", func() -> void:
			var now: Array = read()
			now.remove_at(i)
			write(now)
			refresh()))
		return box


# Dictionary[key, number or word]: a row a key (its value editable, x takes it out), and a row to add one.
class Map extends Field:
	var rows := VBoxContainer.new()
	var key_pick: Button
	var key_text: LineEdit

	func build() -> void:
		add_child(rows)
		if k.key.type == TYPE_OBJECT:
			key_pick = Fields._trigger("+ Add")
			key_pick.pressed.connect(func() -> void: Picker.open(key_pick, Catalogue.of(k.key.cls), func(e: Catalogue.Entry) -> void: _put(e.get_value()), {scope = k.key.cls}))
			line.add_child(key_pick)
		else:
			key_text = LineEdit.new()
			key_text.placeholder_text = "+ key"
			key_text.custom_minimum_size.x = 50
			key_text.text_submitted.connect(func(t: String) -> void:
				if t.strip_edges() != "":
					_put(StringName(t.strip_edges()) if k.key.type == TYPE_STRING_NAME else t.strip_edges())
				key_text.clear())
			line.add_child(key_text)

	func _put(key: Variant) -> void:
		var d: Dictionary = read()
		if key not in d:
			d[key] = 0 if k.val.type == TYPE_INT else (0.0 if k.val.type == TYPE_FLOAT else (&"" if k.val.type == TYPE_STRING_NAME else ""))
			write(d)
		refresh()

	func refresh() -> void:
		for c in rows.get_children():
			c.queue_free()
		var d: Dictionary = read()
		for key: Variant in d:
			var row := HBoxContainer.new()
			var l := Label.new()
			l.text = Catalogue.name_of(key) if key is Object else String(key)
			l.custom_minimum_size.x = 50
			row.add_child(l)
			var vi := {type = k.val.type, name = str(key)}
			var f := Fields.make(func() -> Variant: return read()[key], func(v: Variant) -> void:
				var now: Dictionary = read()
				now[key] = v
				write(now), vi)
			row.add_child(f)
			row.add_child(Fields._small_button("x", "Take it out", func() -> void:
				var now: Dictionary = read()
				now.erase(key)
				write(now)
				refresh()))
			rows.add_child(row)


# What no editor here edits yet: shown, not changed.
class Fixed extends Field:
	var shown := Label.new()

	func build() -> void:
		shown.theme_type_variation = &"Muted"
		shown.clip_text = true
		shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(shown)

	func refresh() -> void:
		shown.text = Fields.describe(read())


# A value in a few words, for a list row or a fixed field: a slot as "Strike II", a resource by its name, a list by its count.
static func describe(v: Variant) -> String:
	if v == null:
		return "None"
	if v is Slot:
		return "%s %s" % [Catalogue.name_of(v.skill), Skill.roman(v.rank)] if v.skill else "Empty slot"
	if v is Object and v.has_method("label") and not v is Control:  # a record that names itself (Effect, ArenaSide)
		return v.label()
	if v is Tier:
		return "Tier %s" % str(v.get("dice")) if "dice" in v else "Tier"
	if v is Object:
		return Catalogue.name_of(v)
	if v is Array:
		return "%d" % v.size()
	if v is Dictionary:
		return "%d" % v.size()
	return str(v)
