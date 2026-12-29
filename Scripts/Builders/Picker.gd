class_name Picker
extends CanvasLayer

# The forge kit's list: a popup of entries (Catalogue.Entry) with a filter box, for every place a builder picks from many (a
# resource field, a list's Add, a tag list, a map's keys). Type to filter (a word matches a name, an id or a tag; every word must),
# '/' or Ctrl+F finds the box, Enter takes the top row, arrows and the d-pad move, Enter or A picks, Esc or B closes and the focus
# goes back to where it was. A row is an icon, its name and a chip a tag (Tags.color()); the ones picked lately come first. Each row
# is a Button, so the hover, focus and press sounds are UiFeel's: this file plays nothing.
#
#   Picker.open(button, Catalogue.of(&"Skill"), func(e: Catalogue.Entry) -> void: add(e.get_value()), {scope = &"Skill"})
#
# opts: scope (what its recent picks are kept under), new (a typed word nothing matches becomes a row of its own), skip (ids left
# out), current (the key of the entry held now: a pad lands on it).

signal picked(entry: Catalogue.Entry)
signal closed

const LAYER := 90
const RECENT_MAX := 8  # picks remembered a scope
const CHIPS := 3  # most tag chips on a row
const FILL_US := 4000  # a frame's time for dressing rows (icons, chips)
const ICON_PX := 14  # design px an icon is drawn at
const CARD_W := Vector2(170, 270)  # the card's width range (design px)
const CARD_H := Vector2(120, 240)
const TOUCH_H := 0.8  # on the mobile scheme the card may take this share of the screen's height (its rows are finger-sized: 240 design px holds two at portrait)

static var recent_path := "user://forge_recent.json"
static var _recent := {}  # scope -> [entry keys], latest first
static var _loaded := false

var entries: Array[Catalogue.Entry] = []
var anchor: Control
var scope := ""
var allow_new := false
var current := ""
var filter := LineEdit.new()
var list := VBoxContainer.new()
var scroll := ScrollContainer.new()
var rows: Array[Row] = []
var shown: Array[Row] = []  # the visible rows, top to bottom
var _next := 0  # the first shown row not yet dressed
var _made: Row  # the row a typed word becomes
var _rule := HSeparator.new()  # between the recent picks and the rest


# One entry's row: its line in the list and what the filter reads.
class Row extends RefCounted:
	var entry: Catalogue.Entry
	var box := HBoxContainer.new()
	var button := Button.new()
	var name := ""
	var id := ""
	var words: Array[String] = []
	var rank := 0  # in the recent list (-1: not in it)
	var at := 0  # where it came in
	var filled := false
	var chips := VBoxContainer.new()


# Opens a picker over `entries` under `anchor`; `on_pick` takes the chosen Catalogue.Entry.
static func open(from: Control, of: Array, on_pick: Callable, opts := {}) -> Picker:
	var p := Picker.new()
	p.anchor = from
	p.entries.assign(of)
	p.scope = String(opts.get("scope", ""))
	p.allow_new = opts.get("new", false)
	p.current = String(opts.get("current", ""))
	var skip: Array = opts.get("skip", [])
	if not skip.is_empty():
		p.entries.assign(p.entries.filter(func(e: Catalogue.Entry) -> bool: return e.id not in skip))
	p.picked.connect(on_pick)
	from.get_tree().root.add_child(p)
	from.tree_exiting.connect(p.close)
	return p


# --- Matching and recent picks (static: the rule, apart from the popup)

# How well a name, id and tags meet the words typed: -1 if any word meets none of them, else lower is better (an exact name or id, a
# name starting with it, a word of the name, anywhere in the name, the id, a tag, part of a tag), the words summed.
static func score(name: String, id: String, tags: Array, words: PackedStringArray) -> int:
	var n := name.to_lower()
	var i := id.to_lower()
	var total := 0
	for w in words:
		var s := -1
		if n == w or i == w:
			s = 0
		elif n.begins_with(w):
			s = 1
		elif n.contains(" " + w):
			s = 2
		elif n.contains(w):
			s = 3
		elif i.contains(w):
			s = 4
		else:
			for t: Variant in tags:
				var ts := String(t).to_lower()
				if ts == w:
					s = 5
					break
				if ts.contains(w):
					s = 6
		if s < 0:
			return -1
		total += s
	return total


static func recent(of: String) -> Array:
	if not _loaded:
		_loaded = true
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(recent_path)) if FileAccess.file_exists(recent_path) else null
		if d is Dictionary:
			_recent = d
	return _recent.get(of, [])


static func remember(of: String, key: String) -> void:
	var now: Array = recent(of).duplicate()
	now.erase(key)
	now.push_front(key)
	_recent[of] = now.slice(0, RECENT_MAX)
	var f := FileAccess.open(recent_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_recent))


# Forgets what was loaded and kept: the next recent() reads `path` afresh (a test's own file).
static func reset(path: String) -> void:
	recent_path = path
	_recent = {}
	_loaded = false


# --- The popup

func _ready() -> void:
	layer = LAYER
	add_to_group(&"picker")
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ui := Control.new()
	ui.theme = Ui.theme()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ui)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.5)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			close())
	ui.add_child(back)
	var card := PanelContainer.new()
	var vp := get_viewport().get_visible_rect().size
	var tall := maxf(CARD_H.y, vp.y * TOUCH_H) if Chrome.touch(self) else CARD_H.y
	card.custom_minimum_size = Vector2(clampf(vp.x - 16, CARD_W.x, CARD_W.y), clampf(vp.y - 16, CARD_H.x, tall))
	ui.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 3)
	card.add_child(col)
	filter.placeholder_text = "search"
	filter.clear_button_enabled = true
	filter.text_changed.connect(func(_t: String) -> void: apply())
	filter.text_submitted.connect(func(_t: String) -> void: take(0))
	col.add_child(Chrome.body(filter))
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 1)
	scroll.add_child(list)
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(_rule)
	var kept := recent(scope)
	for i in entries.size():
		var r := _row(entries[i])
		r.at = i
		r.rank = kept.find(entries[i].key()) if not entries[i].pin else -1
		rows.append(r)
		list.add_child(r.box)
	if allow_new:
		_made = _row(Catalogue.word_entry(&""))
		_made.rank = -1
		_made.filled = true
		_made.box.visible = false
		list.add_child(_made.box)
	apply()
	if Pad.active:  # a pad lands on a row (the one held now); keys and mouse land in the box
		_land.call_deferred()
	else:
		filter.grab_focus()


func _land() -> void:
	var at: Row = shown[0] if not shown.is_empty() else null
	for r in shown:
		if current != "" and r.entry.key() == current:
			at = r
	if at:
		at.button.grab_focus()
		scroll.ensure_control_visible(at.button)


# A row as a bare line (its name): the icon, chips and tip come a few at a time (_process), so a long list opens at once.
func _row(e: Catalogue.Entry) -> Row:
	var r := Row.new()
	r.entry = e
	r.name = e.label.to_lower()
	r.id = e.id.to_lower()
	r.box.add_theme_constant_override(&"separation", 2)
	r.chips.add_theme_constant_override(&"separation", 1)
	r.chips.custom_minimum_size.x = 3
	r.box.add_child(r.chips)
	var b := r.button
	b.text = e.label
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.expand_icon = true
	b.add_theme_constant_override(&"icon_max_width", ICON_PX)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void: choose(r))
	Chrome.body(b)
	r.box.add_child(b)
	return r


# Gives a row its icon, its tag chips (a chip a colour, the first CHIPS) and its tip.
func _fill(r: Row) -> void:
	r.filled = true
	var e := r.entry
	var seen: Array[Color] = []
	for t: Variant in e.tags():
		if Tags.coloured(t) and Tags.color(t) not in seen and seen.size() < CHIPS:
			seen.append(Tags.color(t))
	if seen.is_empty():
		seen.append(Tags.NEUTRAL)
	for c in seen:
		var chip := ColorRect.new()
		chip.color = c
		chip.size_flags_vertical = Control.SIZE_EXPAND_FILL
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.chips.add_child(chip)
	r.button.icon = e.picture()
	var tags := ", ".join(PackedStringArray(e.tags().map(func(t: Variant) -> String: return String(t))))
	r.button.tooltip_text = e.id if tags == "" else "%s  %s" % [e.id, tags]


func _process(_delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	while _next < shown.size() and Time.get_ticks_usec() - t0 < FILL_US:
		if not shown[_next].filled:
			_fill(shown[_next])
		_next += 1
	if _next >= shown.size():
		set_process(false)


# Shows what the filter box matches, best first: with nothing typed, the pinned rows, then the recent picks (a rule under them), then the rest.
func apply() -> void:
	var words := filter.text.strip_edges().to_lower().split(" ", false)
	var scored: Array = []
	for r in rows:
		var s := 0 if words.is_empty() else score(r.name, r.id, r.entry.tags(), words)
		r.box.visible = s >= 0
		if s >= 0:
			scored.append([s, r])
	scored.sort_custom(func(a: Array, b: Array) -> bool:
		var ra: Row = a[1]
		var rb: Row = b[1]
		if words.is_empty() and ra.entry.pin != rb.entry.pin:
			return ra.entry.pin
		if a[0] != b[0]:
			return a[0] < b[0]
		var ka := ra.rank if ra.rank >= 0 else 1 << 20
		var kb := rb.rank if rb.rank >= 0 else 1 << 20
		return ka < kb if ka != kb else ra.at < rb.at)
	shown.clear()
	var at := 0
	var ruled := false
	var kept := words.is_empty() and scored.any(func(a: Array) -> bool: return a[1].rank >= 0)
	for pair: Array in scored:
		var r: Row = pair[1]
		if kept and r.rank < 0 and not r.entry.pin and not ruled and shown.any(func(x: Row) -> bool: return x.rank >= 0):
			list.move_child(_rule, at)
			at += 1
			ruled = true
		list.move_child(r.box, at)
		at += 1
		shown.append(r)
	_rule.visible = ruled
	if not ruled:
		list.move_child(_rule, 0)
	_next = 0
	set_process(true)
	if _made:  # a word nothing is called: a row of its own, last
		var w := filter.text.strip_edges()
		var known := rows.any(func(r: Row) -> bool: return r.name == w.to_lower() or r.id == w.to_lower())
		_made.box.visible = w != "" and not known
		if _made.box.visible:
			_made.entry = Catalogue.word_entry(StringName(w))
			_made.button.text = "+ " + w
			list.move_child(_made.box, -1)
			shown.append(_made)


# Takes the nth visible row (Enter in the box takes the top one).
func take(n: int) -> void:
	if n < shown.size():
		choose(shown[n])


func choose(r: Row) -> void:
	if not r.entry.pin and r.entry.key() != "":
		remember(scope, r.entry.key())
	picked.emit(r.entry)
	close()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	if is_instance_valid(anchor) and anchor.is_inside_tree() and anchor.focus_mode != Control.FOCUS_NONE:
		anchor.grab_focus()
	queue_free()


func _input(e: InputEvent) -> void:
	if is_queued_for_deletion():
		return
	if Pad.back(e):
		close()
		get_viewport().set_input_as_handled()
		return
	var held := get_viewport().gui_get_focus_owner()
	if e is InputEventKey and e.pressed and not e.echo:
		var find: bool = e.keycode == KEY_F and (e.ctrl_pressed or e.meta_pressed)
		var slash: bool = e.unicode == 47 and held != filter
		if find or slash:
			filter.grab_focus()
			filter.select_all()
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed(&"ui_down") and held == filter and not shown.is_empty():
		shown[0].button.grab_focus()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed(&"ui_up") and not shown.is_empty() and held == shown[0].button:
		filter.grab_focus()
		get_viewport().set_input_as_handled()
