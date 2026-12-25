class_name SkillTree
extends PanelContainer

# A unit's skill points and the skills on offer to it, a tab at a time along the top, coloured like
# browser tabs: its class's tree (Role.trees(): the Rogue's own and its Calling: Freedom; a class
# without a tree, its list of options), its species', what it's come to know, then on the far right the
# general trees it gets (Unit.general_trees()). Each shows growing from the bottom, tier 0, toward the
# top (SkillGrid), scrolling where it's tall - but the Adventurer's own, drawn as a wheel (SkillWheel).
# The skill picked there shows in the footer (SkillDetail, as the spellbook shows it too): its spec,
# what it does, what it needs, and its Unlock or Rank up button with the cost in a square.
# Unlocking spends a point; raising a skill from rank r costs 1 + r^2 (the Guide explains; the "i").
# Each tab takes its tree's colour (SkillTab.tone()): its text in it, its background and the tree's
# behind it darker.

signal unlocked(skill: Skill)
signal raised(skill: Skill)
signal leveled  # the debug level-up
signal auto_specced  # Spec Automatically, held HOLD_MS (Unit.auto_spec())

var unit: Unit
var picked: Skill  # the tree's pick, shown in the footer
var chosen: SkillTab  # or a tree's root clicked in a choice's box (SkillGrid.chose), offered to pick
var chosen_in: TreeChoice
var tab := 0  # the tab shown (tabs())
var can_spend := false
var _title := ""

const DARK := 0.72  # how much darker than its tab's colour the shown tab and its tree are

@onready var heading: Label = %SkillsTitle
@onready var points: Label = %SkillPoints
@onready var level_button: Button = %LevelUp
@onready var auto_button: Button = %AutoSpec

const HOLD_MS := PersonaPanel.HOLD_MS  # how long Spec Automatically is held: a long press, so a stray click spends nothing
var _held_at := -1
@onready var wheel: SkillWheel = %Wheel
@onready var grid: SkillGrid = %Grid
@onready var scroll: ScrollContainer = %TreeScroll
@onready var detail: SkillDetail = %DetailCol
@onready var act: CostButton = detail.act
var advice: Label  # what the unit recommends from the meta (MetaAdvice.line()), under the heading


func _ready() -> void:
	%SkillsClose.pressed.connect(hide)
	wheel.set_meta(Pad.FIRST, true)  # a pad's focus starts on the tree
	grid.set_meta(Pad.FIRST, true)
	level_button.pressed.connect(leveled.emit)
	auto_button.button_down.connect(func() -> void: _held_at = Time.get_ticks_msec())
	auto_button.button_up.connect(func() -> void:
		if _held_at >= 0 and Time.get_ticks_msec() - _held_at >= HOLD_MS:
			auto_specced.emit()
			fill(_title, can_spend)
		_held_at = -1)
	advice = Label.new()
	advice.theme_type_variation = &"Muted"
	advice.add_theme_color_override(&"font_color", MetaAdviceTuning.current().hunch_color.lightened(0.3))
	advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	advice.visible = false
	var column := heading.get_parent().get_parent()
	column.add_child(advice)
	column.move_child(advice, heading.get_parent().get_index() + 1)
	wheel.picked.connect(pick)
	grid.picked.connect(pick)
	grid.chose.connect(choose)
	detail.acted.connect(_act)
	detail.paid.connect(_pay)
	wheel.lifted.connect(_step_aside)
	grid.lifted.connect(_step_aside)


# A skill dragged out toward the hotbar (equipping it): the screen hides while the drag lasts, so the bar
# underneath takes the drop, and comes back as it ends showing what's equipped now.
var aside := false  # a skill is being dragged out of it (LibraryDesk keeps its plan open meanwhile)


func _step_aside() -> void:
	aside = true
	hide.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and aside:
		aside = false
		show()
		fill(_title, can_spend)


func open(u: Unit, title: String, spend: bool) -> void:
	if u != unit:
		picked = null
		tab = 0
	unit = u
	fill(title, spend)
	show()


# Its tabs, left to right: its class's (Unit.class_trees()), its species' and what it knows (where it has
# any), then its general trees.
func tabs() -> Array[SkillTab]:
	var out := unit.class_trees()
	var all := unit.sources()
	for pair in [[&"species", "Species", unit.race.name if unit.race else "Species"], [&"knowledge", "Knowledge", "Knowledge"]]:
		if not all[pair[0]].is_empty():
			var t := SkillTab.new()
			t.kind = pair[1]
			t.name = pair[2]
			t.core.assign(all[pair[0]])
			out.append(t)
	out.append_array(unit.general_trees())
	return out


# Every skill on the tabs the unit could unlock or rank up: what it weighs against the meta.
func choices_of(all: Array[SkillTab]) -> Array:
	var out: Array = []
	for t in all:
		var here: Array = [t.center] if t.center else []
		here.append_array(t.core)
		for r in t.roots:
			if r:
				here.append_array(r.skills())
		for s: Skill in here:
			if s not in out and MetaAdvice.how(unit, s) != &"":
				out.append(s)
	return out


# The tree view showing now: the wheel (the Adventurer's own tab) or the grid.
func view() -> Control:
	return wheel if wheel.visible else grid


func fill(title: String, spend: bool) -> void:
	_title = title
	can_spend = spend
	heading.text = "Skills · " + title
	var n := unit.skill_points
	points.text = "%d skill point%s" % [n, Prep.s(n)]
	points.add_theme_color_override(&"font_color", SkillSlot.GOLD if n > 0 else Color(1, 1, 1, 0.45))
	var all := tabs()
	tab = clampi(tab, 0, all.size() - 1)
	_fill_tabs(all)
	var t := all[tab]
	_tint(t.tone())
	var choices := choices_of(all)
	var m := MetaAdvice.source()
	var hunch: Array[Skill] = []
	if not m.is_empty():
		for s in choices:
			if MetaAdvice.hunch(unit, s, m):
				hunch.append(s)
	wheel.hunches = hunch
	grid.hunches = hunch
	var rec := MetaAdvice.line(unit, choices, m) if not m.is_empty() else ""
	wheel.visible = t.radial
	scroll.visible = not t.radial
	if t.radial:
		grid.set_hunch_trees([])
		wheel.show_unit(unit, can_spend and n > 0, picked, t)
	else:
		grid.show_unit(unit, can_spend and n > 0, picked, t)
		var builds := grid.open_builds()  # the trees a choice's box offers: weighed against the meta as skills are
		grid.set_hunch_trees(builds.filter(func(c: BuildChoice): return not m.is_empty() and MetaAdvice.hunch_build(unit, c, m)).map(func(c: BuildChoice): return c.ref))
		var tl := MetaAdvice.line_builds(unit, builds, m) if not m.is_empty() else ""
		rec = "\n".join([rec, tl].filter(func(x: String): return x != ""))
		_scroll_to_open()
	advice.text = rec
	advice.visible = rec != ""
	if not chosen and (not picked or picked not in view().skills()):
		picked = _first_pick()
		wheel.selected = picked
		grid.selected = picked
	_show_pick()
	auto_button.visible = can_spend
	auto_button.disabled = n <= 0
	level_button.visible = can_spend and OS.is_debug_build()
	level_button.disabled = unit.level >= Unit.MAX_LEVEL


# A tree opens on its highest learned tier (SkillGrid.open_y()) at the bottom of the view, or at the top
# (its highest tier) if nothing on it is learned; once the scroll box has taken the tree's new height (its
# bar's range settles a frame or two later).
func _scroll_to_open() -> void:
	for i in 2:
		await get_tree().process_frame
	var most := int(scroll.get_v_scroll_bar().max_value)
	var y := grid.open_y()
	scroll.scroll_vertical = 0 if y < 0.0 else clampi(ceili(y + SkillGrid.BAR - scroll.size.y), 0, most)  # the h-bar covers the view's bottom BAR


# A tab per part of its trees, like a browser's: each in its tree's colour (general trees by category),
# the one shown bright and joined to the tree below; more than fit across wrap to another row (a Mage's).
func _fill_tabs(all: Array[SkillTab]) -> void:
	var box: HFlowContainer = %WheelTabs
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var group := ButtonGroup.new()
	for i in all.size():
		var t := all[i]
		var b := Button.new()
		if not t.kind:
			b.text = "CLASS · " + t.name.to_upper()
		elif t.kind == t.name:
			b.text = t.name.to_upper()
		else:
			b.text = "%s · %s" % [t.kind.to_upper(), t.name.to_upper()]
		var tone := t.tone()
		for state in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
			var on: bool = state in [&"pressed", &"hover_pressed"]
			var style := StyleBoxFlat.new()
			style.bg_color = tone.darkened(DARK) if on else tone.darkened(0.82 if state == &"normal" else 0.74)
			style.border_color = tone.darkened(0.35) if on else tone.darkened(0.65)
			style.set_border_width_all(1)
			style.border_width_bottom = 0
			style.corner_radius_top_left = 3
			style.corner_radius_top_right = 3
			style.content_margin_left = 5
			style.content_margin_right = 5
			style.content_margin_top = 1
			style.content_margin_bottom = 1
			b.add_theme_stylebox_override(state, style)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == tab
		b.theme_type_variation = &"SmallButton"
		b.add_theme_color_override(&"font_color", Color(tone, 0.6))
		b.add_theme_color_override(&"font_hover_color", Color(tone, 0.85))
		b.add_theme_color_override(&"font_pressed_color", tone)
		b.add_theme_color_override(&"font_hover_pressed_color", tone)
		b.tooltip_text = t.title()
		b.pressed.connect(show_tab.bind(i))
		box.add_child(b)


# The tree's background: the tab's colour, darker, joined to the tab above it.
func _tint(tone: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tone.darkened(DARK)
	style.border_color = tone.darkened(0.35)
	style.set_border_width_all(1)
	style.corner_radius_bottom_left = 3
	style.corner_radius_bottom_right = 3
	style.set_content_margin_all(2)
	(%Body as PanelContainer).add_theme_stylebox_override(&"panel", style)


func show_tab(i: int) -> void:
	if i != tab:
		tab = i
		picked = null
		_unchoose()
		fill(_title, can_spend)


# Shows s in the footer (a click on the tree).
func pick(s: Skill) -> void:
	_unchoose()
	picked = s
	wheel.selected = s
	grid.selected = s
	view().queue_redraw()
	_show_pick()


# Shows tree t of choice c in the footer, offering to pick it (a click on its root in the choice's box).
func choose(c: TreeChoice, t: SkillTab) -> void:
	picked = null
	grid.selected = null
	chosen = t
	chosen_in = c
	grid.selected_tree = t
	grid.queue_redraw()
	_show_pick()


func _unchoose() -> void:
	chosen = null
	chosen_in = null
	grid.selected_tree = null


# The skills picking t opens, by name ("Shields Up!, Obstruct..."): the tab's own name is the detail's title, and the Affinity
# its choice gives them a chip (SkillDetail.show_tree()).
static func opens(t: SkillTab) -> String:
	var names: Array = []
	for r in t.roots:
		if r:
			names.append_array(r.skills().map(func(s: Skill): return s.title()))
	return ", ".join(names)


# The tree takes the height the window has left after its heading, tabs, the pick's details and the foot, so what a skill does and its Unlock
# button are on screen without scrolling the whole window (the Adventurer's 9 tabs wrap to two rows and a 196 px wheel pushed them off).
const BODY_MIN := 150.0  # (below this the wheel crowds: the window scrolls the last rows instead)


func _fit() -> void:
	var body: Control = %Body
	body.custom_minimum_size.y = 0.0
	detail.custom_minimum_size.y = maxf(detail.custom_minimum_size.y, detail.get_combined_minimum_size().y)  # (reserved: the tree does not jump per pick)
	var col: Control = get_node("Scroll").get_child(0)
	var others := col.get_combined_minimum_size().y - body.get_combined_minimum_size().y
	body.custom_minimum_size.y = maxf(get_node("Scroll").size.y - others, BODY_MIN)


func _show_pick() -> void:
	_fit.call_deferred()
	if chosen:
		detail.show_tree(unit, chosen_in, chosen, can_spend)
	else:
		detail.show_skill(unit, picked, can_spend)


# Where s stands for this unit (SkillDetail.state()).
func state(s: Skill) -> String:
	return SkillDetail.state(unit, s)


# A stat paid for the tree chosen on an inverted page (SkillDetail.paid).
func _pay(stat: StringName) -> void:
	if chosen and unit.buy_flex(chosen, stat):
		fill(_title, can_spend)


func _act() -> void:
	if chosen and unit.pick(chosen_in, chosen):
		fill(_title, can_spend)
		return
	if picked:
		if unit.base_rank(picked) == 0:
			unlocked.emit(picked)
		else:
			raised.emit(picked)


# The skill to show first: the first in the tree the unit could learn now, else the first it has.
func _first_pick() -> Skill:
	var all: Array = view().skills()
	for s: Skill in all:
		if not s.stub and unit.base_rank(s) == 0 and unit.missing(s) == "":
			return s
	for s: Skill in all:
		if unit.base_rank(s) > 0:
			return s
	return all[0] if not all.is_empty() else null
