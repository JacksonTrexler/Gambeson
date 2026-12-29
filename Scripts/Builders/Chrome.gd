class_name Chrome
extends Node

# A builder's chrome (a forge's tab strip and its top and bottom bars; a lone builder's own two bars) made fit for a finger: on the mobile scheme its text
# is at least HudTuning.chrome_text_pt and its buttons chrome_tap_pt on a side, in points on the device (a design px is 0.67 pt on a portrait phone,
# ScreenFit.points_per_px), with the rows together held to chrome_share of the screen's height. Off the mobile scheme everything is put back. One
# shared fix for every forge tab (w-forge-chrome-taps, ?972): the tabs' own bodies are not chrome and keep their design sizes.

const MIN := &"chrome_min"  # meta: a control's own minimum size, kept while it is enlarged
const BODY := &"chrome_body"  # group: the controls of the tab bodies that a shared helper made (Chrome.body)
const KEEP := &"chrome_keep"  # meta on a container: the body helpers under it keep their design sizes (Chrome.keep)
const FONT := &"chrome_font"  # meta: its font size as found, and whether it was an override on the node

var rows: Callable  # () -> Array: the bars, as they stand now (a shell's donor makes its bars when the first tab comes up)


# Fits `rows`' bars now, and again whenever the window or the input scheme changes; goes with `owner`.
static func watch(owner: Node, bars: Callable) -> Chrome:
	var c := Chrome.new()
	c.name = &"Chrome"
	c.rows = bars
	owner.add_child(c)
	return c


func _ready() -> void:
	get_viewport().size_changed.connect(fit)
	var controls := get_node_or_null(^"/root/Controls")  # (autoloads by path: a script run with -s compiles this before they exist)
	if controls:
		controls.changed.connect(fit)
	fit()


func fit(_arg: Variant = null) -> void:
	var m := _metrics(self)
	var bars: Array = rows.call().filter(func(r: Variant) -> bool: return r != null and is_instance_valid(r))
	if not bars.is_empty():
		var shown := {}  # the rows the bars make: a hidden bar takes no height, and bars side by side in an HBoxContainer (the tab strip and a top bar, held wide) are one row
		for r: Control in bars:
			if r.is_visible_in_tree():
				shown[r.get_parent() if r.get_parent() is HBoxContainer else r] = true
		var tap := mini(m.tap, floori(m.share * m.view_h / maxi(shown.size(), 1)))
		for bar: Control in bars:
			_walk(bar, m.touch, m.font, tap)
	for c: Node in get_tree().get_nodes_in_group(BODY):  # the shared helpers' controls in the tab bodies: the same text, a body-sized tap
		if c is Control and c.is_inside_tree() and not bars.any(func(bar: Control) -> bool: return bar.is_ancestor_of(c)):  # (a bar's own button a helper made is the chrome's, fitted above)
			_one(c, m.touch and not _kept(c), m.font, m.body_tap)


# What a screen asks of a control, read from any node in the tree: touch (the mobile scheme), font (design px), tap and body_tap (design px a side), the rest for the share cap.
static func _metrics(from: Node) -> Dictionary:
	var controls := from.get_node_or_null(^"/root/Controls")  # (autoloads by path: a script run with -s compiles this before they exist)
	var fitter := from.get_node_or_null(^"/root/ScreenFit")
	var win := Vector2(from.get_tree().root.size)
	var pt: float = fitter.points_per_px(win) if fitter else 1.0
	var t := HudTuning.current()
	return {
		touch = controls != null and controls.scheme == InputScheme.MOBILE,
		font = ceili(t.chrome_text_pt / pt),
		tap = ceili(t.chrome_tap_pt / pt),
		body_tap = ceili(t.body_tap_pt / pt),
		share = t.chrome_share,
		view_h = fitter.design_size(win).y if fitter else win.y,
	}


# Whether the mobile scheme is on (a popup's size asks: the Picker's card grows to hold finger-sized rows).
static func touch(from: Node) -> bool:
	return _metrics(from).touch


# A control a shared body helper makes (Form's chips, buttons and labels, Fields' pick buttons, the Picker's rows) made fit for a finger as the chrome is, with
# `body_tap_pt` for its tap: now if it is in the tree, else when it enters; the chrome refits it with the rest when the window or the scheme changes.
static func body(c: Control) -> Control:
	c.add_to_group(BODY)
	if c.is_inside_tree():
		_fit_body(c)
	else:
		c.tree_entered.connect(_fit_body.bind(c), CONNECT_ONE_SHOT)
	return c


static func _fit_body(c: Control) -> void:
	var m := _metrics(c)
	_one(c, m.touch and not _kept(c), m.font, m.body_tap)


# Marks a container whose helper controls keep their design sizes (a fixed-height pane that scrolls, the builder's Preview: bigger rows there push its card's text out of view).
static func keep(c: Control) -> void:
	c.set_meta(KEEP, true)


static func _kept(c: Node) -> bool:
	var n := c.get_parent()
	while n != null:
		if n.has_meta(KEEP):
			return true
		n = n.get_parent()
	return false


static func _walk(c: Control, touch: bool, font: int, tap: int) -> void:
	_one(c, touch, font, tap)
	for k in c.get_children():
		if k is Control:
			_walk(k, touch, font, tap)


static func _one(c: Control, touch: bool, font: int, tap: int) -> void:
	if c is SpinBox:  # its text is its inner line edit's: the text grows, the box keeps its height (a 66 px number field with stacked arrows crowds a form of them)
		_one(c.get_line_edit(), touch, font, 0)
		return
	var grown := 1.0  # how much its text grew, so a button's width (Start from's 70) keeps what it held
	if c is Label or c is Button or c is LineEdit or c is TabBar:  # (MenuButton, OptionButton and CheckBox are Buttons)
		if not c.has_meta(FONT):
			c.set_meta(FONT, [c.get_theme_font_size(&"font_size"), c.has_theme_font_size_override(&"font_size")])  # its size, and whether it is its own override
		var was: Array = c.get_meta(FONT)
		if touch and was[0] < font:
			c.add_theme_font_size_override(&"font_size", font)
			grown = float(font) / was[0]
		elif was[1]:
			c.add_theme_font_size_override(&"font_size", was[0])
		else:
			c.remove_theme_font_size_override(&"font_size")
	if c is Button or c is LineEdit or c is TabBar:
		if not c.has_meta(MIN):
			c.set_meta(MIN, c.custom_minimum_size)
		var own: Vector2 = c.get_meta(MIN)
		c.custom_minimum_size = Vector2(maxf(own.x * grown, tap if c is Button else 0.0), maxf(own.y, tap)) if touch else own
	elif c is Label and c.is_in_group(BODY):  # a body label keeps the share of its row it held (Form's 58 px title column) as its text grows
		if not c.has_meta(MIN):
			c.set_meta(MIN, c.custom_minimum_size)
		var own: Vector2 = c.get_meta(MIN)
		c.custom_minimum_size = Vector2(own.x * grown, own.y) if touch else own
