class_name SkillDetail
extends VBoxContainer

# What a skill is, wherever it's looked at - the skills screen's footer and the spellbook's: its name
# and rank, where it stands for the unit (its tier, learned, what it needs), its spec as chips (target,
# range, AP, cost - the same order on every skill), what it does in Glossary markup (terms, offense and
# defense mods, rank in colour), and on the skills screen its Unlock or Rank up button with the cost in
# a square, lit when it can be bought. A term clicked opens the Guide on it.

signal acted  # its button pressed (SkillTree._act())
signal paid(stat: StringName)  # a stat's button pressed on an inverted page's tree: pay it for the tree (SkillTree._pay())

var unit: Unit
var title_label: Label
var state_label: Label
var act: CostButton
var spec: HBoxContainer
var text_label: RichTextLabel


func _init() -> void:
	add_theme_constant_override(&"separation", 1)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 6)
	add_child(head)
	title_label = Label.new()
	title_label.theme_type_variation = &"Title"
	head.add_child(title_label)
	state_label = Label.new()
	state_label.size_flags_horizontal = SIZE_EXPAND_FILL
	state_label.size_flags_vertical = SIZE_SHRINK_CENTER
	state_label.theme_type_variation = &"Muted"
	state_label.add_theme_color_override(&"font_color", Ui.GOLD)
	state_label.clip_text = true
	head.add_child(state_label)
	act = CostButton.new()
	act.pressed.connect(acted.emit)
	head.add_child(act)
	spec = HBoxContainer.new()
	spec.add_theme_constant_override(&"separation", 2)
	add_child(spec)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 32)
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	text_label = RichTextLabel.new()
	text_label.size_flags_horizontal = SIZE_EXPAND_FILL
	text_label.add_theme_color_override(&"default_color", Ui.MUTED)
	text_label.bbcode_enabled = true
	text_label.fit_content = true
	text_label.scroll_active = false
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.meta_clicked.connect(_term)
	scroll.add_child(text_label)


# s as u stands with it. can_spend: its button may buy it (the skills screen, for a party member);
# offers false: no button at all (the spellbook).
func show_skill(u: Unit, s: Skill, can_spend: bool, offers := true) -> void:
	unit = u
	visible = s != null
	if not s:
		return
	var r := u.base_rank(s)
	title_label.text = s.title() + (" " + Skill.roman(r) if r else "")
	state_label.text = SkillDetail.state(u, s)
	_fill_spec(s, null if offers else u, maxi(r, 1))  # the spellbook: as u has it; the skills screen: base
	text_label.text = Glossary.rich(s.plan if s.stub else s.tip(maxi(r, 1), null if offers else u, u, false) + (Skill.base_note(u, s) if offers and Perception.details(u) else ""))
	act.visible = offers and can_spend and not s.stub and (r == 0 or u.can_raise(s))  # not a party member's: no button
	act.set_offer("Unlock" if r == 0 else "Rank %s" % Skill.roman(r + 1), u.raise_cost(s))
	act.disabled = (r == 0 and u.missing(s) != "") or u.skill_points < u.raise_cost(s)  # the state line names what it needs; the unlit square, the price
	act.tooltip_text = ""


# Tree t of choice c, offered to u to pick (a click on its root in the choice's box).
func show_tree(u: Unit, c: TreeChoice, t: SkillTab, can_spend: bool) -> void:
	unit = u
	visible = true
	title_label.text = t.title()
	var why := u.pick_missing(c, t)
	state_label.text = "T0 · " + (why if why else "%s: pick up to %d" % [c.name, u.pick_cap(c)])
	for x in spec.get_children():
		spec.remove_child(x)
		x.queue_free()
	if c.affinity:  # a guest tree (skills.md, Tabs)
		spec.add_child(_chip("%+d Affinity" % c.affinity))
	if c.free:
		spec.add_child(_chip("First rank free"))
	text_label.text = Glossary.rich(SkillTree.opens(t))
	act.visible = can_spend and why != "Picked"
	act.set_offer("Pick", 0)
	act.disabled = why != ""
	act.tooltip_text = ""
	if c.name == Unit.INVERTED:  # an inverted page: a button per stat that could pay, the choice of which the player's
		act.visible = false
		state_label.text = "T0 · " + (u.buy_missing(t) if u.buy_missing(t) else "Pay %d base stat for good" % Unit.FLEX_PRICE)
		for k in (u.flex_payers(t) if can_spend and u.buy_missing(t) != "Picked" else []):
			var b := Button.new()
			var v := roundi(u.get(k))
			b.text = "%s %d>%d" % [String(k).left(3).capitalize(), v, v - Unit.FLEX_PRICE]
			b.disabled = u.buy_missing(t, k) != ""
			b.pressed.connect(paid.emit.bind(k))
			spec.add_child(b)


# Where s stands for u, in a line: its tier, then learned (or at its highest rank), or what it needs.
# Nothing more when it can be learned now: the button says so.
static func state(u: Unit, s: Skill) -> String:
	var tier := "T%d" % u.tier(s)
	if s.stub:
		return tier + " · Not built yet. " + s.waits()
	var r := u.base_rank(s)
	if r > 0 and u.own_rank(s) == 0:
		return tier + " · Lent by %s" % u.lent_by(s) + _worn(u, s)  # an item's (Unit.granted()): it can't be ranked
	if r > 0:
		return tier + (" · Learned" if u.can_raise(s) else " · Highest rank") + _worn(u, s)
	var why := u.missing(s)
	return tier + (" · " + why if why else "")


# Whether it's equipped (Unit.equipped()): only then does it work. How to equip it is Help's (hotbar.md), not a line here.
static func _worn(u: Unit, s: Skill) -> String:
	if u.slot_cost(s) == 0:
		return ""
	return " · Equipped" if u.equipped(s) else " · Not equipped"


func _fill_spec(s: Skill, u: Unit = null, r := 1) -> void:
	for c in spec.get_children():
		spec.remove_child(c)
		c.queue_free()
	for part in s.spec(u, r):  # as u holds it: its modifiers, its price
		spec.add_child(_chip(Skill.spec_part(part)))


# A chip of the spec line: Glossary markup in a faint box.
func _chip(markup: String) -> PanelContainer:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.scroll_active = false
	l.add_theme_font_size_override(&"normal_font_size", Ui.SIZE_SMALL)
	l.text = Glossary.rich(markup)
	l.meta_clicked.connect(_term)
	var chip := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.06)
	style.set_corner_radius_all(2)
	style.content_margin_left = 3
	style.content_margin_right = 3
	chip.add_theme_stylebox_override(&"panel", style)
	chip.add_child(l)
	return chip


# A term clicked: the Guide's page for it.
func _term(meta: Variant) -> void:
	var id := StringName(String(meta).trim_prefix("term:"))
	get_tree().call_group(&"guide", &"open_guide", Glossary.page(id), id)
