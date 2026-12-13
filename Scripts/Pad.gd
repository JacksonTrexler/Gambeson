class_name Pad

# The controller layer, one small place the HUD and the screens read: whether the last input came from a pad (so a
# key hint shows its button), what a pad's buttons are called, the stick's deadzone, and how fast a held direction
# steps a cursor. The buttons themselves are the project's input map (project.godot): an action has a key and a pad
# event side by side, so nothing here knows which button does what. Prefs "pad_dead" (percent) and "pad_rate" (steps a
# second) are the Settings knobs (SettingsPanel); load_saved() puts them in force.

const DEAD := 20  # the stick's deadzone, percent
const RATE := 8  # cursor steps a second while a direction is held
const WAIT := 0.3  # seconds a held direction waits before it repeats
const STICKS: Array[StringName] = [&"cursor_up", &"cursor_down", &"cursor_left", &"cursor_right", &"camera_up", &"camera_down", &"camera_left", &"camera_right"]
const BUTTONS := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "Select", JOY_BUTTON_START: "Start",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down", JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right"}
const PLAY := {JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle", JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options",
		JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1"}  # a PlayStation pad's own names, where they differ
const AXES := {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT", JOY_AXIS_LEFT_X: "Left stick", JOY_AXIS_LEFT_Y: "Left stick",
		JOY_AXIS_RIGHT_X: "Right stick", JOY_AXIS_RIGHT_Y: "Right stick"}
const PLAY_AXES := {JOY_AXIS_TRIGGER_LEFT: "L2", JOY_AXIS_TRIGGER_RIGHT: "R2"}

# The order layer (w56): Hold, Invite, Hurry and Auto battle have no button of their own (all fourteen are taken), so they sit on the face buttons
# behind a modifier: pull either trigger (LT/RT, the Skills bar's steps) and press X, Y, A or B. A trigger tapped on its own still steps the
# bar, on its release (HUD._trigger()); pulled for an order it steps nothing. glyph() names a layered action "LT+X", so hints and tips follow.
const MOD := [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]
const PULL := 0.5  # how far a trigger is pulled to count as held
const LAYER := {&"hold": JOY_BUTTON_X, &"party": JOY_BUTTON_Y, &"hurry": JOY_BUTTON_A, &"auto_battle": JOY_BUTTON_B}

static var active := false  # the last input was a pad's: hints name its buttons
static var playstation := false  # that pad is a PlayStation one
static var dead := DEAD
static var rate := RATE
static var modifier := false  # a trigger is pulled: the order layer is up
static var _pulled := {}  # trigger axis -> held
static var _down := {}  # layered action -> its button is held (layer_step())


# An input event went by: whether the last input is a pad's now (a stick's drift under the deadzone, and an emulated mouse, don't count).
# True when that changed, so a screen can redraw its hints.
static func note(e: InputEvent) -> bool:
	var was := active
	if e is InputEventJoypadMotion and e.axis in MOD:
		_pulled[e.axis] = absf(e.axis_value) >= PULL
		modifier = _pulled.values().has(true)
	if e is InputEventJoypadButton and e.pressed:
		_pad(e.device)
	elif e is InputEventJoypadMotion and absf(e.axis_value) > dead / 100.0 + 0.1:
		_pad(e.device)
	elif e is InputEventKey and e.pressed or e is InputEventMouseButton or e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		active = false
	return active != was


static func _pad(device: int) -> void:
	active = true
	var n := Input.get_joy_name(device).to_lower()
	playstation = n.contains("ps") or n.contains("sony") or n.contains("dual") or n.contains("playstation")


# The saved knobs, in force: the deadzone on every analog action, the repeat rate for a Repeat.
static func load_saved() -> void:
	dead = int(Prefs.get_pref("pad_dead", DEAD))
	rate = int(Prefs.get_pref("pad_rate", RATE))
	apply()


static func apply() -> void:
	for a: StringName in STICKS:
		if InputMap.has_action(a):
			InputMap.action_set_deadzone(a, dead / 100.0)
	for a: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]:
		InputMap.action_set_deadzone(a, dead / 100.0)


# What a pad's button on `action` is called ("A", "RB", "Start"; "" when it has none): a layered action's is the modifier and its button ("LT+X").
static func glyph(action: StringName) -> String:
	if not InputMap.has_action(action):
		return ""
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton:
			return _button(e.button_index)
		if e is InputEventJoypadMotion:
			return _axis(e.axis)
	return "%s+%s" % [_axis(MOD[0]), _button(LAYER[action])] if LAYER.has(action) else ""


static func _button(i: int) -> String:
	return (PLAY if playstation else BUTTONS).get(i, BUTTONS.get(i, "button %d" % i))


static func _axis(i: int) -> String:
	return (PLAY_AXES if playstation else {}).get(i, AXES.get(i, "axis %d" % i))


# The layered action (&"hold", &"party", &"hurry", &"auto_battle") this event is, or &"": a face button pressed with a trigger pulled, or the release of
# one held that way (even if the trigger is let go first). Called once an event, by the HUD (it keeps which are held: layer_held()).
static func layer_step(e: InputEvent) -> StringName:
	if not e is InputEventJoypadButton or e.is_echo():
		return &""
	for a: StringName in LAYER:
		if LAYER[a] != e.button_index:
			continue
		if e.pressed and modifier:
			_down[a] = true
			return a
		if not e.pressed and _down.get(a, false):
			_down.erase(a)
			return a
	return &""


# Whether a layered action's button is held now (Hurry, which works while it is).
static func layer_held(action: StringName) -> bool:
	return _down.get(action, false)


# The key or button an action goes by now: its pad button while the last input was a pad's (when it has one), else its key.
static func key(action: StringName) -> String:
	var g := glyph(action) if active else ""
	return g if g != "" else KeyBinds.key_of(action)


# Is this event a step back (the project's cancel, Esc and a pad's B; Godot's own ui_cancel)? Every screen asks it, not for the Escape key.
static func back(e: InputEvent) -> bool:
	return e.is_action_pressed(&"cancel") or e.is_action_pressed(&"ui_cancel")


# Is this event a menu step (the d-pad, the stick, the arrow keys: Godot's ui_ actions)?
static func nav(e: InputEvent) -> bool:
	for a: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept"]:
		if e.is_action_pressed(a):
			return true
	return false


# The direction a menu step goes (the d-pad, the stick, the arrow keys: ui_up/down/left/right), ZERO for any other event.
static func dir_of(e: InputEvent) -> Vector2i:
	for pair: Array in [[&"ui_up", Vector2i.UP], [&"ui_down", Vector2i.DOWN], [&"ui_left", Vector2i.LEFT], [&"ui_right", Vector2i.RIGHT]]:
		if e.is_action_pressed(pair[0]):
			return pair[1]
	return Vector2i.ZERO


# Where a step `dir` from `from` lands among `cells` (key -> Rect2: the skills of a drawn tree, say): the nearest whose centre lies that way
# (within a cone, the crosswise miss counting double), or null when none does. `from` null: the first cell, top left.
static func nearest(cells: Dictionary, from: Variant, dir: Vector2i) -> Variant:
	var best: Variant = null
	var low := INF
	if dir == Vector2i.ZERO and cells.has(from):
		return from
	if from == null or not cells.has(from):
		for k: Variant in cells:
			var at: Vector2 = cells[k].get_center()
			var score := at.y * 4.0 + at.x
			if score < low:
				low = score
				best = k
		return best
	var here: Vector2 = cells[from].get_center()
	var way := Vector2(dir)
	for k: Variant in cells:
		if k == from:
			continue
		var d: Vector2 = cells[k].get_center() - here
		var along := d.dot(way)
		var across := absf(d.dot(way.orthogonal()))
		if along > 0.5 and across <= along * 1.5 and along + 2.0 * across < low:
			low = along + 2.0 * across
			best = k
	return best


const FIRST := &"pad_first"  # a meta on a control: it takes the pad's focus first within its screen (focus_into())


# The control that first takes a pad's focus within `root`: the one marked (meta FIRST), else the first that shows and takes focus, in tree order.
static func first_focus(root: Control) -> Control:
	var found: Control = null
	var all: Array[Control] = []
	_collect(root, all)
	for c in all:
		if c.focus_mode != Control.FOCUS_ALL or not c.is_visible_in_tree() or (c is BaseButton and c.disabled):
			continue
		if c.get_meta(FIRST, false):
			return c
		if found == null:
			found = c
	return found


static func _collect(n: Node, out: Array[Control]) -> void:
	for c in n.get_children(true):  # (a tab container's bar is an internal child)
		if c is Control:
			out.append(c)
		_collect(c, out)


# Gives a screen's first control the focus (a pad has no pointer to pick one). Whether it did.
static func focus_into(root: Control) -> bool:
	var c := first_focus(root) if root else null
	if c:
		c.grab_focus()
	return c != null


# A screen (or the part of it `target` names, a Callable returning a Control) listening for the pad: see PadWatch.
static func watch(screen: Node, target: Callable) -> PadWatch:
	var w := PadWatch.new()
	w.name = "PadWatch"
	w.target = target
	screen.add_child(w)
	return w


# A hint as the HUD words it: "End turn  (Space)", "End turn  (Start)" on a pad; `verb` ("hold ") goes before the key.
static func hint(label: String, action: StringName, verb := "") -> String:
	if active and glyph(action) == "":
		return label  # a pad has no button for it: no hint rather than a key it can't press
	return "%s  (%s%s)" % [label, verb, key(action)]


# A stick's (or d-pad's, or keys') direction as a step on the grid: the eight ways, none within the deadzone.
static func step_of(v: Vector2) -> Vector2i:
	var len := v.length()
	if len < dead / 100.0 or len == 0.0:
		return Vector2i.ZERO
	return Vector2i(int(signf(v.x)) if absf(v.x) > 0.38 * len else 0, int(signf(v.y)) if absf(v.y) > 0.38 * len else 0)


# A held direction stepping a cursor: it steps at once, then again after WAIT, then every 1 / rate seconds, until let go or turned.
class Repeat extends RefCounted:
	var held := Vector2i.ZERO
	var wait := 0.0

	# `want` is the direction held now (step_of()); the step to take this frame, or ZERO.
	func tick(want: Vector2i, delta: float) -> Vector2i:
		if want == Vector2i.ZERO:
			held = Vector2i.ZERO
			return Vector2i.ZERO
		if want != held:
			held = want
			wait = Pad.WAIT
			return want
		wait -= delta
		if wait > 0.0:
			return Vector2i.ZERO
		wait += 1.0 / maxf(Pad.rate, 1.0)
		return want
