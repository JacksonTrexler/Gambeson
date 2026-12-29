extends Node

# Whole-pixel scaling that fills the screen (w77: full screen by default). The project stretches canvas_items with an
# integer scale_mode: on its own, Godot keeps the 480x270 aspect-expanded design size and draws it at the floored scale,
# which letterboxes black bars up to a whole design pixel short of every edge times the screen's fraction (3440x1440:
# 645x270 at 5x, 215 px bars). Here the design size follows the window instead: the largest whole scale at which
# 480x270 still fits, and the window divided by it, so the view fills the screen to within a pixel of that scale.

const BASE := Vector2(480, 270)
# The screens the layout must hold up at (the user, 2026-12-21: docs/agents/answers-2026-12-21.md), by name: px is the window in
# device pixels, ppp device pixels per point (1 a plain desktop, 2 a Retina Mac, 3 a phone), touch whether it's a touch screen.
# The UI builder previews at these; the UI check (Util/ui_check.gd) holds the same list.
const TARGETS := {
	ultrawide = {px = Vector2i(3440, 1440), ppp = 1.0, touch = false},
	wide = {px = Vector2i(1920, 1080), ppp = 1.0, touch = false},
	mac = {px = Vector2i(1512, 982), ppp = 1.0, touch = false},
	mac_big = {px = Vector2i(2560, 1600), ppp = 2.0, touch = false},
	four_three = {px = Vector2i(1024, 768), ppp = 1.0, touch = false},
	square = {px = Vector2i(1080, 1080), ppp = 1.0, touch = false},
	landscape = {px = Vector2i(2532, 1170), ppp = 3.0, touch = true},
	portrait = {px = Vector2i(1170, 2532), ppp = 3.0, touch = true},
}


var ppp := 0.0  # device px per point (1 a plain desktop, 2 a Retina Mac, 3 a phone): 0 asks the display; the UI check sets it to fake a device


func _ready() -> void:
	get_tree().root.size_changed.connect(fit)
	fit()


func fit() -> void:
	var root := get_tree().root
	var win := Vector2(root.size)
	if win.x <= 0.0 or win.y <= 0.0:
		return
	var size := design_size(win)
	if root.content_scale_size != size:
		root.content_scale_size = size


# The design size a window of `win` device pixels draws at (the largest whole scale at which 480x270 fits, the window divided by it),
# and that scale: one rule for the game and for anything showing a screen at another size (the UI builder's preview).
static func design_size(win: Vector2) -> Vector2i:
	var s := scale_for(win)
	return Vector2i((win / s).floor()) if s >= 1.0 else Vector2i(BASE)  # a window smaller than the design (headless runs): as designed, shrunk


static func scale_for(win: Vector2) -> float:
	return floorf(minf(win.x / BASE.x, win.y / BASE.y))


# Points a design px is on this device (a phone's 2x design draws at 0.67 pt at ppp 3): what a size in points (a 44 pt tap, 8 pt text) comes to in design px.
func points_per_px(win: Vector2) -> float:
	return maxf(scale_for(win), 1.0) / maxf(ppp if ppp > 0.0 else DisplayServer.screen_get_scale(), 0.1)
