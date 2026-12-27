class_name WordsBox
extends RefCounted

# The Words box of a forge tab (the Tile and Scenario tabs' own, now the Set piece and Map tabs' too): a line said through the builder's `say_words`
# (the verbs `god <kind>` takes), and a muted note of what it refused with the nearest words.


# A Words card in `f` at section `at`: a line box and a Say button calling `say` (a Callable text -> Dictionary with `ok`). Returns the note label.
static func card(f: Form, at: int, hint: String, say: Callable, note: String) -> Label:
	var words := Form.section(f, "Words")
	f.move_child(words.get_parent().get_parent(), at)
	var row := HBoxContainer.new()
	row.name = "Words"
	var box := LineEdit.new()
	box.name = "Say"
	box.placeholder_text = hint
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.text_submitted.connect(func(text: String) -> void:
		if say.call(text).ok:
			box.text = "")
	row.add_child(box)
	var go := Button.new()
	go.name = "Go"
	go.text = "Say"
	go.pressed.connect(func() -> void: box.text_submitted.emit(box.text))
	row.add_child(go)
	words.add_child(row)
	var label := Form.label(note, &"Muted")
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.visible = note != ""
	words.add_child(label)
	return label


# What the last said line refused, with the nearest words.
static func note_of(o: Ops) -> String:
	return "  ".join(PackedStringArray(o.refused.map(func(x: Dictionary) -> String: return "%s? %s" % [x.line, " ".join(x.near)])))
