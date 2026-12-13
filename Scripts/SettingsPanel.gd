class_name SettingsPanel
extends PanelContainer

# The Settings panel, one scene (Scenes/UI/settings.tscn) the battle HUD (the cog) and the Entry screen (Options) both
# instance. It owns every control and keeps each value in Prefs, applying the ones the whole game reads (camera, auto-equip,
# Hard) itself; for the ones a screen draws or plays by (high contrast, the glow, the skills bar...) it emits changed(key, value),
# `key` being the Prefs key, and the screen listens (HUD._on_setting). A screen sets its own from Prefs as it opens (HUD._ready).

signal changed(key: String, value: Variant)
signal closed

var _resets := {}  # the Reset tab: tab name -> [[control, default]] (_register_resets())
var picker: OptionButton  # the allied glow's colour
var glow_box: CheckButton  # the suggestion glow
var keys: KeyBinds
var dead_slider: HSlider  # the Controls tab's pad knobs (_pad_row())
var rate_slider: HSlider


func _ready() -> void:
	%SettingsClose.pressed.connect(close)
	var high: CheckButton = %HighContrast
	high.set_pressed_no_signal(Prefs.get_pref("high_contrast", false))
	high.toggled.connect(func(on: bool) -> void: _put("high_contrast", on))
	picker = OptionButton.new()
	picker.name = "AllyGlow"
	picker.tooltip_text = "The glow of allies on another side"
	for n: String in HUD.ALLY_GLOWS:
		picker.add_item(n)
	picker.select(maxi(HUD.ALLY_GLOWS.keys().find(Prefs.get_pref("ally_glow", "Mint")), 0))
	picker.item_selected.connect(func(i: int) -> void: _put("ally_glow", HUD.ALLY_GLOWS.keys()[i]))
	picker.size_flags_horizontal = Control.SIZE_SHRINK_END
	var glow_row := HBoxContainer.new()  # a labelled row, the label left and the control right, as the sliders' are
	glow_row.name = "AllyGlowRow"
	var glow_label := Label.new()
	glow_label.text = "Allied glow"
	glow_label.tooltip_text = picker.tooltip_text
	glow_label.mouse_filter = Control.MOUSE_FILTER_PASS
	glow_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	glow_row.add_child(glow_label)
	glow_row.add_child(picker)
	high.get_parent().add_child(glow_row)
	KeyBinds.load_saved()
	Pad.load_saved()  # (before the key binds list shows each action's button)
	keys = KeyBinds.new()
	keys.name = "KeyBinds"
	%Tabs.get_node("Controls").add_child(keys)
	var pad_rows := %Tabs.get_node("Controls")
	dead_slider = _pad_row(pad_rows, "Stick deadzone", "How far a stick must tilt before it counts, percent: raise it if the cursor or the view drifts", "pad_dead", 5, 60, Pad.dead,
			func(v: int) -> void:
				Pad.dead = v
				Pad.apply())
	rate_slider = _pad_row(pad_rows, "Cursor speed", "How many tiles a second the board's cursor steps while a direction is held", "pad_rate", 2, 20, Pad.rate,
			func(v: int) -> void: Pad.rate = v)
	%SettingsClose.tooltip_text = "Close (%s)" % Pad.key(&"cancel")
	visibility_changed.connect(func() -> void: %SettingsClose.tooltip_text = "Close (%s)" % Pad.key(&"cancel"))
	%Tabs.get_tab_bar().set_meta(Pad.FIRST, true)  # a pad's focus starts on the tabs (left and right change them)
	var stats_view := StatsView.new()  # the top numbers of the statistics (Stats)
	stats_view.name = "StatsView"
	%Tabs.get_node("Stats").add_child(stats_view)
	_flag(%SuspiciousMarks, "suspicious_marks", false)
	_flag(%SkillsBottom, "skills_bottom", false)
	_flag(%KeepSlot, "keep_slot", false)
	_flag(%HandOver, "hand_over", true)
	_flag(%AutoEnd, "auto_end", true)
	_flag(%FastEnemy, "fast_enemy", false)
	_flag(%AlliesTogether, "allies_together", false)  # (Battle.allies_together() reads the pref itself)
	Unit.auto_equip = Prefs.get_pref("auto_equip", true)  # on by default
	_flag(%AutoEquip, "auto_equip", true, func(on: bool) -> void: Unit.auto_equip = on)
	Unit.hard = Prefs.get_pref("hard", false)
	_flag(%Hard, "hard", false, func(on: bool) -> void: Unit.hard = on)
	BattleCamera.edge_pan = Prefs.get_pref("edge_pan", true)  # on by default
	_flag(%EdgePan, "edge_pan", true, func(on: bool) -> void: BattleCamera.edge_pan = on)
	var feel := CameraTuning.current()
	BattleCamera.mouse_pan = Prefs.get_pref("mouse_pan", feel.mouse_pan_default)
	_flag(%MousePan, "mouse_pan", feel.mouse_pan_default, func(on: bool) -> void: BattleCamera.mouse_pan = on)
	if int(Prefs.get_pref("pan_curve", 1)) < CameraTuning.PAN_CURVE:  # a slider saved under the old, slower curve keeps its speed (never under the x8 floor)
		if Prefs.get_pref("pan_sens", null) != null:
			Prefs.put("pan_sens", feel.migrate_pan(float(Prefs.get_pref("pan_sens", 0))))
		Prefs.put("pan_curve", CameraTuning.PAN_CURVE)
	BattleCamera.pan_slider = Prefs.get_pref("pan_sens", feel.pan_default)
	BattleCamera.zoom_slider = Prefs.get_pref("zoom_sens", feel.zoom_default)
	_slider(%PanSens, %PanValue, "pan_sens", BattleCamera.pan_slider, func(v: int) -> void: BattleCamera.pan_slider = v)  # live: the camera reads it each move
	_slider(%ZoomSens, %ZoomValue, "zoom_sens", BattleCamera.zoom_slider, func(v: int) -> void: BattleCamera.zoom_slider = v)
	glow_box = CheckButton.new()
	glow_box.name = "SuggestGlow"
	glow_box.text = "Suggestion glow"
	glow_box.tooltip_text = "Selected units softly glow where they would walk and whom they would strike or help"
	glow_box.set_pressed_no_signal(Prefs.get_pref("suggest_glow", true))
	glow_box.toggled.connect(func(on: bool) -> void: _put("suggest_glow", on))
	%HandOver.get_parent().add_child(glow_box)
	%HandOver.get_parent().move_child(glow_box, %HandOver.get_index() + 1)
	_register_resets()


# A labelled slider row on the Controls tab, kept in Prefs under `key` (whole numbers `lo` to `hi`); `apply` puts a value in force.
func _pad_row(parent: Node, text: String, tip: String, key: String, lo: int, hi: int, now: int, apply: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.name = text.replace(" ", "") + "Row"
	var label := Label.new()
	label.text = text
	label.tooltip_text = tip
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var sl := HSlider.new()
	sl.custom_minimum_size = Vector2(110, 0)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.min_value = lo
	sl.max_value = hi
	sl.step = 1.0
	sl.tooltip_text = tip
	row.add_child(sl)
	var value := Label.new()
	value.custom_minimum_size = Vector2(16, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	parent.add_child(row)
	_slider(sl, value, key, now, apply)
	return sl


# A toggle kept in Prefs under `key`, shown as saved; `apply` (if any) sets the static the game reads.
func _flag(box: BaseButton, key: String, default: bool, apply := Callable()) -> void:
	box.set_pressed_no_signal(Prefs.get_pref(key, default))
	box.toggled.connect(func(on: bool) -> void:
		if apply.is_valid():
			apply.call(on)
		_put(key, on))


func _slider(sl: HSlider, label: Label, key: String, now: int, apply: Callable) -> void:
	sl.set_value_no_signal(now)
	label.text = str(now)
	sl.value_changed.connect(func(v: float) -> void:
		apply.call(int(v))
		label.text = str(int(v))
		_put(key, int(v)))


func _put(key: String, value: Variant) -> void:
	Prefs.put(key, value)
	changed.emit(key, value)


func close() -> void:
	hide()
	closed.emit()


# The Reset tab: the controls of each tab and the value a new player has them at. A control set to its default fires the signal
# a click does, so the setting is applied and saved as any change is (reset_settings()).
func _register_resets() -> void:
	var feel := CameraTuning.current()
	_resets = {
		&"Gameplay": [[%HandOver, true], [%AutoEnd, true], [%FastEnemy, false], [%AlliesTogether, false], [glow_box, true], [%KeepSlot, false], [%AutoEquip, true], [%Hard, false]],
		&"Camera": [[%PanSens, float(feel.pan_default)], [%ZoomSens, float(feel.zoom_default)], [%EdgePan, true], [%MousePan, feel.mouse_pan_default]],
		&"Controls": [[keys, null], [dead_slider, float(Pad.DEAD)], [rate_slider, float(Pad.RATE)]],
		&"Display": [[%HighContrast, false], [%SuspiciousMarks, false], [%SkillsBottom, false], [picker, 0]],
	}
	%SettingsReset.pressed.connect(func() -> void: reset_settings())
	%Tabs.tab_changed.connect(func(_i: int) -> void: _show_reset())
	_show_reset()


func _show_reset() -> void:
	%SettingsReset.visible = _resets.has(%Tabs.get_current_tab_control().name)


# Puts the settings of a tab (the one showing, if none is named) back as a new player has them; the tab's name is returned.
func reset_settings(tab := &"") -> StringName:
	var name := StringName(%Tabs.get_current_tab_control().name) if tab == &"" else tab
	for pair: Array in _resets.get(name, []):
		var c: Node = pair[0]
		if c is KeyBinds:
			c.reset()
		elif c is BaseButton:
			c.button_pressed = pair[1]
		elif c is Range:
			c.value = pair[1]
		elif c is OptionButton:
			c.select(pair[1])
			c.item_selected.emit(pair[1])
	return name
