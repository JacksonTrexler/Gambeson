class_name LivesChip
extends Node2D

# A small heart with a number in it, beside a unit's health bar: how many lives it has (F243: "a numbered heart next to unit's healthbar to indicate
# unit has lives"). Overlay._lives() makes one per unit that has any and keeps `value` current: a Battlestack's lives are the books in its stack
# (Battle.lives_of()), an Astral Princess's the hearts she has left. Drawn, not scenes: a polygon and a number.

const HEART := Color("#d8475a")
const INK := Color("#fff4f0")

var value := 0:
	set(v):
		if v != value:
			value = v
			queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array()
	for i in 24:  # the heart curve, about 3.6 px a side
		var t := TAU * i / 24.0
		pts.append(Vector2(16.0 * pow(sin(t), 3), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * 0.26)
	draw_colored_polygon(pts, HEART)
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(-5.0, 2.2), str(value), HORIZONTAL_ALIGNMENT_CENTER, 10.0, 5, INK)
