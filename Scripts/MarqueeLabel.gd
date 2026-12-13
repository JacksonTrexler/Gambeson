class_name MarqueeLabel
extends Control

# A one-line label that scrolls its text to and fro (a marquee) when it is wider than the room it has, and sits still when it fits.
# The reusable answer to a cut-off name (the user, 2026-12-08: "marquee scroll names that are cut off ... easily reusable wherever it
# may be needed"). Give it a size (or a layout that does); it clips to it. The text starts at its beginning, waits `pause`, scrolls
# to its end at `speed` pixels a second, waits, and scrolls back. Nothing runs (no _process) while the text fits.
#   var l := MarqueeLabel.new(); l.text = "A very long name"; l.custom_minimum_size.x = 40; parent.add_child(l)
# A slot or button that draws its own text can hold one as a child and call show_in() (SkillSlot does).

@export var text := "":
	set(v):
		if v != text:
			text = v
			_t = 0.0
			_changed()
@export var font_size := Ui.SIZE_BODY:
	set(v):
		font_size = v
		_changed()
@export var color := Color.WHITE:
	set(v):
		color = v
		queue_redraw()
@export var speed := 14.0  # window-independent: design pixels a second
@export var pause := 3.5  # seconds it waits at the start, the text's beginning showing, cut with an ellipsis (w51: a still frame never reads as clipped on the left)
@export var end_pause := 0.4  # ...and at its end, the tail showing: short, since a cut-off start is how it should be read

var font: Font  # null: the theme's
var _t := 0.0  # seconds since it last started from the beginning


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func _get_minimum_size() -> Vector2:
	return Vector2(0.0, _font().get_height(font_size))


func _font() -> Font:
	return font if font else get_theme_font(&"font")


# The text's width in this font and size.
func text_width() -> float:
	return _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


# Is it wider than its room (so it scrolls)?
func overflowing() -> bool:
	return text_width() > size.x + 0.5


# Puts it at `rect` (in its parent) showing `shown` in `col` at `fs`, and says whether it scrolls: it is hidden when the text fits
# (the caller draws it itself then). For a parent that draws its own text and uses this only when that would be cut.
func show_in(rect: Rect2, shown: String, fs: int, col: Color, face: Font = null) -> void:
	font = face
	font_size = fs
	text = shown
	color = col
	position = rect.position
	size = rect.size
	visible = true
	_changed()


func _changed() -> void:
	update_minimum_size()
	set_process(is_visible_in_tree() and overflowing())
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_THEME_CHANGED:
		_changed()
	elif what == NOTIFICATION_VISIBILITY_CHANGED:
		_t = 0.0
		_changed()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


# How far along a cycle the text has moved: `over` pixels to go (text width less room), `t` seconds in. Waits `pause` at the start,
# runs over at `speed`, waits `pause`, runs back; then again. Zero when nothing overflows.
static func offset(over: float, t: float, speed_: float, pause_: float, end_pause_ := -1.0) -> float:
	if over <= 0.0 or speed_ <= 0.0:
		return 0.0
	var end_ := pause_ if end_pause_ < 0.0 else end_pause_
	var run := over / speed_
	var c := fposmod(t, pause_ + end_ + 2.0 * run)
	if c < pause_:
		return 0.0
	c -= pause_
	if c < run:
		return c * speed_
	c -= run
	if c < end_:
		return over
	return over - (c - end_) * speed_


func _draw() -> void:
	var f := _font()
	var base := (size.y - f.get_height(font_size)) / 2.0 + f.get_ascent(font_size)
	var over := text_width() - size.x
	var at := offset(over, _t, speed, pause, end_pause) if over > 0.5 else 0.0
	if over > 0.5 and at <= 0.0:  # resting at the start: cut on the right, with an ellipsis, as a clipped label is
		draw_string(f, Vector2(0.0, base), _fitted(f), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		return
	draw_string(f, Vector2(-at, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# The longest beginning of the text that fits with a "..." after it.
func _fitted(f: Font) -> String:
	var n := text.length()
	while n > 1 and f.get_string_size(text.left(n).strip_edges(false, true) + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > size.x:
		n -= 1
	return text.left(n).strip_edges(false, true) + "…"
