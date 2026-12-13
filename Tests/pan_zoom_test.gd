extends Test

# The pan and zoom camera as its own asset (addons/smooth_pan_zoom): a press that moves past the slop drags the view
# and a short one is let through as a click, a drag's release sets it gliding and friction stops it, the bounds are
# kept for the part of the screen the HUD leaves, and the folder has no thread back to the game.


# Something under the camera that wants clicks.
class Clicks:
	extends Node
	var presses := 0
	func _unhandled_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			presses += 1


func _camera() -> PanZoomCamera:
	var cam := PanZoomCamera.new()
	cam.settings = PanZoomSettings.new()
	tree.root.add_child(cam)
	return cam


func _button(at: Vector2, down: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	return e


func _motion(at: Vector2, rel: Vector2) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	return e


func test_click_or_drag() -> void:
	var cam := _camera()
	var clicks := Clicks.new()
	tree.root.add_child(clicks)
	var at := Vector2(100, 100)
	cam._input(_button(at, true))
	cam._input(_motion(at + Vector2(2, 0), Vector2(2, 0)))
	cam._input(_button(at + Vector2(2, 0), false))
	ok(clicks.presses == 1 and cam.global_position == Vector2.ZERO, "a press that stays within the slop is a click: it reaches the game on release, the view stays")
	cam._input(_button(at, true))
	ok(clicks.presses == 1, "a press is held back until it's known to be a click")
	cam._input(_motion(at + Vector2(40, 0), Vector2(40, 0)))
	ok(is_equal_approx(cam.global_position.x, -40.0), "past the slop it drags: the ground follows the pointer")
	cam._input(_button(at + Vector2(40, 0), false))
	ok(clicks.presses == 1, "a drag's release is not a click")
	cam.settings.drag_enabled = false
	cam._input(_button(at, true))
	ok(not cam._held, "drag off: the press is left alone")
	clicks.free()
	cam.free()


func test_inertia() -> void:
	var cam := _camera()
	var now := Time.get_ticks_msec() / 1000.0
	cam._samples.assign([Vector3(0, 0, now - 0.01), Vector3(20, 0, now)])  # the pointer going 2000 px/s to the right (read within the sample time, with room for a slow machine)
	cam._start_glide()
	ok(cam.is_gliding() and absf(cam._fling.x - 2000.0) < 100.0 and absf(cam._fling.y) < 1.0, "letting go of a fast drag sets it gliding at the drag's speed")
	var coast: float = cam._fling.x / cam.settings.inertia_friction
	var steps := 0
	while cam.is_gliding() and steps < 1000:
		cam._process(1.0 / 60.0)
		steps += 1
	var far := -cam.global_position.x
	ok(steps < 1000 and far > coast * 0.9 and far < coast * 1.05, "friction stops it, about speed / friction on (%.0f of %.0f)" % [far, coast])
	cam.global_position = Vector2.ZERO
	cam.settings.inertia_enabled = false
	cam._samples.assign([Vector3(0, 0, now - 0.01), Vector3(20, 0, now)])
	cam._start_glide()
	ok(not cam.is_gliding(), "inertia off: no glide")
	cam.settings.inertia_enabled = true
	cam._samples.assign([Vector3(0, 0, now - 0.5), Vector3(100, 0, now - 0.4)])  # a pause before letting go
	cam._start_glide()
	ok(not cam.is_gliding(), "a pause before letting go: no glide")
	cam.free()


func test_safe_rect() -> void:
	# bounds 0..320 (no margin) on a 480 wide view at zoom 1: the whole view holds them, so they're centred in it...
	ok(is_equal_approx(PanZoomCamera.clamp_axis(500.0, 0.0, 320.0, 0.0, 480.0, 480.0, 1.0), 160.0), "bounds smaller than the safe area: centred in it")
	# ...but with a panel over the left 213 and right 76 only 191 are free, and the bounds are bigger: pan within 27..156
	ok(is_equal_approx(PanZoomCamera.clamp_axis(-1000.0, 0.0, 320.0, 213.0, 404.0, 480.0, 1.0), 27.0) and is_equal_approx(PanZoomCamera.clamp_axis(1000.0, 0.0, 320.0, 213.0, 404.0, 480.0, 1.0), 156.0), "bounds bigger than the safe area: it keeps to them, so a map under a panel can be panned clear")
	var cam := _camera()
	cam.bounds = Rect2(0, 0, 320, 256)
	cam.settings.bounds_margin = 0.0
	cam.pan(Vector2(10000, 0))
	var at := cam.global_position
	ok(at.x == 320.0 - cam.get_viewport_rect().size.x / 2.0 or at.x == 160.0, "the view stays within the bounds (headless: the whole view is free)")
	cam.free()


# The sensitivity dials, the mouse option and the reset: pure settings of the addon, then the game's slider curves (CameraTuning).
func test_feel() -> void:
	var cam := _camera()
	var pinch := InputEventMagnifyGesture.new()
	pinch.position = Vector2(100, 100)
	pinch.factor = 2.0
	cam._input(pinch)
	var full := cam.zoom_target()
	cam.reset_zoom()
	cam.step_zoom(INF)
	cam.settings.zoom_sensitivity = 0.5
	cam._input(pinch)
	ok(is_equal_approx(full, 2.0) and is_equal_approx(cam.zoom_target(), sqrt(2.0)), "zoom sensitivity 0.5 halves a pinch in log terms (x2 becomes x1.41)")
	cam.reset_zoom()
	cam.step_zoom(INF)
	ok(is_equal_approx(cam.zoom.x, 1.0), "reset_zoom goes back to the zoom it began with")
	var one := PanZoomCamera.gesture_by(Vector2(10, 0), 1.0, 1.0, cam.gesture_speed())
	cam.settings.pan_sensitivity = 4.0
	ok(is_equal_approx(PanZoomCamera.gesture_by(Vector2(10, 0), 1.0, 1.0, cam.gesture_speed()).x, one.x * 4.0), "pan sensitivity multiplies a trackpad scroll")
	cam.settings.drag_sensitivity = 4.0
	var x0 := cam.global_position.x
	cam._input(_button(Vector2(100, 100), true))
	cam._input(_motion(Vector2(140, 100), Vector2(40, 0)))
	ok(is_equal_approx(cam.global_position.x - x0, -160.0 / cam.zoom.x), "drag sensitivity multiplies a drag: the ground goes 4x the pointer's travel")
	cam._input(_button(Vector2(140, 100), false))
	cam.settings.mouse_drag = false
	cam._input(_button(Vector2(100, 100), true))
	ok(not cam._held, "mouse_drag off: a mouse press is left alone")
	var finger := _button(Vector2(100, 100), true)
	finger.device = InputEvent.DEVICE_ID_EMULATION
	cam._input(finger)
	ok(cam._held != null, "...but a finger (the emulated mouse) still drags")
	cam.free()
	var t := CameraTuning.new()
	ok(is_equal_approx(t.pan_mult(0), 8.0) and is_equal_approx(t.pan_mult(50), sqrt(8.0 * t.pan_at_max)) and is_equal_approx(t.pan_mult(100), t.pan_at_max), "pan slider: 0 is x8 (the least), the middle is the geometric mean")
	ok(t.pan_default == 50 and absf(t.pan_mult(t.pan_default) - 22.6) < 0.1, "...and the default is the middle, about x22.6 (%.1f)" % t.pan_mult(t.pan_default))
	ok(is_equal_approx(t.zoom_mult(t.zoom_today), 1.0) and t.zoom_mult(t.zoom_default) < 1.0 and t.zoom_mult(0) < t.zoom_mult(30) and t.zoom_mult(100) > 1.0, "zoom slider: 75 is today's, the default a little under, rising")
	ok(not BattleCamera.mouse_pan and BattleCamera.pan_slider == t.pan_default and BattleCamera.zoom_slider == t.zoom_default, "a new player: mouse drag off, the default sliders")


func test_apart() -> void:
	var seen := 0
	for dir in ["res://addons/smooth_pan_zoom"]:
		for f in _files(dir):
			var src := FileAccess.get_file_as_string(f)
			seen += 1
			for word in ["Battle", "Unit", "HUD", "Gambeson", "res://Scripts", "res://Tuning"]:
				ok(word not in src, "%s mentions %s" % [f, word])
			for m in RegEx.create_from_string("res://[A-Za-z_./0-9]+").search_all(src):
				ok(m.get_string().begins_with("res://addons/smooth_pan_zoom"), "%s reaches outside the folder: %s" % [f, m.get_string()])
	ok(seen >= 6, "the folder's scripts, scene, config and README were all read (%d)" % seen)
	for id in ["pan_zoom_camera.gd", "pan_zoom_settings.gd", "plugin.cfg", "README.md", "LICENSE"]:
		ok(FileAccess.file_exists("res://addons/smooth_pan_zoom/" + id), "the asset has its %s" % id)
	ok("CC0 1.0 Universal" in FileAccess.get_file_as_string("res://addons/smooth_pan_zoom/LICENSE") and "CC0" in FileAccess.get_file_as_string("res://addons/smooth_pan_zoom/README.md"), "the asset is CC0, and its README says so (F168)")


# Every file under dir that is text: scripts, scenes, resources, config, notes.
func _files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for n in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir + "/" + n))
	for n in DirAccess.get_files_at(dir):
		if n.get_extension() in ["gd", "tscn", "tres", "cfg", "md"]:
			out.append(dir + "/" + n)
	return out


func test_battles_pan() -> void:
	# Every scene that fights has a camera that pans and zooms (the museum's once was a plain Camera2D that never moved).
	for path in ["res://Scenes/museum.tscn", "res://Scenes/astral_envoy.tscn", "res://Scenes/meadows.tscn", "res://Scenes/astral_nexus.tscn", "res://Scenes/olentian_incursion.tscn"]:
		var st := (load(path) as PackedScene).get_state()
		var script: Script = null
		for i in st.get_node_count():
			if st.get_node_name(i) == &"Camera":
				for j in st.get_node_property_count(i):
					if st.get_node_property_name(i, j) == &"script":
						script = st.get_node_property_value(i, j)
		ok(script != null and script.get_global_name() == &"BattleCamera", "%s: its camera is a BattleCamera" % path)


# The pan slider's floor, with a real trackpad's numbers: macOS sends a two-finger scroll as InputEventPanGesture whose delta is raw points
# (about 1 to 40 an event, then a momentum tail). The slowest slider position moves the ground 8x as far as the fingers went (the speed
# before the sliders existed, times 8, the w36 default the user found "absolute lowest, if lower than that"): nothing the slider, a tuning guess
# or a slider saved under the old curve may go below it.
func test_pan_floor() -> void:
	var cam := _camera()
	cam.settings.pan_gesture_unit = 2.0  # a retina Mac: a point is two window pixels
	var swipe: Array[float] = [1, 3, 8, 15, 28, 40, 33, 22, 12, 6, 3, 1]  # points an event: a brisk swipe and macOS's momentum after it
	var fingers := 0.0
	for d in swipe:
		fingers += d
	var ground := func(slider: float, tune: CameraTuning) -> float:  # screen pixels the ground went down a swipe, at zoom 1
		cam.global_position = Vector2.ZERO
		cam.settings.pan_sensitivity = tune.pan_mult(slider)
		for d in swipe:
			var e := InputEventPanGesture.new()
			e.delta = Vector2(0, d)
			e.position = Vector2(100, 100)
			cam._input(e)
			cam._gesture_until = 0
		return cam.global_position.y * cam.zoom.x
	var t := CameraTuning.new()
	var follow := fingers * 2.0 / cam._px()  # the fingers' own travel, in screen pixels
	ok(is_equal_approx(ground.call(0.0, t), 8.0 * follow), "slider 0: the ground goes 8x the fingers (%.1f of %.1f)" % [ground.call(0.0, t), follow])
	ok(ground.call(t.pan_default, t) > 20.0 * follow and ground.call(100.0, t) > ground.call(t.pan_default, t) and ground.call(50.0, t) > ground.call(0.0, t), "above it the swipe goes further, the default over x20")
	var low := CameraTuning.new()
	low.pan_at_min = 0.1
	low.pan_at_max = 0.5
	ok(is_equal_approx(low.pan_mult(0.0), 8.0) and low.pan_mult(100.0) >= 8.0 and ground.call(0.0, low) >= 8.0 * follow - 0.001, "a tuning guess under x8 cannot take the floor lower")
	for old in [0, 25, 50, 75, 100]:  # a slider saved under the old curve (x1..x24): its speed kept, never under x8
		var m := t.pan_mult(t.migrate_pan(old))
		ok(m >= 8.0 - 0.001 and (m >= pow(24.0, old / 100.0) - 0.5 or pow(24.0, old / 100.0) < 8.0), "old slider %d migrates to x%.1f, not slower than it was or than x8" % [old, m])
	cam.free()


# The stick hook: a subclass's stick_vector() moves the view settings.stick_speed a second (zoomed in, less ground); none, no move.
class Stuck:
	extends PanZoomCamera
	var held := Vector2.ZERO
	func stick_vector() -> Vector2:
		return held


func test_stick_hook() -> void:
	var cam := Stuck.new()
	cam.settings = PanZoomSettings.new()
	tree.root.add_child(cam)
	cam._process(0.5)
	ok(cam.global_position == Vector2.ZERO, "no stick, no move")
	cam.held = Vector2(1, 0)
	cam._process(0.5)
	ok(is_equal_approx(cam.global_position.x, cam.settings.stick_speed * 0.5) and cam.global_position.y == 0.0, "a full stick moves it stick_speed a second")
	cam.free()
