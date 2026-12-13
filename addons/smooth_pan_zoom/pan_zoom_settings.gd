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
@export var zoom_sensitivity := 1.0  # a master dial on every zoom input (pinch, touch pinch, wheel): each ratio ^ this, so 0.5 zooms half as far in log terms, 2 twice


@export_group("Trackpad scroll")
@export var pan_gesture_speed := 1.0  # how far the ground goes for a two-finger trackpad scroll, as a share of the fingers' own travel (1: it follows them)
@export var pan_sensitivity := 1.0  # a master dial on the trackpad scroll's pan: it multiplies pan_gesture_speed (a dragged press stays under the pointer)
@export var pan_gesture_unit := 0.0  # window pixels one unit of a trackpad scroll event is (0: automatic - a point on macOS, a pixel elsewhere)

@export_group("Drag")
@export var drag_enabled := true  # a press and drag with the mouse, a pen or one finger pans the view; a short press is still a click
@export var mouse_drag := true  # a real mouse or pen drags too (off: only a finger, so a game can leave the mouse to its own UI)
@export var drag_button: MouseButton = MOUSE_BUTTON_LEFT  # the mouse button that drags
@export var drag_sensitivity := 1.0  # a master dial on a drag's pan (mouse, pen, one finger, two-finger touch) and the glide it leaves: the ground goes this many times the pointer's own travel (1: it stays under the pointer)
@export var drag_slop := 8.0  # window pixels a mouse or pen may move before a press becomes a drag (less is a click)
@export var touch_slop := 18.0  # the same for a finger (it wobbles more)

@export_group("Inertia")
@export var inertia_enabled := true  # letting go of a drag (or two fingers) while moving sets the view gliding on
@export var inertia_friction := 5.0  # how quickly the glide dies, a rate a second (it goes on about speed / friction pixels; 0: never stops)
@export var inertia_min_speed := 40.0  # window pixels a second below which a release doesn't glide, and a glide stops
@export var inertia_max_speed := 6000.0  # the fastest a glide may start, window pixels a second
@export var inertia_sample_time := 0.08  # seconds of the drag's last movement a glide's speed is read from (a pause before letting go cancels it)

@export_group("Stick or keys")
@export var stick_speed := 360.0  # world pixels a second the view moves at full tilt of what stick_vector() returns (at zoom 1: zoomed in, it covers less ground)

@export_group("Bounds")
@export var bounds_margin := 48.0  # how far past the bounds' edge (world pixels) the view may reach
