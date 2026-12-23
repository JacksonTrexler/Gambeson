class_name UiFeel
extends Node

# How every control sounds and where a pad or the keys can put it, from one place (docs/plans/w92-ui-sound.md): the autoload `UiFeelHub`
# watches the tree (SceneTree.node_added) and gives each control its cues through Feedback.fire, so no screen or button carries sound
# code, and a screen the forges add later gets all of it for free. A button: hover (a mouse), focus (a key or a pad moved it), press, toggle
# (on rises, off falls); a slider: a step per move, pitched by where it is; a tab bar: a click, or a shoulder button; an option list: a pick; a
# disabled press: an error; Back, Close and Cancel buttons, and ui_cancel with a control focused: back. The cues are Cues/ui_*.tres on the UI
# bus (Util/sfx.py recipes), so the volume is the player's UI slider and a real sound replaces a placeholder by its path.
#
# A control that sounds on its own (the skill slots: the cast fill's cues) carries the meta SILENT (true) and nothing here plays for it or
# for anything below it; a button's own cue is its meta CUE (`ui_back`). The pad: the shoulder buttons and Ctrl+Tab switch the nearest
# visible tab bar (ui_tab_next, ui_tab_prev); a screen that opens under a pad or the keys gives its first control the focus (Pad.focus_into),
# and nav keys do the same on a screen that has none yet, except where the screen lands its own (a PadWatch).

const SILENT := &"ui_silent"  # meta on a control: it and all below it fire no UI cue
const CUE := &"ui_cue"  # meta on a button: the cue its press fires instead of ui_press
const WIRED := &"ui_wired"
const DRAG := &"ui_drag"  # meta on a slider while a mouse holds its grabber
const NAV: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]
const BACKS: Array[String] = ["back", "close", "cancel"]  # a button whose text or name starts with one is a way back
const OPEN_WAIT := 3  # frames a new screen has to build before its first control takes the focus

static var hub: UiFeel  # the running node, or null
static var select_down := false  # a test holds Select (Input can't be told a pad button is down)

var _scheme: StringName = InputScheme.DESKTOP
var _keys := false  # the last input was a key (not the mouse): a screen that opens lands the focus
var _nav_frame := -10  # the frame a navigation press went by (focus_entered right after it was moved by it)
var _bars := []  # the tab bars seen (untyped: a freed one must not trip a typed loop before it is dropped) (a TabContainer's own included); the visible ones are the shoulders' to switch
var _at := {}  # cue -> when it last fired (the gap is the cue's own cooldown)
var _gaps := {}  # cue -> its cooldown
var _scene: Node
var _wait := 0


func _enter_tree() -> void:
	hub = self


func _exit_tree() -> void:
	if hub == self:
		hub = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_added)
	_wire(get_tree().root)  # whatever is up already (a test builds its screen before the hub)


func _wire(n: Node) -> void:
	_added(n)
	for c in n.get_children(true):
		_wire(c)


# --- The hook: every control that comes into the tree. Cheap on purpose (a class test each, nothing else for a label or a panel).

func _added(n: Node) -> void:
	if not (n is Control) or n.has_meta(WIRED):
		return
	if n is BaseButton:
		n.set_meta(WIRED, true)
		n.pressed.connect(_pressed.bind(n))
		n.mouse_entered.connect(_hovered.bind(n))
		n.focus_entered.connect(_focused.bind(n))
		n.gui_input.connect(_clicked.bind(n))
		if n is OptionButton:
			n.item_selected.connect(_picked.bind(n))
	elif n is Slider:
		n.set_meta(WIRED, true)
		n.value_changed.connect(_slid.bind(n))
		n.drag_started.connect(n.set_meta.bind(DRAG, true))
		n.drag_ended.connect(func(_changed: bool) -> void: n.set_meta(DRAG, false))
		n.focus_entered.connect(_focused.bind(n))
	elif n is TabContainer:
		n.set_meta(WIRED, true)
		_bar(n.get_tab_bar())  # (its own bar is an internal child: node_added never names it)
	elif n is TabBar:
		_bar(n)
	elif n is LineEdit or n is ItemList or n is Tree:
		n.set_meta(WIRED, true)
		n.focus_entered.connect(_focused.bind(n))


func _bar(bar: TabBar) -> void:
	if not bar.has_meta(WIRED):
		bar.set_meta(WIRED, true)
		bar.tab_clicked.connect(_tab_clicked.bind(bar))
		_bars.append(bar)


# --- What a control did.

# Whether c, or anything above it, is silent (SILENT: it sounds on its own).
static func silent(c: Node) -> bool:
	while c != null:
		if c.get_meta(SILENT, false):
			return true
		c = c.get_parent()
	return false


# The cue a button's press fires: its own (CUE), ui_back for a way back, else ui_press.
static func cue_of(b: BaseButton) -> StringName:
	if b.has_meta(CUE):
		return b.get_meta(CUE)
	var words := [b.text.to_lower(), String(b.name).to_lower()]
	for w: String in words:
		for back in BACKS:
			if w.begins_with(back):
				return &"ui_back"
	return &"ui_press"


func _pressed(b: BaseButton) -> void:
	if silent(b):
		return
	if b.toggle_mode:
		fire(&"ui_toggle", {on = int(b.button_pressed)})
	else:
		fire(cue_of(b))


func _hovered(b: BaseButton) -> void:
	if not b.disabled and _scheme != InputScheme.MOBILE and not silent(b):
		fire(&"ui_hover")


func _focused(c: Control) -> void:
	if Engine.get_process_frames() - _nav_frame <= 1 and not silent(c):
		fire(&"ui_focus")


func _clicked(e: InputEvent, b: BaseButton) -> void:
	if b.disabled and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not silent(b):
		fire(&"ui_error")


func _picked(_i: int, b: OptionButton) -> void:
	if not silent(b):
		fire(&"ui_pick")


func _slid(v: float, s: Slider) -> void:
	if (s.has_focus() or s.get_meta(DRAG, false)) and not silent(s):
		fire(&"ui_slide", {ratio = inverse_lerp(s.min_value, s.max_value, v)})


func _tab_clicked(_i: int, bar: TabBar) -> void:
	if not silent(bar):
		fire(&"ui_tab", {step = 0})


# --- The cues, each no oftener than its own cooldown (CueSound.cooldown), so Feedback.fired holds what played.

func fire(cue: StringName, ctx := {}, now := Feedback.now()) -> bool:
	if now - _at.get(cue, -INF) < _gap(cue):
		return false
	_at[cue] = now
	Feedback.fire(cue, ctx)
	return true


func _gap(cue: StringName) -> float:
	if not _gaps.has(cue):
		var gap := 0.0
		var c := Feedback.find(cue)
		for p in c.components if c else []:
			if p is CueSound:
				gap = maxf(gap, p.cooldown)
		_gaps[cue] = gap
	return _gaps[cue]


# --- Input: the pad's shoulders, back, and which input moved the focus.

func _input(e: InputEvent) -> void:
	_scheme = InputScheme.next(_scheme, e)
	if e is InputEventKey and e.pressed:
		_keys = true
	elif e is InputEventMouseButton or (e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION):
		_keys = false
	if not e.is_pressed():
		return
	var dir := int(e.is_action_pressed(&"ui_tab_next", false, true)) - int(e.is_action_pressed(&"ui_tab_prev", false, true))  # (exact: Ctrl+Tab is not Ctrl+Shift+Tab)
	if dir != 0 and not select_held(e) and step_tabs(dir):
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed(&"ui_cancel"):
		var held := get_viewport().gui_get_focus_owner()
		if held != null and not silent(held):
			fire(&"ui_back")
		return
	for a in NAV:
		if e.is_action_pressed(a, true):
			_nav_frame = Engine.get_process_frames()
			if get_viewport().gui_get_focus_owner() == null and land():
				get_viewport().set_input_as_handled()
			return


# Whether a pad's Select is held with this press: Select with LB or RB is ForgeKeys' section step, not a tab switch.
static func select_held(e: InputEvent) -> bool:
	return e is InputEventJoypadButton and (select_down or Input.is_joy_button_pressed(e.device, JOY_BUTTON_BACK))


# Switches the nearest visible tab bar one tab (dir 1 forward, -1 back, wrapping past hidden and disabled tabs). Whether one switched.
func step_tabs(dir: int) -> bool:
	var bar := nearest_tabs()
	if bar == null or silent(bar):
		return false
	var n := bar.tab_count
	for k in range(1, n):
		var i := posmod(bar.current_tab + dir * k, n)
		if not bar.is_tab_disabled(i) and not bar.is_tab_hidden(i):
			bar.current_tab = i
			fire(&"ui_tab", {step = dir})
			return true
	return false


# The tab bar a shoulder button means: the innermost one above the focused control, else the latest to appear that is showing with more than one tab.
func nearest_tabs() -> TabBar:
	_bars = _bars.filter(func(b: Variant) -> bool: return is_instance_valid(b))
	var showing: Array[TabBar] = []
	for b in _bars:
		if b.is_visible_in_tree() and b.tab_count > 1:
			showing.append(b)
	if showing.is_empty():
		return null
	var at := get_viewport().gui_get_focus_owner()
	while at != null:
		for b in showing:
			if b.get_parent() == at or at == b:
				return b
		at = at.get_parent()
	return showing.back()


# --- A screen that opens, or a key pressed on one with nothing focused: its first control takes the focus.

func _process(_delta: float) -> void:
	var up := get_parent()  # (the last node of the root hears an input first: ahead of the screen, so a shoulder button switches tabs before it steps units)
	if up.get_child(up.get_child_count() - 1) != self:
		up.move_child(self, -1)
	var sc := get_tree().current_scene
	if sc != _scene:
		_scene = sc
		_wait = OPEN_WAIT
	elif _wait > 0:
		_wait -= 1
		if _wait == 0 and (_scheme == InputScheme.CONSOLE or _keys) and get_viewport().gui_get_focus_owner() == null:
			land()


# The current screen's first control takes the focus, unless the screen lands its own (a PadWatch) or something holds it. Whether one did.
func land() -> bool:
	var sc := get_tree().current_scene
	if sc == null or sc.find_child("PadWatch", true, false) != null:
		return false
	return Pad.focus_into(sc)
