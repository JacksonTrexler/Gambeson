extends Node

# Whole-pixel scaling that fills the screen (w77: full screen by default). The project stretches canvas_items with an
# integer scale_mode: on its own, Godot keeps the 480x270 aspect-expanded design size and draws it at the floored scale,
# which letterboxes black bars up to a whole design pixel short of every edge times the screen's fraction (3440x1440:
# 645x270 at 5x, 215 px bars). Here the design size follows the window instead: the largest whole scale at which
# 480x270 still fits, and the window divided by it, so the view fills the screen to within a pixel of that scale.

const BASE := Vector2(480, 270)


func _ready() -> void:
	get_tree().root.size_changed.connect(fit)
	fit()


func fit() -> void:
	var root := get_tree().root
	var win := Vector2(root.size)
	if win.x <= 0.0 or win.y <= 0.0:
		return
	var s := floorf(minf(win.x / BASE.x, win.y / BASE.y))
	var size := Vector2i((win / s).floor()) if s >= 1.0 else Vector2i(BASE)  # a window smaller than the design (headless runs): as designed, shrunk
	if root.content_scale_size != size:
		root.content_scale_size = size
