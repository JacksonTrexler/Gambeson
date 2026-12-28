class_name BioforgeCut
extends HBoxContainer

# Bioforge's Cut tab (docs/plans/bio-cut.md; the user, 2026-12-27: a sprite "painted / blocked out for cut into a head, hat etc.", a best
# guess, then the covered gaps filled "20/80"). Import a sprite, box or brush its pixels to folk part slots, Guess, fill what a covering part
# hid, clean up with the brush, save folk parts the Tavern lists. Every control and gesture says a CutOps line (a box or a stroke: one line
# when it ends), so a recipe or an agent (god build cut --say ...) does exactly what the screen does, with the same undo. Its own history:
# Ctrl+Z here takes back cuts, not Bioforge's poses.

const ZOOM_MAX := 16  # canvas pixels per sprite pixel, at most (it fits the space it has)
const TOOLS := ["box", "paint", "erase", "hole", "brush", "pick"]
const SLOT_COLOURS := {"head": Color("#f2c14e"), "hair": Color("#e0607e"), "helmet": Color("#5fb3f2"), "torso": Color("#8ad46a"),
		"arm_upper": Color("#c08af0"), "arm_fore": Color("#f09a5a"), "thigh": Color("#5ad4c8"), "shin": Color("#d4d45a"),
		"weapon": Color("#f05a5a"), "offhand": Color("#a0a0f0")}

var doc := CutDoc.new()
var history := ForgeLog.new()
var ops := CutOps.new(doc, history)
var slot := "head"
var tool := "box"
var brush_colour := Color("#808080")
var fill_how := "continue"
var root := "res://"  # where Save writes (a test points it elsewhere)
var canvas: Control
var status: Label
var path_edit: LineEdit
var name_edit: LineEdit
var line_edit: LineEdit
var swatch: ColorRect
var previews: HFlowContainer
var _from := Vector2i(-1, -1)  # a gesture under way: where it began, the cells it crossed
var _cells: Array[Vector2i] = []
var _down := false


# The tab added to Bioforge's tabs (its one hook).
static func attach(tabs: TabContainer) -> BioforgeCut:
	var t := BioforgeCut.new()
	t.name = "Cut"
	tabs.add_child(t)
	return t


func _ready() -> void:
	_build()
	_refresh()


func _build() -> void:
	var left_scroll := ScrollContainer.new()
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.custom_minimum_size = Vector2(150, 0)
	left_scroll.follow_focus = true  # a pad walking down the column brings each control into view
	add_child(left_scroll)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(left)
	path_edit = LineEdit.new()
	path_edit.name = "Path"
	path_edit.placeholder_text = "res://…/sprite.png"
	path_edit.text_submitted.connect(func(t: String) -> void: say("import " + t))
	left.add_child(path_edit)
	_button(left, "Import", func() -> void: say("import " + path_edit.text.strip_edges()))
	_button(left, "Guess", func() -> void: say("guess"))
	_picker(left, "Slot", CutDoc.SLOTS, func(v: String) -> void: slot = v).set_meta(Pad.FIRST, true)
	_picker(left, "Tool", TOOLS, func(v: String) -> void: tool = v)
	var brush_row := HBoxContainer.new()
	left.add_child(brush_row)
	swatch = ColorRect.new()
	swatch.custom_minimum_size = Vector2(24, 24)
	swatch.color = brush_colour
	brush_row.add_child(swatch)
	var bl := Label.new()
	bl.text = "Brush"
	bl.theme_type_variation = &"Muted"
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brush_row.add_child(bl)
	_picker(left, "Fill", CutPx.FILLS, func(v: String) -> void: fill_how = v).select(CutPx.FILLS.find(fill_how))
	_button(left, "Fill slot", func() -> void: say("fill %s %s" % [slot, fill_how]))
	_picker(left, "Tones", ["own", "ramp"], func(v: String) -> void: say("tones " + v))
	name_edit = LineEdit.new()
	name_edit.name = "PartName"
	name_edit.placeholder_text = "name"
	left.add_child(name_edit)
	_button(left, "Save parts", func() -> void: say("save all " + name_edit.text.strip_edges().to_lower().replace(" ", "-")))
	var ur := HBoxContainer.new()
	left.add_child(ur)
	for pair: Array in [["Undo", undo], ["Redo", redo]]:
		var b := _button(ur, pair[0], pair[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_edit = LineEdit.new()
	line_edit.name = "Line"
	line_edit.placeholder_text = "box head 3,1 9,6"
	line_edit.text_submitted.connect(func(t: String) -> void:
		say(t)
		line_edit.clear())
	left.add_child(line_edit)
	status = Label.new()
	status.name = "Status"
	status.theme_type_variation = &"Muted"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(status)
	canvas = Control.new()
	canvas.name = "CutCanvas"
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_stretch_ratio = 2.0
	canvas.clip_contents = true
	canvas.gui_input.connect(_canvas_input)
	canvas.draw.connect(_draw_canvas)
	canvas.resized.connect(canvas.queue_redraw)
	add_child(canvas)
	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.follow_focus = true
	add_child(right_scroll)
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	previews = HFlowContainer.new()
	previews.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	previews.name = "Parts"
	right_scroll.add_child(previews)


func _button(parent: Control, text: String, on: Callable) -> Button:
	var b := Button.new()
	b.name = text.replace(" ", "")
	b.text = text
	b.pressed.connect(on)
	parent.add_child(b)
	return b


func _picker(parent: Control, label: String, items: Array, on: Callable) -> OptionButton:
	var l := Label.new()
	l.text = label
	l.theme_type_variation = &"Muted"
	parent.add_child(l)
	var o := OptionButton.new()
	o.name = label
	for it: String in items:
		o.add_item(it.replace("_", " "))
	o.item_selected.connect(func(i: int) -> void: on.call(String(items[i])))
	parent.add_child(o)
	return o


# --- the one way in

func say(line: String) -> Dictionary:
	var r := ops.say(line)
	status.text = "" if r.ok else "%s: %s%s" % [line, r.why, (" (%s)" % ", ".join(r.near)) if not r.near.is_empty() else ""]
	if not doc.outs.is_empty():
		var wrote := write_outs(doc, root)
		status.text = "saved %d files%s" % [wrote.size(), " (god import to list them)" if root == "res://" else ""]
	_refresh()
	return r


func undo() -> bool:
	var ok := not history.undo(doc).is_empty()
	_refresh()
	return ok


func redo() -> bool:
	var ok := not history.redo(doc).is_empty()
	_refresh()
	return ok


# The save lines said, written (the screen's Save and the CLI's): the paths.
static func write_outs(d: CutDoc, to := "res://") -> PackedStringArray:
	var wrote := PackedStringArray()
	for o: Array in d.outs:
		for s in (d.used() if o[0] == "all" else PackedStringArray([o[0]])):
			wrote.append_array(CutPx.save(d, s, o[1], to, o[2] if s in CutPx.HELD else ""))
	d.outs.clear()
	return wrote


func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e.is_action_pressed(&"ui_redo"):
		get_viewport().set_input_as_handled()
		redo()
	elif e.is_action_pressed(&"ui_undo"):
		get_viewport().set_input_as_handled()
		undo()


# --- the canvas

func zoom() -> int:
	if doc.w <= 1:
		return 1
	return clampi(mini(int(canvas.size.x / doc.w), int(canvas.size.y / doc.h)), 1, ZOOM_MAX)


func origin() -> Vector2:
	return ((canvas.size - Vector2(doc.w, doc.h) * zoom()) / 2.0).floor()


func cell_at(p: Vector2) -> Vector2i:
	var c := Vector2i(((p - origin()) / zoom()).floor())
	return c if doc.inside(c) else Vector2i(-1, -1)


func pos_of(c: Vector2i) -> Vector2:
	return origin() + (Vector2(c) + Vector2(0.5, 0.5)) * zoom()


# A press starts a gesture, a drag adds cells, the release says its one line (pick: no line, the brush takes the colour).
func _canvas_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var c := cell_at((e as InputEventMouseButton).position)
		if e.pressed:
			_down = c.x >= 0
			_from = c
			_cells.clear()
			if c.x >= 0:
				_cells.append(c)
			if tool == "pick" and c.x >= 0:
				brush_colour = doc.layer(doc.owner_at(c)).get_pixel(c.x, c.y) if doc.owner_at(c) != "" else doc.src.get_pixel(c.x, c.y)
				brush_colour.a = 1.0
				swatch.color = brush_colour
				_down = false
		elif _down:
			_down = false
			_end(c)
		canvas.queue_redraw()
	elif e is InputEventMouseMotion and _down:
		var c := cell_at((e as InputEventMouseMotion).position)
		if c.x >= 0 and not c in _cells:
			_cells.append(c)
		canvas.queue_redraw()


func _end(last: Vector2i) -> void:
	var words := " ".join(PackedStringArray(_cells.map(func(c: Vector2i) -> String: return "%d,%d" % [c.x, c.y])))
	match tool:
		"box":
			var to: Vector2i = last if last.x >= 0 else (_cells.back() if not _cells.is_empty() else _from)
			say("box %s %d,%d %d,%d" % [slot, _from.x, _from.y, to.x, to.y])
		"paint":
			say("paint %s %s" % [slot, words])
		"erase":
			say("erase " + words)
		"hole":
			say("hole %s %s" % [slot, words])
		"brush":
			say("brush %s #%s %s" % [slot, brush_colour.to_html(false), words])
	_cells.clear()


func _draw_canvas() -> void:
	var z := zoom()
	var o := origin()
	canvas.draw_rect(Rect2(o, Vector2(doc.w, doc.h) * z), Color(0.35, 0.56, 0.24))
	for s: String in CutDoc.SLOTS:
		var lay := doc.layer(s)
		var hl := doc.hole(s)
		for y in doc.h:
			for x in doc.w:
				var r := Rect2(o + Vector2(x, y) * z, Vector2(z, z))
				var c := lay.get_pixel(x, y)
				if c.a > 0:
					canvas.draw_rect(r, c)
					if s == slot or z >= 8:
						canvas.draw_rect(r.grow(-1), Color(SLOT_COLOURS[s], 0.9 if s == slot else 0.35), false, 1.0)
				if not hl.is_empty() and hl[y * doc.w + x] and s == slot:
					canvas.draw_rect(r.grow(-z * 0.3), Color(SLOT_COLOURS[s], 0.8))
	for y in doc.h:  # the source pixels no slot has yet, dimmed
		for x in doc.w:
			if doc.src.get_pixel(x, y).a > 0 and doc.owner_at(Vector2i(x, y)) == "" and not _overed(Vector2i(x, y)):
				canvas.draw_rect(Rect2(o + Vector2(x, y) * z, Vector2(z, z)), doc.src.get_pixel(x, y).darkened(0.45))
	if _down and tool == "box" and not _cells.is_empty():
		var a := Vector2(mini(_from.x, _cells.back().x), mini(_from.y, _cells.back().y))
		var b := Vector2(maxi(_from.x, _cells.back().x), maxi(_from.y, _cells.back().y)) + Vector2.ONE
		canvas.draw_rect(Rect2(o + a * z, (b - a) * z), SLOT_COLOURS[slot], false, 2.0)
	elif _down:
		for c in _cells:
			canvas.draw_rect(Rect2(o + Vector2(c) * z, Vector2(z, z)), Color(SLOT_COLOURS[slot], 0.5))


func _overed(p: Vector2i) -> bool:
	for s: String in doc.overs:
		if (doc.overs[s] as PackedByteArray)[(p.y * doc.w + p.x) * 4 + 3] > 0:
			return true
	return false


# Each slot with pixels as its part will be saved (snapped to its frame, tones settled), 4x, named.
func _refresh() -> void:
	if not is_node_ready():
		return
	canvas.queue_redraw()
	Bioforge._clear(previews)
	for s in doc.used():
		var part := CutPx.snap(doc, s)
		if part.is_empty():
			continue
		var box := VBoxContainer.new()
		var tr := TextureRect.new()
		tr.texture = ImageTexture.create_from_image(part.img)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.custom_minimum_size = Vector2((part.img as Image).get_size()) * 4
		box.add_child(tr)
		var l := Label.new()
		l.text = s.replace("_", " ")
		l.theme_type_variation = &"Muted"
		box.add_child(l)
		previews.add_child(box)
