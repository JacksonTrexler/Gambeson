class_name LookBuilder
extends UnitBuilder

# Soulforge's Look tab, over LookSeam (R62-R65: PR 8 owns figures and the Tavern's dresser, never a second appearance editor here): the unit's
# sprite and figure (its own fields), its body type by name (the doll's, when it has one of its own: an expanded option, any body for a species), the
# species' default body, whether facial hair is allowed (data only: the species' rule, the `beard` tag), and the sprite as it shows now. A dresser
# lands here as a mount (LookSeam.mounts). Every pick is a SoulOps verb (soulforge-2 2.1): one event in the unit's history ("Species": "Dwarf"),
# the line a recipe says ("species dwarf"), gated as an agent's words are.

const LAYOUT_LOOK := ["# Sprite", &"look", &"doll", "# Impression", &"vibe", &"aura"]


static func _static_init() -> void:
	LookSeam.mounts.append(SoulDresser.mount)  # the dresser (soulforge-2 2.3: FolkDresser once the Duet's A1 lands, the same make())

func lead() -> UnitBuilder:
	var first: Variant = shell.pages[0] if shell and not shell.pages.is_empty() else null
	return first if first is UnitBuilder and first != self else self


func form_options() -> Dictionary:
	return {only = LAYOUT_LOOK, open = ["Sprite", "Impression"]}


func expanded() -> Array[StringName]:
	return []


# The unit's figure, every pick a verb (SoulOps: the words a recipe or an agent says, the same gates, one event each): Species, Body, Figure (the kind:
# pose sheet, prefab or UV doll, folk), Style (a folk figure's way of moving, "From class" first) and Facial hair; then, on a folk figure, its Build,
# Colours and Presets. A chip a verb refuses now is greyed with a lock beside it. A dresser lands below as a mount (LookSeam.mounts).
func extend_form(f: Form) -> void:
	var u: Unit = item
	var o := ops()
	var box := Form.section(f, "Figure", true)
	f.move_child(box.get_parent().get_parent(), 0)  # (the figure's picks first, then the sprite file)
	var race := LookSeam.race_of(u)
	_verb_chips(box, "Species", o, &"species", func(w: String) -> bool: return race != null and LookSeam.species_id(race) == StringName(w) or (u.doll is UvDoll and u.doll.species == StringName(w) and race == null))
	if LookSeam.settable(u):
		_verb_chips(box, "Body", o, &"body", func(w: String) -> bool: return LookSeam.body_of(u) == StringName(w))
	else:
		box.add_child(Form.label(String(LookSeam.body_of(u)).capitalize(), &"Muted"))
	var kind := &"folk" if o.folk() else LookSeam.style_of(u)
	_verb_chips(box, "Figure", o, &"figure", func(w: String) -> bool: return StringName(w) == kind)
	var d := o.folk()
	if d:
		_verb_chips(box, "Style", o, &"style", func(w: String) -> bool: return d.style == (&"" if w == "class" else StringName(w)))
	_verb_chips(box, "Facial hair", o, &"beard", func(w: String) -> bool: return (w == "none") == not LookSeam.bearded(u) and (w == "none" or d == null or str(d.beard_spec.get("length", "")) == w))
	if d:
		_build_rows(Form.section(f, "Build", false), d)
		var colours := Form.section(f, "Colours", false)
		for m in o.words_for(&"tint", 0):
			var cur := str(d.dye.get(m, "own")) if m not in SoulOps.GARMENTS else str(d.garb.get(m, {}).get("color", "own"))
			_chips(colours, m.capitalize(), _entries(o, &"tint", [m], func(w: String) -> bool: return w == cur))
			var any := SoulDresser.wheel("", cur, func(v: String) -> void: say_verb(&"tint", [m, v]))  # any colour: `tint <m> #rrggbb`
			colours.get_child(-1).get_child(1).add_child(any)
		_verb_chips(Form.section(f, "Presets", false), "Preset", o, &"figure", func(w: String) -> bool: return d.figure == SoulOps._presets().get(w, ""), ["folk"])
	var dress := Form.section(f, "Dress", true)  # the mounts' card (the dresser); gone when none puts anything in it
	for m: Callable in LookSeam.mounts:
		m.call(dress, u, self)
	if dress.get_child_count() == 0:
		var card := dress.get_parent().get_parent()
		card.get_parent().remove_child(card)
		card.queue_free()


# A verb's chips: one per word its next argument may be (after `said`), on when `on` says so, greyed when the verb would refuse it.
func _verb_chips(into: Control, title: String, o: SoulOps, verb: StringName, on: Callable, said: Array = []) -> void:
	_chips(into, title, _entries(o, verb, said, on))


func _entries(o: SoulOps, verb: StringName, said: Array, on: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for w in o.words_for(verb, said.size(), said):
		var words: Array = said + [w]
		out.append({label = o.shown(verb, w), on = on.call(w), ok = o.can(verb, words) == &"", pick = func() -> void: say_verb(verb, words)})
	return out


# A spin box per build key (FolkBuildUi.KEYS: its range and step), each saying `build <key> <n>`.
func _build_rows(into: Control, d: UvDoll) -> void:
	for k: Array in FolkBuildUi.KEYS:
		var row := HBoxContainer.new()
		var word := SoulOps._key_word(k)
		row.name = word
		var l := Form.label(str(k[1]), &"Muted")
		l.custom_minimum_size.x = 58
		l.clip_text = true
		row.add_child(l)
		var sp := SpinBox.new()
		sp.min_value = float(k[2])
		sp.max_value = float(k[3])
		sp.step = float(k[4])
		sp.value = float(d.build.get(str(k[0]), 1.0 if float(k[4]) < 1.0 else 0.0))
		sp.value_changed.connect(func(v: float) -> void: say_verb(&"build", [word, str(v)]))
		row.add_child(sp)
		into.add_child(row)


# Says a verb from a control: the unit's history takes its one event, and the forms are made again (their chips).
func say_verb(verb: StringName, words: Array) -> Dictionary:
	var r := verb_done(ops().run(verb, words))
	_make_form.call_deferred()
	return r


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


func draw_preview(box: VBoxContainer) -> void:
	var u: Unit = item
	UnitStage.mount(box, u)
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
