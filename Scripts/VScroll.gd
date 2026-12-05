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
@export var beside := false:
	set(v):
		beside = v
		vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if v else ScrollContainer.SCROLL_MODE_AUTO
		if is_node_ready():
			_fit()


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
		if c is Control and c.visible:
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
