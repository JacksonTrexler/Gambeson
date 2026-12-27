class_name PartyPanel
extends Control

# The Party screen, off the entry screen: the roster (Game.roster), one box each, ticked for those who go into battle
# (Game.party) - the leader always, the rest while there's room (Game.leader_party_size()). Done closes it; the
# choice is saved. Each member has an Outfit button: the stash screen (CharacterSheet) on that roster member, who puts on
# and takes off what's in the stash (Game.stash) and uses a Heart, saved through its roster entry (Game.roster) - the
# leader's too, which also keeps what it has on (Game.outfit), its bar and hearts as a battle does. Its Soulforge button opens Soulforge on that member
# (UnitBuilder roster mode: look, persona, name), whose Back comes back to the entry screen.

signal closed

var travels := true  # off in a test: the Soulforge button only says where it would go (`went`)
var went := ""

var boxes: Array[CheckBox] = []
var count: Label
var sheet := CharacterSheet.new()
var shade: ColorRect
var member := -1  # the roster entry the sheet shows
var unit: Unit  # standing for it while the sheet is open (in the tree: its bar follows what its items lend)


func _ready() -> void:
	name = &"PartyPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.85)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var title := Label.new()
	title.text = "Party"
	title.theme_type_variation = &"Display"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	count = Label.new()
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(count)
	var grid := GridContainer.new()
	grid.columns = 4  # a member's box and its buttons (Outfit, Soulforge), two members to a row
	var scroll := VScroll.wrap(grid)  # the roster grows with the classes: it scrolls where the screen is short
	col.add_child(scroll)
	var picked := Game.party_now()
	for i in Game.roster.size():
		var d: Dictionary = Game.roster[i]
		var r: Resource = load(d.role) if ResourceLoader.exists(str(d.get("role", ""))) else null
		var box := CheckBox.new()
		var who := str(d.get("name", "?"))
		box.text = "%s, level %d" % [who if r and who == r.name else "%s, %s" % [who, r.name if r else "?"], int(d.get("level", 1))]
		box.button_pressed = i in picked
		box.disabled = i == 0  # the leader goes
		box.toggled.connect(_toggled.unbind(1))
		grid.add_child(box)
		boxes.append(box)
		var acts := HBoxContainer.new()
		var wear := Button.new()
		wear.name = "Outfit%d" % i
		wear.text = "Outfit"
		wear.pressed.connect(outfit.bind(i))
		acts.add_child(wear)
		var forge := Button.new()
		forge.name = "Soulforge%d" % i
		forge.text = "Soulforge ??"
		forge.pressed.connect(soulforge.bind(i))
		acts.add_child(forge)
		grid.add_child(acts)
	_advise(col, count)
	var names := Game.roster.map(func(d: Dictionary): return str(d.get("name", "?")))
	for row: String in Bonds.roster_lines(Game.bonds, names):  # the ties kept between battles (Game.bonds)
		var tie := Label.new()
		tie.name = &"Tie"
		tie.text = row
		tie.modulate = Color(1, 1, 1, 0.7)
		col.add_child(tie)
	var done := Button.new()
	done.name = &"Done"
	done.text = "Done"
	done.pressed.connect(_done)
	done.theme_type_variation = &"Primary"
	done.set_meta(Pad.FIRST, true)  # a pad's focus starts on it
	col.add_child(done)
	scroll.reserve = col.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y + 16.0  # the rest of the screen's menu: title, count, Done, margins
	shade = ColorRect.new()  # the stash screen's own backdrop: the sheet is see-through, and the party list is behind it
	shade.color = Color(0, 0, 0, 0.97)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.hide()
	add_child(shade)
	sheet.between = true
	sheet.hide()
	sheet.equipped.connect(_on_equipped)
	sheet.unequipped.connect(_on_unequipped)
	sheet.used_up.connect(_on_used_up)
	sheet.visibility_changed.connect(_sheet_shut)
	add_child(sheet)
	_toggled()


# The leader reads the meta for who to bring (MetaAdvice): a high-int one names the classes that win most under the count, a wise one
# tints the members it has a hunch for.
func _advise(col: Control, after: Control) -> void:
	if Game.roster.is_empty() or not ResourceLoader.exists(str(Game.roster[0].get("role", ""))):
		return
	var lead: Dictionary = Game.roster[0]
	var u := Battle.from_role(load(lead.faction) if ResourceLoader.exists(str(lead.get("faction", ""))) else null, load(lead.role), str(lead.get("name", "")))
	u.from_dict(lead)
	var m := MetaAdvice.source()
	var rows: Array = []
	var at: Array[int] = []
	for i in range(1, Game.roster.size()):
		var r: Resource = load(Game.roster[i].role) if ResourceLoader.exists(str(Game.roster[i].get("role", ""))) else null
		if r:
			rows.append(BuildChoice.role(r))
			at.append(i)
	var line := MetaAdvice.line_builds(u, rows, m) if not m.is_empty() else ""
	if line != "":
		var tip := Label.new()
		tip.name = &"Advice"
		tip.text = line
		tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tip.add_theme_color_override(&"font_color", MetaAdviceTuning.current().hunch_color.lightened(0.3))
		col.add_child(tip)
		col.move_child(tip, after.get_index() + 1)
	for j in rows.size():
		if not m.is_empty() and MetaAdvice.hunch_build(u, rows[j], m):
			for c in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
				boxes[at[j]].add_theme_color_override(c, MetaAdviceTuning.current().hunch_color)
			boxes[at[j]].tooltip_text = "A hunch: it does well"
	u.free()


# The ticks as the party, the leader first; past the size it may have, the rest can't be ticked.
func _toggled() -> void:
	var picked: Array[int] = []
	for i in boxes.size():
		if boxes[i].button_pressed:
			picked.append(i)
	Game.party = picked
	var cap := Game.leader_party_size()
	for i in range(1, boxes.size()):
		boxes[i].disabled = not boxes[i].button_pressed and picked.size() >= cap
	count.text = "%d of %d" % [picked.size(), cap]


# Esc (or a pad's B) steps back once, as everywhere: the stash screen first, then the Party screen.
func _unhandled_input(e: InputEvent) -> void:
	if Pad.back(e):
		get_viewport().set_input_as_handled()
		if sheet.visible:
			sheet.hide()
		else:
			_done()


func _done() -> void:
	Save.save()
	closed.emit()
	queue_free()


# Soulforge on roster entry i (the party's choice saved first), its Back coming to the entry screen.
func soulforge(i: int) -> void:
	Save.save()
	went = UnitBuilder.SOULFORGE
	if travels and is_inside_tree():
		UnitBuilder.open_roster(get_tree(), i, WalkHall.ENTRY)


# Opens the stash screen on roster entry i: a unit of its class made from the entry (as a battle fields it), in the tree
# so what its items lend reaches its bar.
func outfit(i: int) -> Unit:
	_drop()
	if i < 0 or i >= Game.roster.size() or not ResourceLoader.exists(str(Game.roster[i].get("role", ""))):
		return null
	var d: Dictionary = Game.roster[i]
	var u := Battle.from_role(load(d.faction) if ResourceLoader.exists(str(d.get("faction", ""))) else null, load(d.role), str(d.get("name", "")))
	var class_hearts := u.hearts
	u.from_dict(d)
	if i == 0:  # the leader as a battle starts it (Battle.starter()): its own fields win over its entry
		u.hearts = class_hearts + Game.hearts
		u.level = clampi(Game.level, 1, Unit.MAX_LEVEL)
		u.xp = Game.xp
		for slot in Game.outfit:
			u.set(slot, Game.outfit[slot])
		u.lapses_in(Game.lapses)
		if not Game.equipped.is_empty():
			u.ready.connect(func(): u.set_equipped(Game.equipped), CONNECT_ONE_SHOT)
	Battle.refill(u)
	u.hide()  # only its sheet is shown
	add_child(u)
	unit = u
	member = i
	shade.show()
	sheet.open(u, true)
	return u


# What a change did: back into the roster entry, and the leader's own fields.
func _keep() -> void:
	if unit == null:
		return
	if member == 0:
		Game.outfit = {}
		for slot in CharacterSheet.SLOTS + Array(unit.plating.keys()):
			if unit.get(slot):
				Game.outfit[slot] = unit.get(slot)
		Game.equipped = unit.get_equipped()
	Game.roster[member] = unit.to_dict()
	Save.save()
	sheet.open(unit, true)


func _on_equipped(u: Unit, it: Item, slot := "") -> void:
	if u != unit or it not in Game.stash or not u.can_wear(it):
		return
	var there: Item = u.get(slot if slot else it.slot)
	if there and there.binding:
		return
	var old := u.equip(it, slot)
	if old == null and u.get(slot if slot else it.slot) != it:
		return
	Game.stash.erase(it)
	if old:
		Game.stash.append(old)
	_keep()


func _on_unequipped(u: Unit, slot: String) -> void:
	var it: Item = u.get(slot) if u == unit else null
	if it == null or it.binding:
		return
	Game.stash.append(u.unequip(slot))
	_keep()


# A Heart from the stash: an extra life for good (the leader's are Game.hearts, as in battle).
func _on_used_up(u: Unit, it: Item) -> void:
	if u != unit or it not in Game.stash or it.slot != "consumable" or it.hearts <= 0:
		return
	Game.stash.erase(it)
	u.hearts += it.hearts
	if member == 0:
		Game.hearts += it.hearts
	_keep()


func _sheet_shut() -> void:
	if not sheet.visible:
		shade.hide()
		_drop()


func _drop() -> void:
	if unit:
		unit.queue_free()
	unit = null
	member = -1
