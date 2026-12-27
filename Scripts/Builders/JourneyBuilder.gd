class_name JourneyBuilder
extends Builder

# Journeyforge's Journey tab (docs/plans/w98-journeyforge.md; the user: "journeyforge (new campaigns / ways to play)"): a Journey (Scripts/Journey.gd) is
# steps in order, each a scenario, an arena or map, or a dungeon, picked from what there is (a Picker: + Step), moved up or down or taken out; a party
# size, a start level (past 1 behind the Journeykey: an expanded option) and modifier tags carried into every arena step. Each change is one event
# ("Step": "Museum", "Move step", "Remove step"). Try it begins the journey (step 1); Home's Venture on plays the next. Save keeps a draft; Add to game
# writes Journeys/<id>.tres in a run from the source, else publishes it to user://content/journeys/ (Content kind journey).

const TAB_NAME := "Journey"
const LAYOUT := ["# Journey", &"party_size", &"start_level", &"carry"]
const LABELS := {&"party_size": "Party", &"start_level": "Start level", &"carry": "Carried"}

var tried := ""  # the scene Try it opened (or, outside a tree, would have)
var add_button: Button
var _steps_box: VBoxContainer


func kind() -> String:
	return "journey"


func title() -> String:
	return "Journey builder"


func starts() -> Array[Catalogue.Entry]:
	var out: Array[Catalogue.Entry] = []
	for p in Content.all(&"journey"):
		var r := Content.load_path(p) as Journey
		if r:
			out.append(Catalogue.Entry.new(r.name if r.name else p.get_file().get_basename(), p, func() -> Resource: return Content.load_path(p)))
	return out


func blank() -> Object:
	return Journey.new()


const OPS := {&"party_size": &"party", &"start_level": &"level", &"carry": &"carry"}  # rows a verb owns (JourneyOps): their edits are the verb's


func form_options() -> Dictionary:
	return {only = LAYOUT, open = ["Journey"], labels = LABELS, ops = OPS, via = _via}


func expanded() -> Array[StringName]:
	return [&"start_level"]


func can_add() -> bool:
	return true


func check() -> Array:
	var out := super()
	if (item as Journey).steps.is_empty():
		out.append(ContentCheck.Problem.new("steps", "no steps"))
	if (item as Journey).steps.has(null):
		out.append(ContentCheck.Problem.new("steps", "step missing"))
	return out


# --- Steps

# Everything a step can be, for the Picker: scenarios, arenas and maps (ArenaSetup: presets and Worldforge maps), dungeons; each tagged by what it is.
static func step_entries() -> Array[Catalogue.Entry]:
	var out: Array[Catalogue.Entry] = []
	for s in Scenario.all():
		out.append(Catalogue.Entry.new(s.name, s.resource_path, func() -> Resource: return s).set_tags([&"scenario"]))
	for e in Catalogue.of(&"ArenaSetup"):
		out.append(e.set_tags([&"arena"]))
	for f in Catalogue.files("res://Dungeons", ".tres"):
		var p := "res://Dungeons/" + f
		var d := load(p) as Dungeon
		if d:
			out.append(Catalogue.Entry.new(d.name, p, func() -> Resource: return d).set_tags([&"dungeon"]))
	return out


func open_steps() -> Picker:
	return Picker.open(add_button, step_entries(), func(e: Catalogue.Entry) -> void: add_step(e.get_value()), {scope = &"Step"})


func add_step(r: Resource) -> void:
	if r == null:
		return
	var word := JourneyOps.word_of(r)
	if word != "":
		say_verb(&"step", [word])
		return
	var j: Journey = item  # (an inline step, Put in journey's copy: no word says it)
	j.steps.append(r)
	_steps_event("Step", [Journey.step_name(r)])


func move_step(i: int, by: int) -> void:
	var n := (item as Journey).steps.size()
	if i >= 0 and i < n and i + by >= 0 and i + by < n:
		say_verb(&"move", [i + 1, i + by + 1])


func remove_step(i: int) -> void:
	say_verb(&"unstep", [i + 1])


func _steps_event(title_word: String, values: Array) -> void:
	history.seal()
	form.atom(&"steps", title_word, values)
	history.seal()
	_list_steps()


# --- Verbs

func ops_for(o: Object, h: ForgeLog) -> Ops:
	return JourneyOps.new(o, h)


func ops() -> JourneyOps:
	return ops_for(item, history)


# The name box says the name verb; typing a key at a time folds into one event.
func set_item_name(t: String) -> void:
	if item == null or t == item_name():
		return
	if history == null:
		item.name = t
		return
	if ops().run(&"name", Array(t.split(" ", false))).ok and not history.events.is_empty():
		history.fold_last()
	if form:
		form.snapshot()


# Says a verb from a control: its one event, then the form and preview as the journey is now.
func say_verb(verb: StringName, words: Array) -> Dictionary:
	history.seal()
	var r := verb_done(ops().run(verb, words))
	history.seal()
	return r


func _via(verb: StringName, value: Variant) -> Dictionary:
	return verb_done(ops().run_value(verb, value))


func verb_done(r: Dictionary) -> Dictionary:
	if r.ok and not r.events.is_empty():
		if form:
			form.snapshot()
		_changed(StringName(r.events[0].p.get_slice("/", 0)))
		_list_steps()
	return r


# The Words box is the Scenario tab's; here a line said is `say_words` (an agent's `god build journey --say`).
func say_words(text: String) -> Dictionary:
	var o := ops()
	var r := o.say(text)
	if not r.events.is_empty():
		verb_done({ok = true, events = r.events})
	return r


func extend_form(f: Form) -> void:
	_steps_box = Form.section(f, "Steps")
	f.move_child(_steps_box.get_parent().get_parent(), 0)
	_list_steps()


func _list_steps() -> void:
	if _steps_box == null:
		return
	for c in _steps_box.get_children():
		_steps_box.remove_child(c)
		c.queue_free()
	var j: Journey = item
	for i in j.steps.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 3)
		var l := Form.label("%d  %s" % [i + 1, Journey.step_name(j.steps[i])], &"")
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		row.add_child(l)
		var up := Form.button("Up", move_step.bind(i, -1))
		up.disabled = i == 0
		row.add_child(up)
		var down := Form.button("Down", move_step.bind(i, 1))
		down.disabled = i == j.steps.size() - 1
		row.add_child(down)
		var out := Form.button("x", remove_step.bind(i))
		out.tooltip_text = "Remove"
		row.add_child(out)
		_steps_box.add_child(row)
	add_button = Fields._trigger("+ Step")
	add_button.pressed.connect(open_steps)
	var mark := form.mark_for(&"steps") if form else null
	var last := HBoxContainer.new()
	add_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	last.add_child(add_button)
	if mark:
		last.add_child(mark)
	_steps_box.add_child(last)


# --- Preview, Try it, Save

func draw_preview(box: VBoxContainer) -> void:
	var j: Journey = item
	box.add_child(Form.label(j.name if j.name else "Journey", &"Title"))
	for i in j.steps.size():
		var r := j.steps[i]
		box.add_child(Form.label("%d  %s" % [i + 1, Journey.step_name(r)], &""))
		var goal := Journey.step_goal(r)
		if goal:
			box.add_child(Form.label("    " + goal, &"Muted"))
	var party := "Party %d" % j.party_size if j.party_size > 0 else "Party as is"
	box.add_child(Form.label("%s  Level %d+" % [party, j.start_level], &"Muted"))
	if not j.carry.is_empty():
		box.add_child(Form.label("Carried: " + ", ".join(PackedStringArray(j.carry)), &"Muted"))


# Begins a copy of the journey: step 1 opens (the starter set out as Venture on does), coming back here from the battle's menu.
func try_it() -> void:
	if not Game.hero.is_empty():
		Home.set_out()
	tried = (ForgeLog.deep(item) as Journey).begin()
	if tried and play_scene and is_inside_tree():
		get_tree().scene_changed.connect(Builder._menu_back.bind(shell.scene_file_path if shell else scene_file_path), CONNECT_ONE_SHOT)
		Play.go(get_tree(), tried)


func save_draft() -> String:
	return Builder.write(item, Drafts.drafts() + "/journeys", Catalogue.id_of(item_name()))


func add_to_project() -> String:
	if Catalogue.source_run():
		return Builder.write(item, str(Content.KINDS[&"journey"].res).replace("res://", ForgeEditor.root), Catalogue.id_of(item_name()))
	return publish()


# Publishes it to user://content/journeys/<id>.tres once nothing is bad.
func publish() -> String:
	if not problems().is_empty():
		return ""
	var p := Builder.write(item, Content.user_dir(&"journey"), Catalogue.id_of(item_name()))
	Content.refresh()
	return p
