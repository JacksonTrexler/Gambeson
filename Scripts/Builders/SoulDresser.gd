class_name SoulDresser
extends VBoxContainer

# `SoulDresser ??`: the one dresser (docs/plans/soulforge-2.md 2.3, docs/plans/ws2-dress.md), to the Duet's ask A1 signature so the Tavern can take
# it as FolkDresser: slots, then the slot's grid (each choice drawn on the figure), then a worn garment's choices and colours. It never changes the
# doll: every pick is a verb said through `apply` (wear, hair, garb, hold with SoulOps' words); its words, what is on and what is greyed come from
# SoulOps on a scratch copy of the doll. Beard and tint aren't here: the Look tab has them (Facial hair, Colours), and one control a choice.
#
#   box.add_child(SoulDresser.make(func() -> UvDoll: return u.doll, func(verb, words) -> bool: return b.say_verb(verb, words).ok))

signal slot_shown(slot: String)

const THUMB := 32  # a grid cell's picture: the figure's cell
const HEAD_SLOTS := ["head", "hair", "helmet", "hat"]  # their cells show the head up close
const HEAD_CROP := Rect2i(8, 5, 16, 16)  # the head in the figure's cell
const HANDS := {"main": "Main hand", "off": "Off hand"}  # hold's hands as slot chips (with FolkItems)
const THUMBS_KEPT := 256  # thumbnails kept by the look they show (a pick redraws the grid: most of its looks were drawn before)

static var _thumbs := {}  # the look a thumbnail shows (its doll's to_dict, and the crop) -> its texture

var doll_of: Callable  # () -> UvDoll: the doll as it is now
var apply: Callable  # (verb: StringName, words: Array) -> bool: makes every change
var slot := ""  # the slot whose grid shows
var slots: HFlowContainer
var grid: HFlowContainer
var picks: VBoxContainer  # a worn garment's choices and colours
var _scratch := Unit.new()  # holds a copy of the doll for SoulOps' words and the thumbnails: never the unit edited
var _ops := SoulOps.new(_scratch)


# A dresser over the doll doll_of gives, changing it only through apply.
static func make(doll_of: Callable, apply: Callable) -> SoulDresser:
	var d := SoulDresser.new()
	d.name = &"Dresser"
	d.doll_of = doll_of
	d.apply = apply
	d.add_theme_constant_override(&"separation", 3)
	d.slots = HFlowContainer.new()
	d.slots.name = &"Slots"
	d.slots.add_theme_constant_override(&"h_separation", 2)
	d.slots.add_theme_constant_override(&"v_separation", 1)
	d.add_child(d.slots)
	d.grid = HFlowContainer.new()
	d.grid.name = &"Grid"
	d.grid.add_theme_constant_override(&"h_separation", 2)
	d.grid.add_theme_constant_override(&"v_separation", 2)
	d.add_child(d.grid)
	d.picks = VBoxContainer.new()
	d.picks.name = &"Picks"
	d.add_child(d.picks)
	return d


func _ready() -> void:
	sync(doll_of.call())


# The Look tab's mount (LookSeam.mounts): a dresser for the unit's own UV doll, its picks the builder's verbs; the slot shown stays across redraws.
static func mount(box: Control, u: Unit, b: UnitBuilder) -> void:
	if not u.doll is UvDoll:
		return
	var d := make(func() -> UvDoll: return u.doll, func(verb: StringName, words: Array) -> bool: return b.say_verb(verb, words).ok)
	d.slot = str(b.get_meta(&"dress_slot", ""))
	box.add_child(d)
	d.slot_shown.connect(func(s: String) -> void: b.set_meta(&"dress_slot", s))


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_scratch):
		_scratch.free()


# Drawn afresh for doll: its slots, and the slot shown's grid.
func sync(doll: UvDoll) -> void:
	_scratch.doll = doll
	_clear(slots)
	var all := slot_list()
	for s: String in all:
		var b := Button.new()
		b.name = s
		b.text = HANDS.get(s, s.capitalize())
		b.toggle_mode = true
		b.pressed.connect(show_slot.bind(s))
		slots.add_child(b)
	show_slot(slot if slot in all else (all[0] if not all.is_empty() else ""))


# The slots to pick from: the pieces' (weapon and off hand become the two hands when FolkItems is there), hair, then hat and robe.
func slot_list() -> PackedStringArray:
	var out := PackedStringArray()
	var hands := not _ops.words_for(&"hold", 0).is_empty()
	for s in _ops.words_for(&"wear", 0):
		if hands and s in ["weapon", "offhand"]:
			continue
		out.append(s)
	if not _ops.words_for(&"hair", 0).is_empty() and _ops.folk() and "hair" not in out:
		out.append("hair")
	for g in _ops.words_for(&"garb", 0):
		out.append(g)
	if hands:
		out.append_array(PackedStringArray(HANDS.keys()))
	return out


# The slot's grid: a cell per word its verb may take there, on when saying it would change nothing, greyed when the verb refuses it.
func show_slot(s: String) -> void:
	slot = s
	for c: Node in slots.get_children():
		(c as Button).set_pressed_no_signal(String(c.name) == s)
	_clear(grid)
	_clear(picks)
	for e: Array in entries(s):
		_cell(e[0], e[1], e[2])
	if s in SoulOps.GARB_KINDS:
		_garb_picks(s)
	slot_shown.emit(s)


# [label, verb, words] for each choice in slot s.
func entries(s: String) -> Array:
	var out := []
	if s in HANDS:
		for w in _ops.words_for(&"hold", 1, [s]):
			out.append([_label(&"hold", w), &"hold", [s, w]])
		return out
	if s in SoulOps.GARB_KINDS:
		for w in _ops.words_for(&"garb", 1, [s]):
			out.append(["None" if w == "none" else "Own" if w == "own" else w.replace("-", " ").capitalize(), &"garb", [s, w]])
		return out
	for w in _ops.words_for(&"wear", 1, [s]):
		out.append([_label(&"wear", w, s), &"wear", [s, w]])
	if s == "hair" and _ops.folk():  # hair made for this face (FolkHair), after the hair pieces
		for w in _ops.words_for(&"hair", 0):
			if w != "none" or not _ops.words_for(&"wear", 0).has("hair"):
				out.append([w.capitalize(), &"hair", [w]])
	return out


func _label(verb: StringName, w: String, s := "") -> String:
	if w == "none":
		return "None"
	var fi: Variant = SoulOps.folk_items()
	var parts: Array = fi.options(UvFolk.RIG) if verb == &"hold" and fi else UvCatalog.options((_scratch.doll as UvDoll).rig_name(), s)
	var p := SoulOps._part_of(parts, w, fi if verb == &"hold" else null)
	return p.shown() if p and p.title != "" else w.replace("-", " ").capitalize()


func _cell(label: String, verb: StringName, words: Array) -> void:
	var plan := _ops._plan(verb, words)
	var b := Button.new()
	b.name = label
	b.text = label
	b.toggle_mode = true
	b.set_meta(&"say", " ".join(PackedStringArray([String(verb)] + words)))  # the line it says (a test, an agent reading the grid)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.expand_icon = false
	b.theme_type_variation = &"SmallButton"
	b.custom_minimum_size = Vector2(THUMB + 8, 0)
	var on: bool = plan.why == &""
	for w: Array in plan.get("writes", []):
		on = on and ForgeLog.same(ForgeLog.read(_scratch, w[0]), w[1])
	if verb == &"garb" and words[1] not in ["none", "own"]:  # a sample worn with its choices changed is still that sample
		on = String(SoulOps._worn(_scratch.doll, _ops._garb_kind(_scratch.doll, words[0], words[1])).get("id", "")) == words[1]
	b.button_pressed = on
	if plan.why != &"":
		b.disabled = true
	else:
		b.icon = _thumb(plan)
		b.pressed.connect(func() -> void: apply.call(verb, words))
	grid.add_child(b)


# The figure with a plan's writes on a copy of the doll: the cell (or the head, for a head slot) as a picture.
func _thumb(plan: Dictionary) -> Texture2D:
	var d := (_scratch.doll as UvDoll).copy()
	for w: Array in plan.get("writes", []):
		if String(w[0]).begins_with("doll/"):
			d.set(String(w[0]).trim_prefix("doll/"), w[1])
	var head := slot in HEAD_SLOTS
	var key := JSON.stringify([d.to_dict(), head])
	if _thumbs.has(key):
		return _thumbs[key]
	var img := d.still()
	if img == null or img.is_empty():
		return null
	var cell := img.get_region(Rect2i(UvDoll.PAD, 0, THUMB, THUMB))
	if head:
		cell = cell.get_region(HEAD_CROP)
		cell.resize(THUMB, THUMB, Image.INTERPOLATE_NEAREST)
	if _thumbs.size() >= THUMBS_KEPT:
		_thumbs.erase(_thumbs.keys()[0])
	_thumbs[key] = ImageTexture.create_from_image(cell)
	return _thumbs[key]


# A worn garment's choices (a pick each) and colours (a wheel and hex each), each said as `garb <slot> <sample> <key> <value>`.
func _garb_picks(s: String) -> void:
	var d: UvDoll = _scratch.doll
	for kind: String in SoulOps.GARB_KINDS[s]:
		var worn := SoulOps._worn(d, kind)
		if worn.is_empty():
			continue
		var sample := String(worn.get("id", ""))
		if sample == "" or not _ops._samples(kind).has(sample):
			sample = "own"
		var row := HFlowContainer.new()
		row.name = "Garb_" + kind
		row.add_theme_constant_override(&"h_separation", 2)
		picks.add_child(row)
		var base: Dictionary = FolkGarb.HAT if kind == "hat" else FolkGarb.ROBE if kind == "robe" else FolkGarb.CIRCLET
		var keys := _ops.words_for(&"garb", 2, [s, sample])
		for key in keys:
			var now := String(worn.get(key, base.get(key, "")))
			if key in Tavern.GARB_COLOURS.get(kind, []):
				picks.add_child(wheel(key.replace("_color", "").replace("_", " ").capitalize(), now,
						func(v: String) -> void: apply.call(&"garb", [s, sample, key, v])))
				continue
			var ob := OptionButton.new()
			ob.name = key
			ob.theme_type_variation = &"SmallButton"
			for v in _ops.words_for(&"garb", 3, [s, sample, key]):
				ob.add_item("%s: %s" % [key.replace("_", " ").capitalize(), v])
				ob.set_item_metadata(ob.item_count - 1, v)
				if v == now:
					ob.select(ob.item_count - 1)
			ob.item_selected.connect(func(i: int) -> void: apply.call(&"garb", [s, sample, key, str(ob.get_item_metadata(i))]))
			row.add_child(ob)


# A colour row: its title, a wheel and a hex box; `on` takes "#rrggbb" once the wheel closes or a hex is entered (the Look tab's tint uses it too).
static func wheel(title: String, now: String, on: Callable) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = title if title != "" else "Any"
	line.add_theme_constant_override(&"separation", 3)
	if title != "":
		var l := Form.label(title, &"Muted")
		l.custom_minimum_size.x = 58
		l.clip_text = true
		line.add_child(l)
	var w := ColorPickerButton.new()
	w.name = &"Wheel"
	w.custom_minimum_size = Vector2(18, 10)
	w.edit_alpha = false
	w.color = Color(now) if now.begins_with("#") and Color.html_is_valid(now) else Color.GRAY
	var picker := w.get_picker()
	for kv: Array in [["picker_shape", ColorPicker.SHAPE_HSV_WHEEL], ["presets_visible", false], ["can_add_swatches", false],
			["sampler_visible", false], ["color_modes_visible", false], ["sliders_visible", false], ["hex_visible", true], ["edit_alpha", false]]:
		picker.set(kv[0], kv[1])
	w.popup_closed.connect(func() -> void: on.call("#" + w.color.to_html(false)))
	line.add_child(w)
	var hex := LineEdit.new()
	hex.name = &"Hex"
	hex.max_length = 7
	hex.custom_minimum_size = Vector2(46, 0)
	hex.theme_type_variation = &"Small"
	hex.placeholder_text = "#"
	hex.text = now if now.begins_with("#") else ""
	hex.text_submitted.connect(func(t: String) -> void:
		var code := t.strip_edges().trim_prefix("#").to_lower()
		if code.length() == 6 and Color.html_is_valid(code):
			on.call("#" + code)
		else:
			hex.modulate = Color(1, 0.5, 0.5))  # (a mark, not a sentence: R18)
	line.add_child(hex)
	return line


static func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
