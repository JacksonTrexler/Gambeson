class_name ConfirmRing
extends Control

# A small ring by the pointer that fills while a hover confirms a new guess (HUD._confirmed(); the user, F148: "short hover confirm before
# spending while targeting / movement planning"). `progress` 0 to 1; it draws nothing at 0.

const INK := Color("#e8c547")
const TRACK := Color(0, 0, 0, 0.45)
const R := 4.0

var progress := 0.0:
	set(v):
		v = clampf(v, 0.0, 1.0)
		if v != progress:
			progress = v
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * (R * 2.0 + 2.0)
	size = custom_minimum_size


func _draw() -> void:
	var c := size / 2.0
	draw_arc(c, R, 0.0, TAU, 20, TRACK, 2.0, true)
	if progress > 0.0:
		draw_arc(c, R, -PI / 2.0, -PI / 2.0 + TAU * progress, 20, INK, 2.0, true)
