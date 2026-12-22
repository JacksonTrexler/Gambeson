class_name InputScheme
extends Node

# The input scheme the player is on now - desktop (keys and mouse), console (a pad) or mobile (a touchscreen) - switched by the
# last input that says which, and the rules the HUD lays itself out by (w78: the user, 2026-12-21). The autoload `Controls` is
# one of these: it hears every input first and emits `changed`; screens listen and never ask it to reach into anything.
# The rules are static, so a test or a screen without the autoload (headless runs) can ask them too.

signal changed(scheme: StringName)

const DESKTOP := &"desktop"
const CONSOLE := &"console"
const MOBILE := &"mobile"

const LEFT := &"left"  # the skills bar in the left block, a row each
const BOTTOM := &"bottom"  # the skills bar along the bottom edge, square icons in up to three rows
const WIDE := 16.0 / 9.0 - 0.01  # Default puts the bar left at this aspect or wider (a hair under 16:9, for windows a pixel short)

enum Keys { HIDDEN, MUTED, FULL }  # how a slot's number key is drawn (key_look())

var scheme := DESKTOP


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	scheme = start(DisplayServer.is_touchscreen_available())


func _input(e: InputEvent) -> void:
	var s := next(scheme, e)
	if s != scheme:
		scheme = s
		changed.emit(s)


# The scheme a game starts on: mobile on a touchscreen, else desktop (a pad's first button switches to console).
static func start(touchscreen: bool) -> StringName:
	return MOBILE if touchscreen else DESKTOP


# The scheme an event says (&"" for one that says nothing: a key's release, a stick's drift under the deadzone, a mouse event
# the OS made from a touch, a trackpad gesture, which phones and laptops both send).
static func of(e: InputEvent) -> StringName:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		return MOBILE if e.device != InputEvent.DEVICE_ID_EMULATION else &""
	if e is InputEventJoypadButton:
		return CONSOLE if e.pressed else &""
	if e is InputEventJoypadMotion:
		return CONSOLE if absf(e.axis_value) > Pad.dead / 100.0 + 0.1 else &""
	if e is InputEventKey:
		return DESKTOP if e.pressed else &""
	if e is InputEventMouseButton or e is InputEventMouseMotion:
		return DESKTOP if e.device != InputEvent.DEVICE_ID_EMULATION else &""
	return &""


# The scheme after event e, on scheme `now`: what the event says, except that a number key on mobile stays mobile (a tablet's
# keyboard: it shows the slots' numbers, muted, rather than turning the screen into a desktop's).
static func next(now: StringName, e: InputEvent) -> StringName:
	var s := of(e)
	if s == &"" or (now == MOBILE and number_key(e)):
		return now
	return s


# Whether e is a hotbar number key going down (the input map's hotbar_1, hotbar_2...).
static func number_key(e: InputEvent) -> bool:
	if not e is InputEventKey or not e.pressed:
		return false
	var i := 1
	while InputMap.has_action("hotbar_%d" % i):
		if e.is_action("hotbar_%d" % i, true):
			return true
		i += 1
	return false


# Where the skills bar stands: the setting ("left", "bottom", or "default") and, for Default, the scheme and the window's size.
# Default is the left block on a desktop or a pad at 16:9 or wider, the bottom on a touchscreen or a narrower window.
static func layout(setting: String, now: StringName, window: Vector2) -> StringName:
	if setting == String(LEFT):
		return LEFT
	if setting == String(BOTTOM):
		return BOTTOM
	return LEFT if now != MOBILE and window.y > 0.0 and window.x / window.y >= WIDE else BOTTOM


# How the slots' number keys are drawn: never on a pad; on a touchscreen only once a number key was pressed, and then muted;
# on a desktop in full until a skill is picked by a click (by_key false), muted then until a number key picks one again.
static func key_look(now: StringName, by_key: bool, key_seen: bool) -> Keys:
	match now:
		CONSOLE:
			return Keys.HIDDEN
		MOBILE:
			return Keys.MUTED if key_seen else Keys.HIDDEN
	return Keys.FULL if by_key else Keys.MUTED
