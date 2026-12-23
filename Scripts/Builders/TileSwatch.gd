class_name TileSwatch
extends Control

# Three tiles by three (TerrainBuilder's preview): the tile in the middle with a neighbour all round it, or, with `seams`, nine of the tile itself, so an
# edge that doesn't join shows. Drawn square, a whole number of pixels a tile, nearest-filtered.

const MIN := 72.0  # px a side, at least

var middle: Texture2D
var around: Texture2D
var seams := false


func _init(look: Texture2D = null, neighbour: Texture2D = null, tiled := false) -> void:
	middle = look
	around = neighbour
	seams = tiled
	custom_minimum_size = Vector2(MIN, MIN)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var cell := maxf(floorf(minf(size.x, size.y) / 3.0), 1.0)
	var from := (size - Vector2(cell, cell) * 3.0) * 0.5
	for i in 9:
		var r := Rect2(from + Vector2(i % 3, i / 3) * cell, Vector2(cell, cell))
		var tex := middle if seams or i == 4 else around
		if tex:
			draw_texture_rect(tex, r, false)
		else:
			draw_rect(r, Ui.MUTED.darkened(0.6))
