class_name UnitBuilder
extends Builder

# The unit builder (./gunit): a unit from blank, from any unit scene (Scenes/, a wolf, a knight) or from a class at level 1
# (Battle.from_role()), its fields laid out as a person thinks of a unit - who it is, its stats, its skills (slots, each a skill
# and a rank), its gear, how it acts, what it pretends to be. The preview draws it: the unit card
# (UnitCard, the HUD's own, as a battle would field it: look, name, kind, bars, Defense and the stat hexagon), and each skill's one-line gist. A unit is a scene, so it is
# saved as one, written as every unit scene is (an instance of unit.tscn and its values): a draft in user://builders/units, or
# Scenes/<id>.tscn with Add to game, where arenas and armies find it by its tags (Army.scenes()).
# Try it fields it on your side against foes on a small arena.
#
# Soulforge (Scenes/Forges/soulforge.tscn, docs/plans/w95-soulforge.md): this is its Unit tab. The Persona and Look tabs extend this class and edit the same
# unit and the same history (lead(): the first tab holds the unit; the others borrow its item, history and bars' actions), so one recipe holds
# every pick, each titled by its atom ("Class": "Fighter", "Temper": "Brave"). Add to game publishes to user://content/units (the player's, after
# ContentCheck) and, in a run from the source, writes Scenes/; stats and level are expanded options (behind the Soulkey, open in a debug build).
# Roster mode (R6, R79; docs/plans/ws3-roster.md): edit_roster(i) edits party member Game.roster[i] (its class and Unit.from_dict, as a battle fields it),
# and Save writes what changed back into that entry (Unit.to_dict, the Tavern's `figure` key) and the save. Home's Tavern door and the Party screen open it
# (open_roster()); Start from lists the party first ("Party: Brann"), so any member can be picked from any Soulforge.

const SOULFORGE := "res://Scenes/Forges/soulforge.tscn"
const BLANK := preload("res://Scenes/Builders/blank_unit.tscn")  # unit.tscn and nothing more, as a scene that instances it (see _fresh())
const LAYOUT := [
	"# Who", &"title", &"faction", &"role", &"race", &"level", &"tags", &"god",
	"# Stats", &"max_hp", &"max_energy", &"strength", &"dexterity", &"constitution", &"intelligence", &"wisdom", &"charisma",
			&"movement", &"reach", &"size", &"reserves",
	"# Skills", &"learned", &"innate", &"skill_points", &"extra_slots", &"lore",
	"# Gear", &"armor", &"weapon", &"trinket", &"pack", &"hearts", &"loot",
	"# How it acts", &"behaviour", &"tends", &"strategy", &"intention", &"hunts", &"squad", &"uncontrolled", &"with_player",
	"# What it shows", &"stance", &"shows_level", &"shows_vibe", &"shows_tags", &"shows_adjectives", &"shows_skills",
]

const EXPANDED: Array[StringName] = [&"level", &"max_hp", &"max_energy", &"strength", &"dexterity", &"constitution", &"intelligence", &"wisdom", &"charisma", &"movement", &"reach"]  # free stats and level
const LABELS := {&"role": "Class", &"max_hp": "HP", &"max_energy": "Energy", &"learned": "Skills", &"innate": "Innate", &"nick": "Name", &"title": "Epithet"}

var to_project := Catalogue.source_run()  # Add to game writes Scenes/ (a run from the source); else the player's content (a test turns it off)
var foes := 3
var foe_side: Faction = load("res://Factions/nemes.tres")
var _from := ""  # the scene file it started from: Add to game may write over that one only
var _gid := ""  # the hidden id of the published unit it started from (kept when it is written over that one, a new one else)
var _base := {}  # the unit's state as it started (Start from, a resumed draft): what an expanded option is compared with (Keyed)
var member := -1  # roster mode: the party member (Game.roster index) being edited; -1 otherwise (the lead tab's)
var _member_was := {}  # roster mode: the member's to_dict() as it was opened or last saved (Save writes back only what changed since)

static var roster_next := -1  # the party member the next Soulforge opens on (open_roster()); taken by the first tab as it starts


func kind() -> String:
	return "unit"


func title() -> String:
	return "Soulforge" if shell else super()


func forge_id() -> StringName:
	return super() if shell and shell.forge != &"" else &"soulforge"


# The tab that holds the unit: this one, or (Persona, Look) the first tab of the shell, whose item and history they edit.
func lead() -> UnitBuilder:
	return self


# The other tabs of the shell that edit the same unit.
func _others() -> Array[UnitBuilder]:
	var out: Array[UnitBuilder] = []
	if shell:
		for p: Variant in shell.pages:
			if p is UnitBuilder and p != self and p.lead() == lead():  # (the Starter tab holds a unit of its own)
				out.append(p)
	return out


func starts() -> Array[Catalogue.Entry]:
	var out: Array[Catalogue.Entry] = []
	for i in Game.roster.size():  # the party first: picking one edits that member (roster mode)
		out.append(Catalogue.Entry.new("Party: " + str(Game.roster[i].get("name", "?")), "", func() -> Variant: return null))
	for e in Catalogue.of(&"Role"):
		var r: Role = load(e.path)
		out.append(Catalogue.Entry.new("Class: " + r.name, "", func() -> Unit: return Battle.from_role(load("res://Factions/lancin.tres"), r, r.name, _fresh())))
	out.append_array(Catalogue.units())
	return out


func blank() -> Object:
	var u := _fresh()
	u.faction = load("res://Factions/lancin.tres")
	return u


# A unit instanced as an editor would, so that saving it packs it as every unit scene is written: an instance of unit.tscn with
# what it changes (not a flat copy of unit.tscn's nodes, which would miss later changes to it). unit.tscn itself instanced this way
# packs flat; a scene that instances it packs as an instance of unit.tscn, hence BLANK.
static func _fresh() -> Unit:
	return BLANK.instantiate(PackedScene.GEN_EDIT_STATE_MAIN_INHERITED)


func adopt(o: Object) -> Object:
	_from = (o as PackedScene).resource_path if o is PackedScene else ""
	var u: Unit = (o as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN_INHERITED) if o is PackedScene else o
	if u.nick == "":
		u.nick = String(u.name).capitalize()
	for prop in [&"bio", &"doll"]:  # a scene's own are shared by every unit made from it: the copy edits copies
		if u.get(prop) is Resource:
			u.set(prop, ForgeLog.deep(u.get(prop)))
	_gid = str(u.get_meta(&"gid", ""))  # a copy is a new thing: it takes a hidden id of its own when it is published (the same file keeps its)
	u.remove_meta(&"gid")
	return u


func _start_from(i: int) -> void:
	if lead() != self:
		lead()._start_from(i)  # (its show_item hands the new unit to the other tabs)
		_start_at = i
		return
	if i >= 1 and i <= Game.roster.size():
		edit_roster(i - 1)
		return
	member = -1  # anything else: the forge's own work again, not a party member
	if i == 0:
		_from = ""
		_gid = ""
	super(i)


func item_name() -> String:
	return (item as Unit).nick if item else ""


func set_item_name(t: String) -> void:
	item.nick = t
	if t.validate_node_name() != "":
		item.name = t.validate_node_name()


func form_options() -> Dictionary:
	return {only = LAYOUT, open = ["Who", "Stats", "Skills"], labels = LABELS, shown = _shown, ops = OPS, via = _via}


const OPS := {&"title": &"epithet", &"faction": &"side", &"role": &"class", &"learned": &"learn", &"level": &"level", &"max_hp": &"hp", &"max_energy": &"stat energy",
		&"strength": &"stat str", &"dexterity": &"stat dex", &"constitution": &"stat con", &"intelligence": &"stat int", &"wisdom": &"stat wis", &"charisma": &"stat cha",
		&"movement": &"stat mov", &"reach": &"stat reach", &"tags": &"tag"}  # rows a verb owns (SoulOps, SoulOps_unit): their edits are the verb's ("stat str": the verb and the words before the value)


# The unit's verbs, on the unit and history every tab shares.
func ops() -> SoulOps:
	return ops_for(lead().item, lead().history)


func ops_for(o: Object, h: ForgeLog) -> Ops:
	var s := SoulOps.new(o, h)
	s.stem = LookSeam.stem_of(lead()._from)
	return s


# A verb said from a control (a chip, a row a verb owns): the result; every tab's form then knows the unit as it is.
func _via(verb: StringName, value: Variant) -> Dictionary:
	var o := ops()
	var said := String(verb).split(" ")
	var v := StringName(said[0])
	if not (value is Array or value is Dictionary):
		return verb_done(o.run(v, Array(said.slice(1)) + o.words_of(v, value)))
	var all := {ok = true, why = &"", events = [], near = PackedStringArray(), problems = []}  # a list says what it holds now: the verbs that make it so
	for l: Array in SoulOpsUnit.lines(o, v, value):
		var r := o.run(l[0], l[1])
		all.events.append_array(r.events)
		if not r.ok and all.ok:
			all.ok = false
			all.why = r.why
			all.near = r.near
	return verb_done(all)


func verb_done(r: Dictionary) -> Dictionary:
	if r.ok and not r.events.is_empty():
		if form:
			form.snapshot()
		_changed(StringName(r.events[0].p.get_slice("/", 0)))
		for t: UnitBuilder in [lead()] + lead()._others():  # (a verb may have given or changed its bio: a persona form holds the one it had)
			if t.form and t.form_target() != t.form.target:
				t._make_form()
				t._redraw()
	return r


# A skill list as its skills by name and rank ("Ember Hex II"), a word as a person says it ("Power Hungry"), as a recipe line reads it; the rest as the kit shows it.
static func _shown(_prop: StringName, v: Variant) -> Array:
	var out := []
	if v is StringName and v != &"":
		out.append(String(v).capitalize())
	elif v is Array and not v.is_empty() and v[0] is Slot:
		for s: Slot in v:
			if s.skill:
				out.append("%s %s" % [s.skill.title(), Skill.roman(s.rank)] if s.rank > 1 else s.skill.title())
	return out


func expanded() -> Array[StringName]:
	return EXPANDED


# The expanded options as paths into the unit (a body is the doll's: "doll:body"), off their starting values: such a save is Keyed (R27).
func _keyed() -> bool:
	if lead() != self:
		return lead()._keyed()
	var paths: Array[StringName] = []
	paths.append_array(EXPANDED)
	paths.append(&"doll:body")
	var base := _fresh()
	ForgeLog.set_state(base, _base)
	var default_body := LookSeam.default_body(LookSeam.race_of(item))  # (a body its species has by default is no expanded option)
	var off := paths.any(func(p: StringName) -> bool: return not ForgeLog.same(base.get_indexed(NodePath(p)), item.get_indexed(NodePath(p))) and not (p == &"doll:body" and item.get_indexed(NodePath(p)) == default_body))
	base.free()
	if off:
		Content.mark_keyed(item)
	return off


func show_item(o: Object) -> void:
	var old := item
	super(o)
	if old is Node and old != o and is_instance_valid(old):
		old.free()
	if lead() == self:
		_base = ForgeLog.state(o)
		for t in _others():  # the other tabs edit this one now
			t.item = o
			if t.form:
				t._make_form()
				t._redraw()


func _exit_tree() -> void:
	if lead() == self and item is Node and is_instance_valid(item):
		item.free()


# --- The tabs share one unit and one history

func keeps_drafts() -> bool:
	return lead() == self and member < 0  # (a party member is kept in the roster, never in the forge's draft)


func resume_item(o: Resource) -> Object:
	return adopt(o) if o is PackedScene else o


func _resume() -> Object:
	if lead() == self and roster_next >= 0:
		var i := roster_next
		roster_next = -1
		var u := _member(i)
		if u:
			return u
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
	project_button.visible = lead().member < 0  # a unit is published in a run from the game too (Add to game: user://content/units); a party member is saved to the roster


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
	return super() or (shell.current is UnitBuilder and shell.current.lead() == lead())


func say(t: String) -> void:
	for b in _others():
		b._last = t
	super(t)


func _changed(prop: StringName) -> void:
	if prop == &"name" and lead() != self and lead().form:
		lead().form.note_all()  # (the name is the unit's, whichever tab it is typed from)
	super(prop)
	_resync()


# What the other tabs' forms last knew of the unit is what it is now (an edit made in this tab is in the history already), so none of them records it again.
func _resync() -> void:
	for t in _others():
		if t.form:
			t.form.snapshot()


func _after_history() -> void:
	super()
	_resync()


func new_item() -> void:
	if lead() == self:
		super()
		return
	lead().new_item()
	_use(lead().history)
	item = lead().item
	_start_at = 0
	_after_history()


func _save() -> void:
	if lead() != self:
		lead()._save()
	elif member >= 0:
		var done := save_member()
		if done:
			Feedback.fire(&"forge_save")
		say("Saved" if done else "Not saved")
	else:
		super()


# --- Roster mode: a party member (Game.roster[i])

# Soulforge opens on party member i, its Back going to `from` (Home's Tavern door, the Party screen).
static func open_roster(tree: SceneTree, i: int, from: String) -> void:
	roster_next = i
	ForgeShell.back_to = from
	if tree:
		tree.change_scene_to_file(SOULFORGE)


# Edits party member i from now on: the unit as a battle fields it, a fresh history begun from it. False when there is no such member.
func edit_roster(i: int) -> bool:
	if lead() != self:
		return lead().edit_roster(i)
	flush()
	var u := _member(i)
	if u == null:
		return false
	show_item(u)
	_history_changed()
	me().present()  # (the bars: Start from on the member, no Add to game)
	return true


# Party member i as a unit (its class at level 1, then Unit.from_dict, as Battle._field_party makes it), with a history that starts at it; null for none.
func _member(i: int) -> Unit:
	if i < 0 or i >= Game.roster.size() or not ResourceLoader.exists(str(Game.roster[i].get("role", ""))):
		return null
	var d: Dictionary = Game.roster[i]
	var f: Faction = load(d.faction) if ResourceLoader.exists(str(d.get("faction", ""))) else load("res://Factions/lancin.tres")
	var u := Battle.from_role(f, load(d.role), str(d.get("name", "")), _fresh())
	u.from_dict(d)
	member = i
	_from = ""
	_gid = ""
	_member_was = u.to_dict()
	_start_at = i + 1
	var h := ForgeLog.new()
	h.record(ForgeLog.BASE, ForgeLog.state(u), ForgeLog.state(u), "Start from", ["Party: " + u.nick])
	_use(h)
	return u


# Save in roster mode: what changed since it was opened (or last saved) written into its roster entry (Unit.to_dict(): a look as the Tavern's
# `figure`), the rest of the entry as it was (its bar, anything the forge doesn't edit); the leader's name, class and side are the hero's too. The save.
func save_member() -> bool:
	if lead() != self:
		return lead().save_member()
	if member < 0 or member >= Game.roster.size() or not item is Unit:
		return false
	var now := (item as Unit).to_dict()
	var d: Dictionary = Game.roster[member].duplicate(true)
	for k: Variant in now.keys() + _member_was.keys():
		if not now.has(k):
			d.erase(k)
		elif not _member_was.has(k) or now[k] != _member_was[k]:
			d[k] = now[k]
	Game.roster[member] = d
	_member_was = now
	if member == 0 and not Game.hero.is_empty():  # (Battle.starter() fields the leader from the hero)
		Game.hero.name = (item as Unit).nick
		Game.hero.role = (item as Unit).role
		Game.hero.faction = (item as Unit).faction
	Save.save()
	return true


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


func draw_preview(box: VBoxContainer) -> void:
	var u: Unit = item
	UnitStage.mount(box, u)
	mount_card(box)
	var slots: Array[Slot] = []
	slots.append_array(u.role.innate if u.role else [])
	slots.append_array(u.innate)
	slots.append_array(u.learned)
	for s: Slot in slots:
		if s.skill == null:
			continue
		var row := RichTextLabel.new()
		row.bbcode_enabled = true
		row.fit_content = true
		row.scroll_active = false
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_theme_color_override(&"default_color", Ui.MUTED)
		row.text = "[color=#%s]%s %s[/color]  %s" % [Ui.GOLD.to_html(false), s.skill.title(), Skill.roman(s.rank),
				Glossary.rich(Gist.of(s.skill, s.rank))]
		box.add_child(row)
	_trial_controls(box)
	if OS.is_debug_build() and shell:  # the Tavern screen, a dev tool now (Home's door opens roster mode): its random look, doll files and other rigs
		box.add_child(Form.button("Tavern", func() -> void:
			flush()
			if is_inside_tree():
				get_tree().change_scene_to_file(Tavern.SCENE)))


# The unit as a battle would field it, for the card to show (a unit outside a battle never ran _ready: no HP, Energy or AP yet). Not exported: never saved.
# The HUD's own card (UnitCard.info_for) for the unit in hand, as its own side makes it out, no battle: the one card the Unit, Persona and Look previews share.
func mount_card(box: Control) -> UnitCard:
	var card: UnitCard = load("res://Scenes/UI/unit_card.tscn").instantiate()
	box.add_child(card)
	_fielded(item)
	card.set_info(UnitCard.info_for(item))
	return card


func _fielded(u: Unit) -> void:
	u.hp = u.max_hp
	if not u.runs_on() is Reserve:
		u.energy = u.max_energy
	u.ap = u._pools(false)


func _trial_controls(box: VBoxContainer) -> void:
	var t := Form.section(box, "Try it against")
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 3)
	t.add_child(row)
	Form.spin(row, 1, 8, func(v: float) -> void: foes = int(v)).set_value_no_signal(foes)
	var held := [foe_side]
	row.add_child(Fields.make(func() -> Variant: return held[0], func(v: Variant) -> void:
		if v:
			held[0] = v
			foe_side = v, {type = TYPE_OBJECT, hint = PROPERTY_HINT_RESOURCE_TYPE, hint_string = "Faction"}))


func packed() -> PackedScene:
	var p := PackedScene.new()
	return p if p.pack(item) == OK else null


func check_kind() -> String:
	return "unit"


# ContentCheck's rules on the unit as a scene (its bio needs a look, a side, a temper, an appearance), and a name no other unit has.
func check() -> Array:
	var out: Array = []
	if item_name().strip_edges() == "":
		out.append(ContentCheck.Problem.new("name", "no name"))
		return out
	var p := packed()
	out = ContentCheck.problems("unit", p, publish_path(), others()) if p else [ContentCheck.Problem.new("", "won't load")]
	if _taken(publish_path()) or _taken("res://Scenes/%s.tscn" % Catalogue.id_of(item_name())):
		out.append(ContentCheck.Problem.new("name", "name taken"))
	return out


# Where Add to game writes it from a game's run: the player's units.
func publish_path() -> String:
	return "%s/%s.tscn" % [Content.user_dir(&"unit"), Catalogue.id_of(item_name())]


# Whether a unit is already filed at path that this one did not start from.
func _taken(path: String) -> bool:
	return path != lead()._from and (ResourceLoader.exists(path) or FileAccess.file_exists(path))


func save_draft() -> String:
	var p := packed()
	return Builder.write(p, Drafts.drafts() + "/units", Catalogue.id_of(item.nick), "tscn") if p else ""


# Add to game: the game's own Scenes/ in a run from the source, the player's content (user://content/units) otherwise.
func add_to_project() -> String:
	return write_scene(ForgeEditor.root + "Scenes" if to_project else Content.user_dir(&"unit"))


# Writes it as a unit scene into dir (an instance of unit.tscn, so Army.scenes() finds it) under a hidden id, and joins it to the pool: the path, or "".
func write_scene(dir: String) -> String:
	var id := Catalogue.id_of(item.nick)
	var path := "%s/%s.tscn" % [dir, id]
	if _taken(path):
		say("Name taken")
		return ""
	if path == _from and _gid != "":
		item.set_meta(&"gid", _gid)
	else:
		item.remove_meta(&"gid")
		Content.gid(item)
	var p := packed()
	var out := Builder.write(p, dir, id, "tscn") if p else ""
	if out == "":
		return ""
	_from = out
	_gid = Content.gid(item)
	if dir.begins_with("res://"):
		Army.pool_add(load(out))  # arenas and armies field it from now on, by its tags
	else:
		Content.refresh()
	return out


func try_it() -> void:
	var p := packed()
	if p == null:
		return
	var them := ArenaSide.new()
	them.faction = foe_side
	them.count = foes
	them.level = (item as Unit).level
	var mine: Array[PackedScene] = [p]
	play(Builder.trial(mine, them))
