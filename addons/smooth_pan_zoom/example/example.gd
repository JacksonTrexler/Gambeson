extends Node2D

# A tiny demo: a grid of squares to look around. Drag with the mouse or one finger, scroll or pinch on a trackpad,
# use the wheel to zoom; let go of a drag and it glides on.

func _ready() -> void:
	var cam: PanZoomCamera = $Camera
	cam.bounds = Rect2(0, 0, 1600, 1000)
	cam.position = cam.bounds.get_center()


func _draw() -> void:
	for x in 16:
		for y in 10:
			draw_rect(Rect2(x * 100 + 4, y * 100 + 4, 92, 92), Color.from_hsv((x + y) / 26.0, 0.45, 0.85))
