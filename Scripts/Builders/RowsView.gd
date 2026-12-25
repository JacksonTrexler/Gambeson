class_name RowsView
extends Control

# A set piece's rows as the tiles they lay (SetPieceBuilder): each character of `locale.rows` is the look of its `locale.key` terrain, a space the
# ground left as it is. Painted with the mouse (press and drag), or from the keyboard and pad: arrows or the d-pad move the cursor, Enter or A
# paints it. It only reports (`pressed`, `dragged`, `released`): the builder paints and records. `readonly` is the piece as laid (no cursor, no
# input): `under` the ground behind it and `scatter` cell -> the ground sown over its tiles. The Map tab shows a whole map in it: `span` the tiles across
# and down (when the rows are fewer), `cell_min` and `cell_max` its least and most, `shade` a tile's wash (a Callable cell -> Color: heights, water), `marks` cell -> a
# colour over a tile (a side's anchor) and `labels` cell -> a few characters on it (a painted height).

signal pressed(cell: Vector2i)
signal dragged(cell: Vector2i)
signal released

const CELL_MIN := 10.0  # px a tile, least and most (the width decides, between)
const CELL_MAX := 24.0

var locale: Locale
var readonly := false
var under: Terrain  # the ground behind it (the readonly view)
var scatter := {}  # Vector2i -> Terrain
var cursor := Vector2i.ZERO
var span := Vector2i.ZERO  # the tiles across and down, when it isn't the rows' footprint
var cell_min := CELL_MIN
var cell_max := CELL_MAX
var shade := Callable()
var marks := {}  # Vector2i -> Color
var labels := {}  # Vector2i -> String
var _cell := CELL_MAX
var _down := false


func _init(l: Locale = null, view_only := false) -> void:
	locale = l
	readonly = view_only
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_mode = Control.FOCUS_NONE if view_only else Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_IGNORE if view_only else Control.MOUSE_FILTER_STOP
	resized.connect(_fit)
	_fit()


# The tiles across and down.
func grid() -> Vector2i:
	if span != Vector2i.ZERO:
		return span
	return locale.footprint() if locale else Vector2i.ZERO


func _fit() -> void:
	var g := grid()
	_cell = clampf(floorf(size.x / maxf(g.x, 1.0)), cell_min, cell_max) if size.x > 0.0 else CELL_MAX
	var want := Vector2(0, g.y * _cell)
	if custom_minimum_size != want:
		custom_minimum_size = want
	queue_redraw()


func refit() -> void:
	_fit()


# The cell under a point, or (-1, -1).
func cell_at(p: Vector2) -> Vector2i:
	var g := grid()
	var c := Vector2i((p / _cell).floor())
	return c if c.x >= 0 and c.y >= 0 and c.x < g.x and c.y < g.y else Vector2i(-1, -1)


func _draw() -> void:
	if locale == null:
		return
	var g := grid()
	for y in g.y:
		for x in g.x:
			var c := Vector2i(x, y)
			var r := Rect2(Vector2(c) * _cell, Vector2(_cell, _cell))
			var ch := locale.rows[y][x] if y < locale.rows.size() and x < locale.rows[y].length() else " "
			var t: Terrain = locale.key.get(ch)
			if under:
				_tile(under, r)
			elif t == null:
				draw_rect(r, Ui.MUTED.darkened(0.7))
			if t:
				_tile(t, r)
			elif scatter.has(c):
				_tile(scatter[c], r)
			if shade.is_valid():
				draw_rect(r, shade.call(c))
			if marks.has(c):
				draw_rect(r, marks[c])
			if labels.has(c) and _cell >= 9.0:
				draw_string(ThemeDB.fallback_font, r.position + Vector2(_cell * 0.28, _cell * 0.78), labels[c], HORIZONTAL_ALIGNMENT_LEFT, -1, int(_cell * 0.7), Color.WHITE)
			if not readonly and _cell >= CELL_MIN:
				draw_rect(r, Ui.MUTED.darkened(0.3), false, 1.0)
	if not readonly and has_focus():
		draw_rect(Rect2(Vector2(cursor) * _cell, Vector2(_cell, _cell)), Ui.GOLD, false, 2.0)


func _tile(t: Terrain, r: Rect2) -> void:
	draw_texture_rect(look_of(t), r, false)


# What a ground looks like: its art, or, for one with none, a flat colour taken from its name.
static func look_of(t: Terrain) -> Texture2D:
	if t.look:
		return t.look
	if not _flat.has(t.name):
		var img := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color.from_hsv(float(absi(hash(t.name)) % 360) / 360.0, 0.4, 0.7))
		_flat[t.name] = ImageTexture.create_from_image(img)
	return _flat[t.name]


static var _flat := {}  # name -> a 1x1 texture of its colour


func _gui_input(e: InputEvent) -> void:
	if readonly or locale == null:
		return
	var m := e as InputEventMouseButton
	if m and m.button_index == MOUSE_BUTTON_LEFT:
		if m.pressed:
			var c := cell_at(m.position)
			if c.x >= 0:
				_down = true
				cursor = c
				grab_focus()
				pressed.emit(c)
				queue_redraw()
		elif _down:
			_down = false
			released.emit()
		accept_event()
	elif e is InputEventMouseMotion and _down:
		var c := cell_at((e as InputEventMouseMotion).position)
		if c.x >= 0 and c != cursor:
			cursor = c
			dragged.emit(c)
			queue_redraw()
	elif e.is_action_pressed(&"ui_accept"):
		pressed.emit(cursor)
		released.emit()
		accept_event()
	else:
		for step in [[&"ui_left", Vector2i.LEFT], [&"ui_right", Vector2i.RIGHT], [&"ui_up", Vector2i.UP], [&"ui_down", Vector2i.DOWN]]:
			if e.is_action_pressed(step[0]):
				var to: Vector2i = cursor + step[1]
				var g := grid()
				if to.x >= 0 and to.y >= 0 and to.x < g.x and to.y < g.y:  # (at an edge the focus moves on)
					cursor = to
					queue_redraw()
					accept_event()
				return


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()
