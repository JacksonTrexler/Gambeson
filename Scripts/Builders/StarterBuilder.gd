class_name StarterBuilder
extends LookBuilder

# Soulforge's Starter tab (docs/plans/ws3-starter.md, soulforge-2 R79; the roll-in of Entry's starter creation, R6): a new game's starter, side, class,
# name, species, figure, style and temper, each pick a StarterOps verb (the words `god build starter --say` and a recipe use), and the level it starts
# at (Entry's rule). Stats stay the class's: they have no row and no verb. It is its own unit and history, apart from the Unit, Persona and Look tabs
# (lead() is itself), and keeps no draft. Begin starts the game with it (Starter.begin) and goes into the scenario the entry screen had picked.

const TAB_NAME := "Starter"

var enters := true  # Begin goes on into the scenario (a test turns it off)


func lead() -> UnitBuilder:
	return self


func keeps_drafts() -> bool:
	return false


func _others() -> Array[UnitBuilder]:
	return []


func title() -> String:
	return "Starter"


# The entry screen's own defaults: its side, class and name.
func blank() -> Object:
	var d := Starter.lineup()
	return Battle.from_role(d.side, d.role, d.name, _fresh())


func starts() -> Array[Catalogue.Entry]:
	var out: Array[Catalogue.Entry] = []
	for r: Role in Starter.lineup().roles:
		out.append(Catalogue.Entry.new("Class: " + r.name, "", func() -> Unit: return Battle.from_role(item.faction, r, item.nick, _fresh())))
	return out


func ops_for(o: Object, h: ForgeLog) -> Ops:
	return StarterOps.new(o, h)


func form_options() -> Dictionary:
	return {only = []}


func expanded() -> Array[StringName]:
	return []


# The name box is the starter's name: the `name` verb (a blank one is the lineup's default, as Entry's is).
func set_item_name(t: String) -> void:
	var n := t.strip_edges()
	verb_done(ops().run(&"name", [n if n != "" else str(Starter.lineup().name)]))


func _changed(prop: StringName) -> void:
	if prop != &"name":  # (the verb recorded it)
		super(prop)


func extend_form(f: Form) -> void:
	var u: Unit = item
	var o := ops()
	var who := Form.section(f, "Who", true)
	_verb_chips(who, "Side", o, &"side", func(w: String) -> bool: return u.faction != null and u.faction.resource_path.get_file().get_basename() == w)
	_verb_chips(who, "Class", o, &"class", func(w: String) -> bool: return u.role != null and u.role.resource_path.get_file().get_basename() == w)
	_verb_chips(who, "Temper", o, &"temper", func(w: String) -> bool: return str(u.bio.behaviour if u.bio else "") == w or (w == "none" and (u.bio == null or u.bio.behaviour == &"")))
	var lv := HBoxContainer.new()
	lv.name = "Level"
	var l := Form.label("Level", &"Muted")
	l.custom_minimum_size.x = 58
	lv.add_child(l)
	var sp := SpinBox.new()
	sp.min_value = 1
	sp.max_value = Unit.MAX_LEVEL
	sp.rounded = true
	sp.value = u.level
	sp.value_changed.connect(func(v: float) -> void: say_verb(&"level", [str(int(v))]))
	lv.add_child(sp)
	who.add_child(lv)
	var look := Form.section(f, "Look", true)
	var race := LookSeam.race_of(u)
	_verb_chips(look, "Species", o, &"species", func(w: String) -> bool: return race != null and LookSeam.species_id(race) == StringName(w) or (u.doll is UvDoll and u.doll.species == StringName(w) and race == null))
	var kind := &"folk" if o.folk() else LookSeam.style_of(u)
	_verb_chips(look, "Figure", o, &"figure", func(w: String) -> bool: return StringName(w) == kind)
	var d := o.folk()
	if d:
		_verb_chips(look, "Style", o, &"style", func(w: String) -> bool: return d.style == (&"" if w == "class" else StringName(w)))
		_verb_chips(look, "Preset", o, &"figure", func(w: String) -> bool: return d.figure == SoulOps._presets().get(w, ""), ["folk"])


# Begin: the game starts with this starter (a class is needed).
func begin() -> void:
	var u: Unit = item
	if u.role == null or u.faction == null:
		return
	flush()
	Starter.begin(u, u.level)
	if enters and is_inside_tree():
		Starter.enter(get_tree(), Starter.scenario if Starter.scenario != "" else Play.MUSEUM)


func present() -> void:
	super()
	project_button.visible = false  # (a starter is no content to add: Begin is its end)


func draw_preview(box: VBoxContainer) -> void:
	var u: Unit = item
	if name_box.text != u.nick and not name_box.has_focus():
		name_box.text = u.nick  # (a name said as a verb)
	var go := Button.new()  # first: it stays in view under a tall stage
	go.text = "Begin"
	go.theme_type_variation = &"Primary"
	go.disabled = u.role == null
	go.pressed.connect(begin)
	box.add_child(go)
	UnitStage.mount(box, u)
	box.add_child(Form.label(u.nick if u.nick != "" else "Unnamed", &"Title"))
	box.add_child(Form.label("%s, level %d" % [u.role.name if u.role else "No class", u.level], &"Muted"))
