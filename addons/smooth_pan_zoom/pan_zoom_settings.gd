class_name PanZoomSettings
extends Resource

# Every speed, limit and damping value of a PanZoomCamera, as one resource to tweak: edit it in the Inspector,
# or live in the Remote scene tree. Save one as a .tres to keep your own numbers. Nothing here knows of a game.

@export_group("Zoom")
@export var zoom_min := 0.5  # the furthest out (the view shows twice as much)
@export var zoom_max := 3.0  # the furthest in
@export var zoom_damping := 14.0  # how quickly the view glides to its target zoom (a rate a second: higher is snappier, 0 is instant)
@export var magnify_gain := 1.0  # a trackpad pinch's ratio ^ this: above 1 zooms more per pinch
@export var wheel_step := 1.12  # the zoom ratio of one mouse-wheel notch
@export var pinch_gain := 1.0  # a two-finger touch pinch's ratio ^ this

@export_group("Trackpad scroll")
@export var pan_gesture_speed := 1.0  # how far the ground goes for a two-finger trackpad scroll, as a share of the fingers' own travel (1: it follows them)
@export var pan_gesture_unit := 0.0  # window pixels one unit of a trackpad scroll event is (0: automatic - a point on macOS, a pixel elsewhere)

@export_group("Drag")
@export var drag_enabled := true  # a press and drag with the mouse, a pen or one finger pans the view; a short press is still a click
@export var drag_button: MouseButton = MOUSE_BUTTON_LEFT  # the mouse button that drags
@export var drag_slop := 8.0  # window pixels a mouse or pen may move before a press becomes a drag (less is a click)
@export var touch_slop := 18.0  # the same for a finger (it wobbles more)

@export_group("Inertia")
@export var inertia_enabled := true  # letting go of a drag (or two fingers) while moving sets the view gliding on
@export var inertia_friction := 5.0  # how quickly the glide dies, a rate a second (it goes on about speed / friction pixels; 0: never stops)
@export var inertia_min_speed := 40.0  # window pixels a second below which a release doesn't glide, and a glide stops
@export var inertia_max_speed := 6000.0  # the fastest a glide may start, window pixels a second
@export var inertia_sample_time := 0.08  # seconds of the drag's last movement a glide's speed is read from (a pause before letting go cancels it)

@export_group("Bounds")
@export var bounds_margin := 48.0  # how far past the bounds' edge (world pixels) the view may reach
