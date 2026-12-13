class_name KeyBinds
extends VBoxContainer

# Settings: rudimentary key rebinds. A dropdown of the bindable actions (the project's input map), the
# key on the one picked, and Rebind: a panel asks for the new key, and the next key pressed takes the
# action (Escape backs out). Saved to the user's settings and loaded as the game starts (load_saved()).
# A second row does the same for the pad (w58): the button on the picked action and Rebind pad, which takes the
# next button pressed or trigger pulled (Pad.bind(); the order layer's actions take buttons, and the last entry,
# the layer's modifier, a trigger). Esc or Keep backs out; the pad's table is Pad's own, saved in Prefs.

# A -s script (a driver) keeps to a file of its own, as Save.PATH; Tests/run.gd sets its own too.
static var SAVE := "user://keybinds_driver.cfg" if not Engine.get_main_loop() or Engine.get_main_loop().get_script() else "user://keybinds.cfg"
const NAMES := {&"hotbar_1": "Hotbar 1", &"hotbar_2": "Hotbar 2", &"hotbar_3": "Hotbar 3", &"hotbar_4": "Hotbar 4",
		&"hotbar_5": "Hotbar 5", &"hotbar_6": "Hotbar 6", &"hotbar_7": "Hotbar 7", &"hotbar_8": "Hotbar 8", &"hotbar_9": "Hotbar 9",
		&"hotbar_10": "Hotbar 10", &"spellbook": "Spellbook", &"skills": "Skills", &"end_turn": "End turn", &"hold": "Hold",
		&"party": "Party", &"cancel": "Back out", &"next_unit": "Next unit", &"camera_home": "Camera: focus", &"camera_reset": "Camera: reset view (hold: close all)", &"camera_left": "Camera: pan left", &"camera_right": "Camera: pan right", &"camera_up": "Camera: pan up", &"camera_down": "Camera: pan down",
		&"hurry": "Hurry (hold)", &"auto_battle": "Auto battle (hold)", &"look_over": "Look over", &"help_link_prev": "Help: previous link", &"help_link_next": "Help: next link", &"unrestricted_targeting": "Unrestricted Targeting (hold)"}

const MODIFIER := &"pad_modifier"  # the dropdown's last entry: the trigger that raises the order layer (not an input action)

var pick: OptionButton
var key_label: Label
var pad_label: Label
var key_button: Button
var prompt: Label
var waiting: PanelContainer  # "Press a key for ...", while rebinding
var _action := &""
var _pad_wait := false  # the prompt is for a pad button, not a key


func _ready() -> void:
	add_theme_constant_override(&"separation", 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	add_child(row)
	var l := Label.new()
	l.text = "Keys"
	l.custom_minimum_size.x = 30
	row.add_child(l)
	pick = OptionButton.new()
	for a in actions():
		pick.add_item(NAMES.get(a, String(a)))
		pick.set_item_metadata(pick.item_count - 1, a)
	pick.add_item("Pad: order modifier")
	pick.set_item_metadata(pick.item_count - 1, MODIFIER)
	pick.item_selected.connect(func(_i: int): _show())
	row.add_child(pick)
	key_label = Label.new()
	row.add_child(key_label)
	key_button = Button.new()
	key_button.text = "Rebind"
	key_button.pressed.connect(func(): listen(picked()))
	row.add_child(key_button)
	var pads := HBoxContainer.new()
	pads.name = "PadRow"
	pads.add_theme_constant_override(&"separation", 4)
	add_child(pads)
	var pl := Label.new()
	pl.text = "Pad"
	pl.custom_minimum_size.x = 30
	pl.tooltip_text = "The button (or trigger) on the action picked above. Press Rebind pad, then the new button."
	pads.add_child(pl)
	pad_label = Label.new()
	pad_label.custom_minimum_size.x = 80
	pads.add_child(pad_label)
	var pb := Button.new()
	pb.name = "RebindPad"
	pb.text = "Rebind pad"
	pb.pressed.connect(func(): listen_pad(picked()))
	pads.add_child(pb)
	waiting = PanelContainer.new()
	waiting.visible = false
	var wrow := HBoxContainer.new()
	waiting.add_child(wrow)
	var w := Label.new()
	prompt = w
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrow.add_child(w)
	var keep := Button.new()
	keep.name = "Keep"
	keep.text = "Keep"
	keep.pressed.connect(_stop)
	wrow.add_child(keep)
	add_child(waiting)
	_show()


# The bindable actions: the input map's own (not the engine's ui_ ones), in the order NAMES lists them.
static func actions() -> Array[StringName]:
	var out: Array[StringName] = []
	for a: StringName in NAMES:
		if InputMap.has_action(a):
			out.append(a)
	for a in InputMap.get_actions():
		if not String(a).begins_with("ui_") and a not in out:
			out.append(a)
	return out


func picked() -> StringName:
	return pick.get_item_metadata(pick.selected) if pick.selected >= 0 else &""


# The key on an action, as it reads ("S", "Space"); "-" for none.
static func key_of(action: StringName) -> String:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			var k: Key = e.physical_keycode if e.physical_keycode else e.keycode
			return {KEY_MINUS: "-", KEY_EQUAL: "=", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]"}.get(k, OS.get_keycode_string(k))  # (these by their marks)
	return "-"


func _show() -> void:
	var a := picked()
	key_label.text = "-" if a == MODIFIER else key_of(a)
	key_button.disabled = a == MODIFIER
	if a == MODIFIER:
		pad_label.text = "/".join(Pad.mods.map(func(x: int) -> String: return Pad._axis(x)))
		return
	var g := Pad.glyph(a)
	pad_label.text = "-" if g == "" else g
	var code := Pad.glyph_code(a)
	if code != "":
		var also: Array[String] = []
		for x in Pad.shared(a, code):
			also.append(NAMES.get(x, String(x)))
		if not also.is_empty():
			pad_label.text += "  (also %s)" % ", ".join(also)


# Waits for the next key for `action`.
func listen(action: StringName) -> void:
	_action = action
	_pad_wait = false
	prompt.text = "Press a key for %s (Esc: keep %s)" % [NAMES.get(action, String(action)), key_of(action)]
	waiting.visible = true


# Waits for the next pad button (or trigger) for `action`; the modifier takes a trigger.
func listen_pad(action: StringName) -> void:
	_action = action
	_pad_wait = true
	var name: String = "the order modifier (pull a trigger)" if action == MODIFIER else NAMES.get(action, String(action))
	prompt.text = "Press a pad button for %s (Esc: keep %s)" % [name, Pad.glyph(action) if action != MODIFIER else _show_mods()]
	waiting.visible = true


func _show_mods() -> String:
	return "/".join(Pad.mods.map(func(x: int) -> String: return Pad._axis(x)))


func _input(e: InputEvent) -> void:
	if not _action:
		return
	if _pad_wait and Pad.bindable(e):
		get_viewport().set_input_as_handled()
		if _action == MODIFIER:
			if e is InputEventJoypadMotion:
				Pad.bind_modifier(e.axis)
				_stop()
			return  # (a button does not raise a layer: keep waiting for a trigger)
		if Pad.bind(_action, e):
			_stop()
		return  # (a layered action given a trigger: keep waiting)
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	get_viewport().set_input_as_handled()
	if e.physical_keycode == KEY_ESCAPE:
		_stop()
	elif not _pad_wait:
		bind(_action, e.physical_keycode)
		_stop()


func _stop() -> void:
	_action = &""
	_pad_wait = false
	waiting.visible = false
	_show()


# Binds `action` to physical key `k` alone, and saves the binds.
static func bind(action: StringName, k: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			InputMap.action_erase_event(action, e)
	InputMap.action_add_event(action, ev)
	var cfg := ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value("keys", String(action), int(k))
	cfg.save(SAVE)


# The binds saved last time, back on the input map.
static func load_saved() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return
	for a in cfg.get_section_keys("keys"):
		if InputMap.has_action(a):
			var ev := InputEventKey.new()
			ev.physical_keycode = cfg.get_value("keys", a)
			for e in InputMap.action_get_events(a):
				if e is InputEventKey:
					InputMap.action_erase_event(a, e)
			InputMap.action_add_event(a, ev)


# Every key back as the project has it (the input map's defaults), and the saved binds forgotten.
static func reset_all() -> void:
	for a in actions():
		var def: Variant = ProjectSettings.get_setting("input/" + String(a), null)
		if not def is Dictionary:
			continue
		for e in InputMap.action_get_events(a):
			if e is InputEventKey:
				InputMap.action_erase_event(a, e)
		for e: InputEvent in def.get("events", []):
			if e is InputEventKey:
				InputMap.action_add_event(a, e.duplicate())
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK and cfg.has_section("keys"):
		cfg.erase_section("keys")
		cfg.save(SAVE)


func reset() -> void:
	reset_all()
	Pad.reset_binds()
	_show()
