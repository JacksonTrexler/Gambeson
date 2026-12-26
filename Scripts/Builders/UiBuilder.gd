class_name UiBuilder
extends Builder

# The UI builder (./gui): the game's look, edited live. On the left, the shared theme (Scenes/UI/theme.tres, what every screen draws
# with: Ui.theme()) a type at a time - its colours, spacing and font sizes - and the HUD's layout knobs (Tuning/hud.tres, HudTuning).
# Both are the very resources the game has loaded, so every screen in this run follows each edit. On the right, a screen at one of
# the sizes the game must hold up at (ScreenFit.TARGETS), drawn at that size's design pixels: the components gallery (labels in
# each size, the buttons, inputs, a card with a skill's detail, the AP bar, the stat hexagon) or a real screen (the start screen,
# the Arena screen). Start from "As shipped" reloads both from disk. Save keeps a copy (user://builders/ui); Add to game writes them
# back over the shipped files. Try it opens the start screen in the edited look.

const SCREENS := {"Components": "", "Start screen": "res://Scenes/entry.tscn", "Arena screen": "res://Scenes/arena_setup.tscn"}
const SHIPPED_THEME := Ui.THEME
const SHIPPED_HUD := "res://Tuning/hud.tres"

var look: Theme  # the live theme
var type := &"Button"  # the theme type being edited
var screen := "Components"
var target := "wide"
var draft_name := ""
var _type_box: VBoxContainer


func kind() -> String:
	return "ui"


func title() -> String:
	return "UI builder"


func starts() -> Array[Catalogue.Entry]:
	var out: Array[Catalogue.Entry] = [Catalogue.Entry.new("As shipped", SHIPPED_THEME, func() -> Object:
		ResourceLoader.load(SHIPPED_THEME, "", ResourceLoader.CACHE_MODE_REPLACE)
		ResourceLoader.load(SHIPPED_HUD, "", ResourceLoader.CACHE_MODE_REPLACE)
		return HudTuning.current())]
	for f in Catalogue.files(Drafts.drafts() + "/ui", ".tres"):
		if f.ends_with("_hud.tres"):
			continue
		var p := Drafts.drafts() + "/ui/" + f
		out.append(Catalogue.Entry.new(f.get_basename().capitalize() + " (draft)", p, func() -> Object:
			_copy_into(load(p) as Theme, Ui.theme())
			var hud_p := p.trim_suffix(".tres") + "_hud.tres"
			if ResourceLoader.exists(hud_p):
				_copy_props(load(hud_p), HudTuning.current())
			return HudTuning.current()))
	return out


func blank_label() -> String:
	return "As it is now"


func blank() -> Object:
	look = Ui.theme()
	return HudTuning.current()


func adopt(o: Object) -> Object:
	look = Ui.theme()
	return o  # the live tuning itself, not a copy: the game reads it


func item_name() -> String:
	return draft_name


func set_item_name(t: String) -> void:
	draft_name = t


func check() -> Array:
	return []


func keeps_drafts() -> bool:
	return false  # it edits the game's live theme and tuning: an autosave would put old values back over them


func redraws_on(prop: StringName) -> bool:
	return prop == &"preview"  # the theme and the knobs are live: what's drawn follows them


func form_options() -> Dictionary:
	return {open = []}


# The theme section above the layout knobs: a type picker, and that type's colours, constants and font sizes.
func extend_form(f: Form) -> void:
	look = Ui.theme()
	var box := Form.section(f, "Theme", true)
	f.move_child(box.get_parent().get_parent(), 0)
	var pick := OptionButton.new()
	var types := Array(look.get_type_list())
	types.sort()
	for t: String in types:
		if _items(StringName(t)) > 0:
			pick.add_item(t)
			if t == type:
				pick.select(pick.item_count - 1)
	pick.item_selected.connect(func(i: int) -> void:
		type = StringName(pick.get_item_text(i))
		_fill_type())
	box.add_child(pick)
	_type_box = VBoxContainer.new()
	_type_box.add_theme_constant_override(&"separation", 2)
	box.add_child(_type_box)
	_fill_type()
	var knobs := Form.label("HUD layout", &"Title")
	f.add_child(knobs)
	f.move_child(knobs, 1)


func _items(t: StringName) -> int:
	return look.get_color_list(t).size() + look.get_constant_list(t).size() + look.get_font_size_list(t).size()


func _fill_type() -> void:
	for c in _type_box.get_children():
		c.queue_free()
	var t := type
	for n: String in look.get_color_list(t):
		_theme_row(n, func() -> Variant: return look.get_color(n, t), func(v: Variant) -> void: look.set_color(n, t, v), TYPE_COLOR)
	for n: String in look.get_constant_list(t):
		_theme_row(n, func() -> Variant: return look.get_constant(n, t), func(v: Variant) -> void: look.set_constant(n, t, v), TYPE_INT)
	for n: String in look.get_font_size_list(t):
		_theme_row(n, func() -> Variant: return look.get_font_size(n, t), func(v: Variant) -> void: look.set_font_size(n, t, v), TYPE_INT)


# "font_hover_pressed_color" -> "Hover pressed": the type's own name and its kind (colour, size) are on the card and the field.
static func _short(n: String) -> String:
	var t := n.trim_prefix("font_").trim_suffix("_color")
	return Form.title_of(t if t not in ["", "size"] else n)


func _theme_row(n: String, g: Callable, s: Callable, vtype: int) -> void:
	var row := HBoxContainer.new()
	var l := Form.label(_short(n), &"Muted")
	l.custom_minimum_size.x = 74
	l.clip_text = true
	l.tooltip_text = n
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(l)
	var f := Fields.make(g, s, {type = vtype, name = n})
	f.edited.connect(func() -> void: _changed(StringName(n)))
	row.add_child(f)
	_type_box.add_child(row)


func draw_preview(box: VBoxContainer) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 3)
	box.add_child(bar)
	bar.add_child(_choose(SCREENS.keys(), screen, func(v: String) -> void: screen = v))
	bar.add_child(_choose(ScreenFit.TARGETS.keys(), target, func(v: String) -> void: target = v))
	var win := Vector2(ScreenFit.TARGETS[target].px)
	var design := ScreenFit.design_size(win)
	bar.add_child(Form.label("%dx%d at %dx" % [design.x, design.y, ScreenFit.scale_for(win)], &"Muted"))
	var vp := SubViewport.new()
	vp.size = design
	vp.transparent_bg = false
	vp.gui_disable_input = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var shown := TextureRect.new()
	shown.custom_minimum_size = Vector2(120, 90)
	shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shown.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_child(vp)
	box.add_child(shown)
	var content: Control = gallery() if SCREENS[screen] == "" else _screen(SCREENS[screen])
	vp.add_child(content)
	shown.texture = vp.get_texture()


func _screen(path: String) -> Control:
	var c: Control = load(path).instantiate()
	if "next_scene" in c:
		c.set(&"next_scene", "")  # a preview: its buttons go nowhere
	return c


func _choose(keys: Array, now: String, then: Callable) -> OptionButton:
	var o := OptionButton.new()
	for k: String in keys:
		o.add_item(k)
		if k == now:
			o.select(o.item_count - 1)
	o.item_selected.connect(func(i: int) -> void:
		then.call(o.get_item_text(i))
		_changed(&"preview"))
	return o


# Every shared component in one screen, in the live theme.
func gallery() -> Control:
	var root := PanelContainer.new()
	root.theme = look
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Ui.BACKDROP
	root.add_theme_stylebox_override(&"panel", bg)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	root.add_child(col)
	var words := HFlowContainer.new()
	words.add_theme_constant_override(&"h_separation", 6)
	for v: StringName in [&"Display", &"Title", &"", &"Muted", &"Small", &"Chip"]:
		words.add_child(Form.label(String(v) if v != &"" else "Body", v))
	col.add_child(words)
	var buttons := HFlowContainer.new()
	buttons.add_theme_constant_override(&"h_separation", 4)
	buttons.add_child(Form.button("Button", func() -> void: pass))
	var primary := Form.button("Primary", func() -> void: pass)
	primary.theme_type_variation = &"Primary"
	buttons.add_child(primary)
	var off := Form.button("Disabled", func() -> void: pass)
	off.disabled = true
	buttons.add_child(off)
	for g in ["branch", "cog", "character", "book", "party", "help", "log"]:
		var ib := IconButton.new()
		ib.glyph = g
		buttons.add_child(ib)
	var cost := CostButton.new()
	buttons.add_child(cost)
	cost.set_offer("Unlock", 2)
	col.add_child(buttons)
	var inputs := HFlowContainer.new()
	inputs.add_theme_constant_override(&"h_separation", 4)
	var le := LineEdit.new()
	le.placeholder_text = "Name"
	le.custom_minimum_size.x = 60
	inputs.add_child(le)
	inputs.add_child(SpinBox.new())
	var cb := CheckBox.new()
	cb.text = "Check"
	cb.button_pressed = true
	inputs.add_child(cb)
	var ob := OptionButton.new()
	ob.add_item("Option")
	inputs.add_child(ob)
	col.add_child(inputs)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	col.add_child(row)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	var detail := SkillDetail.new()
	card.add_child(detail)
	var u := Battle.from_role(load("res://Factions/lancin.tres"), load("res://Roles/warlock.tres"), "Sample")
	var hex_skill: Skill = load("res://Skills/hex.tres")
	var slot := Slot.new()
	slot.skill = hex_skill
	u.learned.append(slot)
	detail.show_skill(u, hex_skill, false, false)
	detail.tree_exited.connect(u.free)
	var right := VBoxContainer.new()
	row.add_child(right)
	var ap := SegmentedBar.new()
	ap.custom_minimum_size = Vector2(60, 5)
	right.add_child(ap)
	ap.set_segments([{id = &"base", color = Color("#e8d27a"), value = 6.0, max = 10.0, drain = 2.0},
			{id = &"dex", color = Color("#e8964a"), value = 2.0, max = 3.0, layer = true}, {id = &"wis", color = Ui.MOVE, value = 1.0, max = 4.0, layer = true}])
	var hexagon := StatHexagon.new()
	hexagon.custom_minimum_size = Vector2(60, 52)
	right.add_child(hexagon)
	hexagon.set_stats({&"strength": 12, &"dexterity": 14, &"constitution": 10, &"intelligence": 16, &"wisdom": 9, &"charisma": 13})
	return root


func save_draft() -> String:
	var id := Catalogue.id_of(draft_name) if draft_name.strip_edges() else "my_look"
	var p := Builder.write(look.duplicate(), Drafts.drafts() + "/ui", id)
	if p:
		Builder.write(HudTuning.current().duplicate(), Drafts.drafts() + "/ui", id + "_hud")
	return p


func add_to_project() -> String:
	var ok := ResourceSaver.save(look, SHIPPED_THEME) == OK and ResourceSaver.save(HudTuning.current(), SHIPPED_HUD) == OK
	return SHIPPED_THEME + " and " + SHIPPED_HUD if ok else ""


func try_it() -> void:
	if back_scene and is_inside_tree():
		get_tree().change_scene_to_file(back_scene)  # the live theme: the start screen wears it


static func _copy_into(from: Theme, to: Theme) -> void:
	to.merge_with(from)


static func _copy_props(from: Object, to: Object) -> void:
	for p in Form.properties(from):
		to.set(p.name, from.get(p.name))
