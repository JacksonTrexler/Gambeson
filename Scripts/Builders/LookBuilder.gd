class_name LookBuilder
extends UnitBuilder

# Soulforge's Look tab, over LookSeam (R62-R65: PR 8 owns figures and the Tavern's dresser, never a second appearance editor here): the unit's
# sprite and figure (its own fields), its body type by name (the doll's, when it has one of its own: an expanded option, any body for a species), the
# species' default body, whether facial hair is allowed (data only: the species' rule, the `beard` tag), and the sprite as it shows now. A dresser
# lands here as a mount (LookSeam.mounts). Picks are events in the unit's history, titled by their atom ("Body": "Stout").

const LAYOUT_LOOK := ["# Sprite", &"look", &"doll", "# Impression", &"vibe", &"aura"]

var _body: Form


func lead() -> UnitBuilder:
	var first: Variant = shell.pages[0] if shell and not shell.pages.is_empty() else null
	return first if first is UnitBuilder and first != self else self


func form_options() -> Dictionary:
	return {only = LAYOUT_LOOK, open = ["Sprite", "Impression"]}


func expanded() -> Array[StringName]:
	return []


# The unit's figure: its species (a Race), its body type, its animation style and its facial hair. A pick is one event titled by its atom ("Species": "Dwarf",
# "Animation": "UV doll", "Facial hair": "Beard"); one the seam can't honour is greyed with a lock beside it. A species also puts its default body on a doll the
# unit owns ("Body": "Stout"). The body itself is behind the key (any body for a species), as an expanded option.
func extend_form(f: Form) -> void:
	var u: Unit = item
	var box := Form.section(f, "Figure", true)
	f.move_child(box.get_parent().get_parent(), 0)  # (the figure's picks first, then the sprite file)
	var race := LookSeam.race_of(u)
	var species: Array[Dictionary] = []
	for e in Catalogue.of(&"Race"):
		var r: Race = load(e.path)
		species.append({label = r.name, on = r == race, ok = true, pick = func() -> void: _species(r)})
	_chips(box, "Species", species)
	_body = null
	if LookSeam.settable(u):
		_body = Form.new(u.doll, {only = [&"body"], nested = true, at = "doll/", shown = _shown,
				enums = {body = LookSeam.bodies()}, expanded = [&"body"], unlocked = Expanded.open(forge_id())})
		_body.log = history
		_body.snapshot()
		_body.edited.connect(func(prop: StringName) -> void:
			_changed(prop))
		box.add_child(_body)
	else:
		box.add_child(Form.label(String(LookSeam.body_of(u)).capitalize(), &"Muted"))
	var stem := LookSeam.stem_of(lead()._from)
	var styles: Array[Dictionary] = []
	for k: StringName in LookSeam.STYLES:
		styles.append({label = LookSeam.STYLES[k], on = k == LookSeam.style_of(u), ok = LookSeam.figure_for(u, k, stem) != null, pick = func() -> void: _style(k, stem)})
	_chips(box, "Animation", styles)
	_chips(box, "Facial hair", [
		{label = "None", on = not LookSeam.bearded(u), ok = true, pick = func() -> void: _facial(false)},
		{label = "Beard", on = LookSeam.bearded(u), ok = LookSeam.beard_allowed(u), pick = func() -> void: _facial(true)}])
	for m: Callable in LookSeam.mounts:
		m.call(box, u, self)


# A row of choices under a title: each a toggle (`on` the current one); one with `ok` false is greyed with a lock beside it.
func _chips(into: Control, title: String, entries: Array[Dictionary]) -> void:
	var row := HBoxContainer.new()
	row.name = title
	row.add_theme_constant_override(&"separation", 3)
	var l := Form.label(title, &"Muted")
	l.custom_minimum_size.x = 58
	l.clip_text = true
	row.add_child(l)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override(&"h_separation", 2)
	flow.add_theme_constant_override(&"v_separation", 1)
	row.add_child(flow)
	for e in entries:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override(&"separation", 1)
		var b := Button.new()
		b.name = String(e.label)
		b.text = e.label
		b.toggle_mode = true
		b.button_pressed = e.on
		cell.add_child(b)
		if e.ok:
			b.pressed.connect(e.pick)
		else:
			Form.freeze(b)
			var lock := Form.Lock.new()
			lock.name = &"Lock"
			cell.add_child(lock)
		flow.add_child(cell)
	into.add_child(row)


# A pick of a property of the unit as one event titled by its atom; the other tabs' fields for it say so, and this form is made again (its chips).
func _pick(prop: StringName, title: String, words: Array) -> void:
	form.atom(prop, title, words)
	for t in _others():
		if t.form and t.form.fields.has(prop):
			t.form.fields[prop].refresh()
	_make_form.call_deferred()


func _species(r: Race) -> void:
	var u: Unit = item
	if u.race == r:
		return _make_form.call_deferred()
	u.race = r
	_pick(&"race", "Species", [r.name])
	if _body and u.doll.body != LookSeam.default_body(r):  # (the species' default body, an event of its own)
		_body.fields[&"body"].write(LookSeam.default_body(r))


# An animation style: the figure of that kind for this art (a copy the unit owns, on its body), or none for a pose sheet.
func _style(k: StringName, stem: String) -> void:
	var u: Unit = item
	if k == LookSeam.style_of(u):
		return _make_form.call_deferred()
	var fig: Variant = LookSeam.figure_for(u, k, stem)
	if fig == null:
		return
	var body := LookSeam.body_of(u)
	u.doll = null if k == &"pose" else ForgeLog.deep(fig)
	if u.doll and "body" in u.doll:
		u.doll.body = body
	_pick(&"doll", "Animation", [LookSeam.STYLES[k]])


# Facial hair: wearing one is the `beard` tag (what the Fibrous Tonic puts on too), asked of the seam first.
func _facial(on: bool) -> void:
	var u: Unit = item
	if on == LookSeam.bearded(u) or (on and not LookSeam.beard_allowed(u)):
		return _make_form.call_deferred()
	if on:
		u.tags.append(&"beard")
	else:
		u.tags.erase(&"beard")
	_pick(&"tags", "Facial hair", ["Beard" if on else "None"])


func draw_preview(box: VBoxContainer) -> void:
	var u: Unit = item
	var pic := TextureRect.new()
	pic.name = &"Sprite"
	pic.texture = sprite_of(u)
	pic.custom_minimum_size = Vector2(64, 64)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_child(pic)
	box.add_child(Form.label(u.nick if u.nick != "" else "Unnamed", &"Title"))
	var race := LookSeam.race_of(u)
	box.add_child(Form.label("%s, %s" % [race.name if race else "No species", String(LookSeam.body_of(u)).capitalize()], &"Muted"))
	if LookSeam.bearded(u):
		box.add_child(Form.label("Bearded", &"Muted"))


# The sprite as it shows now: the doll's first frame when it has a figure, else its look, its class's look.
static func sprite_of(u: Unit) -> Texture2D:
	if u.doll:
		var frames := DollLook.frames(u)
		for a in frames.get_animation_names():
			if frames.get_frame_count(a) > 0:
				return frames.get_frame_texture(a, 0)
	return u.look if u.look else (u.role.look if u.role else null)
