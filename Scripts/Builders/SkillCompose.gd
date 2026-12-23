class_name SkillCompose
extends VBoxContainer

# The atoms a skill is composed of, as chips on the Skill tab (docs/plans/w95-skillforge.md; forges.md 1, R11): a damage type (the tags that are damage), an
# intensity (a Difficulty.MAGNITUDE word: its rank I dice, with the price it makes), a targeting pattern (the Pattern an area behaviour lays, with a live
# PatternView at the rank picked), the behaviours it does (each with its hooks as chips) and its icon. A pick edits the skill and is one ForgeLog event titled
# by its atom ("Damage type", "Intensity", "Pattern", "Behaviour"), values in words; the rest of the skill is the form's own rows below.
# Built once and kept in step by refresh() (the chips keep the focus a press gave them); a behaviour added or taken away makes its two cards again.

const DICE := {&"faint": Vector2i(1, 4), &"mild": Vector2i(1, 6), &"moderate": Vector2i(1, 10), &"strong": Vector2i(2, 6), &"intense": Vector2i(2, 8),
		&"severe": Vector2i(2, 12), &"overwhelming": Vector2i(4, 12)}  # the rank I dice each magnitude word means (skill.py INTENSITY's low..extreme, then the rungs between)
const KIND_DEFAULTS := {&"cone": {width = 60.0}, &"chain": {hops = 2}}  # what a kind needs to do anything, set when it is picked
const ICON_PX := 24

static var _areas := []  # the behaviour scripts that lay a Pattern (read once)

var builder: Builder  # whose skill (builder.item), form and rank these edit
var damage_chips := {}  # tag -> its chip
var intensity_chips := {}  # word -> its chip
var price_label: Label
var icon_button: Button
var thumb: TextureRect
var patterns: VBoxContainer
var does: VBoxContainer
var blocks: Array[Dictionary] = []  # per area behaviour: {beh, view, chips (kind -> chip), size}
var _seen := []  # the behaviours the two cards were made for (instance ids)


func _init(b: Builder) -> void:
	builder = b
	add_theme_constant_override(&"separation", 3)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name = &"Compose"
	var box := Form.section(self, "Damage")
	var flow := _flow(box)
	for t: StringName in Catalogue.tags():
		if Glossary.kind(t) == &"damage":
			damage_chips[t] = _chip(flow, String(t), Tags.color(t), func() -> void: toggle_damage(t))
	box = Form.section(self, "Intensity")
	flow = _flow(box)
	for w: StringName in DICE:
		intensity_chips[w] = _chip(flow, String(w), Ui.GOLD, func() -> void: set_intensity(w))
	price_label = Form.label("", &"Muted")
	box.add_child(price_label)
	patterns = _card("Pattern")
	does = _card("Does")
	refresh()


func skill() -> Skill:
	return builder.item


func rank() -> int:
	return int(builder.get("rank"))


# --- Damage type

# The damage tags the skill carries (its tags the Glossary calls damage).
func damage_tags() -> Array[StringName]:
	var out: Array[StringName] = []
	for t in skill().tags:
		if Glossary.kind(t) == &"damage":
			out.append(t)
	return out


func toggle_damage(tag: StringName) -> void:
	var s := skill()
	if tag in s.tags:
		s.tags.erase(tag)
	else:
		s.tags.append(tag)
	_pick(&"tags", "Damage type", damage_tags().map(func(t: StringName) -> String: return String(t)))


# --- Intensity

# The magnitude word its damage reads as now ("" for none).
func intensity() -> StringName:
	SkillTerms.forget(skill())
	return SkillTerms.of(skill()).intensity


# Sets its rank I damage to the dice a word means (no flat power; its stat and later ranks stay), as skill.py's --intensity does; a skill that names
# its intensity names the new one.
func set_intensity(word: StringName) -> void:
	var s := skill()
	var t: Tier
	for x in s.tiers:
		if x.rank == 1:
			t = x
	if t == null:
		t = Tier.new()
		t.rank = 1
		s.tiers.append(t)
	t.dice = DICE[word]
	t.power = 0
	_pick(&"tiers", "Intensity", [String(word), "%dd%d" % [t.dice.x, t.dice.y]])
	if s.intensity != &"":
		s.intensity = word
		builder.form.note(&"intensity")


# What it costs at the rank picked: its price from the cost calculator when it has a profile, else the hand price.
func price() -> String:
	var s := skill()
	if s.passive:
		return ""
	SkillTerms.forget(s)
	if s.priced():
		return "AP %d  Cost %d" % [int(Pricing.ap(s, rank())), Pricing.energy(s, rank())]
	return "AP %s  Cost %d" % [snappedf(s.ap, 0.1), s.cost]


# --- Pattern

# The behaviours of the skill that lay a Pattern.
func patterned() -> Array[Behaviour]:
	var out: Array[Behaviour] = []
	for b in skill().behaviours:
		if b and "pattern" in b:
			out.append(b)
	return out


# The behaviour scripts that take a pattern (the areas a skill can start from), read once.
static func areas() -> Array:
	if _areas.is_empty():
		for e in Catalogue.behaviours():
			if (load(e.path) as Script).get_script_property_list().any(func(p: Dictionary) -> bool: return p.name == "pattern"):
				_areas.append(e)
	return _areas


func set_pattern_kind(beh: Behaviour, kind: StringName) -> void:
	var p: Pattern = beh.get("pattern")
	if p == null:
		p = Pattern.of(kind)
		beh.set("pattern", p)
		_seen = []  # (its fields are made again)
	p.kind = String(kind)
	p.caster_in = kind != &"cone"
	for k: String in KIND_DEFAULTS.get(kind, {}):
		if not p.get(k):
			p.set(k, KIND_DEFAULTS[kind][k])
	_pick(&"behaviours", "Pattern", pattern_words(p))


# A pattern in words: its kind, its size.
static func pattern_words(p: Pattern) -> Array:
	return [p.label(), "rank reach" if p.size < 0 else "size %d" % p.size]


# --- Behaviours

# Adds a behaviour of the script at `path` (an area one starts with a burst of its rank reach).
func add_behaviour(path: String) -> Behaviour:
	var b: Behaviour = load(path).new()
	if "pattern" in b:
		b.set("pattern", Pattern.of(&"burst"))
	skill().behaviours.append(b)
	_pick(&"behaviours", "Behaviour", [Catalogue.name_of(b)])
	return b


# A Picker over the behaviours (their hooks are their tags: type one to find the ones that react, strike, lay...), `word` typed in it.
func open_behaviours(from: Control, word := "") -> Picker:
	var p := Picker.open(from, Catalogue.behaviours(), func(e: Catalogue.Entry) -> void: add_behaviour(e.path), {scope = &"Behaviour"})
	if word != "":
		p.filter.text = word
		p.filter.text_changed.emit(word)
	return p


# --- The icon

func icon_id() -> String:
	return Catalogue.id_of(skill().name)


# --- Building

func _pick(prop: StringName, title: String, values: Array) -> void:
	builder.form.atom(prop, title, values)
	refresh()


func _flow(into: Control) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override(&"h_separation", 2)
	f.add_theme_constant_override(&"v_separation", 1)
	into.add_child(f)
	return f


func _card(heading: String) -> VBoxContainer:
	var holder := VBoxContainer.new()
	holder.name = heading
	add_child(holder)
	return holder


func _chip(into: Control, text: String, tone: Color, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.add_theme_color_override(&"font_color", tone)
	b.add_theme_color_override(&"font_hover_color", tone.lightened(0.25))
	b.add_theme_color_override(&"font_pressed_color", tone.lightened(0.4))
	b.pressed.connect(f)
	into.add_child(b)
	return b


# Puts every chip, the price and the views as the skill is now; the pattern and behaviour cards again if its behaviours changed.
func refresh() -> void:
	var s := skill()
	if s == null or builder.form == null:
		return
	var on := damage_tags()
	for t: StringName in damage_chips:
		damage_chips[t].set_pressed_no_signal(t in on)
	var word := intensity()
	for w: StringName in intensity_chips:
		intensity_chips[w].set_pressed_no_signal(w == word)
	price_label.text = price()
	price_label.visible = price_label.text != ""
	var ids := s.behaviours.map(func(b: Behaviour) -> int: return b.get_instance_id() if b else 0)
	if ids != _seen:
		_seen = ids
		_make_behaviours()
	for blk in blocks:
		var p: Pattern = blk.beh.get("pattern")
		for k: StringName in blk.chips:
			blk.chips[k].set_pressed_no_signal(p != null and StringName(p.kind) == k)
		blk.view.rank = rank()
		blk.view.pattern = p if p else Pattern.of(&"burst")  # (set again: its size or falloff changed)


func _make_behaviours() -> void:
	for c in patterns.get_children() + does.get_children():
		c.queue_free()
	blocks.clear()
	var s := skill()
	var made := patterned()
	var box := Form.section(patterns, "Pattern")
	if made.is_empty():
		var row := _flow(box)  # an area to start from: one press makes its behaviour with a burst
		for e: Catalogue.Entry in areas():
			var b := Button.new()
			b.text = e.label
			var path := e.path
			b.pressed.connect(func() -> void: add_behaviour(path))
			row.add_child(b)
	for beh in made:
		_pattern_block(box, beh)
	box = Form.section(does, "Does")
	var add := Button.new()
	add.text = "+ Behaviour"
	add.alignment = HORIZONTAL_ALIGNMENT_LEFT
	add.pressed.connect(func() -> void: open_behaviours(add))
	for beh in s.behaviours:
		if beh == null:
			continue
		var line := HFlowContainer.new()
		line.add_theme_constant_override(&"h_separation", 2)
		line.add_child(Form.label(Catalogue.name_of(beh), &"Muted"))
		for hook in beh.hooks():
			if hook not in ContentCheck.DOES:
				continue  # (the chips are what it does; its describing and tidying helpers stay out)
			var chip := Button.new()
			chip.text = hook
			chip.flat = true
			chip.pressed.connect(func() -> void: open_behaviours(add, hook))
			line.add_child(chip)
		box.add_child(line)
	box.add_child(add)
	var icon_row := HBoxContainer.new()
	icon_row.add_theme_constant_override(&"separation", 3)
	thumb = TextureRect.new()
	thumb.custom_minimum_size = Vector2(ICON_PX, ICON_PX)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_row.add_child(thumb)
	icon_button = Form.button("Icon", func() -> void: builder.call(&"_jump", &"icon", &"icon"))
	icon_row.add_child(icon_button)
	icon_row.add_child(builder.form.mark_for(&"icon"))
	box.add_child(icon_row)
	var img := IconBuilder.read(&"skill", icon_id()) if icon_id() != "" else null
	thumb.texture = ImageTexture.create_from_image(img) if img else null


func _pattern_block(box: VBoxContainer, beh: Behaviour) -> void:
	box.add_child(Form.label(Catalogue.name_of(beh), &"Muted"))
	var p: Pattern = beh.get("pattern")
	var flow := _flow(box)
	var chips := {}
	for k: StringName in Pattern.KINDS:
		chips[k] = _chip(flow, Pattern.KINDS[k], Ui.MOVE, func() -> void: set_pattern_kind(beh, k))
	if p:
		var f := Form.new(p, {nested = true, skip = [&"kind"]})
		f.edited.connect(func(_prop: StringName) -> void: _pick(&"behaviours", "Pattern", pattern_words(p)))
		box.add_child(f)
	var v := PatternView.new()
	box.add_child(v)
	blocks.append({beh = beh, view = v, chips = chips})
