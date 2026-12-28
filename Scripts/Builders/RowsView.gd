class_name RowsView
extends Control

# A set piece's rows as the tiles they lay (SetPieceBuilder): each character of `locale.rows` is the look of its `locale.key` terrain, a space the
# ground left as it is. Painted with the mouse (press and drag), or from the keyboard and pad: arrows or the d-pad move the cursor, Enter or A
# paints it. It only reports (`pressed`, `dragged`, `released`): the builder paints and records. `readonly` is the piece as laid (no cursor, no
# input): `under` the ground behind it and `scatter` cell -> the ground sown over its tiles. The Map tab shows a whole map in it: `span` the tiles across
# and down (when the rows are fewer), `cell_min` and `cell_max` its least and most, `shade` a tile's wash (a Callable cell -> Color: heights, water), `marks` cell -> a
# colour over a tile (a side's anchor) and `labels` cell -> a few characters on it (a painted height). Ground with art is drawn composed, blended
# through the dual grid as a battle shows it (GroundLayer.tile_of); a stroke recomposes only the display cells touching the tiles it changed.

signal pressed(cell: Vector2i)
signal dragged(cell: Vector2i)
signal released
signal hovered(cell: Vector2i)  # the pointer over a tile with no button down; (-1, -1) when it leaves (a stamp's ghost)

const CELL_MIN := 10.0  # px a tile, least and most (the width decides, between)
const CELL_MAX := 24.0
const GRID := Color(0, 0, 0, 0.16)  # the edit grid over the ground: faint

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
var ghost: Array[Vector2i] = []  # the tiles a stroke under way will lay, shown over the ground before it is released (WorldStroke)
var ghost_look: Terrain  # what the ghost lays (drawn faint over its tiles; none: a gold wash)
var ghost_text := ""  # a few characters on each ghost tile (a height's digit)
var origin := Vector2i.ZERO  # the world cell of its first tile: the ground's variation by position (a battle's own, for a patch of one)
var last_ms := 0.0  # what the last draw took, composing included (a test reads)
var composed := 0  # display cells the last draw recomposed (a test reads)
var _cell := CELL_MAX
var _down := false
var _composing := true  # the ground layer knob: off, the painter draws a flat tile a cell as before
var _synced := Vector2i(-1, -1)
var _eff: Array = []  # the terrain each tile shows, row by row (Terrain or null)
var _tiles: Array = []  # display cell (a row of grid.x + 1) -> [atlas texture, region], or null
var _looks := {}  # Terrain -> its TileLook (GroundLayer.look_for)
var _wash: ImageTexture
var _gl: GroundLayer  # a layer with no map: it composes (tile_of) into the shared atlas


func _init(l: Locale = null, view_only := false) -> void:
	locale = l
	readonly = view_only
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR  # (composed 32 px tiles drawn smaller)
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
	var t0 := Time.get_ticks_usec()
	var g := grid()
	_sync()
	var bounds := Rect2(Vector2.ZERO, Vector2(g) * _cell)
	for y in g.y:  # what no composed tile covers: ground with no art, or none at all
		for x in g.x:
			var t: Terrain = _eff[y * g.x + x]
			if t == null:
				draw_rect(Rect2(Vector2(x, y) * _cell, Vector2(_cell, _cell)), Ui.MUTED.darkened(0.7))
			elif not _composing or _look_of(t) == null:
				_tile(t, Rect2(Vector2(x, y) * _cell, Vector2(_cell, _cell)))
	if _composing:  # the blended ground, as a battle draws it: display cell d is the tile half a cell up and left of cell d
		var w := g.x + 1
		for y in g.y + 1:
			for x in w:
				var at: Variant = _tiles[y * w + x]
				if at == null:
					continue
				var r := Rect2((Vector2(x, y) - Vector2(0.5, 0.5)) * _cell, Vector2(_cell, _cell)).intersection(bounds)
				var src: Rect2 = at[1]
				var k := src.size.x / _cell
				var from := (r.position - (Vector2(x, y) - Vector2(0.5, 0.5)) * _cell) * k
				draw_texture_rect_region(at[0], r, Rect2(src.position + from, r.size * k))
	if shade.is_valid():  # the wash (heights, water): a pixel a tile, drawn smoothed so it follows the ground and never squares it
		var wash := Image.create_empty(g.x, g.y, false, Image.FORMAT_RGBA8)
		for y in g.y:
			for x in g.x:
				wash.set_pixel(x, y, shade.call(Vector2i(x, y)))
		_wash = ImageTexture.create_from_image(wash)  # (kept: the draw command outlives this call)
		draw_texture_rect(_wash, bounds, false)
	for c: Vector2i in marks:
		draw_rect(Rect2(Vector2(c) * _cell, Vector2(_cell, _cell)), marks[c])
	for c in ghost:
		var r := Rect2(Vector2(c) * _cell, Vector2(_cell, _cell))
		if ghost_look:
			draw_texture_rect(look_of(ghost_look), r, false, Color(1, 1, 1, 0.7))
		else:
			draw_rect(r, Color(Ui.GOLD, 0.4))
		draw_rect(r, Ui.GOLD, false, 1.0)
		if ghost_text != "" and _cell >= 9.0:
			draw_string(ThemeDB.fallback_font, Vector2(c) * _cell + Vector2(_cell * 0.28, _cell * 0.78), ghost_text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_cell * 0.7), Color.WHITE)
	if _cell >= 9.0:
		for c: Vector2i in labels:
			draw_string(ThemeDB.fallback_font, Vector2(c) * _cell + Vector2(_cell * 0.28, _cell * 0.78), labels[c], HORIZONTAL_ALIGNMENT_LEFT, -1, int(_cell * 0.7), Color.WHITE)
	if not readonly and _cell >= CELL_MIN:  # the cells to edit, one faint line each (the ground itself has none)
		var lines := PackedVector2Array()
		for x in g.x + 1:
			lines.append(Vector2(x, 0) * _cell)
			lines.append(Vector2(x, g.y) * _cell)
		for y in g.y + 1:
			lines.append(Vector2(0, y) * _cell)
			lines.append(Vector2(g.x, y) * _cell)
		draw_multiline(lines, GRID, 1.0)
	if not readonly and has_focus():
		draw_rect(Rect2(Vector2(cursor) * _cell, Vector2(_cell, _cell)), Ui.GOLD, false, 2.0)
	last_ms = (Time.get_ticks_usec() - t0) / 1000.0


func _tile(t: Terrain, r: Rect2) -> void:
	draw_texture_rect(look_of(t), r, false)


# --- The composed ground (GroundLayer.tile_of: the same tiles, signatures and atlas a battle draws, so the painter reads as the ground it makes)

# What a tile shows: its key's terrain, else the scatter's, else the ground behind it.
func _terrain_at(c: Vector2i) -> Terrain:
	var y := c.y
	var ch := locale.rows[y][c.x] if y < locale.rows.size() and c.x < locale.rows[y].length() else " "
	var t: Terrain = locale.key.get(ch)
	if t == null:
		t = scatter.get(c)
	return t if t else under


# Brings the composed tiles to what the rows are: only the display cells touching a tile that changed since the last draw are recomposed
# (the whole grid when it was never composed, or its size changed).
func _sync() -> void:
	var g := grid()
	_composing = LookTuning.current().ground_layer
	var fresh := g != _synced or _eff.size() != g.x * g.y
	var pend := {}
	if fresh:
		_synced = g
		_eff.resize(g.x * g.y)
		_tiles.clear()
		_tiles.resize((g.x + 1) * (g.y + 1))
		_tiles.fill(null)
	for y in g.y:
		for x in g.x:
			var t := _terrain_at(Vector2i(x, y))
			if t != _eff[y * g.x + x] or fresh:
				_eff[y * g.x + x] = t
				if not fresh:
					for o in GroundLayer.TOUCH:
						pend[Vector2i(x, y) + o] = true
	composed = 0
	if not _composing:
		return
	if fresh:
		for y in g.y + 1:
			for x in g.x + 1:
				pend[Vector2i(x, y)] = true
	if _gl == null:
		_gl = GroundLayer.new()
	var w := g.x + 1
	for d: Vector2i in pend:
		var looks := _corners(d)
		_tiles[d.y * w + d.x] = _gl.tile_of(looks, d + origin) if looks.any(func(l: Variant) -> bool: return l != null) else null
		composed += 1


# The looks at display cell d's four corners (TL TR BL BR), the edge's tiles carried on past it.
func _corners(d: Vector2i) -> Array:
	var g := grid()
	var out := []
	for o in GroundLayer.CORNERS:
		var c: Vector2i = (d + o).clamp(Vector2i.ZERO, g - Vector2i.ONE)
		out.append(_look_of(_eff[c.y * g.x + c.x]))
	return out


func _look_of(t: Terrain) -> TileLook:
	if t == null:
		return null
	if not _looks.has(t):
		_looks[t] = GroundLayer.look_for(t)
	return _looks[t]


# The signature of the tile a battle's Ground layer would lay at display cell d (offset by `origin`): a test reads it.
func signature(d: Vector2i) -> String:
	_sync()
	if _gl == null:
		_gl = GroundLayer.new()
	return _gl.signature_of(_corners(d), d + origin)


func _exit_tree() -> void:
	if _gl:
		_gl.free()
		_gl = null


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
	elif e is InputEventMouseMotion:
		hovered.emit(cell_at((e as InputEventMouseMotion).position))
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
	elif what == NOTIFICATION_MOUSE_EXIT and not readonly:
		hovered.emit(Vector2i(-1, -1))
