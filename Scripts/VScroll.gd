class_name VScroll
extends ScrollContainer

# A menu that scrolls up and down where it's taller than the screen (the HScroll's twin for a column).
# Put the menu's content in it (a scene's own child nodes, or `VScroll.wrap(content)`): it asks its parent for
# the content's height but no more than the screen's less `reserve` (what the rest of the menu around it takes:
# its panel's margins, the heads and buttons beside it), so a panel holding it stops at the screen's edge and the
# content scrolls inside. Filling the screen itself (a whole page), it is simply the screen's size.
# The wheel, a trackpad pan and keyboard focus (follow_focus) scroll it; the bar shows only while it's needed.
# Not HScroll's arrows and drag: a column has room for a bar, and the wheel is what a menu's reader reaches for.

@export var reserve := 16.0:  # px of the screen the menu around it keeps, so it ends just short of the edge
	set(v):
		reserve = v
		if is_node_ready():
			_fit()

# In a column with other things under it (a unit card over its hotbar and buttons): their height counts toward `reserve`,
# so the column stays inside its panel and this part is what scrolls. It scrolls without a visible bar (wheel or drag),
# because a bar's width would narrow a card in a narrow panel, wrapping its text and making it taller than it needs.
# With no bar to say so, a soft fade and a chevron sit on its bottom edge while there is more below (more_below()).
@export var beside := false:
	set(v):
		beside = v
		vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if v else ScrollContainer.SCROLL_MODE_AUTO
		_hint_on(v)
		if is_node_ready():
			_fit()


# With `beside` too: it scrolls a whole row at a time, never cutting one. A row is a child of the content (a box inside it counts by its own
# children: the card's Rows); the pane is as tall as the rows that fit from the first one showing, so what it shows is whole rows
# and a wheel step moves one row. Without it the pane is as tall as the room and cuts wherever that falls.
@export var rows := false

const HINT_HEIGHT := 14.0  # px of the fade at the bottom edge
var _hint: Control  # the fade (a top-level child: the scroll leaves it where it is, not scrolling it with the content)
var _hint_up: Control  # ...and at the top edge, while there is more above (rows: it can be scrolled back)
var _top := 0  # rows: the index of the first row showing
var _edges: Array[Vector2] = []  # rows: each row's top and bottom in the content's space, as last laid out
var _pan := 0.0  # rows: a trackpad pan's distance not yet a step


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
	gui_input.connect(_rows_input)
	child_entered_tree.connect(func(c: Node) -> void:
		if c is Control:
			c.minimum_size_changed.connect(_fit)
			c.visibility_changed.connect(_fit))


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	if beside:
		get_parent().get_parent().resized.connect(_fit)
		for c in get_parent().get_children():
			if c != self and c is Control:
				c.minimum_size_changed.connect(_fit)
				c.visibility_changed.connect(_fit)
				c.resized.connect(_fit)
	_fit()


# `content` in a new VScroll that takes its place under its parent (or alone, if it has none yet).
static func wrap(content: Control, keep := 16.0) -> VScroll:
	var s := VScroll.new()
	s.reserve = keep
	var at := content.get_parent()
	var i := content.get_index() if at else 0
	if at:
		at.remove_child(content)
	s.add_child(content)
	if at:
		at.add_child(s)
		at.move_child(s, i)
	return s


# The height it asks for: the content's, to the most the screen has to give.
func _fit() -> void:
	var need := _need()
	var room := get_viewport_rect().size.y - reserve
	var col := get_parent() as BoxContainer
	var panel := col.get_parent() as PanelContainer if col else null
	if beside and panel:  # the panel's inner height as anchored (not its size: that grows to hold its content), less what the column's other children take (as laid out: a wrapped label is taller than its minimum)
		room = get_viewport_rect().size.y * (panel.anchor_bottom - panel.anchor_top) + panel.offset_bottom - panel.offset_top - panel.get_theme_stylebox(&"panel").get_minimum_size().y
		for c in col.get_children():
			if c != self and c is Control and c.visible and not c.size_flags_vertical & Control.SIZE_EXPAND:
				room -= maxf(c.get_combined_minimum_size().y, c.size.y) + col.get_theme_constant(&"separation")
	room = maxf(room, 0.0)
	custom_minimum_size.y = _window(need, room) if rows and beside else minf(need, room)


func _need() -> float:
	var need := 0.0
	for c in get_children():
		if c is Control and c.visible and c != _hint and c != _hint_up:
			need = maxf(need, c.get_combined_minimum_size().y)
	return need


# rows: the height of the whole rows from the one at the top (_top) that fit `room`; the first row showing is kept in range, so the last
# row can always be reached and the pane never ends short of it.
func _window(need: float, room: float) -> float:
	if _edges.is_empty() or need <= room:
		_top = 0
		return minf(need, room)
	var last := _edges.size() - 1
	var farthest := last  # the first row from which the last still fits
	for i in _edges.size():
		if _edges[last].y - _edges[i].x <= room + 0.01:
			farthest = i
			break
	_top = clampi(_top, 0, farthest)
	var j := _top
	while j < last and _edges[j + 1].y - _edges[_top].x <= room + 0.01:
		j += 1
	return minf(_edges[j].y - _edges[_top].x, room)


# rows: the content's rows, top and bottom, as it lays out now.
func _row_edges() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for c in get_children():
		if c is Control and c.visible and c != _hint and c != _hint_up:
			_rows_in(c, 0.0, out)
	return out


func _rows_in(box: Control, base: float, out: Array[Vector2]) -> void:
	for c in box.get_children():
		if not (c is Control and c.visible) or c.size.y < 0.5:
			continue
		if c is VBoxContainer and c.get_child_count() > 0:
			_rows_in(c, base + c.position.y, out)
		else:
			out.append(Vector2(base + c.position.y, base + c.position.y + c.size.y))


# rows: one row to the wheel (and to a trackpad pan's each notch).
func _rows_input(e: InputEvent) -> void:
	if not (rows and beside):
		return
	var step := 0
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		step = 1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
	elif e is InputEventPanGesture:
		_pan += e.delta.y
		if absf(_pan) >= 1.0:
			step = int(signf(_pan))
			_pan = 0.0
	else:
		return
	accept_event()
	if step != 0:
		_top += step  # kept in range by _fit()
		_fit()


# Whether content is hidden below the bottom edge.
func more_below() -> bool:
	return _need() - size.y - scroll_vertical > 1.0


func _hint_on(on: bool) -> void:
	if on and _hint == null:
		_hint = _new_hint(false)
		_hint_up = _new_hint(true)
		set_process(true)
	elif not on and _hint != null:
		_hint.queue_free()
		_hint_up.queue_free()
		_hint = null
		_hint_up = null
		set_process(false)


func _new_hint(up: bool) -> Control:
	var c := Control.new()
	c.top_level = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_draw_hint.bind(c, up))
	add_child(c)
	return c


func _process(_d: float) -> void:
	if _hint == null:
		return
	if rows and beside:  # the rows as laid out now: a change (a new unit's card) refits the pane, and the first row showing is kept at the top
		var edges := _row_edges()
		if edges != _edges:
			_edges = edges
			_fit()
		var at := roundi(_edges[_top].x) if _top < _edges.size() else 0
		if scroll_vertical != at:
			scroll_vertical = at
	var seen := is_visible_in_tree() and not _under_a_window()  # its hints are top level: drawn over a window's scrim they bled through it (w53)
	var below := more_below() and seen
	_hint.visible = below
	if below:
		var h := minf(HINT_HEIGHT, size.y)
		_hint.global_position = global_position + Vector2(0.0, size.y - h)
		_hint.size = Vector2(size.x, h)
		_hint.queue_redraw()
	var above := scroll_vertical > 1 and seen
	_hint_up.visible = above
	if above:
		var h := minf(HINT_HEIGHT, size.y)
		_hint_up.global_position = global_position
		_hint_up.size = Vector2(size.x, h)
		_hint_up.queue_redraw()


# A window's scrim (group `modal_scrim`, HUD) is up over the board.
func _under_a_window() -> bool:
	for n in get_tree().get_nodes_in_group(&"modal_scrim"):
		if n is CanvasItem and n.is_visible_in_tree():
			return true
	return false


# The fade and its chevron on an edge: the bottom's (up false) or the top's.
func _draw_hint(c: Control, up: bool) -> void:
	var w := c.size.x
	var h := c.size.y
	var ink := get_theme_color(&"font_color", &"Label")
	var back := Color(0.06, 0.07, 0.09, 0.0)
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	var cols := PackedColorArray([Color(back, 0.85), Color(back, 0.85), back, back] if up else [back, back, Color(back, 0.85), Color(back, 0.85)])
	c.draw_polygon(pts, cols)
	var mid := Vector2(w / 2.0, 4.0 if up else h - 4.0)
	var tip := -2.0 if up else 2.0
	c.draw_polyline(PackedVector2Array([mid + Vector2(-4, -tip), mid + Vector2(0, tip), mid + Vector2(4, -tip)]), Color(ink, 0.8), 1.5)
