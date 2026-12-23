class_name UnitBuilder
extends Builder

# The unit builder (./gunit): a unit from blank, from any unit scene (Scenes/, a wolf, a knight) or from a class at level 1
# (Battle.from_role()), its fields laid out as a person thinks of a unit - who it is, its stats, its skills (slots, each a skill
# and a rank), its gear, how it acts, what it pretends to be. The preview draws it: its look, its stats on the hexagon
# (StatHexagon, as the HUD reads them), HP, Defense, AP and move, and each skill's one-line gist. A unit is a scene, so it is
# saved as one, written as every unit scene is (an instance of unit.tscn and its values): a draft in user://builders/units, or
# Scenes/<id>.tscn with Add to game, where arenas and armies find it by its tags (Army.scenes()).
# Try it fields it on your side against foes on a small arena.

const BLANK := preload("res://Scenes/Builders/blank_unit.tscn")  # unit.tscn and nothing more, as a scene that instances it (see _fresh())
const LAYOUT := [
	"# Who", &"title", &"faction", &"role", &"race", &"level", &"tags", &"look", &"vibe", &"aura", &"god",
	"# Stats", &"max_hp", &"max_energy", &"strength", &"dexterity", &"constitution", &"intelligence", &"wisdom", &"charisma",
			&"movement", &"reach", &"size", &"reserves",
	"# Skills", &"learned", &"innate", &"skill_points", &"extra_slots", &"lore",
	"# Gear", &"armor", &"weapon", &"trinket", &"pack", &"hearts", &"loot",
	"# How it acts", &"bio", &"behaviour", &"tends", &"strategy", &"intention", &"hunts", &"squad", &"uncontrolled", &"with_player",
	"# What it shows", &"stance", &"shows_level", &"shows_vibe", &"shows_tags", &"shows_adjectives", &"shows_skills",
]

var foes := 3
var foe_side: Faction = load("res://Factions/nemes.tres")
var _from := ""  # the scene file it started from: Add to game may write over that one only


func kind() -> String:
	return "unit"


func forge_id() -> StringName:
	return super() if shell and shell.forge != &"" else &"soulforge"


func starts() -> Array[Catalogue.Entry]:
	var out: Array[Catalogue.Entry] = []
	for e in Catalogue.of(&"Role"):
		var r: Role = load(e.path)
		out.append(Catalogue.Entry.new("Class: " + r.name, "", func() -> Unit: return Battle.from_role(load("res://Factions/lancin.tres"), r, r.name, _fresh())))
	out.append_array(Catalogue.units())
	return out


func blank() -> Object:
	_from = ""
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
	return u


func item_name() -> String:
	return (item as Unit).nick if item else ""


func set_item_name(t: String) -> void:
	item.nick = t
	if t.validate_node_name() != "":
		item.name = t.validate_node_name()


func form_options() -> Dictionary:
	return {only = LAYOUT, open = ["Who", "Stats", "Skills"]}


func show_item(o: Object) -> void:
	var old := item
	super(o)
	if old is Node and old != o and is_instance_valid(old):
		old.free()


func _exit_tree() -> void:
	if item is Node and is_instance_valid(item):
		item.free()


func draw_preview(box: VBoxContainer) -> void:
	var u: Unit = item
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 4)
	box.add_child(head)
	var pic := TextureRect.new()
	pic.texture = u.look if u.look else (u.role.look if u.role else null)
	pic.custom_minimum_size = Vector2(32, 32)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(pic)
	var who := VBoxContainer.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who)
	who.add_child(Form.label(u.nick if u.nick else "Unnamed", &"Title"))
	var race: Race = u.race if u.race else (u.role.race if u.role else null)
	var kind_line := " ".join(PackedStringArray([race.name if race else "", u.role.name if u.role else ""])).strip_edges()
	who.add_child(Form.label("Lv %d %s" % [u.lv(), kind_line if kind_line else ", ".join(u.tags)], &"Muted"))
	if u.faction:
		var side := Form.label(u.faction.name, &"Muted")
		side.add_theme_color_override(&"font_color", u.faction.primary)
		who.add_child(side)
	var nums := HBoxContainer.new()
	nums.add_theme_constant_override(&"separation", 6)
	box.add_child(nums)
	for pair: Array in [["HP", u.max_hp + u.level_hp(), Unit.HP_COLOR], ["DF", u.defense(), Ui.MOVE], ["AP", u.full_ap(), Ui.GOLD],
			["MV", snappedf(u.walk_range(), 0.1), Ui.MOVE]]:
		var l := Form.label("%s %s" % [pair[0], Skill.num(pair[1]) if pair[1] is float else str(pair[1])], &"")
		l.add_theme_color_override(&"font_color", pair[2])
		nums.add_child(l)
	var hex := StatHexagon.new()
	hex.custom_minimum_size = Vector2(70, 60)
	var stats := {}
	for k: StringName in [&"strength", &"dexterity", &"constitution", &"intelligence", &"wisdom", &"charisma"]:
		stats[k] = u.get(k)
	hex.set_stats(stats)
	box.add_child(hex)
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


func save_draft() -> String:
	var p := packed()
	return Builder.write(p, DRAFTS + "/units", Catalogue.id_of(item.nick), "tscn") if p else ""


func add_to_project() -> String:
	var id := Catalogue.id_of(item.nick)
	var path := "res://Scenes/%s.tscn" % id
	if ResourceLoader.exists(path) and path != _from:
		say("Name taken")
		return ""
	var p := packed()
	var out := Builder.write(p, "res://Scenes", id, "tscn") if p else ""
	if out:
		Army.pool_add(load(out))  # arenas and armies field it from now on, by its tags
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
