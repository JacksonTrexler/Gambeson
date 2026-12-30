class_name Chrome
extends Node

# A builder's chrome (a forge's tab strip and its top and bottom bars; a lone builder's own two bars) made fit for a finger: on the mobile scheme its text
# is at least HudTuning.chrome_text_pt and its buttons chrome_tap_pt on a side, in points on the device (a design px is 0.67 pt on a portrait phone,
# ScreenFit.points_per_px), with the rows together held to chrome_share of the screen's height. Off the mobile scheme everything is put back. One
# shared fix for every forge tab (w-forge-chrome-taps, ?972). The tabs' bodies get the same through marks: the shared helpers' controls (body), a form's every control
# (sweep) and the Preview's text (keep: text only, its taps stay small, a fixed-height card that scrolls).

const MIN := &"chrome_min"  # meta: a control's own minimum size, kept while it is enlarged
const BODY := &"chrome_body"  # group: the controls of the tab bodies that a shared helper made (Chrome.body)
const KEEP := &"chrome_keep"  # meta on a container: its controls' text grows but their taps keep design sizes (Chrome.keep)
const TEXT := &"chrome_text"  # group: the containers marked by Chrome.keep, whose every control's text is fitted (hand-built ones too)
const FONT := &"chrome_font"  # meta (and a prefix of one per font item): its font size as found, and whether it was an override on the node
const SWEEP := &"chrome_sweep"  # group: the containers marked by Chrome.sweep, whose every control, hand-built or not, is fitted for a finger
const BUTTONS := 0.6  # a SpinBox's two arrow buttons are this share of its tap wide

var rows: Callable  # () -> Array: the bars, as they stand now (a shell's donor makes its bars when the first tab comes up)
var _fresh: Array = []  # controls that came into a marked container since the last fit (they are fitted at the end of the frame, when their builder is done with them)


# Fits `rows`' bars now, and again whenever the window or the input scheme changes; goes with `owner`.
static func watch(owner: Node, bars: Callable) -> Chrome:
	var c := Chrome.new()
	c.name = &"Chrome"
	c.rows = bars
	owner.add_child(c)
	return c


func _ready() -> void:
	get_tree().node_added.connect(_added)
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
			_one(c, m.touch, m.font, 0 if _kept(c) else m.body_tap)
	for card: Node in get_tree().get_nodes_in_group(TEXT):
		if card is Control and card.is_inside_tree():
			_walk(card, m.touch, m.font, 0)
	for root: Node in get_tree().get_nodes_in_group(SWEEP):
		if root is Control and root.is_inside_tree():
			_walk(root, m.touch, m.font, m.body_tap)


# A control that came into a marked container: fitted once its builder is done (this frame's end), as the container's mark says.
func _added(n: Node) -> void:
	if n is Control and _mark(n) != &"":
		if _fresh.is_empty():
			_fit_fresh.call_deferred()
		_fresh.append(n)


func _fit_fresh() -> void:
	var fresh := _fresh.duplicate()
	_fresh.clear()
	if not is_inside_tree():
		return
	var m := _metrics(self)
	for c: Variant in fresh:
		if is_instance_valid(c) and c.is_inside_tree():
			_one(c, m.touch, m.font, m.body_tap if _mark(c) == SWEEP else 0)


# Which mark the nearest marked container above a control has: SWEEP (text and taps), TEXT (text only) or none.
static func _mark(c: Node) -> StringName:
	var n := c.get_parent()
	while n != null:
		if n.is_in_group(TEXT):
			return TEXT
		if n.is_in_group(SWEEP):
			return SWEEP
		n = n.get_parent()
	return &""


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
	if not c.is_inside_tree():
		return
	var m := _metrics(c)
	_one(c, m.touch, m.font, 0 if _kept(c) else m.body_tap)


# Marks a container whose controls get the text size and no more (a fixed-height pane that scrolls, the builder's Preview: taps grown there push its card's text out of
# view): every Label, Button, LineEdit and RichTextLabel under it, hand-built or a helper's, is at least the chrome's text size, with its own tap size. What is added later
# is fitted too (by the chrome of the forge it is in).
static func keep(c: Control) -> void:
	c.set_meta(KEEP, true)
	_mark_up(c, TEXT)


# Marks a container whose every control (a tab's form, hand-built rows and all) gets the text size and the body tap: the same fit the shared helpers give their own.
static func sweep(c: Control) -> void:
	_mark_up(c, SWEEP)


static func _mark_up(c: Control, group: StringName) -> void:
	c.add_to_group(group)
	if c.is_inside_tree():
		_fit_marked(c)
	else:
		c.tree_entered.connect(_fit_marked.bind(c).call_deferred, CONNECT_ONE_SHOT)  # (its children come into the tree after it: at the frame's end they all have)


static func _fit_marked(c: Variant) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree():
		return
	var m := _metrics(c)
	_walk(c, m.touch, m.font, m.body_tap if c.is_in_group(SWEEP) else 0)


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


static func _one(c: Control, touch: bool, font: int, tap: int) -> float:  # (how much its text grew)
	if c is SpinBox:  # its text is its inner line edit's (grown to fit); its height is the tap (its two arrow buttons are a half of it each) and its buttons are as wide as they are tall
		var grown := _size(c, &"font_size", touch, font)  # (the box's font size, and its field's own: the field draws small whatever size it reads)
		if grown > 1.0:
			c.get_line_edit().add_theme_font_size_override(&"font_size", font)
		else:
			c.get_line_edit().remove_theme_font_size_override(&"font_size")
		if not c.has_meta(MIN):
			c.set_meta(MIN, c.custom_minimum_size)
		var own: Vector2 = c.get_meta(MIN)
		var arrows := ceili(tap * BUTTONS) if touch and tap > 0 else 0
		c.custom_minimum_size = Vector2(own.x * grown + arrows, maxf(own.y, tap)) if touch else own  # (the arrows come out of the field's width)
		if arrows > 0:
			c.add_theme_constant_override(&"buttons_width", arrows)
		else:
			c.remove_theme_constant_override(&"buttons_width")
		return grown
	var grown := _one_text(c, touch, font)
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
	return grown


# Grows a control's text to `font` design px (never shrinks it; put back off the mobile scheme); how much it grew, so a button's width (Start from's 70) keeps what it held.
static func _one_text(c: Control, touch: bool, font: int) -> float:
	var grown := 1.0
	if c is Label or c is Button or c is LineEdit or c is TabBar:  # (MenuButton, OptionButton and CheckBox are Buttons)
		grown = _size(c, &"font_size", touch, font)
	elif c is RichTextLabel:  # (the preview's descriptions: each face has its size)
		for face: StringName in [&"normal_font_size", &"bold_font_size", &"italics_font_size", &"bold_italics_font_size", &"mono_font_size"]:
			grown = maxf(grown, _size(c, face, touch, font))
	return grown


static func _size(c: Control, item: StringName, touch: bool, font: int) -> float:
	var key := StringName(String(FONT) + "_" + item)
	if not c.has_meta(key) or (not c.has_theme_font_size_override(item) and not c.get_meta(key)[1]):  # (no override of ours standing: read the size afresh, the theme's scale moves with the window)
		if not c.is_inside_tree():  # (its theme is not resolved yet: it reads the engine's size, not its own; a fit when it is in the tree does it)
			return 1.0
		c.set_meta(key, [c.get_theme_font_size(item), c.has_theme_font_size_override(item)])  # its size, and whether it is its own override
	var was: Array = c.get_meta(key)
	if touch and was[0] < font:
		c.add_theme_font_size_override(item, font)
		return float(font) / was[0]
	if was[1]:
		c.add_theme_font_size_override(item, was[0])
	else:
		c.remove_theme_font_size_override(item)
	return 1.0
