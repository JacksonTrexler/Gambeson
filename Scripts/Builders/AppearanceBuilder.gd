class_name AppearanceBuilder
extends ItemBuilder

# The Appearance tab of Allforge (docs/plans/w96-allforge.md; R8 "armor appearance"; R62-R65): what an item shows on a unit that wears a doll, edited from the
# appearance data that is there and nothing more: `Item.parts` (a SpritePart a slot, from Parts/<slot>/, or the component parts of Assets/parts-sample/), an
# ArmorSet (Parts/sets/: its parts fill their slots at once) and ramps (Assets/parts/ramps.json: a ramp a material). It edits the item the Item tab holds, in the
# same history; each pick is one event titled by its atom ("Armor", "Legs", "Armor set", "Metal"). The preview is the existing doll (PrefabDoll for component
# parts, else a Paperdoll) wearing the item (DollLook, the game's own dressing), animated, on the body type picked.
# A ramp is applied to the part's pixels now (PartOps.recolor, the same pass the doll runs) and the part that comes of it is the item's, with its source and its ramps in its sidecar:
# picking another ramp, or none, bakes again from the source, so nothing is lost. No new rendering code: PR 8 (modular-units) owns figures, rigs and the Tavern's dresser (R64).
# `mounts` is its seam, as LookSeam.mounts is Soulforge's: the UV pieces of PR 8 land as one AppearanceBuilder.mounts.append(...), not a rewrite of this tab.

const ORDER: Array[StringName] = [&"armor", &"torso", &"legs", &"leg_l", &"leg_r", &"arm_l", &"arm_r", &"boots", &"gloves", &"helmet", &"back", &"accessory", &"weapon", &"offhand"]  # the slots an item dresses, top to bottom as the tab lists them
const SKIP_DIRS: Array[String] = ["sets", "head", "body", "tail"]  # a doll's own: a face, a body, a tail
const SAMPLES := "res://Assets/parts-sample"
const SETS := "res://Parts/sets"
const PREVIEW_SCALE := 3

# Callables (box: Control, item: Item, builder: AppearanceBuilder) that each add a panel to the tab's body: the one place PR 8's pieces mount.
static var mounts: Array[Callable] = []
static var _parts: Array[SpritePart] = []  # the catalogue, read once

var _holder: VBoxContainer
var _sig := ""
var _sets_button: Button
var _slot_buttons := {}  # slot -> its button
var _ramp_chips := {}  # "material:ramp" -> its chip


func lead() -> ItemBuilder:
	var first: Variant = shell.pages[0] if shell and not shell.pages.is_empty() else null
	return first if first is ItemBuilder and first != self else self


func form_options() -> Dictionary:
	return {only = []}  # (the item's fields are the Item tab's)


# --- The parts there are

# Every part an item can show: Parts/<slot>/*.tres and the component parts of Assets/parts-sample, a doll's own (face, body, tail) left out; read once.
static func catalogue() -> Array[SpritePart]:
	if _parts.is_empty():
		var dirs: Array[String] = [SAMPLES]
		for d in DirAccess.get_directories_at("res://Parts"):
			if d not in SKIP_DIRS:
				dirs.append("res://Parts/" + d)
		for d in dirs:
			var files := Array(DirAccess.get_files_at(d)).map(func(f: String) -> String: return f.trim_suffix(".remap"))
			files.sort()
			for f: String in files:
				var p: Variant = load(d + "/" + f) if f.ends_with(".tres") else null
				if p is SpritePart and p.slot in ORDER and p.texture != null:
					_parts.append(p)
	return _parts


# The parts of one slot, as picker entries (named by the part's shown name).
static func part_entries(slot: StringName) -> Array[Catalogue.Entry]:
	var out: Array[Catalogue.Entry] = []
	for p in catalogue():
		if p.slot == slot:
			var part := p
			out.append(Catalogue.Entry.new(p.shown(), p.resource_path, func() -> SpritePart: return part))
	return out


# The slots that have parts to pick, in the tab's order.
static func slots() -> Array[StringName]:
	var have := {}
	for p in catalogue():
		have[p.slot] = true
	return ORDER.filter(func(s: StringName) -> bool: return have.has(s))


# The part a baked one came from: the file in its sidecar, else itself.
static func original(p: SpritePart) -> SpritePart:
	var from := str(p.sidecar.get("from", ""))
	if from != "" and ResourceLoader.exists(from):
		return load(from)
	return p


# The ramps an item's parts wear: material -> ramp name.
static func ramps_of(parts: Array) -> Dictionary:
	var out := {}
	for p: SpritePart in parts:
		if p:
			out.merge(p.sidecar.get("ramps", {}), true)
	return out


# The materials its parts have tones in (what a ramp can be picked for).
static func materials_of(parts: Array) -> Array[String]:
	var out: Array[String] = []
	for p: SpritePart in parts:
		if p == null:
			continue
		var tones := original(p).materials()
		for m: String in tones:
			if m not in out and (tones[m] as Array).any(func(c: Variant) -> bool: return c != null) and not PartData.ramp_names(m).is_empty():
				out.append(m)
	return out


# `part` wearing `ramps` (material -> ramp name): its pixels run through PartOps.recolor, as the doll does, kept as a part of its own whose sidecar names its source and
# its ramps, and whose baked materials the wearer's doll no longer recolors. Nothing to apply (no ramp meets a material it has): the part itself.
static func recolored(part: SpritePart, ramps: Dictionary) -> SpritePart:
	var src := original(part)
	var tones := src.materials()
	var chosen := {}
	var named := {}
	for m: String in ramps:
		var r := PartData.ramp(m, str(ramps[m]))
		if tones.has(m) and not r.is_empty():
			chosen[m] = r
			named[m] = str(ramps[m])
	if chosen.is_empty():
		return src
	var tol := int(src.info().get("tolerance", PartData.table("spec").get("tolerance", 1)))
	var out := SpritePart.new()
	out.slot = src.slot
	out.anchor = src.anchor
	out.behind = src.behind
	out.title = src.title
	out.ai = src.ai
	out.texture = _bake(src.image(), tones, chosen, tol)
	for pose: Variant in src.poses:
		out.poses[pose] = _bake(src.image(pose), tones, chosen, tol)
	out.sidecar = (src.info() as Dictionary).duplicate(true)
	out.sidecar["from"] = src.resource_path
	out.sidecar["ramps"] = named
	var mats: Dictionary = out.sidecar.get("materials", {})
	for m: String in named:  # (its tones are the ramp's now: the wearer's ramps leave them be)
		mats[m] = (mats[m] as Array).map(func(_t: Variant) -> Variant: return null)
	out.sidecar["materials"] = mats
	return out


static func _bake(img: Image, tones: Dictionary, chosen: Dictionary, tol: int) -> ImageTexture:
	return ImageTexture.create_from_image(PartOps.image(PartOps.recolor(PartOps.pixels(img), tones, chosen, tol), img.get_size()))


# --- Picks

# The part that fills `slot` (null: none), in the item's ramps; an accessory stacks with the rest only by being the one the slot holds. One event titled by the slot.
func set_part(slot: StringName, part: SpritePart) -> void:
	var it: Item = item
	var ramps := ramps_of(it.parts)
	var kept: Array[SpritePart] = []
	for p in it.parts:
		if p and p.slot != slot:
			kept.append(p)
	if part:
		kept.append(recolored(part, ramps))
	it.parts = kept
	_pick(&"parts", _title_of(slot), [part.shown() if part else "None"])


# The set's parts fill their slots at once (a slot it lacks keeps what it has). One event titled "Armor set".
func set_armor_set(set: ArmorSet) -> void:
	var it: Item = item
	var ramps := ramps_of(it.parts)
	var fills: Dictionary = set.parts()
	var kept: Array[SpritePart] = []
	for p in it.parts:
		if p and not fills.has(p.slot):
			kept.append(p)
	for s: StringName in fills:
		kept.append(recolored(fills[s], ramps))
	it.parts = kept
	_pick(&"parts", "Armor set", [set.shown()])


# A ramp for one material over every part that has it ("" none: the parts as drawn). One event titled by the material.
func set_ramp(material: String, ramp: String) -> void:
	var it: Item = item
	var ramps := ramps_of(it.parts)
	if ramp == "":
		ramps.erase(material)
	else:
		ramps[material] = ramp
	var out: Array[SpritePart] = []
	for p in it.parts:
		if p:
			out.append(recolored(p, ramps))
	it.parts = out
	_pick(&"parts", material.capitalize(), [ramp.capitalize() if ramp != "" else "Original"])


func open_slot(slot: StringName, from: Control) -> Picker:
	var all: Array = []
	var none := Catalogue.Entry.new("None", "", func() -> Variant: return null)
	none.id = "none"
	none.pin = true
	all.append(none)
	all.append_array(part_entries(slot))
	var held := part_of(slot)
	return Picker.open(from, all, func(e: Catalogue.Entry) -> void: set_part(slot, e.get_value()), {scope = "Part " + String(slot), current = original(held).resource_path if held else ""})


func open_sets(from: Control) -> Picker:
	var all: Array = []
	for f in DirAccess.get_files_at(SETS):
		var path := "%s/%s" % [SETS, f.trim_suffix(".remap")]
		if path.ends_with(".tres"):
			var set: Variant = load(path)
			if set is ArmorSet:
				all.append(Catalogue.Entry.new(set.shown(), path, func() -> ArmorSet: return set))
	return Picker.open(from, all, func(e: Catalogue.Entry) -> void: set_armor_set(e.get_value()), {scope = &"ArmorSet"})


func part_of(slot: StringName) -> SpritePart:
	for p in (item as Item).parts:
		if p and p.slot == slot:
			return p
	return null


static func _title_of(slot: StringName) -> String:
	return String(slot).replace("_", " ").capitalize()


# --- The tab

func extend_form(f: Form) -> void:
	_holder = VBoxContainer.new()
	_holder.name = &"Compose"
	_holder.add_theme_constant_override(&"separation", 3)
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_child(_holder)
	_sig = ""
	refresh()
	for m: Callable in mounts:
		m.call(_holder, item, self)


# The rows as the item is now: remade when its parts changed, else only the ramp chips take their marks.
func refresh() -> void:
	if item == null or form == null or _holder == null or not is_instance_valid(_holder):
		return
	var parts: Array = (item as Item).parts
	var sig := "|".join(parts.map(func(p: SpritePart) -> String: return "%s:%s:%s" % [p.slot, str(p.sidecar.get("from", p.resource_path)), str(p.sidecar.get("ramps", ""))] if p else ""))
	if sig != _sig:
		_sig = sig
		_make_rows()
	var held := ramps_of(parts)
	for k: String in _ramp_chips:
		var m := k.get_slice(":", 0)
		_ramp_chips[k].set_pressed_no_signal(str(held.get(m, "")) == k.get_slice(":", 1))


func _make_rows() -> void:
	for c in _holder.get_children():
		_holder.remove_child(c)
		c.queue_free()
	_slot_buttons.clear()
	_ramp_chips.clear()
	var box := Form.section(_holder, "Parts")
	_sets_button = Form.button("Armor set", func() -> void: open_sets(_sets_button))
	box.add_child(_sets_button)
	for s in slots():
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 3)
		var l := Form.label(_title_of(s), &"Muted")
		l.custom_minimum_size.x = 58
		row.add_child(l)
		var held := part_of(s)
		var b := Form.button(held.shown() if held else "None", func() -> void: open_slot(s, _slot_buttons[s]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		_slot_buttons[s] = b
		row.add_child(b)
		box.add_child(row)
	var mats := materials_of((item as Item).parts)
	if not mats.is_empty():
		var rbox := Form.section(_holder, "Ramps")
		for m in mats:
			rbox.add_child(Form.label(m.capitalize(), &"Muted"))
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override(&"h_separation", 2)
			flow.add_theme_constant_override(&"v_separation", 1)
			rbox.add_child(flow)
			_ramp_chips[m + ":"] = _chip(flow, "Original", Ui.MUTED, func() -> void: set_ramp(m, ""))
			for r in PartData.ramp_names(m):
				var ramp: String = r
				var tones := PartData.ramp(m, ramp)
				_ramp_chips["%s:%s" % [m, ramp]] = _chip(flow, ramp, tones.back().lightened(0.35) if not tones.is_empty() else Ui.GOLD, func() -> void: set_ramp(m, ramp))


# --- Preview

func draw_preview(box: VBoxContainer) -> void:
	refresh()
	var it: Item = item
	box.add_child(Form.label(it.name if it.name != "" else "Unnamed", &"Title"))
	var u := wearer()
	var frames := DollLook.frames(u)
	var anim := DollLook.resolve(frames, &"waiting")
	var pic := TextureRect.new()
	pic.name = &"Doll"
	pic.custom_minimum_size = Vector2(24, 32) * PREVIEW_SCALE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if anim != &"" and frames.get_frame_count(anim) > 0:
		pic.texture = frames.get_frame_texture(anim, 0)
		var n := frames.get_frame_count(anim)
		if n > 1:
			var tick := Timer.new()
			tick.wait_time = 1.0 / maxf(frames.get_animation_speed(anim), 1.0)
			var at := [0]
			tick.timeout.connect(func() -> void:
				at[0] = (at[0] + 1) % n
				pic.texture = frames.get_frame_texture(anim, at[0]))
			pic.add_child(tick)
			tick.autostart = true
	box.add_child(pic)
	var prefab := u.doll is PrefabDoll
	u.free()
	if prefab:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override(&"h_separation", 2)
		for b in LookSeam.bodies():
			var chip := _chip(flow, String(b), Ui.MOVE, func() -> void:
				shown_on = b
				_redraw())
			chip.set_pressed_no_signal(b == shown_on)
		box.add_child(flow)
	for p in it.parts:
		if p:
			box.add_child(Form.label("%s: %s" % [_title_of(p.slot), p.shown()], &"Muted"))
	_trial_controls(box)
