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


const HINT_HEIGHT := 14.0  # px of the fade at the bottom edge
var _hint: Control  # the fade (a top-level child: the scroll leaves it where it is, not scrolling it with the content)


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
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
	var need := 0.0
	for c in get_children():
		if c is Control and c.visible and c != _hint:
			need = maxf(need, c.get_combined_minimum_size().y)
	var room := get_viewport_rect().size.y - reserve
	var col := get_parent() as BoxContainer
	var panel := col.get_parent() as PanelContainer if col else null
	if beside and panel:  # the panel's inner height as anchored (not its size: that grows to hold its content), less what the column's other children take (as laid out: a wrapped label is taller than its minimum)
		room = get_viewport_rect().size.y * (panel.anchor_bottom - panel.anchor_top) + panel.offset_bottom - panel.offset_top - panel.get_theme_stylebox(&"panel").get_minimum_size().y
		for c in col.get_children():
			if c != self and c is Control and c.visible and not c.size_flags_vertical & Control.SIZE_EXPAND:
				room -= maxf(c.get_combined_minimum_size().y, c.size.y) + col.get_theme_constant(&"separation")
	custom_minimum_size.y = minf(need, maxf(room, 0.0))


# Whether content is hidden below the bottom edge.
func more_below() -> bool:
	var need := 0.0
	for c in get_children():
		if c is Control and c.visible and c != _hint:
			need = maxf(need, c.get_combined_minimum_size().y)
	return need - size.y - scroll_vertical > 1.0


func _hint_on(on: bool) -> void:
	if on and _hint == null:
		_hint = Control.new()
		_hint.top_level = true
		_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hint.draw.connect(_draw_hint)
		add_child(_hint)
		set_process(true)
	elif not on and _hint != null:
		_hint.queue_free()
		_hint = null
		set_process(false)


func _process(_d: float) -> void:
	if _hint == null:
		return
	var show_it := more_below() and is_visible_in_tree()
	_hint.visible = show_it
	if show_it:
		var h := minf(HINT_HEIGHT, size.y)
		_hint.global_position = global_position + Vector2(0.0, size.y - h)
		_hint.size = Vector2(size.x, h)
		_hint.queue_redraw()


func _draw_hint() -> void:
	var w := _hint.size.x
	var h := _hint.size.y
	var ink := get_theme_color(&"font_color", &"Label")
	var back := Color(0.06, 0.07, 0.09, 0.0)
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	var cols := PackedColorArray([back, back, Color(back, 0.85), Color(back, 0.85)])
	_hint.draw_polygon(pts, cols)
	var mid := Vector2(w / 2.0, h - 4.0)
	_hint.draw_polyline(PackedVector2Array([mid + Vector2(-4, -2), mid + Vector2(0, 2), mid + Vector2(4, -2)]), Color(ink, 0.8), 1.5)
