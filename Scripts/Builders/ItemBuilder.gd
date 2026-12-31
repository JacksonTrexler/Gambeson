class_name ItemBuilder
extends Builder

# The Item tab of Allforge (docs/plans/w96-allforge.md; forges.md 6): an item is an Item (Items/<id>.tres), made from blank or from any item there is. Above the
# generic form (the Item.gd exports for its slot: Armor, Weapon, Trinket, Book...), the atoms it is made of as chips and pickers: its slot, rarity, rank, an effect on
# its wearer, a skill it lends and an emblem with its scope. A pick edits the item and is one ForgeLog event titled by its atom ("Slot", "Rarity", "Effect",
# "Lends", "Emblem"), values in words. The preview is the item's own description (Item.describe) at the rank it has, beside its icon.
# Legendary and mythic rarity, a rank past 3 and the key slot are expanded options (R36): the chip is behind a lock, open in a debug build or with the Allkey, and a save
# with one off what the item was copied from is Keyed. The key slot is a debug build's alone: a key an item makes could open its own forge.
# The Appearance tab (AppearanceBuilder) extends this class and edits the same item in the same history. Try it puts a unit of a class wearing it against foes
# on a small arena, dressed in the doll the Appearance tab shows. Add to game writes Items/<id>.tres in a run from the source, else publishes it to
# user://content/items/ (R9) after ContentCheck passes.

const SLOTS: Array[String] = ["armor", "weapon", "trinket", "consumable"]  # the slots anyone can make (key: a debug build only)
const RARE: Array[String] = ["legendary", "mythic"]  # rarities behind the key
const FREE_RANK := 3  # the most a rank is without the key
const MAX_RANK := 6  # the most chips offer
const EQUIPMENT := "res://Skills/armor.tres"  # what armor lends: its Defense (ContentCheck: "no equipment")
const SCOPES: Array[StringName] = [&"insignia", &"sigil", &"crest", &"badge"]
const GROUPS := {  # slot -> the export groups its form shows ("" the common ones)
	"armor": ["", "Armor", "Emblem"],
	"weapon": ["", "Weapon", "Emblem"],
	"trinket": ["", "Trinket", "Emblem"],
	"consumable": ["", "Trinket", "Book", "Knowledge", "Study"],
	"key": [""],
}
const HIDDEN: Array[String] = ["name", "slot", "rarity", "rank", "parts", "mysteries"]  # the top bar's, the chips', the Appearance tab's

var role: Role = load(SkillBuilder.ADVENTURER)
var level := 5
var foes := 2
var foe_side: Faction = load("res://Factions/nemes.tres")
var shown_on: StringName = &"medium"  # the body the doll is shown on (Appearance), a preview's choice and none of the item's
var chips := {}  # "slot:armor", "rarity:rare", "rank:2", "scope:crest" -> its chip
var _came_from := ""  # the shown name of the item it was copied from (it may keep that name)
var _origin: Item  # that item as it was copied: what a Keyed save is measured against
var _from := ""  # the file it was last written to (a second publish of its own name is not "name taken")
var _lines: VBoxContainer
var _emblem_button: Button
var drops: Loot  # Add to game also puts it in this loot table (item.py loot): null, none (Drops from)


func kind() -> String:
	return "item"


func title() -> String:
	return "Allforge" if shell else super()


func forge_id() -> StringName:
	return super() if shell and shell.forge != &"" else &"allforge"


# The tab that holds the item: this one, or (Appearance) the first tab of the shell, whose item and history they edit.
func lead() -> ItemBuilder:
	return self


func starts() -> Array[Catalogue.Entry]:
	return Catalogue.of(&"Item")


func blank() -> Object:
	var it := Item.new()
	it.skills.append(load(EQUIPMENT))  # armor lends what sets its Defense
	return it


func adopt(o: Object) -> Object:
	var it: Item = super(o)
	it.remove_meta(&"gid")  # a copy is a new thing: it takes a hidden id of its own
	_came_from = ContentCheck.bare(it.name)  # (an AI-made item keeps its ?? until its name is edited: CLAUDE.md)
	_origin = ForgeLog.deep(it)
	_from = ""
	return it


func defaults() -> Object:
	return lead()._origin if lead()._origin else Item.new()


func set_item_name(t: String) -> void:
	item.name = t


func check_kind() -> String:
	return "item"


func can_add() -> bool:
	return true  # a run from the source writes the game's folder, a game publishes the player's own


func icon_owner() -> Dictionary:
	var id := Catalogue.id_of(item_name())
	if id == "":
		return {}
	return {kind = &"item", id = id if IconBuilder.source else Content.PREFIX + id, tags = (item as Item).tags, mark = item_name().left(2)}


# ContentCheck's item rules, and a name that is new (a copy of a shipped item may keep its own: it is that item, edited).
func check() -> Array:
	var out := super()
	var n := item_name().strip_edges()
	if n == "":
		out.append(ContentCheck.Problem.new("name", "no name"))
	elif _taken(n):
		out.append(ContentCheck.Problem.new("name", "name taken"))
	return out


func _taken(n: String) -> bool:
	var id := Catalogue.id_of(n)
	var shipped := "res://Items/%s.tres" % id
	var up := lead()
	if ResourceLoader.exists(shipped) and shipped != up._from and up._came_from.to_lower() != ContentCheck.bare(n).to_lower():
		return true
	var mine := "%s/%s.tres" % [Content.user_dir(&"item"), id]
	return FileAccess.file_exists(mine) and mine != up._from


# --- The tabs share one item and one history

# The other tabs of the shell that edit the same item.
func _others() -> Array[ItemBuilder]:
	var out: Array[ItemBuilder] = []
	if shell:
		for p: Variant in shell.pages:
			if p is ItemBuilder and p != self:
				out.append(p)
	return out


func show_item(o: Object) -> void:
	super(o)
	if lead() == self:
		for t in _others():  # the other tabs edit this one now
			t.item = o
			if t.form:
				t._make_form()
				t._redraw()


func _start_from(i: int) -> void:
	if lead() != self:
		lead()._start_from(i)  # (its show_item hands the new item to the other tabs)
		_start_at = i
		return
	if i == 0:
		_came_from = ""
		_origin = null
		_from = ""
	super(i)


func keeps_drafts() -> bool:
	return lead() == self


func _resume() -> Object:
	if lead() == self:
		return super()
	_use(lead().history)
	return lead().item


func present() -> void:
	if lead() != self:
		if history != lead().history:
			_use(lead().history)
		if item != lead().item:
			item = lead().item
		_start_at = lead()._start_at
		if form:
			_make_form()
			_redraw()
	super()
	project_button.visible = true  # an item is published in a run from the game too (Add to game: user://content/items)


func _autosave_soon() -> void:
	if lead() == self:
		super()
	else:
		lead()._autosave_soon()


func flush() -> void:
	if lead() == self:
		super()
	else:
		lead().flush()


func _live() -> bool:
	return super() or (shell.current is ItemBuilder and shell.current.lead() == lead())


func say(t: String) -> void:
	for b in _others():
		b._last = t
	super(t)


func _changed(prop: StringName) -> void:
	if prop == &"name" and lead() != self and lead().form:
		lead().form.note_all()  # (the name is the item's, whichever tab it is typed from)
	super(prop)
	_resync()


# What the other tabs' forms last knew of the item is what it is now (an edit made in this tab is in the history already), so none of them records it again.
func _resync() -> void:
	for t in _others():
		if t.form:
			t.form.snapshot()


func _after_history() -> void:
	super()
	_resync()


func new_item() -> void:
	if lead() == self:
		_came_from = ""
		_origin = null
		_from = ""
		super()
		return
	lead().new_item()
	_use(lead().history)
	item = lead().item
	_start_at = 0
	_after_history()


func _save() -> void:
	if lead() == self:
		super()
	else:
		lead()._save()


func _add() -> void:
	if lead() == self:
		super()
	else:
		lead()._add()


func _try() -> void:
	if lead() == self:
		super()
	else:
		lead()._try()


# --- Slot, rarity, rank: expanded values are behind the key

# Whether a slot, rarity or rank is on offer without the key: the key slot never (a debug build's), the rest from the forge's gate.
func open_to(what: String, value: Variant) -> bool:
	match what:
		"slot":
			return value != "key" or Expanded.debug
		"rarity":
			return value not in RARE or Expanded.open(forge_id())
		"rank":
			return int(value) <= FREE_RANK or Expanded.open(forge_id())
	return true


func expanded_used() -> bool:
	var it: Item = item
	var base: Item = defaults()
	return (it.rarity in RARE and it.rarity != base.rarity) or (it.rank > FREE_RANK and it.rank != base.rank) or (it.slot == "key" and base.slot != "key")


# Whether an expanded value is held that the copy it came from did not have: such a save is Keyed (R27).
func _keyed() -> bool:
	if lead() != self:
		return lead()._keyed()
	var off := expanded_used()
	if off:
		Content.mark_keyed(item)
	return off


func set_slot(s: String) -> void:
	var it: Item = item
	if s == it.slot or not open_to("slot", s):
		return
	it.slot = s
	form.atom(&"slot", "Slot", [s.capitalize()])
	var eq: Skill = load(EQUIPMENT)
	if s == "armor" and eq not in it.skills:
		it.skills.append(eq)
		form.atom(&"skills", "Lends", [eq.title()])
	elif s != "armor" and eq in it.skills:
		it.skills.erase(eq)
		it.optional.erase(eq)
		form.atom(&"skills", "Lends", ["None"])
	_make_form()  # (the cards a slot shows)
	_redraw()


func set_rarity(r: String) -> void:
	if r == item.rarity or not open_to("rarity", r):
		return
	item.rarity = r
	_pick(&"rarity", "Rarity", [r.capitalize()])


func set_rank(n: int) -> void:
	if n == item.rank or not open_to("rank", n):
		return
	item.rank = n
	_pick(&"rank", "Rank", [Skill.roman(n)])


# --- Effect, lent skill, emblem: each from a picker

# A copy of a status (or a blank one) put on its wearer, as one event titled "Effect".
func add_effect(e: Effect) -> void:
	(item as Item).effects.append(ForgeLog.deep(e))
	_pick(&"effects", "Effect", [Catalogue.name_of(e)])


func open_effects(from: Control) -> Picker:
	var all: Array = []
	var blank_one := Catalogue.Entry.new("Blank", "", func() -> Effect: return _blank_effect())
	blank_one.id = "blank"
	blank_one.pin = true
	all.append(blank_one)
	all.append_array(Catalogue.of(&"Effect"))
	return Picker.open(from, all, func(e: Catalogue.Entry) -> void: add_effect(e.get_value()), {scope = &"Effect"})


static func _blank_effect() -> Effect:
	var e := Effect.new()
	e.stat = EffectBuilder.STATS_FIRST
	return e


# A skill lent while it is worn (it ranks with the item), as one event titled "Lends".
func lend(s: Skill) -> void:
	var it: Item = item
	if s in it.skills:
		return
	it.skills.append(s)
	_pick(&"skills", "Lends", [s.title()])


func open_skills(from: Control) -> Picker:
	return Picker.open(from, Catalogue.of(&"Skill"), func(e: Catalogue.Entry) -> void: lend(e.get_value()), {scope = &"Skill"})


# An emblem is a symbol (rho_up...) or a coloured tag; one with no scope takes insignia (every skill it fits). "" takes it off.
func set_emblem(id: StringName) -> void:
	var it: Item = item
	if id == it.emblem:
		return
	it.emblem = id
	_pick(&"emblem", "Emblem", [_word(id)])
	if id == &"":
		if it.scope != &"":
			it.scope = &""
			_pick(&"scope", "Scope", ["None"])
	elif it.scope == &"":
		set_scope(SCOPES[0])


func set_scope(s: StringName) -> void:
	if s == item.scope or (s != &"" and item.emblem == &""):
		return
	item.scope = s
	_pick(&"scope", "Scope", [Modifiers.SCOPE_NAMES.get(s, "None")])


static func _word(id: StringName) -> String:
	if id == &"":
		return "None"
	return "%s %s" % [Modifiers.SYMBOLS[id][0], Modifiers.SYMBOLS[id][1]] if id in Modifiers.SYMBOLS else String(id)


func open_emblems(from: Control) -> Picker:
	var all: Array = []
	var none := Catalogue.Entry.new("None", "", func() -> StringName: return &"")
	none.id = "none"
	none.pin = true
	all.append(none)
	for k: StringName in Modifiers.SYMBOLS:
		var e := Catalogue.Entry.new(_word(k), "", func() -> StringName: return k)
		e.id = String(k)
		all.append(e)
	for t in Catalogue.tags():
		if Tags.coloured(t) and t not in Modifiers.SYMBOLS:
			all.append(Catalogue.word_entry(t))
	return Picker.open(from, all, func(e: Catalogue.Entry) -> void: set_emblem(e.get_value()), {scope = &"Emblem", current = String(item.emblem)})


func _pick(prop: StringName, title: String, values: Array) -> void:
	form.atom(prop, title, values)
	refresh()


# --- The form

func form_options() -> Dictionary:
	var it: Item = item
	var groups: Array = GROUPS.get(it.slot if it else "armor", [""])
	var only: Array = []
	var last := "<none>"
	var open: Array = ["Item"]
	for p in Form.properties(Item.new()):
		var g: String = p.group
		if p.name in HIDDEN or g not in groups:
			continue
		if g != last:
			last = g
			only.append("# " + (g if g != "" else "Item"))
			if g in ["Armor", "Weapon", "Trinket"] and g.to_lower() == (it.slot if it else ""):
				open.append(g)
		only.append(StringName(p.name))
	return {only = only, open = open, shown = _shown}


# A list of resources as its names, as a recipe line reads it.
static func _shown(_prop: StringName, v: Variant) -> Array:
	var out := []
	if v is Array:
		for x: Variant in v:
			if x is Resource:
				out.append(Catalogue.name_of(x))
	return out


# The atoms as chips above the form.
func extend_form(f: Form) -> void:
	var box := VBoxContainer.new()
	box.name = &"Compose"
	box.add_theme_constant_override(&"separation", 3)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips.clear()
	var sl: Array[String] = SLOTS.duplicate()
	if Expanded.debug:
		sl.append("key")
	_row(box, "Slot", "slot", sl, func(v: Variant) -> void: set_slot(v), Ui.GOLD)
	_row(box, "Rarity", "rarity", ["common", "uncommon", "rare", "epic", "legendary", "mythic"], func(v: Variant) -> void: set_rarity(v), Ui.MOVE)
	var ranks: Array = range(1, MAX_RANK + 1)
	_row(box, "Rank", "rank", ranks, func(v: Variant) -> void: set_rank(v), Ui.GOLD)
	var does := Form.section(box, "Does")
	var line := HFlowContainer.new()
	line.add_theme_constant_override(&"h_separation", 3)
	does.add_child(line)
	line.add_child(Form.button("+ Effect", func() -> void: open_effects(line)))
	line.add_child(Form.button("+ Lends", func() -> void: open_skills(line)))
	_emblem_button = Form.button("Emblem", func() -> void: open_emblems(_emblem_button))
	line.add_child(_emblem_button)
	var scopes := HFlowContainer.new()
	scopes.add_theme_constant_override(&"h_separation", 2)
	does.add_child(scopes)
	for s in SCOPES:
		chips["scope:" + s] = _chip(scopes, String(s), Ui.GOLD, func() -> void: set_scope(s))
	_lines = VBoxContainer.new()
	does.add_child(_lines)
	if Catalogue.source_run():
		var by := Form.section(box, "Drops from")
		by.add_child(_pick_of(&"Loot", lead().drops, func(v: Variant) -> void: lead().drops = v))
	f.add_child(box)
	f.move_child(box, 0)
	refresh()


# A row of chips, one for each of `values`; one the forge's key hasn't opened is greyed with its lock.
func _row(into: Control, heading: String, what: String, values: Array, pick: Callable, tone: Color) -> void:
	var sec := Form.section(into, heading)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 2)
	flow.add_theme_constant_override(&"v_separation", 1)
	sec.add_child(flow)
	for v: Variant in values:
		var text := str(v).capitalize() if v is String else Skill.roman(int(v))
		var c := _chip(flow, text, tone, func() -> void: pick.call(v))
		chips["%s:%s" % [what, v]] = c
		if not open_to(what, v):
			c.disabled = true
			c.focus_mode = Control.FOCUS_NONE
			c.modulate.a = 0.4
			c.tooltip_text = "Key"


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


# Puts every chip as the item is now, and the lines of what it does.
func refresh() -> void:
	var it: Item = item
	if it == null or form == null:
		return
	for k: String in chips:
		var c: Button = chips[k]
		if not is_instance_valid(c):
			continue
		var kind_of := k.get_slice(":", 0)
		var v := k.get_slice(":", 1)
		c.set_pressed_no_signal(str(it.get(kind_of)) == v)
		if kind_of == "scope":
			c.disabled = it.emblem == &""  # (a scope is of an emblem)
	if _emblem_button and is_instance_valid(_emblem_button):
		_emblem_button.text = "Emblem: %s" % _word(it.emblem) if it.emblem != &"" else "Emblem"
	if _lines and is_instance_valid(_lines):
		for c in _lines.get_children():
			c.queue_free()
		for e in it.effects:
			_lines.add_child(Form.label(e.title() if e else "None", &"Muted"))
		for s in it.skills:
			if s and not s.is_equipment():
				_lines.add_child(Form.label("Lends %s" % s.title(), &"Muted"))


# --- Preview, Try it, Save

func draw_preview(box: VBoxContainer) -> void:
	refresh()
	var it: Item = item
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 4)
	box.add_child(head)
	var pic := TextureRect.new()
	pic.name = &"Icon"
	pic.texture = icon_of(it)
	pic.custom_minimum_size = Vector2(32, 32)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(pic)
	var who := VBoxContainer.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who)
	who.add_child(Form.label(it.name if it.name != "" else "Unnamed", &"Title"))
	who.add_child(Form.label("%s %s, rank %s" % [it.rarity.capitalize(), it.slot, Skill.roman(it.ranked())], &"Muted"))
	var text := Form.label(it.describe(), &"")
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(text)
	_trial_controls(box)


# Its icon as the Icon tab has it, else the game's placeholder (its mark).
func icon_of(it: Item) -> Texture2D:
	var o := icon_owner()
	var img := IconBuilder.read(&"item", o.id) if not o.is_empty() else null
	if img == null:
		img = IconBuilder.placeholder(it.name.left(2) if it.name != "" else "?")
	return ImageTexture.create_from_image(img)


func _trial_controls(box: VBoxContainer) -> void:
	var t := Form.section(box, "Try it with")
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 3)
	t.add_child(row)
	row.add_child(_pick_of(&"Role", role, func(v: Variant) -> void:
		role = v
		_changed(&"role")))
	row.add_child(Form.label("lv", &"Muted"))
	Form.spin(row, 1, Unit.MAX_LEVEL, func(v: float) -> void: level = int(v)).set_value_no_signal(level)
	row.add_child(Form.label("vs", &"Muted"))
	Form.spin(row, 1, 8, func(v: float) -> void: foes = int(v)).set_value_no_signal(foes)
	row.add_child(_pick_of(&"Faction", foe_side, func(v: Variant) -> void: foe_side = v))


func _pick_of(cls: StringName, now: Object, then: Callable) -> Fields.Field:
	var held := [now]
	return Fields.make(func() -> Variant: return held[0], func(v: Variant) -> void:
		if v != null:
			held[0] = v
			then.call(v), {type = TYPE_OBJECT, hint = PROPERTY_HINT_RESOURCE_TYPE, hint_string = String(cls)})


# A unit of the trial class at the trial level wearing the item (a consumable sits in its trinket slot, the way a potion is used from it), on the doll the
# Appearance tab shows (the item's own parts dress it: DollLook).
func wearer() -> Unit:
	var u := Battle.from_role(load("res://Factions/lancin.tres"), role, "You")
	u.level = level
	u.doll = preview_doll((item as Item).parts, shown_on)
	if (item as Item).slot == "consumable":
		u.trinket = item
	else:
		u.equip(item)
	return u


# The figure an item is shown on: a prefab figure when any of its parts is a component (it has a sidecar), else the older paperdoll with a human face; on `on`, a body
# type, when the figure has one.
static func preview_doll(parts: Array, on: StringName = &"medium") -> Paperdoll:
	if parts.any(func(p: SpritePart) -> bool: return p != null and not p.info().is_empty()):
		var d: PrefabDoll = (load("res://Dolls/prefab_duelist.tres") as PrefabDoll).duplicate()
		d.body = on
		return d
	var old := Paperdoll.new()
	old.head = load("res://Parts/head/human_tan-ai.tres")
	return old


func try_it() -> void:
	var u := wearer()
	var packed := PackedScene.new()
	packed.pack(u)
	u.free()
	var them := ArenaSide.new()
	them.faction = foe_side
	them.count = foes
	them.level = level
	var mine: Array[PackedScene] = [packed]
	play(Builder.trial(mine, them))


func save_draft() -> String:
	return Builder.write(item, Drafts.drafts() + "/items", Catalogue.id_of(item_name()))


# Add to game: a run from the source writes Items/<id>.tres; a game publishes it as the player's own.
func add_to_project() -> String:
	if not Catalogue.source_run():
		return publish()
	var id := Catalogue.id_of(item_name())
	if _taken(item_name()):
		say("Name taken")
		return ""
	var path := Builder.write(item, ForgeEditor.root + "Items", id)
	if path:
		lead()._from = path
		_publish_icon(id)
		_drop(id)
	return path


# Where it drops from, through item.py loot (text edits: a shared Loot file is never rewritten by a resource saver).
func _drop(id: String) -> void:
	var table: Loot = lead().drops
	if table == null:
		return
	var r := ForgeEditor.loot(id, table.resource_path.get_file().get_basename())
	say("Added" if r.code == 0 else "Not in loot")


# Publishes it to user://content/items/<id>.tres (a player's item: Content finds it as "user:<id>"), after ContentCheck passes.
func publish() -> String:
	if not problems().is_empty():
		return ""
	var path := Builder.write(item, Content.user_dir(&"item"), Catalogue.id_of(item_name()))
	if path:
		lead()._from = path
		_publish_icon(Catalogue.id_of(item_name()))
		Content.refresh()
	return path


# Its icon goes out with it: the Icon tab's art, else its mark as a placeholder (IconBuilder.publish_for).
func _publish_icon(id: String) -> void:
	IconBuilder.publish_for(shell, &"item", id, item_name().left(2))
