class_name Chrome
extends Node

# A builder's chrome (a forge's tab strip and its top and bottom bars; a lone builder's own two bars) made fit for a finger: on the mobile scheme its text
# is at least HudTuning.chrome_text_pt and its buttons chrome_tap_pt on a side, in points on the device (a design px is 0.67 pt on a portrait phone,
# ScreenFit.points_per_px), with the rows together held to chrome_share of the screen's height. Off the mobile scheme everything is put back. One
# shared fix for every forge tab (w-forge-chrome-taps, ?972): the tabs' own bodies are not chrome and keep their design sizes.

const MIN := &"chrome_min"  # meta: a control's own minimum size, kept while it is enlarged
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
	var bars: Array = rows.call().filter(func(r: Variant) -> bool: return r != null and is_instance_valid(r))
	if bars.is_empty():
		return
	var controls := get_node_or_null(^"/root/Controls")
	var fitter := get_node_or_null(^"/root/ScreenFit")
	var touch: bool = controls != null and controls.scheme == InputScheme.MOBILE
	var win := Vector2(get_tree().root.size)
	var pt: float = fitter.points_per_px(win) if fitter else 1.0
	var t := HudTuning.current()
	var font := ceili(t.chrome_text_pt / pt)
	var view_h: float = fitter.design_size(win).y if fitter else win.y
	var shown := {}  # the rows the bars make: a hidden bar takes no height, and bars side by side in an HBoxContainer (the tab strip and a top bar, held wide) are one row
	for r: Control in bars:
		if r.is_visible_in_tree():
			shown[r.get_parent() if r.get_parent() is HBoxContainer else r] = true
	var tap := mini(ceili(t.chrome_tap_pt / pt), floori(t.chrome_share * view_h / maxi(shown.size(), 1)))
	for bar: Control in bars:
		_walk(bar, touch, font, tap)


func _walk(c: Control, touch: bool, font: int, tap: int) -> void:
	_one(c, touch, font, tap)
	for k in c.get_children():
		if k is Control:
			_walk(k, touch, font, tap)


func _one(c: Control, touch: bool, font: int, tap: int) -> void:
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
