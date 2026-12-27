class_name JourneyOps
extends Ops

# The Journey tab's verbs on a Journey (docs/plans/wt4-journeys.md; tileparts.md wave 4): the tab's buttons, a recipe and an agent's
# `god build journey --say "step museum" --say "step duel" --say "party 3"` all go through them. Over existing data: its steps (a Scenario, an
# ArenaSetup or a Dungeon, each by its file's name), party size, start level and carried modifier tags.
#
#   var ops := JourneyOps.new(journey, history)
#   ops.say("step museum")       # the next step: a scenario, an arena or map, or a dungeon (by its word: god journey words step)
#   ops.say("move 2 1")          # step 2 to place 1
#   ops.say("unstep 1")          # takes step 1 out
#   ops.say("party 3")           # at most 3 fielded (0: the party as it stands)
#   ops.say("level 4")           # the starter lifted to at least this level
#   ops.say("carry pond shrine") # tags every arena step lays besides its own (none: clears)

const PARTY_MAX := 8  # a party's most (T0)
const LEVEL_MAX := 20


func verbs() -> Dictionary:
	return {
		&"name": {args = ["name"], rest = true, min = 0, title = "Name", doc = "what it is called"},
		&"step": {args = ["step"], title = "Step", doc = "the next step: a scenario, an arena or map, a dungeon"},
		&"unstep": {args = ["number"], title = "Remove step", doc = "takes step n out"},
		&"move": {args = ["number", "to"], title = "Move step", doc = "step n to place `to`"},
		&"party": {args = ["size"], title = "Party", doc = "most units fielded (0: the party as it stands)"},
		&"level": {args = ["level"], title = "Start level", doc = "the starter is lifted to at least this level"},
		&"carry": {args = ["tags"], rest = true, min = 0, title = "Carried", doc = "modifier tags every arena step lays (none: clears)"},
	}


# --- Words

# Every step there is by its word: the file's name (a scenario's first, then arenas and maps, then dungeons); a name taken gets its kind before it.
static func steps() -> Dictionary:
	var out := {}
	for e in JourneyBuilder.step_entries():
		var r: Resource = e.get_value()
		var id := r.resource_path.get_file().get_basename() if r.resource_path else Catalogue.id_of(e.label)
		if out.has(id):
			id = "%s_%s" % [e.tags()[0], id]
		out[id] = r
	return out


# The word that says step r, or "" (an inline one: Put in journey's copy has none).
static func word_of(r: Resource) -> String:
	if r == null or r.resource_path == "":
		return ""
	var all := steps()
	for id: String in all:
		if all[id].resource_path == r.resource_path:
			return id
	return ""


func words_for(verb: StringName, arg: int, _said: Array = []) -> PackedStringArray:
	var j := journey()
	match verb:
		&"step":
			return PackedStringArray(steps().keys())
		&"unstep", &"move":
			return PackedStringArray(range(1, j.steps.size() + 1).map(func(i: int) -> String: return str(i)))
		&"party":
			return PackedStringArray(["0", "1", "2", "3", "4", "6"])
		&"level":
			return PackedStringArray(["1", "3", "5", "8", "10"])
		&"carry":
			return PackedStringArray(["pond", "shrine"])  # (any tag a set piece answers to: free words)
	return PackedStringArray()


func shown(verb: StringName, word: String) -> String:
	if verb == &"step":
		var r: Variant = steps().get(word)
		return Journey.step_name(r) if r else word.capitalize()
	return word.capitalize()


func words_of(verb: StringName, value: Variant) -> Array:
	match verb:
		&"name":
			return Array(str(value).split(" ", false))
		&"carry":
			return Array(value).map(func(t: Variant) -> String: return str(t))
	return [str(value)]


func journey() -> Journey:
	return target as Journey


# --- Plans

func plan(verb: StringName, words: Array) -> Dictionary:
	var j := journey()
	var w0 := str(words[0]) if words.size() > 0 else ""
	match verb:
		&"name":
			var n := " ".join(PackedStringArray(words.map(func(x: Variant) -> String: return str(x))))
			return {writes = [["name", n]], shown = [n]}
		&"step":
			var r: Variant = steps().get(w0.to_lower())
			if r == null:
				return refuse(&"bad_word", verb, 0, w0)
			var now := j.steps.duplicate()
			now.append(r)
			return {writes = [["steps", now]], shown = [Journey.step_name(r)]}
		&"unstep":
			var i := _index(w0)
			if i < 0:
				return refuse(&"bad_word", verb, 0, w0)
			var now := j.steps.duplicate()
			now.remove_at(i)
			return {writes = [["steps", now]], shown = [Journey.step_name(j.steps[i])]}
		&"move":
			var i := _index(w0)
			var to := _index(str(words[1]))
			if i < 0:
				return refuse(&"bad_word", verb, 0, w0)
			if to < 0:
				return refuse(&"bad_word", verb, 1, str(words[1]), words)
			var now := j.steps.duplicate()
			var r: Resource = now[i]
			now.remove_at(i)
			now.insert(to, r)
			return {writes = [["steps", now]], shown = [Journey.step_name(r), str(to + 1)]}
		&"party", &"level":
			var lo := 0 if verb == &"party" else 1
			var hi := PARTY_MAX if verb == &"party" else LEVEL_MAX
			if not w0.is_valid_int() or int(w0) < lo or int(w0) > hi:
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["party_size" if verb == &"party" else "start_level", int(w0)]], shown = [w0]}
		&"carry":
			var tags := j.carry.duplicate()
			tags.clear()
			for w in words:
				if StringName(str(w).to_lower()) not in tags:
					tags.append(StringName(str(w).to_lower()))
			return {writes = [["carry", tags]], shown = [", ".join(PackedStringArray(tags.map(func(t: StringName) -> String: return String(t))))]}
	return {why = &"unknown"}


# A step's number (1 up) as its index, or -1.
func _index(w: String) -> int:
	if not w.is_valid_int():
		return -1
	var i := int(w) - 1
	return i if i >= 0 and i < journey().steps.size() else -1
