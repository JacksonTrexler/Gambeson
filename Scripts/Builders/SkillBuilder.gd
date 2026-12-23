class_name SkillBuilder
extends Builder

# The skill builder (./gskill): a skill from blank or from any skill there is, every field of Skill.gd in its export groups (the
# active part, channel, heal, area, trap...), its effects and behaviours added from what exists (Effects/, Behaviours/, each
# behaviour's own settings in place). The preview is the skill as a unit holding it sees it: the skills screen's own detail
# (SkillDetail: its gist, spec chips, the full text with its terms) at the rank picked. Try it puts a unit of
# the class picked, with the skill learned and on its bar, against foes on a small arena. Save keeps it as a draft
# (user://builders/skills); Add to game writes Skills/<id>.tres, and with "Teach class" ticked, adds it to the
# class's options. In a game (not a run from the source) Add to game publishes it to user://content/skills/ as the player's own skill (R9).
# The Skill tab of Skillforge: SkillCompose puts the atoms a skill is made of (damage type, intensity with its price, a pattern, behaviours with their hooks,
# the icon) above the form as chips, each pick one ForgeLog event titled by its atom. Its hand price, balance knobs and `ai` are expanded options.

const ADVENTURER := "res://Roles/adventurer.tres"

var rank := 1  # the rank the preview and Try it use
var role: Role = load(ADVENTURER)
var level := 5
var foes := 2
var foe_side: Faction = load("res://Factions/nemes.tres")
var teach := false  # Add to game also puts it in role's options
var _came_from := ""  # the shown name of the skill it was copied from: it may keep that name only if it is that skill
var _origin: Skill  # that skill as it was copied: what a Keyed save is measured against (a copy keeps the options its original has)
var compose: SkillCompose


func kind() -> String:
	return "skill"


func starts() -> Array[Catalogue.Entry]:
	return Catalogue.of(&"Skill")


func blank() -> Object:
	var s := Skill.new()
	s.costs = "even"  # priced by the cost calculator; a hand price is an expanded option
	s.radius = 1.0
	s.tags.assign([&"martial"])
	_came_from = ""
	_origin = null
	return s


func adopt(o: Object) -> Object:
	var s: Skill = super(o)
	s.ai = false  # a person is making it now: its name is theirs (CLAUDE.md: ?? marks only an AI's names)
	s.name = s.name.trim_suffix(" ??")
	_came_from = s.name
	_origin = ForgeLog.deep(s)
	return s


func set_item_name(t: String) -> void:
	item.name = t


func defaults() -> Object:
	if _origin:
		return _origin
	var came := _came_from  # (blank() forgets where it came from)
	var s := blank()
	_came_from = came
	return s


func form_options() -> Dictionary:
	return {open = ["", "Terms"], skip = [&"name"]}  # its name is the top bar's


func forge_id() -> StringName:
	return super() if shell and shell.forge != &"" else &"skillforge"


func expanded() -> Array[StringName]:
	return [&"ap", &"cost", &"scaling", &"no_density", &"ai"]  # the hand price, the balance knobs and the density waiver, and the AI mark


func check_kind() -> String:
	return "skill"


# Other player skills' shown names (a copy of one may keep its name).
func others() -> Array:
	var out: Array = []
	var mine := check_path()
	for path in Content.all(&"skill"):
		if Content.is_player(path) and path != mine:
			var s := Content.load_path(path) as Skill
			if s:
				out.append(s.name)
	return out


# ContentCheck's rules, except that a copy of a shipped skill may keep the name it came with (it is that skill, edited).
func check() -> Array:
	var out := super()
	if _came_from != "" and ContentCheck.bare(item.name).to_lower() == ContentCheck.bare(_came_from).to_lower():
		out = out.filter(func(p: ContentCheck.Problem) -> bool: return p.word != "name taken")
	return out


# The atoms as chips above the form.
func extend_form(f: Form) -> void:
	compose = SkillCompose.new(self)
	f.add_child(compose)
	f.move_child(compose, 0)


func can_add() -> bool:
	return true  # a run from the source writes the game's folder, a game publishes the player's own


# Its icon's owner, for the Icon tab: {kind, id, tags, mark} (the id is the player's before a skill it saves to user://), {} while it has no name.
func icon_owner() -> Dictionary:
	var id := Catalogue.id_of(item_name())
	if id == "":
		return {}
	return {kind = &"skill", id = id if IconBuilder.source else Content.PREFIX + id, tags = (item as Skill).tags, mark = (item as Skill).mark()}


func draw_preview(box: VBoxContainer) -> void:
	var s: Skill = item
	SkillTerms.forget(s)
	if compose and is_instance_valid(compose):
		compose.refresh()
	var ranks := HBoxContainer.new()
	ranks.add_theme_constant_override(&"separation", 1)
	ranks.add_child(Form.label("Rank", &"Muted"))
	for r in range(1, maxi(s.max_rank, 5) + 1):
		var b := Button.new()
		b.text = Skill.roman(r)
		b.toggle_mode = true
		b.button_pressed = r == rank
		b.pressed.connect(func() -> void:
			rank = r
			_changed(&"rank"))
		ranks.add_child(b)
	box.add_child(ranks)
	var u := holder()
	var detail := SkillDetail.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL  # its text takes the room the card has
	box.add_child(detail)
	detail.show_skill(u, s, false, false)
	detail.tree_exited.connect(u.free)
	_trial_controls(box)


# A unit of the trial class at the trial level holding the skill at the preview rank (the preview's and Try it's).
func holder() -> Unit:
	return holding(item, role, level, rank)


static func holding(s: Skill, as_role: Role, at_level: int, at_rank: int) -> Unit:
	var u := Battle.from_role(load("res://Factions/lancin.tres"), as_role, "You")
	u.level = at_level
	var slot := Slot.new()
	slot.skill = s
	slot.rank = at_rank
	u.learned.append(slot)
	if s.fits_bar():
		u.hotbar.append(s)
	return u


func _trial_controls(box: VBoxContainer) -> void:
	var t := Form.section(box, "Try it with")
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 3)
	t.add_child(row)
	row.add_child(_pick(&"Role", role, func(v: Variant) -> void:
		role = v
		_changed(&"role")))
	row.add_child(Form.label("lv", &"Muted"))
	Form.spin(row, 1, Unit.MAX_LEVEL, func(v: float) -> void: level = int(v)).set_value_no_signal(level)
	row.add_child(Form.label("vs", &"Muted"))
	Form.spin(row, 1, 8, func(v: float) -> void: foes = int(v)).set_value_no_signal(foes)
	row.add_child(_pick(&"Faction", foe_side, func(v: Variant) -> void: foe_side = v))
	if Catalogue.source_run():
		var learn := CheckBox.new()
		learn.text = "Teach class"
		learn.button_pressed = teach
		learn.toggled.connect(func(on: bool) -> void: teach = on)
		t.add_child(learn)


func _pick(cls: StringName, now: Object, then: Callable) -> Fields.Field:
	var held := [now]
	return Fields.make(func() -> Variant: return held[0], func(v: Variant) -> void:
		if v != null:
			held[0] = v
			then.call(v), {type = TYPE_OBJECT, hint = PROPERTY_HINT_RESOURCE_TYPE, hint_string = String(cls)})


func save_draft() -> String:
	return Builder.write(item, DRAFTS + "/skills", Catalogue.id_of(item.name))


# Add to game: a run from the source writes Skills/<id>.tres (and teaches the class); a game publishes it as the player's own.
func add_to_project() -> String:
	if not Catalogue.source_run():
		return publish()
	var id := Catalogue.id_of(item.name)
	if ResourceLoader.exists("res://Skills/%s.tres" % id) and _came_from.to_lower() != item.name.to_lower():
		say("Name taken")
		return ""
	var path := Builder.write(item, "res://Skills", id)
	if path and teach and role:
		var saved: Skill = load(path)
		if saved not in role.options:
			role.options.append(saved)
			ResourceSaver.save(role, role.resource_path)
	return path


# Publishes it to user://content/skills/<id>.tres (a player's skill: Content finds it as "user:<id>"), after ContentCheck passes.
func publish() -> String:
	if not problems().is_empty():
		return ""
	return Builder.write(item, Content.user_dir(&"skill"), Catalogue.id_of(item.name))


# A status put on the skill (a copy: the skill keeps its own), as one event titled by the status.
func take_effect(e: Effect) -> void:
	(item as Skill).effects.append(ForgeLog.deep(e))
	form.atom(&"effects", "Status", [Catalogue.name_of(e)])


func try_it() -> void:
	play(arena_for(item, role, level, rank, foes, foe_side))


# A small arena for a skill: a unit of `as_role` holding it against `count` of a faction.
static func arena_for(s: Skill, as_role: Role, at_level: int, at_rank: int, count: int, against: Faction) -> ArenaSetup:
	var u := holding(s, as_role, at_level, at_rank)
	var packed := PackedScene.new()
	packed.pack(u)
	u.free()
	var them := ArenaSide.new()
	them.faction = against
	them.count = count
	them.level = at_level
	var mine: Array[PackedScene] = [packed]
	return Builder.trial(mine, them)
