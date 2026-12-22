class_name PhaseBox
extends PanelContainer

# The box at the top of the HUD that says what a phase of the battle is for: a title ("Preparing") and,
# under it, a row of symbols for each thing the player can do in it (a magnifier, an ally 1, a skull and tile 2: no sentence).
# The phase supplies both (HUD.prep_uses for preparation); this only lays them out, and hides itself
# when it has no title, so a new use of a phase never edits the layout.
# A row is an Array of chips, each {glyph: [PrepGlyph names], n: a count}; no `n` is just the symbols (the row's lead), n 0 greys it.

signal chose(i: int)  # a letter of the build row pressed (show_builds())

var title: Label
var lines: VBoxContainer
var builds: HBoxContainer  # preparation's build letters for the unit selected: a button each, the one it is in lit (show_builds())
var _said: Array = []


func _init() -> void:
	name = &"PhaseBox"
	theme_type_variation = &"Tip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	position.y = 2
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 0)
	add_child(col)
	title = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.theme_type_variation = &"Title"
	title.add_theme_color_override(&"font_color", Ui.GOLD)
	col.add_child(title)
	lines = VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lines.add_theme_constant_override(&"separation", 2)
	col.add_child(lines)
	builds = HBoxContainer.new()
	builds.name = &"Builds"
	builds.alignment = BoxContainer.ALIGNMENT_CENTER
	builds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	builds.add_theme_constant_override(&"separation", 2)
	col.add_child(builds)
	hide()


# Show `heading` over one row of chips per entry of `rows` (empty ones skipped); no heading hides the box.
func show_lines(heading: String, rows: Array) -> void:
	for l in lines.get_children():
		lines.remove_child(l)
		l.queue_free()
	_said = []
	if heading == "":
		hide()
		return
	title.text = heading
	for row: Array in rows:
		if row.is_empty():
			continue
		var box := HBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override(&"separation", 5)
		var said_row: Array[String] = []
		for chip: Dictionary in row:
			var n: int = chip.get("n", -1)
			var chunk := HBoxContainer.new()
			chunk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chunk.add_theme_constant_override(&"separation", 1)
			for g: StringName in chip.glyph:
				chunk.add_child(PrepGlyph.new(g, n == 0))
			if n >= 0:
				var l := Label.new()
				l.text = str(n)
				l.theme_type_variation = &"Small"
				l.add_theme_color_override(&"font_color", Ui.MUTED if n == 0 else Color.WHITE)
				chunk.add_child(l)
			box.add_child(chunk)
			said_row.append("+".join(chip.glyph) + (":%d" % n if n >= 0 else ""))
		_said.append(said_row)
		lines.add_child(box)
	show()
	reset_size()


# A row of build letters under the rows (Builds.letter(): A, B...), one button for each of `all` (their letters' indexes), `lit` the one the unit is
# in (gold, pressed) and `off` those it can't take up; none: no row. Pressing one emits chose(its index).
func show_builds(all: Array, lit := -1, off: Array = []) -> void:
	for b in builds.get_children():
		builds.remove_child(b)
		b.queue_free()
	for k: int in all:
		var b := Button.new()
		b.name = "Build%d" % k
		b.text = Builds.letter(k)
		b.toggle_mode = true
		b.set_pressed_no_signal(k == lit)
		b.disabled = k in off
		b.focus_mode = Control.FOCUS_NONE
		if k == lit:
			b.add_theme_color_override(&"font_pressed_color", Ui.GOLD)
		b.pressed.connect(chose.emit.bind(k))
		builds.add_child(b)
	builds.visible = not all.is_empty()
	if visible:
		reset_size()


# What the box says now: [title, rows of "glyph+glyph:n" chips], or [] hidden (for tests and screenshots).
func said() -> Array:
	if not visible:
		return []
	return [title.text, _said]
