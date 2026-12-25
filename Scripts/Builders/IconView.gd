class_name IconView
extends Control

# An icon as the game shows it (forges.md 3 "Live preview"): at 1x and 2x, then in the states the skills screen draws it in (learned, open,
# locked), a white placeholder taking each state's ink and coloured art keeping its own colours dimmed (Skill.icon_ink(), the same call
# the skill grid makes). `coloured` says which of the two it is (Skill.is_coloured()), the word under the states, Tinted or Colour.
# Pure: hand it an Image (show_image()) or a PixelCanvas to follow, and a tone (a tag's colour, as the skill grid tones a tree).

const PAD := 3
const STATES := [  # name, the grid's ink (a tone lightened or not), brightness and opacity of coloured art
	[&"learned", 0.0, Vector2(1.0, 1.0)],
	[&"open", 0.45, Vector2(0.85, 1.0)],
	[&"locked", 0.2, Vector2(0.4, 0.55)],
]

var tone := Ui.MUTED:
	set(t):
		tone = t
		queue_redraw()
var coloured := false
var texture: Texture2D
var _canvas: PixelCanvas


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(80, 80)


# Follows a canvas: redrawn after each stroke, undo and redo.
func follow(canvas: PixelCanvas) -> void:
	_canvas = canvas
	canvas.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if _canvas:
		show_image(_canvas.image)


# Shows `img` (a copy: a new texture per stroke, so Skill.is_coloured()'s cache by texture reads the new pixels).
func show_image(img: Image) -> void:
	texture = ImageTexture.create_from_image(img)
	coloured = Skill.is_coloured(texture)
	custom_minimum_size = _need(img.get_size())
	queue_redraw()


func _need(px: Vector2i) -> Vector2:
	return Vector2(maxi(px.x * 3, 80) + PAD * 2, px.y * 3 + PAD * 3 + 8)


func _draw() -> void:
	if texture == null:
		return
	var px := texture.get_size()
	var at := Vector2(PAD, PAD)
	draw_rect(Rect2(at, px), Color(0.1, 0.11, 0.14))
	draw_texture(texture, at)  # 1x as it is, over the dark the grid draws on
	var two := at + Vector2(px.x + PAD, 0)
	draw_rect(Rect2(two, px * 2), Color(0.1, 0.11, 0.14))
	draw_texture_rect(texture, Rect2(two, px * 2), false)
	var row := Vector2(PAD, px.y * 2 + PAD * 2)
	for s in STATES:
		var box := Rect2(row, px)
		var ink := Color(Color(0.95, 0.96, 0.98) if s[0] == &"learned" else tone.lightened(s[1]), 0.5 if s[0] == &"locked" else 1.0)
		draw_rect(box, tone.darkened(0.25) if s[0] == &"learned" else Color(0.1, 0.11, 0.14))
		draw_rect(box, Color(tone, 0.35 if s[0] == &"locked" else 0.8), false, 1.0)
		Skill.draw_icon(self, texture, box, ink, s[2].x, s[2].y)
		row.x += px.x + PAD
	draw_string(ThemeDB.fallback_font, Vector2(PAD, size.y - 1.0), "Colour" if coloured else "Tinted", HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.SIZE_SMALL, Ui.MUTED)
