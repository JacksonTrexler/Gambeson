class_name SettingsPanel
extends PanelContainer

# The Settings panel, one scene (Scenes/UI/settings.tscn) the battle HUD (the cog) and the Entry screen (Options) both
# instance. It owns every control and keeps each value in Prefs, applying the ones the whole game reads (camera, auto-equip,
# Hard) itself; for the ones a screen draws or plays by (high contrast, the glow, the skills bar...) it emits changed(key, value),
# `key` being the Prefs key, and the screen listens (HUD._on_setting). A screen sets its own from Prefs as it opens (HUD._ready).

signal changed(key: String, value: Variant)
signal closed

var _resets := {}  # the Reset tab: tab name -> [[control, default]] (_register_resets())
var stat_pickers := {}  # the Visual tab: stat -> its colour button (_visual_tab())
var preview: StatHexagon  # ...and the hexagon that shows them
var picker: OptionButton  # the allied glow's colour
var layout_picker: OptionButton  # where the skills bar stands: Default, Left, Bottom (InputScheme.layout())
const LAYOUTS := ["default", "left", "bottom"]  # the "hotbar_layout" pref's values, in the picker's order
var glow_box: CheckButton  # the suggestion glow
var keys: KeyBinds
var dead_slider: HSlider  # the Controls tab's pad knobs (_pad_row())
var rate_slider: HSlider
var adjust_box: CheckButton  # Adjust UI: drag the HUD's sections, resize the left bar (HudLayout)
var opacity_slider: HSlider  # UI opacity, percent
var gap_slider: HSlider  # Section spacing, design px
var volume_sliders := {}  # the Audio tab's: bus (Feedback.BUSES) -> its slider
var lock_picker: OptionButton  # Target lock speed: Normal or Relaxed (the "lock_speed" pref multiplies a target lock's fill speed)
const LOCK_SPEEDS := [1.0, 2.0]  # the "lock_speed" pref's values, in the picker's order: Relaxed fills twice as fast (half the time)


func _ready() -> void:
	%SettingsClose.pressed.connect(close)
	var high: CheckButton = %HighContrast
	high.set_pressed_no_signal(Prefs.get_pref("high_contrast", false))
	high.toggled.connect(func(on: bool) -> void: _put("high_contrast", on))
	picker = _pick_row(high.get_parent(), "AllyGlow", "Allied glow", "", HUD.ALLY_GLOWS.keys(), "ally_glow", "Mint")
	if Prefs.get_pref("hotbar_layout", null) == null and Prefs.get_pref("skills_bottom", false):
		Prefs.put("hotbar_layout", "bottom")  # (the old "along the bottom" toggle, kept)
	layout_picker = _pick_row(high.get_parent(), "HotbarLayout", "Skills bar",
			"Default: left on a widescreen, along the bottom on a touchscreen or a narrower screen", ["Default", "Left", "Bottom"], "hotbar_layout", "default", LAYOUTS)
	var display: Node = high.get_parent()
	adjust_box = CheckButton.new()
	adjust_box.name = "AdjustUi"
	adjust_box.text = "Adjust UI"
	adjust_box.tooltip_text = "Drag the battle's panels where you like and resize the left bar"
	display.add_child(adjust_box)
	display.move_child(adjust_box, 0)
	_flag(adjust_box, "adjust_ui", false)
	var t := HudTuning.current()
	opacity_slider = _pad_row(display, "UI opacity", "Percent", "ui_opacity", roundi(t.opacity_min * 100.0), 100, int(Prefs.get_pref("ui_opacity", 100)), func(_v: int) -> void: pass)
	gap_slider = _pad_row(display, "Section spacing", "Pixels between panels", "section_gap", 1, 8, int(Prefs.get_pref("section_gap", t.section_gap)), func(_v: int) -> void: pass)
	KeyBinds.load_saved()
	Pad.load_saved()  # (before the key binds list shows each action's button)
	keys = KeyBinds.new()
	keys.name = "KeyBinds"
	%Tabs.get_node("Controls").add_child(keys)
	var pad_rows := %Tabs.get_node("Controls")
	dead_slider = _pad_row(pad_rows, "Stick deadzone", "Percent: raise it if the view drifts", "pad_dead", 5, 60, Pad.dead,
			func(v: int) -> void:
				Pad.dead = v
				Pad.apply())
	rate_slider = _pad_row(pad_rows, "Cursor speed", "Tiles a second", "pad_rate", 2, 20, Pad.rate,
			func(v: int) -> void: Pad.rate = v)
	%SettingsClose.tooltip_text = "Close (%s)" % Pad.key(&"cancel")
	visibility_changed.connect(func() -> void: %SettingsClose.tooltip_text = "Close (%s)" % Pad.key(&"cancel"))
	%Tabs.get_tab_bar().set_meta(Pad.FIRST, true)  # a pad's focus starts on the tabs (left and right change them)
	var stats_view := StatsView.new()  # the top numbers of the statistics (Stats)
	stats_view.name = "StatsView"
	%Tabs.get_node("Stats").add_child(stats_view)
	_flag(%SuspiciousMarks, "suspicious_marks", false)
	_flag(%ReduceMotion, "reduce_motion", false)
	_audio_tab()
	lock_picker = _pick_row(%Hard.get_parent(), "LockSpeed", "Target lock speed", "Relaxed: a target locks in half the time",
			["Normal", "Relaxed"], "lock_speed", 1.0, LOCK_SPEEDS)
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
	glow_box.set_pressed_no_signal(Prefs.get_pref("suggest_glow", true))
	glow_box.toggled.connect(func(on: bool) -> void: _put("suggest_glow", on))
	%HandOver.get_parent().add_child(glow_box)
	%HandOver.get_parent().move_child(glow_box, %HandOver.get_index() + 1)
	_register_resets()
	_visual_tab()


# The Visual tab, after Display and before Audio (the user, 2026-12-23: "configurable stat hex colors, can be tweaked in options > visual tab"),
# built after the other tabs' resets so it adds its own: a colour button per stat in the hexagon's order, each beside its icon and name, kept in Prefs (Hue.set_stat_color()) and redrawn wherever it is drawn,
# and a sample hexagon beside them that shows the choice at once. *The sample's scores, and its boosted strength, are made up to show a boost.*
func _visual_tab() -> void:
	var tab := VBoxContainer.new()
	tab.name = "Visual"
	%Tabs.add_child(tab)
	%Tabs.move_child(tab, %Tabs.get_node("Display").get_index() + 1)
	var head := Label.new()
	head.theme_type_variation = &"Muted"
	head.text = "Stat colours"
	head.tooltip_text = "The hexagon, and the fill of skills that grow with a stat"
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	tab.add_child(head)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 6)
	tab.add_child(body)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(list)
	for st: StringName in StatScale.RING:
		var row := HBoxContainer.new()
		row.name = "%sColorRow" % String(st).capitalize()
		row.add_theme_constant_override(&"separation", 3)
		var pic := TextureRect.new()
		pic.texture = StatIcons.icon(st, [], 8)
		pic.custom_minimum_size = Vector2(8, 8)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(pic)
		var label := Label.new()
		label.text = String(st).capitalize()
		label.tooltip_text = StatScale.MEANING[st]
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var pick := ColorPickerButton.new()
		pick.name = "%sColor" % String(st).capitalize()
		pick.color = Hue.stat_color(st)
		pick.edit_alpha = false
		pick.custom_minimum_size = Vector2(28, 0)
		pick.tooltip_text = "%s's colour" % String(st).capitalize()
		pick.color_changed.connect(func(c: Color) -> void:
			Hue.set_stat_color(st, null if c.is_equal_approx(Hue.default_color(st)) else c)
			changed.emit(Hue.PREF % st, c))
		row.add_child(pick)
		list.add_child(row)
		stat_pickers[st] = pick
	preview = StatHexagon.new()
	preview.name = "Preview"
	preview.custom_minimum_size = Vector2(70, 56)
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	preview.set_stats({&"strength": 17, &"dexterity": 13, &"constitution": 12, &"intelligence": 8, &"wisdom": 11, &"charisma": 15}, {&"strength": 3})
	body.add_child(preview)
	_resets[&"Visual"] = stat_pickers.keys().map(func(st: StringName) -> Array: return [stat_pickers[st], Hue.default_color(st)])  # Reset tab: the rainbow back
	_show_reset()


# The Audio tab: a volume a bus (Feedback.BUSES: Master, UI, SFX, Music; percent), timer ticks, haptics.
func _audio_tab() -> void:
	var tab: Node = %Tabs.get_node("Audio")
	var names := {&"Master": "Master volume", &"UI": "Interface", &"SFX": "Effects", &"Music": "Music"}
	for bus: StringName in Feedback.BUSES:
		var key: String = Feedback.BUSES[bus]
		volume_sliders[bus] = _pad_row(tab, names[bus], "Percent", key, 0, 100, int(Feedback.volume_pref(bus)), func(_v: int) -> void: pass)
		tab.move_child(volume_sliders[bus].get_parent(), volume_sliders.size() - 1)
	_flag(%TimerTicks, "timer_ticks", true)
	_flag(%Haptics, "haptics", true)


# A labelled picker row (the label left, the picker right, as the sliders' are) kept in Prefs under `key`: `items` shown, `values` saved
# (the items themselves when none are given).
func _pick_row(parent: Node, id: String, text: String, tip: String, items: Array, key: String, default: Variant, values: Array = []) -> OptionButton:
	var saved := values if values else items
	var pick := OptionButton.new()
	pick.name = id
	for n: String in items:
		pick.add_item(n)
	pick.select(maxi(saved.find(Prefs.get_pref(key, default)), 0))
	pick.item_selected.connect(func(i: int) -> void: _put(key, saved[i]))
	pick.size_flags_horizontal = Control.SIZE_SHRINK_END
	pick.tooltip_text = tip
	var row := HBoxContainer.new()
	row.name = id + "Row"
	var label := Label.new()
	label.text = text
	label.tooltip_text = tip
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(pick)
	parent.add_child(row)
	return pick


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
	Feedback.pref_changed(key, value)  # a volume, a toggle a cue reads
	changed.emit(key, value)


func close() -> void:
	hide()
	closed.emit()


# The Reset tab: the controls of each tab and the value a new player has them at. A control set to its default fires the signal
# a click does, so the setting is applied and saved as any change is (reset_settings()).
func _register_resets() -> void:
	var feel := CameraTuning.current()
	_resets = {
		&"Gameplay": [[%HandOver, true], [%AutoEnd, true], [%FastEnemy, false], [%AlliesTogether, false], [glow_box, true], [%KeepSlot, false], [%AutoEquip, true], [%Hard, false],
				[lock_picker, 0]],
		&"Camera": [[%PanSens, float(feel.pan_default)], [%ZoomSens, float(feel.zoom_default)], [%EdgePan, true], [%MousePan, feel.mouse_pan_default]],
		&"Controls": [[keys, null], [dead_slider, float(Pad.DEAD)], [rate_slider, float(Pad.RATE)]],
		&"Display": [[%HighContrast, false], [%SuspiciousMarks, false], [layout_picker, 0], [picker, 0], [adjust_box, false],
				[opacity_slider, 100.0], [gap_slider, float(HudTuning.current().section_gap)], [%ReduceMotion, false]],
		&"Audio": [[%TimerTicks, true], [%Haptics, true]],
	}
	for bus: StringName in volume_sliders:
		_resets[&"Audio"].append([volume_sliders[bus], float(Feedback.volume_default(bus))])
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
		elif c is ColorPickerButton:  # (before BaseButton, which it is too)
			c.color = pair[1]
			c.color_changed.emit(pair[1])
		elif c is OptionButton:  # (before BaseButton, which it is too)
			c.select(pair[1])
			c.item_selected.emit(pair[1])
		elif c is BaseButton:
			c.button_pressed = pair[1]
		elif c is Range:
			c.value = pair[1]
	if name == &"Display":
		HudLayout.forget()
		changed.emit("layout_reset", true)  # the panels back where the HUD puts them (HudLayout.reset_places())
	return name


# The lock in the HUD's corner turned Adjust UI on or off: the toggle shows it (already saved).
func show_adjust(on: bool) -> void:
	adjust_box.set_pressed_no_signal(on)
