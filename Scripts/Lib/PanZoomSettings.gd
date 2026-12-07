class_name PanZoomSettings
extends Resource

# Every speed, limit and damping value of a PanZoomCamera, as one resource to tweak (a game keeps its own
# .tres, e.g. Tuning/camera.tres): edit it in the Inspector, or live in the Remote scene tree. No game types here.
@export var zoom_min := 0.5  # the furthest out (the view shows twice as much)
@export var zoom_max := 3.0  # the furthest in
@export var zoom_damping := 14.0  # how quickly the view glides to its target zoom (a rate a second: higher is snappier, 0 is instant)
@export var magnify_gain := 1.0  # a trackpad pinch's ratio ^ this: above 1 zooms more per pinch
@export var wheel_step := 1.12  # the zoom ratio of one mouse-wheel notch
@export var pinch_gain := 1.0  # a two-finger touch pinch's ratio ^ this
@export var pan_gesture_speed := 1.5  # world pixels one unit of a trackpad scroll moves the view (before the game's gain)
@export var bounds_margin := 48.0  # how far past the bounds' edge (world pixels) the view may reach
