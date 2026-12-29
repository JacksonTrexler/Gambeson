extends Control

# Start screen (New game opens Soulforge's Starter tab: StarterBuilder; this form is the quick start): pick a side, a starter class, a scenario, a name and the level it starts at (a skill
# point a level past the first, Battle.starter()); Play (or Enter) opens the battle
# with that starter. It starts on the demo's defaults, so Enter alone starts the demo: the name box shows the
# default name muted (its placeholder) and uses it until something else is typed.

const HUMAN := preload("res://Races/human.tres")

@export var sides: Array[Faction] = []
@export var roles: Array[Role] = []
@export_file("*.tscn") var next_scene := Play.MUSEUM  # the first scenario's
@export var default_side: Faction  # Lancin
@export var default_role: Role  # Adventurer
@export var default_name := "Shrike"

@onready var side: Choice = %Side
@onready var role: Choice = %Role
@onready var scenario: Choice = %Scenario
@onready var starter_name: LineEdit = %Name
@onready var level: SpinBox = %Level
@onready var play: Button = %Play
@onready var wipe: Button = %Delete  # New game: clears the save, after a second press
@onready var resume: Button = %Continue  # the saved starter, as it was left (Save)
@onready var party: Button = %Party  # who goes with it (PartyPanel)
@onready var home: Button = %Home  # Home (Home.gd), the caravan: the Library and Venture on, once there's a roster
@onready var options: Button = %Options  # opens Settings, the panel the battle HUD's cog opens (SettingsPanel)
@onready var settings: SettingsPanel = %Settings
var has_save := false  # a save to lose: New game asks first
var advice := Label.new()  # what the class picked recommends from the meta (MetaAdvice.line_builds()), under the classes


# The Ground layer's prewarm takes the picked scenario's terrains first (its first battle with no atlas on disk composes from them).
func _warm_next() -> void:
	var path: String = scenario.value if scenario.value is String and scenario.value else next_scene
	var s := Scenario.by_path(path)
	GroundLayer.warm_first(Scenario.terrains_in(s if s else path))


func _ready() -> void:
	GroundLayer.prewarm(get_tree())  # the Ground layer's composer warms while the screen idles (wt4-scale)
	for f in sides:
		side.add(f.name, f.icon, f)
	for r in roles:
		role.add(r.name if not r.race or r.race == HUMAN else "%s\n%s" % [r.name, r.race.name], r.look, r)
	for s in Scenario.all():  # Scenarios/ then the player's (Content), in their rank order
		scenario.add(s.name, s.icon, s.path())
	scenario.pick(next_scene)
	_warm_next()
	scenario.changed.connect(_warm_next.unbind(2))
	side.changed.connect(_check.unbind(2))
	role.changed.connect(_check.unbind(2))
	role.changed.connect(_advise.unbind(2))
	advice.add_theme_color_override(&"font_color", MetaAdviceTuning.current().hunch_color.lightened(0.3))
	advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	advice.visible = false
	role.add_sibling(advice)
	starter_name.text_submitted.connect(_submit.unbind(1))
	play.pressed.connect(_play)
	resume.pressed.connect(_continue)
	wipe.pressed.connect(_delete)
	party.pressed.connect(open_party)
	home.pressed.connect(open_home)
	options.pressed.connect(func() -> void: settings.visible = not settings.visible)
	settings.visibility_changed.connect(func() -> void: $Scroll.visible = not settings.visible)  # the form steps aside: the panel is see-through
	Save.load_once()
	_show_save()
	side.pick(default_side)
	role.pick(default_role)
	starter_name.placeholder_text = default_name
	_check()
	play.set_meta(Pad.FIRST, true)  # a pad's focus starts on it
	Pad.watch(self, _screen).changed.connect(func(on: bool) -> void:  # a pad has no use for the name box: it takes the focus off it
		if on and starter_name.has_focus():
			play.grab_focus())
	starter_name.grab_focus.call_deferred()


# The part of the screen that's up: the Party screen over it, or Settings, or the form (a pad's focus goes into it, PadWatch).
func _screen() -> Control:
	if has_node(^"PartyPanel"):
		var p: PartyPanel = get_node(^"PartyPanel")
		return p.sheet if p.sheet.visible else p
	return settings if settings.visible else $Scroll


# The class picked reads the meta for the others: a high-int one names the classes that win most (a line), a wise one feels it in a violet ring.
func _advise() -> void:
	var r: Role = role.value
	if r == null:
		return
	var u := Battle.from_role(side.value, r, "Advisor")
	var rows: Array = roles.filter(func(x: Role): return x != r).map(BuildChoice.role)
	var m := MetaAdvice.source()
	advice.text = MetaAdvice.line_builds(u, rows, m) if not m.is_empty() else ""
	advice.visible = advice.text != ""
	for x in roles:
		var c := BuildChoice.role(x)
		var on := x != r and not m.is_empty() and MetaAdvice.hunch_build(u, c, m)
		role.ring(x, on, MetaAdviceTuning.current().hunch_color, "A hunch: it does well" if on else "")
	u.free()


func _unhandled_input(e: InputEvent) -> void:
	if has_node(^"PartyPanel"):  # the Party screen is up: it takes Esc itself, and Enter does not start the game behind it
		return
	if settings.visible:  # Settings is up: Esc (or a pad's B) closes it, and Enter does not start the game behind it
		if Pad.back(e):
			get_viewport().set_input_as_handled()
			settings.close()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_submit()


# Enter: play, if everything's chosen.
func _submit() -> void:
	if not play.disabled:
		_play()


func _check() -> void:
	play.disabled = side.value == null or role.value == null


# What's typed, or the default name while the box is blank.
func chosen_name() -> String:
	var typed := starter_name.text.strip_edges()
	return typed if typed else default_name


# Continue is offered when there's a saved starter: "Shrike, Adventurer, level 3".
func _show_save() -> void:
	wipe.text = "New game"
	has_save = not Game.hero.is_empty() or FileAccess.file_exists(Save.PATH)
	wipe.visible = true  # New game: Soulforge's Starter tab
	resume.visible = not Game.hero.is_empty()
	party.visible = not Game.roster.is_empty()  # a solo roster too: the stash is reachable between battles
	home.visible = party.visible
	party.text = "Party: solo" if Game.leader_party_size() <= 1 else "Party: %d of %d" % [Game.party_now().size(), Game.leader_party_size()]
	if resume.visible:
		resume.text = "Continue: %s, %s, level %d" % [Game.hero.name, Game.hero.role.name, Game.level]


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Save.save()


# New game: with a save to lose the first press asks ("Sure?") and the second clears the save and Game; then Soulforge's Starter tab opens (the
# starter is made there, Starter.begin); a first run goes straight in.
func _delete() -> void:
	if wipe.text.begins_with("Sure") or not has_save:
		Save.erase()
		_show_save()
		if next_scene:  # empty: stay (tests)
			Starter.scenario = scenario.value if scenario.value else next_scene
			Starter.open(get_tree())
	else:
		wipe.text = "Sure?"


# The saved starter again, with its level, outfit, hearts and the stash as they were.
func _continue() -> void:
	Home.set_out()
	_enter()


func _play() -> void:
	var u := Battle.from_role(side.value, role.value, chosen_name())
	Starter.begin(u, roundi(level.value), roles)  # the same Begin as Soulforge's Starter tab
	u.free()
	_enter()


# The Party screen over this one; the button's count follows it.
func open_party() -> PartyPanel:
	var p := PartyPanel.new()
	p.closed.connect(_show_save)
	$Scroll.hide()  # the form steps aside, as for Settings: its buttons behind the screen took the pad's focus (a solo roster's Done climbed to Play)
	p.tree_exited.connect(func() -> void:
		if is_inside_tree():
			$Scroll.show())
	add_child(p)
	return p


# Out of the entry screen into Home; Venture on there goes to the scenario picked here.
func open_home() -> void:
	Home.next_scene = scenario.value if scenario.value else next_scene
	if next_scene:  # empty: stay (tests)
		get_tree().change_scene_to_file(Home.SCENE)


# A journey on (picked at Home, kept by the save) goes on at its next step: that step's scene, or "" with none (the journey over).
func journey_scene() -> String:
	return Journey.next_or("") if Journey.active else ""


func _enter() -> void:
	if next_scene:  # empty: stay (tests)
		var step := journey_scene()
		if step != "":
			Play.go(get_tree(), step)
			return
		Starter.enter(get_tree(), scenario.value if scenario.value else next_scene)
