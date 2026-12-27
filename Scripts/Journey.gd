class_name Journey
extends Resource

# A journey (Journeyforge, docs/plans/w98-journeyforge.md; the user: "journeyforge (new campaigns / ways to play)"): battles played in order.
# A step is a Scenario (a file, or one of the journey's own: a map scene), an ArenaSetup (an arena preset or a Worldforge map) or a Dungeon;
# each is won by its own objectives (no new win or loss rule: D3). Data first: Journeys/<id>.tres, the player's in user://content/journeys/.
# Playing one: begin() makes it the active journey and runs step 1; Home's Venture on runs the next (next_or()); after the last, Venture on
# goes where it did before and the journey is done.

@export var name := ""
@export var steps: Array[Resource] = []  # in order: a Scenario, an ArenaSetup or a Dungeon each
@export var party_size := 0  # most units fielded (the leader counts); 0: the party as it stands
@export var start_level := 1  # the starter is lifted to at least this level when the journey begins
@export var carry: Array[StringName] = []  # modifier tags every arena step lays besides its own (a pond, a shrine...)

static var active: Journey  # the journey being played
static var step := 0  # the step of `active` Venture on runs next


# What a step is called, and what wins it, as the forge lists them.
static func step_name(r: Resource) -> String:
	if r == null:
		return "?"
	var n: Variant = r.get("name")
	return str(n) if n else r.resource_path.get_file().get_basename().capitalize()


static func step_goal(r: Resource) -> String:
	if r is Scenario:
		return (r as Scenario).objective
	if r is Dungeon:
		return (r as Dungeon).goal
	return ""


# Every journey there is: the game's (Journeys/), then the player's, by name.
static func all() -> Array[Journey]:
	var out: Array[Journey] = []
	for p in Content.all(&"journey"):
		var j := Content.load_path(p) as Journey
		if j and j.name and not j.steps.is_empty():
			out.append(j)
	out.sort_custom(func(a: Journey, b: Journey) -> bool:
		var pa := Content.is_player(a)
		var pb := Content.is_player(b)
		return pb if pa != pb else a.name < b.name)
	return out


# Takes it up without playing: the active journey at step 1, the starter lifted to start_level, the party cut to party_size (the Home picker's pick).
func start() -> void:
	active = self
	step = 0
	Game.level = maxi(Game.level, start_level)
	if party_size > 0:
		Game.party = Game.party_now().slice(0, party_size)


# Begins it: start(), then step 1 made ready. Its scene's path ("" with no steps).
func begin() -> String:
	start()
	return next_or("")


# The active journey as the save keeps it ({path, step}: the step Venture on runs next), or {} when none is on a file (a Try it copy has none).
static func pack() -> Dictionary:
	if active == null or active.resource_path == "":
		return {}
	return {path = active.resource_path, step = step}


# Back from the save: the journey on that file at that step; none if the file is gone or the step is past the end.
static func unpack(d: Variant) -> void:
	active = null
	step = 0
	if not d is Dictionary or not d.get("path") is String or not (d.path.begins_with("res://") or Content.is_player(d.path)):
		return
	var j := Content.load_path(d.path) as Journey
	if j and int(d.get("step", 0)) < j.steps.size():
		active = j
		step = maxi(int(d.get("step", 0)), 0)


# The active journey's next step made ready (an arena's setup handed on, a dungeon entered) and its scene's path; with none left, the journey is
# over and `fallback` is where to go.
static func next_or(fallback: String) -> String:
	if active == null or step >= active.steps.size():
		active = null
		step = 0
		return fallback
	var r := active.steps[step]
	step += 1
	return active.ready_step(r)


# Readies one step: the scene to open.
func ready_step(r: Resource) -> String:
	if r is Dungeon:
		Game.dungeon = r
		return (r as Dungeon).scene
	var arena: ArenaSetup = r as ArenaSetup
	var s := r as Scenario
	if s and not (s.arena and not s.scene):
		s.prepare()
		return s.path()
	if s:
		arena = s.arena
	if arena == null:
		return ""
	var a := arena.copy()
	for t in carry:
		if t not in a.modifiers:
			a.modifiers.append(t)
	Arena.chosen = a
	return Scenario.ARENA_MAP
