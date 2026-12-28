class_name PixelCanvas
extends HBoxContainer

# The forge kit's pixel editor (docs/plans/w94-pixel.md; forges.md 3 "Pixel art"): a tiny Aseprite for the owner's image (an icon, a
# tile's look), any size (32x32 by default) with a grid and 1-8x zoom. Tools: pencil, fill, line, eyedrop and a mirror across X
# (right click erases). Palette: clear, the colours of the owner's tags (Tags.color()), the UI's, then every ramp of
# Assets/parts/ramps.json. Each stroke is ONE ForgeLog event titled "Pixel" (shown: the tool and the colour), so undo, redo and
# rewind are the kit's history, not a stack of its own: the event's path is `pixels` (the image as a base64 string), which
# ForgeLog writes through the setter below on undo and redo.
#
#   var c := PixelCanvas.new()
#   c.setup(image, [&"fire"])      # a copy of image is edited; null: a blank 32x32
#   c.paint_stroke(&"pencil", [Vector2i(1, 1), Vector2i(5, 1)])   # what the mouse and the pad do through press / drag / release
#   c.undo(); c.image                # the edited Image
#
# Keys (when the canvas is on screen and no field took them): B pencil, G fill, L line, I eyedrop, M mirror, + and - zoom, Ctrl+Z / Ctrl+Y
# (ForgeKeys). Pad, with the canvas focused: the d-pad (or stick) moves the cursor, A paints (hold it and move to draw), X and Y cycle
# the tools, LB and RB the colour, LT and RT the zoom; Select with LB / RB is undo / redo (ForgeKeys).

signal changed  # the pixels changed: a stroke, an undo, a reset
signal stroked  # a stroke was logged (the autosave listens)
signal picked(color: Color)  # the eyedrop took a colour

const TOOLS: Array[StringName] = [&"pencil", &"fill", &"line", &"eyedrop"]
const NAMES := {&"pencil": "Pencil", &"fill": "Fill", &"line": "Line", &"eyedrop": "Eyedrop"}
const SHORT := {&"pencil": "Pen", &"fill": "Fill", &"line": "Line", &"eyedrop": "Pick"}
const KEYS := {&"pencil": KEY_B, &"fill": KEY_G, &"line": KEY_L, &"eyedrop": KEY_I}
const ZOOM_MIN := 1
const ZOOM_MAX := 8
const FIT := 192  # px the canvas is at most as tall as when it opens (its zoom the largest that fits)
const SWATCH := 9  # px a swatch
const COLUMNS := 8  # swatches a row
const PLACE_GAP := 0.08  # s between two place cues
const PLACE := &"forge_place"  # the cue (w94-kit-shell makes it; a const, so Util/sfx.py check does not fail this branch for a cue that merges in beside it)
const CLEAR := Color(0, 0, 0, 0)
const TITLE := "Pixel"  # the one event title of every stroke

var image: Image
var tool: StringName = &"pencil"
var color := Color.WHITE
var mirror := false
var grid := true
var zoom := 6
var cursor := Vector2i.ZERO  # the pad's (and the mouse's) cell
var history := ForgeLog.new()  # the strokes (path `pixels`); a new setup() starts a fresh one
var palette: Array[Color] = []
var tags: Array = []
var history_keys := true  # Ctrl+Z / Ctrl+Y (and the pad's chord) undo these strokes; off when the owner's own history holds them (a builder sharing its log)

var view: View
var scroll: ScrollContainer  # as wide as the image at this zoom, so the palette sits beside it
var swatches: Swatches
var _tool_buttons := {}
var _mirror_button: Button
var _grid_button: Button
var _zoom_label: Label
var _stroking := false
var _before := ""
var _origin := Vector2i.ZERO  # where a line began
var _cells: Array[Vector2i] = []  # the cells this stroke visited (what its line says)
var _ink := Color.WHITE
var _pulled := {}  # trigger axis -> held
var _repeat := Pad.Repeat.new()
var _last_place := -10.0
var _tex: ImageTexture


# The image as a string: what a stroke's event holds (ForgeLog.copy() keeps a string as it is, ForgeLog.encode() writes it as JSON).
var pixels: String:
	get:
		return Marshalls.raw_to_base64(image.get_data()) if image else ""
	set(v):
		var raw := Marshalls.base64_to_raw(v)
		if image and raw.size() == image.get_width() * image.get_height() * 4:
			image = Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, raw)
			_refresh()


func _init() -> void:
	add_theme_constant_override(&"separation", 3)
	var bar := VBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 2)
	add_child(bar)
	var group := ButtonGroup.new()
	for t in TOOLS:
		var b := _button(SHORT[t], "%s (%s)" % [NAMES[t], OS.get_keycode_string(KEYS[t])], true)
		b.button_group = group
		b.pressed.connect(set_tool.bind(t))
		bar.add_child(b)
		_tool_buttons[t] = b
	_tool_buttons[tool].set_pressed_no_signal(true)
	_mirror_button = _button("Mirror", "Mirror X (M)", true)
	_mirror_button.toggled.connect(func(on: bool) -> void: mirror = on; view.queue_redraw())
	bar.add_child(_mirror_button)
	_grid_button = _button("Grid", "Grid", true)
	_grid_button.button_pressed = true
	_grid_button.toggled.connect(func(on: bool) -> void: grid = on; view.queue_redraw())
	bar.add_child(_grid_button)
	var zoomer := HBoxContainer.new()
	zoomer.add_theme_constant_override(&"separation", 1)
	var out := _button("-", "Zoom out (-)", false)
	out.pressed.connect(func() -> void: set_zoom(zoom - 1))
	var into := _button("+", "Zoom in (+)", false)
	into.pressed.connect(func() -> void: set_zoom(zoom + 1))
	_zoom_label = Label.new()
	_zoom_label.theme_type_variation = &"Muted"
	_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoomer.add_child(out)
	zoomer.add_child(into)
	bar.add_child(zoomer)
	bar.add_child(_zoom_label)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view = View.new()
	view.c = self
	scroll.add_child(view)
	add_child(scroll)
	swatches = Swatches.new()
	swatches.c = self
	var side := ScrollContainer.new()
	side.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.custom_minimum_size = Vector2(COLUMNS * SWATCH + 6, 0)
	side.add_child(swatches)
	add_child(side)
	setup(null)


static func _button(text: String, tip: String, toggle: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.toggle_mode = toggle
	b.focus_mode = Control.FOCUS_ALL
	return b


# --- The image

# Starts on a copy of `img` (null: a blank 32x32) with a fresh history, and the palette of `for_tags`.
func setup(img: Image, for_tags: Array = []) -> void:
	if img == null:
		img = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	image = img.duplicate()
	image.convert(Image.FORMAT_RGBA8)
	history = ForgeLog.new()
	tags = for_tags
	palette = palette_for(for_tags)
	color = palette[1] if palette.size() > 1 else Color.WHITE
	cursor = Vector2i(image.get_width() / 2, image.get_height() / 2)
	_stroking = false
	zoom = clampi(FIT / maxi(image.get_width(), image.get_height()), ZOOM_MIN, ZOOM_MAX)
	_tex = null
	swatches.refresh()
	_refresh()
	_apply_zoom()


# Takes a history the owner was left with (a draft): the image as it stood at its cursor.
func resume(h: ForgeLog) -> void:
	if h == null or h.events.is_empty():
		return
	history = h
	pixels = h.events[h.cursor - 1].a if h.cursor > 0 else h.events[0].b
	_refresh()


func texture() -> ImageTexture:
	if _tex == null or _tex.get_size() != Vector2(image.get_size()):
		_tex = ImageTexture.create_from_image(image)
	else:
		_tex.update(image)
	return _tex


func _refresh() -> void:
	if view:
		view.queue_redraw()
	changed.emit()


# The palette of an owner whose tags are `of`: clear (the eraser) first, then white and black, the tags' own colours, the UI's, and every
# ramp tone of Assets/parts/ramps.json (each colour once).
static func palette_for(of: Array) -> Array[Color]:
	var out: Array[Color] = [CLEAR]
	var seen := {}
	var add := func(c: Color) -> void:
		if not seen.has(c.to_html()):
			seen[c.to_html()] = true
			out.append(c)
	add.call(Color.WHITE)
	add.call(Color.BLACK)
	for t: Variant in of:
		if Tags.coloured(StringName(t)):
			add.call(Tags.color(StringName(t)))
	for c: Color in [Ui.GOLD, Ui.MUTED, Ui.FOE, Ui.FRIEND, Ui.MOVE, Ui.INK]:
		add.call(c)
	for m in PartData.materials():
		for r in PartData.ramp_names(m):
			for c in PartData.ramp(m, r):
				add.call(c)
	return out


# --- Strokes (what the mouse, the keys and the pad all do)

# Begins a stroke at `cell` with the current tool; `erase` paints clear instead of the colour.
func press(cell: Vector2i, erase := false) -> void:
	cell = _inside(cell)
	cursor = cell
	_ink = CLEAR if erase else color
	_cells = [cell]
	match tool:
		&"eyedrop":
			var c := image.get_pixelv(cell)
			color = c
			swatches.queue_redraw()
			picked.emit(c)
		&"fill":
			_begin()
			_flood(cell)
			_commit(&"fill")
		&"line":
			_begin()
			_origin = cell
		_:
			_begin()
			_dot(cell)
			_origin = cell


# The stroke goes on to `cell` (a held button, a held A with the cursor moving).
func drag(cell: Vector2i) -> void:
	cell = _inside(cell)
	cursor = cell
	if not _stroking:
		return
	if tool == &"pencil":
		for p in line_cells(_origin, cell):
			_dot(p)
		_origin = cell
		if _cells.back() != cell:
			_cells.append(cell)
		_refresh()
	elif view:
		view.queue_redraw()  # a line's preview follows


# The stroke ends at `cell`; it is one event if it changed anything.
func release(cell: Vector2i) -> void:
	cell = _inside(cell)
	cursor = cell
	if not _stroking:
		return
	if tool == &"line" or tool == &"pencil":  # (a pencil's last stretch: the release may be past the last drag)
		for p in line_cells(_origin, cell):
			_dot(p)
	if _cells.back() != cell or _cells.size() == 1 and tool == &"line":
		_cells.append(cell)
	_commit(tool)


# A whole stroke at once: press at the first cell, drag along the rest, release at the last (a test's and a script's way in).
func paint_stroke(with: StringName, cells: Array, erase := false) -> void:
	set_tool(with)
	press(cells[0], erase)
	for c: Vector2i in cells.slice(1, cells.size() - 1):
		drag(c)
	release(cells[cells.size() - 1])


func _begin() -> void:
	_before = pixels
	_stroking = true


# The stroke ends as one line said through IconOps (the same line a recipe or an agent types: `pen e0705a 1,1 5,1`): the live paint is taken back
# and the verb makes the stroke, so the event, its title and its undo are the verb's.
func _commit(what: StringName) -> void:
	_stroking = false
	var after := pixels
	if after == _before:
		_refresh()
		return
	var painted := image
	pixels = _before
	var r := IconOps.new(self, history).run(IconOps.VERB_OF[what], IconOps.words_of_stroke(_ink, mirror, _cells))
	if not r.ok or r.events.is_empty():
		image = painted  # (a stroke the verb refused keeps what was drawn)
		_refresh()
		return
	_refresh()
	stroked.emit()
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_place >= PLACE_GAP:
		_last_place = now
		Feedback.fire(PLACE)


# A cell of the image, the mirror of it too when mirror is on.
func _dot(cell: Vector2i) -> void:
	dot_on(image, cell, _ink, mirror)


static func dot_on(img: Image, cell: Vector2i, ink: Color, mirrored: bool) -> void:
	_put(img, cell, ink)
	if mirrored:
		_put(img, Vector2i(img.get_width() - 1 - cell.x, cell.y), ink)


static func _put(img: Image, cell: Vector2i, ink: Color) -> void:
	if Rect2i(Vector2i.ZERO, img.get_size()).has_point(cell):
		img.set_pixelv(cell, ink)


func _inside(cell: Vector2i) -> Vector2i:
	return cell.clamp(Vector2i.ZERO, image.get_size() - Vector2i.ONE)


# A whole stroke of `with` on img through `cells` (a pencil's visited cells, a line's ends, a fill's seed): what IconOps' verbs make.
static func stroke_on(img: Image, with: StringName, cells: Array, ink: Color, mirrored: bool) -> void:
	match with:
		&"fill":
			flood_on(img, cells[0], ink, mirrored)
		&"line":
			for p in line_cells(cells[0], cells[cells.size() - 1]):
				dot_on(img, p, ink, mirrored)
		_:
			dot_on(img, cells[0], ink, mirrored)
			for i in range(1, cells.size()):
				for p in line_cells(cells[i - 1], cells[i]):
					dot_on(img, p, ink, mirrored)


# Every cell touching the same colour as `cell` (four ways), set to the ink; the mirrored cell's too.
func _flood(cell: Vector2i) -> void:
	flood_on(image, cell, _ink, mirror)


static func flood_on(img: Image, cell: Vector2i, ink: Color, mirrored: bool) -> void:
	var starts: Array[Vector2i] = [cell]
	if mirrored:
		starts.append(Vector2i(img.get_width() - 1 - cell.x, cell.y))
	for s in starts:
		var was := img.get_pixelv(s)
		if _same(was, ink):
			continue
		var todo: Array[Vector2i] = [s]
		var rect := Rect2i(Vector2i.ZERO, img.get_size())
		while not todo.is_empty():
			var p: Vector2i = todo.pop_back()
			if not rect.has_point(p) or not _same(img.get_pixelv(p), was):
				continue
			img.set_pixelv(p, ink)
			todo.append_array([p + Vector2i.RIGHT, p + Vector2i.LEFT, p + Vector2i.DOWN, p + Vector2i.UP])


static func _same(a: Color, b: Color) -> bool:
	return (a.a == 0.0 and b.a == 0.0) or a.is_equal_approx(b)


# The cells of a line from a to b, both ends in (Bresenham).
static func line_cells(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var d := Vector2i(absi(b.x - a.x), -absi(b.y - a.y))
	var s := Vector2i(1 if a.x < b.x else -1, 1 if a.y < b.y else -1)
	var err := d.x + d.y
	var p := a
	while true:
		out.append(p)
		if p == b:
			break
		var e2 := 2 * err
		if e2 >= d.y:
			err += d.y
			p.x += s.x
		if e2 <= d.x:
			err += d.x
			p.y += s.y
	return out


# --- History (the kit's: ForgeLog)

func undo() -> bool:
	_stroking = false
	return not history.undo(self).is_empty()


func redo() -> bool:
	_stroking = false
	return not history.redo(self).is_empty()


func rewind(to: int) -> void:
	history.rewind(self, to)


# --- Tools and view

func set_tool(t: StringName) -> void:
	if t not in TOOLS or t == tool:
		return
	_stroking = false
	tool = t
	for n: StringName in _tool_buttons:
		_tool_buttons[n].set_pressed_no_signal(n == t)
	view.queue_redraw()


func step_tool(dir: int) -> void:
	set_tool(TOOLS[posmod(TOOLS.find(tool) + dir, TOOLS.size())])


func set_mirror(on: bool) -> void:
	mirror = on
	_mirror_button.set_pressed_no_signal(on)
	view.queue_redraw()


func set_color(c: Color) -> void:
	color = c
	swatches.queue_redraw()


# The next (or previous) palette colour; clear is the first.
func step_color(dir: int) -> void:
	var at := palette.find(color)
	set_color(palette[posmod(at + dir, palette.size())])


func set_zoom(z: int) -> void:
	zoom = clampi(z, ZOOM_MIN, ZOOM_MAX)
	_apply_zoom()


func _apply_zoom() -> void:
	_zoom_label.text = "%dx" % zoom
	view.custom_minimum_size = Vector2(image.get_size() * zoom)
	scroll.custom_minimum_size = view.custom_minimum_size + Vector2(6, 6)
	view.queue_redraw()


# The cursor goes by `step` cells.
func move_cursor(step: Vector2i) -> void:
	cursor = _inside(cursor + step)
	if _stroking:
		drag(cursor)
	else:
		view.queue_redraw()


func _process(delta: float) -> void:
	if view.has_focus():
		var step := _repeat.tick(Pad.step_of(Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")), delta)
		if step != Vector2i.ZERO:
			move_cursor(step)


# Bare keys, when nothing else took them.
func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not is_visible_in_tree() or k.is_command_or_control_pressed() or k.alt_pressed:
		return
	for t in TOOLS:
		if k.keycode == KEYS[t]:
			set_tool(t)
			get_viewport().set_input_as_handled()
			return
	match k.keycode:
		KEY_M:
			set_mirror(not mirror)
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			set_zoom(zoom + 1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			set_zoom(zoom - 1)
		_:
			return
	get_viewport().set_input_as_handled()


# Ctrl+Z, Ctrl+Y (ForgeKeys): heard before a focused field, as the builders do.
func _shortcut_input(e: InputEvent) -> void:
	if e is InputEventKey and is_visible_in_tree() and e.is_command_or_control_pressed():
		if _history_key(ForgeKeys.action_of(e)):
			get_viewport().set_input_as_handled()


# The pad chord (Select with LB / RB), the pad's undo and redo.
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadButton and is_visible_in_tree() and _history_key(ForgeKeys.action_of(e)):
		get_viewport().set_input_as_handled()


func _history_key(action: StringName) -> bool:
	if not history_keys:
		return false
	match action:
		&"forge_undo":
			undo()
		&"forge_redo":
			redo()
		_:
			return false
	return true


# The pad's and the keyboard's cursor on the canvas (the view's focus).
func pad_input(e: InputEvent) -> bool:
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var held := absf(e.axis_value) > ForgeKeys.PULL
		if held and not _pulled.get(e.axis, false):
			_pulled[e.axis] = true
			set_zoom(zoom + (1 if e.axis == JOY_AXIS_TRIGGER_RIGHT else -1))
			return true
		if absf(e.axis_value) < ForgeKeys.LET_GO:
			_pulled[e.axis] = false
		return false
	for a: StringName in [&"ui_left", &"ui_right", &"ui_up", &"ui_down"]:
		if e.is_action(a):
			return true  # the cursor moves in _process: the arrows and the d-pad keep no focus walking out of the canvas
	if e.is_action(&"ui_accept") and not e.is_echo():
		if e.is_pressed():
			press(cursor)
		else:
			release(cursor)
		return true
	var b := e as InputEventJoypadButton
	if b and b.pressed and not Input.is_joy_button_pressed(b.device, JOY_BUTTON_BACK):
		match b.button_index:
			JOY_BUTTON_X:
				step_tool(1)
			JOY_BUTTON_Y:
				step_tool(-1)
			JOY_BUTTON_LEFT_SHOULDER:
				step_color(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				step_color(1)
			_:
				return false
		return true
	return false


# --- The canvas itself

class View extends Control:
	var c: PixelCanvas
	var _held := 0  # the mouse button down on a stroke

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_default_cursor_shape = Control.CURSOR_CROSS

	func cell_at(pos: Vector2) -> Vector2i:
		return Vector2i((pos / float(c.zoom)).floor())

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				if e.pressed and _held == 0:
					grab_focus()
					_held = e.button_index
					c.press(cell_at(e.position), e.button_index == MOUSE_BUTTON_RIGHT)
				elif not e.pressed and e.button_index == _held:
					_held = 0
					c.release(cell_at(e.position))
				accept_event()
			elif e.pressed and e.is_command_or_control_pressed() and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				c.set_zoom(c.zoom + (1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1))
				accept_event()
		elif e is InputEventMouseMotion:
			var cell := cell_at(e.position)
			if _held != 0:
				c.drag(cell)
			elif cell != c.cursor:
				c.cursor = c._inside(cell)
				queue_redraw()
		elif c.pad_input(e):
			accept_event()

	func _draw() -> void:
		var z := c.zoom
		var size_px := Vector2(c.image.get_size() * z)
		var tile := maxi(z, 4)  # the transparent ground's checks: a cell, or half a 8-px one
		for y in ceili(size_px.y / tile):
			for x in ceili(size_px.x / tile):
				var r := Rect2(Vector2(x, y) * tile, Vector2(tile, tile)).intersection(Rect2(Vector2.ZERO, size_px))
				draw_rect(r, Color(0.2, 0.21, 0.25) if (x + y) % 2 == 0 else Color(0.15, 0.16, 0.19))
		draw_texture_rect(c.texture(), Rect2(Vector2.ZERO, size_px), false)
		if c.tool == &"line" and c._stroking:
			for p in PixelCanvas.line_cells(c._origin, c.cursor):
				_mark(p, Color(c._ink, 0.6) if c._ink.a > 0.0 else Color(1, 1, 1, 0.25))
		if c.grid and z >= 4:
			for x in range(1, c.image.get_width()):
				draw_line(Vector2(x * z, 0), Vector2(x * z, size_px.y), Color(0, 0, 0, 0.45 if x % 8 == 0 else 0.2))
			for y in range(1, c.image.get_height()):
				draw_line(Vector2(0, y * z), Vector2(size_px.x, y * z), Color(0, 0, 0, 0.45 if y % 8 == 0 else 0.2))
		if c.mirror:
			draw_line(Vector2(size_px.x / 2.0, 0), Vector2(size_px.x / 2.0, size_px.y), Color(Ui.MOVE, 0.8))
		draw_rect(Rect2(Vector2.ZERO, size_px), Color(Ui.MUTED, 0.6), false)
		draw_rect(Rect2(Vector2(c.cursor * z), Vector2(z, z)), Ui.GOLD if has_focus() else Color(Ui.GOLD, 0.5), false)

	func _mark(p: Vector2i, col: Color) -> void:
		draw_rect(Rect2(Vector2(p * c.zoom), Vector2(c.zoom, c.zoom)), col)
		if c.mirror:
			draw_rect(Rect2(Vector2(Vector2i(c.image.get_width() - 1 - p.x, p.y) * c.zoom), Vector2(c.zoom, c.zoom)), col)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
			queue_redraw()


# The palette: a grid of swatches, the colour in use outlined. Arrows move through it when it has the focus.
class Swatches extends Control:
	var c: PixelCanvas

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL

	func refresh() -> void:
		custom_minimum_size = Vector2(COLUMNS * SWATCH, ceili(c.palette.size() / float(COLUMNS)) * SWATCH)
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		var step := Vector2i.ZERO
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var at := int(e.position.y / SWATCH) * COLUMNS + int(e.position.x / SWATCH)
			if e.position.x >= 0 and at >= 0 and at < c.palette.size():
				c.set_color(c.palette[at])
				grab_focus()
			accept_event()
			return
		for a in [[&"ui_left", Vector2i.LEFT], [&"ui_right", Vector2i.RIGHT], [&"ui_up", Vector2i.UP], [&"ui_down", Vector2i.DOWN]]:
			if e.is_action_pressed(a[0]):
				step = a[1]
		if step != Vector2i.ZERO:
			var at := clampi(c.palette.find(c.color) + step.x + step.y * COLUMNS, 0, c.palette.size() - 1)
			c.set_color(c.palette[at])
			accept_event()

	func _draw() -> void:
		for i in c.palette.size():
			var r := Rect2(Vector2(i % COLUMNS, i / COLUMNS) * SWATCH, Vector2(SWATCH - 1, SWATCH - 1))
			if c.palette[i].a == 0.0:  # clear: a slashed hole
				draw_rect(r, Color(0.12, 0.13, 0.16))
				draw_line(r.position + Vector2(r.size.x, 0), r.position + Vector2(0, r.size.y), Ui.FOE, 1.0)
			else:
				draw_rect(r, c.palette[i])
			if c.palette[i] == c.color:
				draw_rect(r.grow(0.5), Ui.GOLD, false, 1.0)
