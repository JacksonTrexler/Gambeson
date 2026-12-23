class_name ForgeKeys
extends RefCounted

# The forge kit's actions: one table of what each is called, which keys and which pad buttons do it (docs/plans/forges.md 3). They
# are registered in the InputMap when a builder opens (register(), only the ones missing, so a rebind stays), and matched here
# (action_of()) since a key's Ctrl is Cmd on a Mac and a pad chord (Select held) is no event of its own. Moving them into
# project.godot later is a copy of what register() makes. Tab switching is UiFeel's (`ui_tab_prev`, `ui_tab_next`: Ctrl+Tab, LB RB).
#
# keys: [keycode, command, shift] (command: Ctrl, or Cmd on a Mac; shift null: either), pad: buttons alone, chord: buttons with Select
# held, pull: a trigger's axis (past PULL, once until it is let go).

const PULL := 0.6
const LET_GO := 0.3
const SPECS := {
	&"forge_save": {keys = [[KEY_S, true, false]], pad = [JOY_BUTTON_START]},
	&"forge_add": {keys = [[KEY_S, true, true]]},
	&"forge_try": {keys = [[KEY_ENTER, true, null], [KEY_KP_ENTER, true, null], [KEY_F5, false, null]], pad = [JOY_BUTTON_X]},
	&"forge_search": {keys = [[KEY_F, true, false], [KEY_SLASH, false, false]], pad = [JOY_BUTTON_Y]},
	&"forge_undo": {keys = [[KEY_Z, true, false]], chord = [JOY_BUTTON_LEFT_SHOULDER]},
	&"forge_redo": {keys = [[KEY_Z, true, true], [KEY_Y, true, null]], chord = [JOY_BUTTON_RIGHT_SHOULDER]},
	&"forge_new": {keys = [[KEY_N, true, false]], chord = [JOY_BUTTON_START]},
	&"forge_back": {keys = [[KEY_ESCAPE, false, null]], pad = [JOY_BUTTON_B]},
	&"forge_section_next": {keys = [[KEY_PAGEDOWN, false, null]], pull = [JOY_AXIS_TRIGGER_RIGHT]},
	&"forge_section_prev": {keys = [[KEY_PAGEUP, false, null]], pull = [JOY_AXIS_TRIGGER_LEFT]},
}

static var _pulled := {}  # axis -> past PULL and not yet let go


# Makes each action that isn't in the InputMap yet, with its keys and plain pad buttons (a chord has no event of its own).
static func register() -> void:
	for a: StringName in SPECS:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		var spec: Dictionary = SPECS[a]
		for c: Array in spec.get("keys", []):
			var e := InputEventKey.new()
			e.keycode = c[0]
			e.command_or_control_autoremap = c[1]
			e.shift_pressed = c[2] == true
			InputMap.action_add_event(a, e)
		for b: int in spec.get("pad", []):
			var j := InputEventJoypadButton.new()
			j.button_index = b
			InputMap.action_add_event(a, j)
		for ax: int in spec.get("pull", []):
			var m := InputEventJoypadMotion.new()
			m.axis = ax
			m.axis_value = 1.0
			InputMap.action_add_event(a, m)


# The forge action this event is (&"" if none): a key press (not an echo), a pad button, or a trigger pulled.
static func action_of(e: InputEvent) -> StringName:
	if e is InputEventKey:
		if not e.pressed or e.echo or e.alt_pressed:
			return &""
		var cmd: bool = e.is_command_or_control_pressed()
		for a: StringName in SPECS:
			for c: Array in SPECS[a].get("keys", []):
				if e.keycode == c[0] and cmd == c[1] and (c[2] == null or e.shift_pressed == c[2]):
					return a
	elif e is InputEventJoypadButton and e.pressed:
		var chord := Input.is_joy_button_pressed(e.device, JOY_BUTTON_BACK)
		for a: StringName in SPECS:
			if e.button_index in SPECS[a].get("chord" if chord else "pad", []):
				return a
	elif e is InputEventJoypadMotion:
		for a: StringName in SPECS:
			if e.axis in SPECS[a].get("pull", []):
				var held: bool = absf(e.axis_value) > PULL
				if held and not _pulled.get(e.axis, false):
					_pulled[e.axis] = true
					return a
				if absf(e.axis_value) < LET_GO:
					_pulled[e.axis] = false
	return &""
