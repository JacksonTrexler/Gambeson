class_name MarqueeLabel
extends Control

# A one-line label that reads its text a page at a time (a marquee) when it is wider than the room it has, and sits still when it fits.
# The reusable answer to a cut-off name (the user, 2026-12-08: "marquee scroll names that are cut off ... easily reusable wherever it
# may be needed"). Give it a size (or a layout that does); it clips to it. The text is cut into pages of whole words that each fit;
# the first shows `pause` seconds, then each next one `page_secs`, then the first again. Every frame is a clip on the right only, never a
# name cut off on the left (w53: a slide mid-scroll read "rking Knowledge"). Nothing runs (no _process) while the text fits.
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
@export var pause := 3.5  # seconds it waits at the start, the text's beginning showing, cut with an ellipsis 
@export var page_secs := 1.6  # ...and each later page (the rest of the name)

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
	set_process(is_visible_in_tree() and overflowing() and text.contains(" "))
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


# The text cut into runs of whole words that each fit `room` wide (a word wider than that is a page of its own, cut with an ellipsis).
static func pages(f: Font, fs: int, words: String, room: float) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	for w in words.split(" ", false):
		var next := w if cur == "" else cur + " " + w
		if cur != "" and f.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			out.append(cur)
			cur = w
		else:
			cur = next
	if cur != "":
		out.append(cur)
	return out


# Which page shows `t` seconds in: the first for `first` seconds, then each other for `each`; round again.
static func page_at(n: int, t: float, first: float, each: float) -> int:
	if n <= 1:
		return 0
	var c := fposmod(t, first + (n - 1) * each)
	return 0 if c < first else mini(n - 1, 1 + int((c - first) / each))


func _draw() -> void:
	var f := _font()
	var base := (size.y - f.get_height(font_size)) / 2.0 + f.get_ascent(font_size)
	var shown := text
	if text_width() > size.x + 0.5:
		var ps := pages(f, font_size, text, size.x)
		shown = ps[page_at(ps.size(), _t, pause, page_secs)] if ps.size() > 0 else text
	if f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > size.x + 0.5:
		shown = _fitted(f, shown)  # one word too wide even alone: cut on the right, with an ellipsis, as a clipped label is
	draw_string(f, Vector2(0.0, base), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# The longest beginning of `s` that fits with a "..." after it.
func _fitted(f: Font, s: String) -> String:
	var n := s.length()
	while n > 1 and f.get_string_size(s.left(n).strip_edges(false, true) + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > size.x:
		n -= 1
	return s.left(n).strip_edges(false, true) + "…"
