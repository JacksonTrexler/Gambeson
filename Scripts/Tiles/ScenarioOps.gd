class_name ScenarioOps
extends Ops

# The Scenario tab's verbs on a Scenario (docs/plans/wt3-scenario.md; tileparts.md 2.7): the tab's chips and pickers, a recipe and an agent's
# `god build scenario --say "map flooded_ruins" --say "goal Hold the shrine"` all go through them. Over existing data: the scene or arena it
# plays (Scenario.scene / .arena), its sides (ArenaSide: existing factions, units stay Soulforge's), its goal words and its objective marks
# (Scenario.marks: drawn on the map, carrying no rule yet, forges D3).
#
#   var ops := ScenarioOps.new(scenario, history)
#   ops.say("map flooded_ruins")       # a copy of that arena preset (or a scene by its word: museum); "arena" a plain generated one
#   ops.say("side nemes 4 6")          # a side of that faction, 4 combatants at level 6 ("you": the player's side)
#   ops.say("goal Hold the shrine")    # goal words (the tab marks a sentence)
#   ops.say("objective 12,8")          # a mark on cell (12, 8)

const CELL_MAX := 200  # a mark's cell on a scene (its size isn't known here): 0 to this
const COUNTS := ["1", "2", "3", "4", "6", "8"]  # chips for a side's size
const LEVELS := ["1", "3", "5", "8", "10"]  # chips for a side's level
const DEFAULT_COUNT := 4
const DEFAULT_LEVEL := 5


func verbs() -> Dictionary:
	return {
		&"name": {args = ["name"], rest = true, min = 0, title = "Name", doc = "what it is called"},
		&"map": {args = ["map"], title = "Map", doc = "the ground it plays on: an arena, or a map scene"},
		&"side": {args = ["faction", "count", "level", "you"], min = 1, key = 1, title = "Side", doc = "a side of a faction: how many, what level, you"},
		&"unside": {args = ["faction"], key = 1, title = "No side", doc = "takes a side away"},
		&"goal": {args = ["words"], rest = true, min = 0, title = "Goal", doc = "what wins it, in a few words"},
		&"objective": {args = ["cell"], key = 1, title = "Objective", doc = "marks a cell as an objective (x,y)"},
		&"unobjective": {args = ["cell"], key = 1, title = "No objective", doc = "takes a mark away"},
	}


# --- Words

# Every arena preset by its id, then every scene a scenario may play by its word.
static func maps() -> Dictionary:
	var out := {}
	for p: String in ArenaSetup.presets():
		var a: ArenaSetup = ArenaSetup.presets()[p]
		out[a.id()] = a
	for e in ScenarioTab.scenes():
		var id := Catalogue.id_of(e.label)
		if not out.has(id):
			out[id] = str(e.get_value())
	out["arena"] = ArenaSetup.new()
	return out


static func factions() -> Dictionary:
	var out := {}
	for f in Catalogue.files("res://Factions", ".tres"):
		var fa := load("res://Factions/" + f) as Faction
		if fa:
			out[f.get_basename()] = fa
	return out


func canon(verb: StringName, words: Array) -> Array:
	var out := words.duplicate()
	if out.is_empty():
		return out
	if verb == &"map" and not str(out[0]).begins_with("res://"):  # (a map scene by its path stays a path: one no scenario plays yet)
		out[0] = Catalogue.id_of(str(out[0]))
	elif verb in [&"side", &"unside"]:
		var w := str(out[0]).to_lower()
		var f := factions()
		if not f.has(w):
			for id: String in f:
				if (f[id] as Faction).name.to_lower().trim_suffix(" ??") == w:
					w = id
		out[0] = w
	return out


func run(verb: StringName, words: Array) -> Dictionary:
	return super(verb, canon(verb, words))


func words_for(verb: StringName, arg: int, _said: Array = []) -> PackedStringArray:
	var s := scenario()
	match verb:
		&"map":
			return PackedStringArray(maps().keys())
		&"side", &"unside":
			if arg == 0 and verb == &"unside":
				return PackedStringArray(s.arena.sides.map(func(x: ArenaSide) -> String: return _faction_id(x.faction)) if s.arena else [])
			if arg == 0:
				return PackedStringArray(factions().keys())
			if verb == &"side":
				return PackedStringArray(COUNTS if arg == 1 else (LEVELS if arg == 2 else ["you"]))
		&"unobjective":
			return PackedStringArray(s.marks.map(func(c: Vector2i) -> String: return _cell_word(c)))
		&"objective":
			var at := _bounds()
			return PackedStringArray([_cell_word(at.size / 2)] if at.size != Vector2i.ZERO else [])
	return PackedStringArray()


func shown(verb: StringName, word: String) -> String:
	match verb:
		&"map":
			var m: Variant = maps().get(word)
			return m.name if m is ArenaSetup else ScenarioTab.scene_word(str(m)) if m else word.capitalize()
		&"side", &"unside":
			var f: Faction = factions().get(word)
			return f.name if f else word.capitalize()
	return word.capitalize()


# A goal or a name is said as its words, the way a line says it.
func words_of(verb: StringName, value: Variant) -> Array:
	return Array(str(value).split(" ", false)) if verb in [&"goal", &"name"] else [str(value)]


func scenario() -> Scenario:
	return target as Scenario


func _no_marks() -> Array:
	var none := scenario().marks.duplicate()
	none.clear()
	return none


func _faction_id(f: Faction) -> String:
	return f.resource_path.get_file().get_basename() if f else ""


static func _cell_word(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


# "12,8" as a cell, or (-1, -1).
static func cell_of(w: String) -> Vector2i:
	var p := w.split(",", false)
	if p.size() != 2 or not p[0].is_valid_int() or not p[1].is_valid_int():
		return Vector2i(-1, -1)
	return Vector2i(int(p[0]), int(p[1]))


# The cells a mark may be on: the arena's, else a scene's (any in CELL_MAX), else none (no map).
func _bounds() -> Rect2i:
	var s := scenario()
	if s.arena and s.scene == "":
		return Rect2i(Vector2i.ZERO, s.arena.size)
	if s.scene != "":
		return Rect2i(Vector2i.ZERO, Vector2i(CELL_MAX, CELL_MAX))
	return Rect2i()


# --- Plans

func plan(verb: StringName, words: Array) -> Dictionary:
	var s := scenario()
	var w0 := str(words[0]) if words.size() > 0 else ""
	match verb:
		&"name":
			var n := " ".join(PackedStringArray(words.map(func(x: Variant) -> String: return str(x))))
			return {writes = [["name", n]], shown = [n]}
		&"goal":
			var g := " ".join(PackedStringArray(words.map(func(x: Variant) -> String: return str(x))))
			return {writes = [["objective", g]], shown = [g]}
		&"map":
			var m: Variant = maps().get(w0)
			if m == null and w0.begins_with("res://") and Play.is_map(w0):
				m = w0  # a new map scene (a Battle at its root) by its path: the first scenario to play it
			if m == null:
				return refuse(&"bad_word", verb, 0, w0)
			if m is ArenaSetup:
				var a: ArenaSetup = m.copy() if m.resource_path != "" else m
				return {writes = [["arena", a], ["scene", ""], ["marks", _no_marks()]], shown = [a.name]}
			return {writes = [["scene", str(m)], ["arena", null], ["marks", _no_marks()]], shown = [ScenarioTab.scene_word(str(m))]}
		&"side", &"unside":
			if s.arena == null or s.scene != "":
				return {why = &"no_room"}  # (a map scene brings its own sides)
			var f: Faction = factions().get(w0)
			if f == null:
				return refuse(&"bad_word", verb, 0, w0)
			var sides: Array = s.arena.sides.duplicate()
			var at := sides.find_custom(func(x: ArenaSide) -> bool: return x.faction == f)
			if verb == &"unside":
				if at < 0:
					return refuse(&"bad_word", verb, 0, w0)
				sides.remove_at(at)
			else:
				var side: ArenaSide = ForgeLog.deep(sides[at]) if at >= 0 else ArenaSide.new()
				side.faction = f
				if at < 0:
					side.count = DEFAULT_COUNT
					side.level = DEFAULT_LEVEL
				for i in [1, 2]:
					if words.size() > i:
						if not str(words[i]).is_valid_int() or int(words[i]) < 1:
							return refuse(&"bad_word", verb, i, str(words[i]), words)
						if i == 1:
							side.count = int(words[i])
						else:
							side.level = int(words[i])
				if words.size() > 3:
					if str(words[3]) != "you":
						return refuse(&"bad_word", verb, 3, str(words[3]), words)
					for o: ArenaSide in sides:
						o.player = false
					side.player = true
				if at >= 0:
					sides[at] = side
				else:
					sides.append(side)
			return {writes = [["arena/sides", sides]], shown = [f.name]}
		&"objective", &"unobjective":
			var c := cell_of(w0)
			var b := _bounds()
			if b.size == Vector2i.ZERO:
				return {why = &"no_room"}  # (nothing to mark a cell of)
			if c.x < 0 or not b.has_point(c):
				return refuse(&"bad_word", verb, 0, w0)
			var marks: Array = s.marks.duplicate()
			if verb == &"objective":
				if c not in marks:
					marks.append(c)
			else:
				if c not in marks:
					return refuse(&"bad_word", verb, 0, w0)
				marks.erase(c)
			return {writes = [["marks", marks]], shown = [_cell_word(c)]}
	return {why = &"unknown"}
