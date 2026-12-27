class_name ScenarioTab
extends Builder

# Journeyforge's Scenario tab (docs/plans/w98-journeyforge.md; forges.md L6): a Scenario (Scripts/Scenario.gd) as the start screen and a journey's steps list
# it: a name, the scene it plays (a map or a screen; none: its arena), an arena, an icon and its objective in a few goal words (R18: never an instruction).
# Start from any scenario there is; "Put in journey" adds it as a step of the Journey tab's journey. Try it plays it. Add to game writes Scenarios/<id>.tres
# in a run from the source, else publishes it to user://content/scenarios/, where the start screen and the Journey tab find it.
# Verbs (ScenarioOps, docs/plans/wt3-scenario.md): the Map picker, the Sides card, the goal row, the objective marks on the map picture and the Words box
# each say a verb, so a click and `god build scenario --say "map duel"` make the same Scenario and the same recipe. Marks carry no rule yet (forges D3).
# Its drafts' kind is "way" (a way to play): Worldforge's Map tab (ScenarioBuilder) already keeps its drafts as "scenario".

const TAB_NAME := "Scenario"
const LAYOUT := ["# Scenario", &"icon", &"objective"]  # (its map and sides are the Plays and Sides cards: verbs)
const GOAL_WORDS := 5  # an objective longer than this many words is marked: goal words, not a sentence

static var res_root := "res://"  # where "res://" paths are written (god build --to points it at a folder of its own)
const CELL_PX := 4  # a map cell's size in the marks picture
const MARK := Color("#ffd23f")

var tried := ""  # the scene Try it opened (or, outside a tree, would have)
var scene_button: Button
var _came_from := ""
var _words_note := ""  # what the Words box last refused, with the nearest words
var _words_label: Label


func kind() -> String:
	return "way"


func title() -> String:
	return "Scenario builder"


func starts() -> Array[Catalogue.Entry]:
	var out: Array[Catalogue.Entry] = []
	for s in Scenario.all():
		out.append(Catalogue.Entry.new(s.name, s.resource_path, func() -> Resource: return s))
	return out


func blank() -> Object:
	_came_from = ""
	var s := Scenario.new()
	s.rank = 10
	return s


func adopt(o: Object) -> Object:
	var s: Scenario = super(o)
	_came_from = s.name
	return s


const OPS := {&"objective": &"goal"}  # rows a verb owns (ScenarioOps): their edits are the verb's


func form_options() -> Dictionary:
	return {only = LAYOUT, open = ["Scenario"], ops = OPS, via = _via}


func can_add() -> bool:
	return true


func check_path() -> String:
	return "%s/%s.tres" % [Content.user_dir(&"scenario"), Catalogue.id_of(item_name())]


func check() -> Array:
	var out := super()
	var s: Scenario = item
	var n := item_name().strip_edges()
	if n != "" and _came_from.to_lower() != n.to_lower() and Scenario.all().any(func(o: Scenario) -> bool: return o.name.to_lower() == n.to_lower()):
		out.append(ContentCheck.Problem.new("name", "name taken"))
	if s.scene == "" and s.arena == null:
		out.append(ContentCheck.Problem.new("scene", "nothing to play"))
	elif s.scene != "" and not ResourceLoader.exists(s.scene):
		out.append(ContentCheck.Problem.new("scene", "no such scene"))
	if s.objective.strip_edges() == "":
		out.append(ContentCheck.Problem.new("objective", "no goal", "warn"))
	elif s.objective.split(" ", false).size() > GOAL_WORDS or s.objective.strip_edges().ends_with("."):
		out.append(ContentCheck.Problem.new("objective", "too wordy", "warn"))
	return out


# --- The scene

# What a scenario can play: every scene the game's scenarios and dungeons open (maps and the arena's setup screen), by name.
static func scenes() -> Array[Catalogue.Entry]:
	var seen := {}
	for s in Scenario.all():
		if s.scene:
			seen[s.scene] = true
	for f in Catalogue.files("res://Dungeons", ".tres"):
		var d := load("res://Dungeons/" + f) as Dungeon
		if d and d.scene:
			seen[d.scene] = true
	var out: Array[Catalogue.Entry] = []
	for p: String in seen:
		out.append(Catalogue.Entry.new(scene_word(p), p, func() -> String: return p).set_tags([&"map" if Play.is_map(p) else &"screen"]))
	return out


static func scene_word(p: String) -> String:
	return p.get_file().get_basename().capitalize() if p else "Arena"


func open_scenes() -> Picker:
	var o := ops()
	var all: Array = []
	for id: String in o.words_for(&"map", 0):
		var e := Catalogue.Entry.new(o.shown(&"map", id), id, func() -> String: return id)
		e.id = id
		e.pin = id == "arena"
		all.append(e)
	return Picker.open(scene_button, all, func(e: Catalogue.Entry) -> void: say_verb(&"map", [e.get_value()]), {scope = &"Map", current = map_word()})


# What it plays, by name: its scene, else its arena's.
func map_word() -> String:
	var s: Scenario = item
	return scene_word(s.scene) if s.scene else (s.arena.name if s.arena else "None")


# The Map picker's choice: a scene's path or "" for the arena, said as the map verb.
func set_scene(p: String) -> void:
	say_verb(&"map", [Catalogue.id_of(scene_word(p))])


func extend_form(f: Form) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	var l := Form.label("Map", &"Muted")
	l.custom_minimum_size.x = 58
	row.add_child(l)
	scene_button = Fields._trigger(map_word())
	scene_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scene_button.pressed.connect(open_scenes)
	row.add_child(scene_button)
	row.add_child(f.mark_for(&"scene"))
	var box := Form.section(f, "Plays")
	box.add_child(row)
	f.move_child(box.get_parent().get_parent(), 0)
	_words_card(f)
	_sides_card(f)
	_marks_card(f)


# --- Verbs

func ops_for(o: Object, h: ForgeLog) -> Ops:
	return ScenarioOps.new(o, h)


func ops() -> ScenarioOps:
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


# Says a verb from a control: its one event, then the form and preview as the scenario is now.
func say_verb(verb: StringName, words: Array) -> Dictionary:
	return verb_done(ops().run(verb, words))


func _via(verb: StringName, value: Variant) -> Dictionary:
	return verb_done(ops().run_value(verb, value))


func verb_done(r: Dictionary) -> Dictionary:
	if r.ok and not r.events.is_empty():
		if form:
			form.snapshot()
		_changed(StringName(r.events[0].p.get_slice("/", 0)))
		_make_form.call_deferred()
	return r


# The Words box: a line said (verbs, as god build scenario --say takes them); what it refused stays in the box's note with the nearest words.
func say_words(text: String) -> Dictionary:
	var o := ops()
	var r := o.say(text)
	if not r.events.is_empty():
		verb_done({ok = true, events = r.events})
	_words_note = "  ".join(PackedStringArray(o.refused.map(func(x: Dictionary) -> String:
		return "%s? %s" % [x.line, " ".join(x.near)])))
	if _words_label:
		_words_label.text = _words_note
		_words_label.visible = _words_note != ""
	return r


func _words_card(f: Form) -> void:
	var words := Form.section(f, "Words")
	f.move_child(words.get_parent().get_parent(), 1)
	var row := HBoxContainer.new()
	row.name = "Words"
	var box := LineEdit.new()
	box.name = "Say"
	box.placeholder_text = "side nemes 4 6"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.text_submitted.connect(func(text: String) -> void:
		if say_words(text).ok:
			box.text = "")
	row.add_child(box)
	var go := Button.new()
	go.name = "Go"
	go.text = "Say"
	go.pressed.connect(func() -> void: box.text_submitted.emit(box.text))
	row.add_child(go)
	words.add_child(row)
	_words_label = Form.label(_words_note, &"Muted")
	_words_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words_label.visible = _words_note != ""
	words.add_child(_words_label)


# A side a row, in its faction's colour, with its remove button (unside); "+ Side" picks a faction (side).
func _sides_card(f: Form) -> void:
	var s: Scenario = item
	if s.arena == null or s.scene != "":
		return
	var card := Form.section(f, "Sides")
	f.move_child(card.get_parent().get_parent(), 2)
	card.name = "Sides"
	for side: ArenaSide in s.arena.sides:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 3)
		var l := Form.label(side.label(), &"")
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_color_override(&"font_color", side.faction.primary if side.faction else Ui.MUTED)
		row.add_child(l)
		var id := String(side.faction.resource_path.get_file().get_basename()) if side.faction else ""
		var x := Button.new()
		x.name = "Remove " + id
		x.text = "x"
		x.disabled = id == ""
		x.pressed.connect(say_verb.bind(&"unside", [id]))
		row.add_child(x)
		card.add_child(row)
	var add := Form.button("+ Side", func() -> void: _pick_side(card.get_child(card.get_child_count() - 1) as Button))
	add.name = "Add side"
	card.add_child(add)


func _pick_side(from: Button) -> void:
	var o := ops()
	var all: Array = []
	for id: String in o.words_for(&"side", 0):
		all.append(Catalogue.Entry.new(o.shown(&"side", id), id, func() -> String: return id))
	Picker.open(from, all, func(e: Catalogue.Entry) -> void: say_verb(&"side", [e.get_value()]), {scope = &"Side"})


# The map as a picture with its marks: pressing a cell says objective there, or unobjective on a mark.
func _marks_card(f: Form) -> void:
	var s: Scenario = item
	if s.arena == null or s.scene != "":
		return
	var card := Form.section(f, "Objective marks")
	f.move_child(card.get_parent().get_parent(), 3)
	var pic := TextureRect.new()
	pic.name = "Marks"
	pic.texture = ImageTexture.create_from_image(marks_image(s))
	pic.custom_minimum_size = Vector2(s.arena.size) * CELL_PX
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			mark_cell(Vector2i(ev.position / (pic.size / Vector2(s.arena.size)))))
	card.add_child(pic)
	card.add_child(Form.label("%d marked" % s.marks.size(), &"Muted"))


# Says objective on the cell, or unobjective when it is a mark already.
func mark_cell(c: Vector2i) -> Dictionary:
	var s: Scenario = item
	return say_verb(&"unobjective" if c in s.marks else &"objective", ["%d,%d" % [c.x, c.y]])


# The arena's ground as a picture, a pixel a cell, with each objective mark a 2x2 gold block.
func marks_image(s: Scenario) -> Image:
	var mb := ScenarioBuilder.new()
	var img := mb.map_image(s.arena)
	mb.free()
	for c in s.marks:
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			if Rect2i(Vector2i.ZERO, img.get_size()).has_point(c + d):
				img.set_pixelv(c + d, MARK)
	return img


# --- Preview, Try it, Save

func draw_preview(box: VBoxContainer) -> void:
	var s: Scenario = item
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 4)
	if s.icon:
		var pic := TextureRect.new()
		pic.texture = s.icon
		pic.custom_minimum_size = Vector2(24, 24)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		head.add_child(pic)
	head.add_child(Form.label(s.name if s.name else "Scenario", &"Title"))
	box.add_child(head)
	if s.objective:
		box.add_child(Form.label(s.objective, &""))
	box.add_child(Form.label(scene_word(s.scene) if s.scene else (s.arena.name if s.arena else "-"), &"Muted"))
	if s.arena and s.scene == "":
		var map := TextureRect.new()
		map.texture = ImageTexture.create_from_image(marks_image(s))
		map.custom_minimum_size = Vector2(120, 90)
		map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		map.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		box.add_child(map)
		for side: ArenaSide in s.arena.sides:
			box.add_child(Form.label(side.label(), &"Muted"))
	if journey_builder():
		var put := Form.button("Put in journey", put_in_journey)
		put.disabled = s.scene == "" and s.arena == null
		box.add_child(put)


# The Journey tab's builder in this shell (null outside one).
func journey_builder() -> JourneyBuilder:
	if shell:
		for p in shell.pages:
			if p is JourneyBuilder:
				return p
	return null


# Adds a copy of this scenario as the journey's next step (its own, held inline: the journey keeps it as it is now).
func put_in_journey() -> void:
	var jb := journey_builder()
	if jb:
		jb.add_step(ForgeLog.deep(item))
		say("In the journey")


func try_it() -> void:
	var s: Scenario = ForgeLog.deep(item)
	s.prepare()
	tried = s.path()
	if play_scene and is_inside_tree():
		if not Game.hero.is_empty():
			Home.set_out()
		get_tree().scene_changed.connect(Builder._menu_back.bind(shell.scene_file_path if shell else scene_file_path), CONNECT_ONE_SHOT)
		Play.go(get_tree(), tried)


func save_draft() -> String:
	return Builder.write(item, Drafts.drafts() + "/ways", Catalogue.id_of(item_name()))


func add_to_project() -> String:
	if Catalogue.source_run():
		return Builder.write(item, str(Content.KINDS[&"scenario"].res).replace("res://", res_root), Catalogue.id_of(item_name()))
	if not problems().is_empty():
		return ""
	var p := Builder.write(item, Content.user_dir(&"scenario"), Catalogue.id_of(item_name()))
	Content.refresh()
	return p
