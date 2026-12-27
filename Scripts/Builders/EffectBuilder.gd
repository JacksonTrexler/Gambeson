class_name EffectBuilder
extends Builder

# The Status tab of Skillforge (docs/plans/w95-skillforge.md): a status is an Effect (Effects/<id>.tres), a stat it moves by an amount while it lasts, the
# tags it counts for and bears. Start from any status there is; the stat is a searchable pick (its title, the Effect.TITLES word); the preview is the
# one line the game shows (Effect.describe) at the rank picked. Try it puts it on a foe with a one-skill unit; "Put on skill" copies it onto the Skill
# tab's skill. Save keeps a draft; Add to game writes Effects/<id>.tres in a run from the source, else publishes it to user://content/effects/ (R9).

const TAB_NAME := "Status"  # the shell's tab
const STATS_FIRST := "strength"  # what a blank status moves until a stat is picked

var rank := 1
var role: Role = load(SkillBuilder.ADVENTURER)
var level := 5
var foes := 2
var foe_side: Faction = load("res://Factions/nemes.tres")
var stat_button: Button
var _came_from := ""
var _line: Label


func kind() -> String:
	return "effect"


func title() -> String:
	return "Status builder"


func check_kind() -> String:
	return "effect"


func starts() -> Array[Catalogue.Entry]:
	return Catalogue.of(&"Effect")


func blank() -> Object:
	var e := Effect.new()
	e.stat = STATS_FIRST
	_came_from = ""
	return e


func adopt(o: Object) -> Object:
	var e: Effect = super(o)
	_came_from = e.name
	return e


func form_options() -> Dictionary:
	return {open = [""], skip = [&"name", &"stat"]}  # its name is the top bar's, its stat a pick of its own


func can_add() -> bool:
	return true


func icon_owner() -> Dictionary:
	var id := Catalogue.id_of(item_name())
	if id == "":
		return {}
	return {kind = &"effect", id = id if IconBuilder.source else Content.PREFIX + id, tags = (item as Effect).tags, mark = item_name().left(2)}


# ContentCheck's effect rules, and a name that is new (a copy of a shipped status may keep its own).
func check() -> Array:
	var out := super()
	var n := item_name().strip_edges()
	if n == "":
		out.append(ContentCheck.Problem.new("name", "no name"))
	elif Content.path_of(&"effect", Catalogue.id_of(n)) != "" and _came_from.to_lower() != n.to_lower():
		out.append(ContentCheck.Problem.new("name", "name taken"))
	return out


# --- The stat

# The stats an Effect can move, as the script's own enum lists them.
static func stats() -> PackedStringArray:
	for p in Form.properties(Effect.new()):
		if p.name == "stat":
			return String(p.hint_string).split(",")
	return PackedStringArray()


# The Picker over the stats: searchable by the stat's word and its title.
func open_stats() -> Picker:
	var all: Array[Catalogue.Entry] = []
	for st in stats():
		var e := Catalogue.Entry.new(Effect.TITLES.get(st, st.capitalize()), "", func() -> String: return st)
		e.id = st
		all.append(e)
	return Picker.open(stat_button, all, func(e: Catalogue.Entry) -> void: set_stat(e.id), {scope = &"Stat", current = (item as Effect).stat})


func set_stat(st: String) -> void:
	(item as Effect).stat = st
	form.atom(&"stat", "Stat", [(item as Effect).title()])
	_stat_text()


func _stat_text() -> void:
	if stat_button:
		stat_button.text = (item as Effect).title()


func extend_form(f: Form) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	var l := Form.label("Stat", &"Muted")
	l.custom_minimum_size.x = 58
	row.add_child(l)
	stat_button = Fields._trigger("")
	stat_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_button.pressed.connect(open_stats)
	row.add_child(stat_button)
	var box := Form.section(f, "Status")
	box.add_child(row)
	f.move_child(box.get_parent().get_parent(), 0)
	_stat_text()


# --- Preview, Try it, Save

func draw_preview(box: VBoxContainer) -> void:
	var e: Effect = item
	var ranks := HBoxContainer.new()
	ranks.add_theme_constant_override(&"separation", 1)
	ranks.add_child(Form.label("Rank", &"Muted"))
	for r in range(1, 6):
		var b := Button.new()
		b.text = Skill.roman(r)
		b.toggle_mode = true
		b.button_pressed = r == rank
		b.pressed.connect(func() -> void:
			rank = r
			_changed(&"rank"))
		ranks.add_child(b)
	box.add_child(ranks)
	_line = Form.label(e.describe(rank), &"")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_line)
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 3)
	if skill_builder():
		row.add_child(Form.button("Put on skill", put_on_skill))
	box.add_child(row)


# The Skill tab's builder in the shell this tab is in (null outside one).
func skill_builder() -> SkillBuilder:
	if shell:
		for p in shell.pages:
			if p is SkillBuilder:
				return p
	return null


# Copies the status onto the skill being built.
func put_on_skill() -> void:
	var sb := skill_builder()
	if sb:
		sb.take_effect(item)
		say("On the skill")


# A one-skill unit that puts the status on what it hits.
func trial_skill() -> Skill:
	var s := Skill.new()
	s.name = "Trial"
	s.ap = 1.0
	s.radius = 4.0
	s.turns = 3
	s.tags.assign([&"martial"])
	s.effects.append(ForgeLog.deep(item))
	return s


func try_it() -> void:
	play(SkillBuilder.arena_for(trial_skill(), role, level, rank, foes, foe_side))


func save_draft() -> String:
	return Builder.write(item, Drafts.drafts() + "/effects", Catalogue.id_of(item_name()))


func add_to_project() -> String:
	if Catalogue.source_run():
		return Builder.write(item, ForgeEditor.root + "Effects", Catalogue.id_of(item_name()))
	return publish()


# Publishes it to user://content/effects/<id>.tres, after ContentCheck passes.
func publish() -> String:
	if not problems().is_empty():
		return ""
	return Builder.write(item, Content.user_dir(&"effect"), Catalogue.id_of(item_name()))
