class_name ScenarioTab
extends Builder

# Journeyforge's Scenario tab (docs/plans/w98-journeyforge.md; forges.md L6): a Scenario (Scripts/Scenario.gd) as the start screen and a journey's steps list
# it: a name, the scene it plays (a map or a screen; none: its arena), an arena, an icon and its objective in a few goal words (R18: never an instruction).
# Start from any scenario there is; "Put in journey" adds it as a step of the Journey tab's journey. Try it plays it. Add to game writes Scenarios/<id>.tres
# in a run from the source, else publishes it to user://content/scenarios/, where the start screen and the Journey tab find it.
# Its drafts' kind is "way" (a way to play): Worldforge's Map tab (ScenarioBuilder) already keeps its drafts as "scenario".

const TAB_NAME := "Scenario"
const LAYOUT := ["# Scenario", &"arena", &"icon", &"objective"]
const GOAL_WORDS := 5  # an objective longer than this many words is marked: goal words, not a sentence

var tried := ""  # the scene Try it opened (or, outside a tree, would have)
var scene_button: Button
var _came_from := ""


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


func form_options() -> Dictionary:
	return {only = LAYOUT, open = ["Scenario"]}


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
	var none := Catalogue.Entry.new("Arena", "", func() -> String: return "")
	none.id = "arena"
	none.pin = true
	var all: Array = [none]
	all.append_array(scenes())
	return Picker.open(scene_button, all, func(e: Catalogue.Entry) -> void: set_scene(e.get_value()), {scope = &"Scene", current = (item as Scenario).scene})


func set_scene(p: String) -> void:
	(item as Scenario).scene = p
	form.atom(&"scene", "Scene", [scene_word(p)])
	if scene_button:
		scene_button.text = scene_word(p)


func extend_form(f: Form) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	var l := Form.label("Scene", &"Muted")
	l.custom_minimum_size.x = 58
	row.add_child(l)
	scene_button = Fields._trigger(scene_word((item as Scenario).scene))
	scene_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scene_button.pressed.connect(open_scenes)
	row.add_child(scene_button)
	row.add_child(f.mark_for(&"scene"))
	var box := Form.section(f, "Plays")
	box.add_child(row)
	f.move_child(box.get_parent().get_parent(), 0)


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
		return Builder.write(item, Content.KINDS[&"scenario"].res, Catalogue.id_of(item_name()))
	if not problems().is_empty():
		return ""
	var p := Builder.write(item, Content.user_dir(&"scenario"), Catalogue.id_of(item_name()))
	Content.refresh()
	return p
