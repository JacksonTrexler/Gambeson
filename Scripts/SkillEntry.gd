class_name SkillEntry
extends PanelContainer

# A skill in the spellbook: rank numeral, name and a one-line summary (the full text is the
# tooltip; a click shows it in full below). Skills with an active part drag onto the hotbar;
# toggled passives switch from here.

signal switched(skill: Skill)
signal picked(skill: Skill)  # clicked: shown in full (Spellbook.pick())
signal equip_asked(skill: Skill)  # a pad's accept on the one already shown: put it on the bar, or take it off (what a drag does by hand)

var skill: Skill
var draggable := false
var lit := false:  # the one shown in full
	set(v):
		lit = v
		self_modulate = Color(1.35, 1.3, 1.1) if v else Color.WHITE


func _init(s: Skill, rank: int, on: bool, can_drag: bool, can_switch: bool, holder: Unit = null) -> void:
	skill = s
	draggable = can_drag and (holder.slot_cost(s) > 0 if holder else s.fits_bar())
	theme_type_variation = &"Card"
	focus_mode = FOCUS_ALL
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	tooltip_text = "%s %s\n%s" % [s.linked_title(), Skill.roman(rank), s.tip(rank, holder, Glossary.viewer if is_instance_valid(Glossary.viewer) else holder)]  # as its holder has it: its modifiers, its price; numbers as its viewer makes them out (Perception.details())
	if holder and holder.slot_cost(s) == 0:
		tooltip_text += "\nAlways on: it takes no hotbar slot, so it can't be slotted or unslotted." if SkillSlot.muted(s) else \
				"\nFree: it takes no hotbar slot; use it from beside the hotbar, where it sits keyed."
	if draggable:
		tooltip_text += "\nDrag onto the hotbar."
		mouse_default_cursor_shape = CURSOR_DRAG
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	add_child(row)
	var numeral := Label.new()
	numeral.text = Skill.roman(rank) if rank >= 2 else ""  # (no lone I, as on the hotbar: the tooltip still names it)
	numeral.custom_minimum_size.x = 14
	numeral.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hush := SkillSlot.muted(s)  # an always-on passive: muted, as on the hotbar; a trait or a free lend can't be slotted at all
	numeral.add_theme_color_override(&"font_color", SkillSlot.MUTED_GOLD if hush else SkillSlot.GOLD)
	row.add_child(numeral)
	var stripe := ColorRect.new()
	stripe.color = SkillSlot.tint(s)
	stripe.custom_minimum_size = Vector2(1.5, 0)
	stripe.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(stripe)
	var text := VBoxContainer.new()
	text.add_theme_constant_override(&"separation", 0)
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(text)
	var title := Label.new()
	title.text = s.name
	if hush:
		title.add_theme_color_override(&"font_color", SkillSlot.MUTED_TEXT)
	text.add_child(title)
	var line := Label.new()
	line.theme_type_variation = &"Muted"
	line.text = Glossary.plain(s.spec_line(holder, rank)) if holder else s.summary()
	text.add_child(line)
	if s.passive and s.toggle:
		var b := Button.new()
		b.text = "On" if on else "Off"
		b.toggle_mode = true
		b.button_pressed = on
		b.disabled = not can_switch
		b.custom_minimum_size.x = 20
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.tooltip_text = "Switch %s on or off" % s.name if can_switch else "Only on your turn, for units taking orders, from a slot they'll use"
		b.pressed.connect(func(): switched.emit(skill))
		row.add_child(b)


func _draw() -> void:
	if has_focus():
		draw_rect(Rect2(Vector2.ZERO, size), Ui.GOLD, false, 1.0)


func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_accept"):  # a pad's A: the first shows it in full, the next equips it (a drag does by hand)
		if lit and draggable:
			equip_asked.emit(skill)
		else:
			picked.emit(skill)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		picked.emit(skill)


func _get_drag_data(_at: Vector2) -> Variant:
	if not draggable:
		return null
	set_drag_preview(SkillSlot.chip(skill, SkillSlot.theme_of(self)))
	return {skill = skill, from = -1}


# Its tooltips are Glossary markup, shown rich.
func _make_custom_tooltip(for_text: String) -> Object:
	return Glossary.tooltip(for_text)
