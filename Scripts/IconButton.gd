class_name IconButton
extends Button

# A small square button that draws its own glyph, standing in for icon art: branch (skills), cog
# (settings), character, book (spellbook), party, help, log. `badge` is a count (points to spend): above 0 the whole button lights up in
# gold with the number on it (the user, 2026-12-08: not a dot, the button fully highlighted).

const BADGE := Ui.GOLD
const INK := Ui.INK

@export_enum("branch", "cog", "character", "book", "party", "help", "log") var glyph := "branch":
	set(v):
		glyph = v
		queue_redraw()
@export var side := 15:  # the square's size (the scene's custom_minimum_size is set before _init() runs and lost)
	set(v):
		side = v
		custom_minimum_size = Vector2(v, v)

var badge := 0:
	set(v):
		v = maxi(v, 0)
		if v != badge:
			badge = v
			queue_redraw()


func _init() -> void:
	focus_mode = FOCUS_NONE
	custom_minimum_size = Vector2(15, 15)


func _draw() -> void:
	var col := get_theme_color(&"font_disabled_color" if disabled else (&"font_hover_color" if is_hovered() else &"font_color"))
	if badge > 0:  # lit: gold ground, dark glyph
		draw_rect(Rect2(Vector2.ZERO, size), BADGE.lerp(Color.WHITE, 0.25 if is_hovered() else 0.0))
		col = INK
	var c := (size / 2.0).round() + Vector2(0.5, 0.5)
	match glyph:
		"branch":  # a trunk splitting into two, with a skill at each tip
			var root := c + Vector2(0, 4)
			var fork := c + Vector2(0, 0.5)
			draw_line(root, fork, col, 1.0)
			for tip in [c + Vector2(-3.5, -3.5), c + Vector2(3.5, -3.5)]:
				draw_line(fork, tip, col, 1.0)
				draw_circle(tip, 1.5, col)
			draw_circle(root, 1.5, col)
		"cog":
			for i in 8:
				var a := TAU * i / 8.0
				draw_line(c + Vector2.from_angle(a) * 3.0, c + Vector2.from_angle(a) * 5.2, col, 1.8)
			draw_arc(c, 3.0, 0.0, TAU, 16, col, 1.6)
		"character":  # head and shoulders
			draw_circle(c + Vector2(0, -2.5), 2.1, col)
			draw_arc(c + Vector2(0, 5.0), 4.2, PI, TAU, 12, col, 1.6)
		"book":
			var r := Rect2(c - Vector2(4, 4.5), Vector2(8, 9))
			draw_rect(r, col, false, 1.0)
			draw_line(r.position + Vector2(2, 0), r.position + Vector2(2, r.size.y), col, 1.0)
			for y in [2.5, 4.5, 6.5]:
				draw_line(r.position + Vector2(3.5, y), r.position + Vector2(6.5, y), col, 1.0)
		"help":  # a question mark
			draw_arc(c + Vector2(0, -1.6), 2.6, PI * 0.9, TAU + PI * 0.45, 12, col, 1.6)
			draw_line(c + Vector2(0.1, 1.2), c + Vector2(0.1, 2.2), col, 1.6)
			draw_circle(c + Vector2(0.1, 4.6), 0.9, col)
		"log":  # a page of lines, the last one short
			var r := Rect2(c - Vector2(4, 5), Vector2(8, 10))
			draw_rect(r, col, false, 1.0)
			for y in [2.5, 4.5, 6.5]:
				draw_line(r.position + Vector2(2, y), r.position + Vector2(6, y), col, 1.0)
			draw_line(r.position + Vector2(2, 8.5), r.position + Vector2(4, 8.5), col, 1.0)
		"party":  # two heads side by side
			for dx in [-2.6, 2.6]:
				draw_circle(c + Vector2(dx, -2.2), 1.7, col)
				draw_arc(c + Vector2(dx, 4.6), 3.2, PI, TAU, 10, col, 1.4)
	if badge > 0:  # the count, in the lower right over the glyph
		var font := get_theme_font(&"font")
		var text := str(badge) if badge < 10 else "9+"
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		draw_rect(Rect2(size.x - w - 2.0, size.y - 7.0, w + 2.0, 7.0), Color(INK, 0.9))
		draw_string(font, Vector2(size.x - w - 1.0, size.y - 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, BADGE)
