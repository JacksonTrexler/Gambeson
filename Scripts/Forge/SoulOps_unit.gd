class_name SoulOpsUnit
extends RefCounted

# SoulOps' verbs on who a unit is past its look (docs/plans/ws2-unitverbs.md; soulforge-2.md 2.1): skills, stats, temper and persona. A partial of SoulOps:
# SoulOps.verbs() merges verbs(), and its words_for / shown / words_of / plan hand a verb not its own to the functions here (o is the SoulOps).
# Over existing fields only (Unit, Bio); words resolve through the tables the game has: Skills/ (id or shown name), Bio.BEHAVIOURS, Properties/, Factions/,
# the stat names. A list verb adds its word and a leading "-" takes it away ("adjective -rotting"); a word is one word ("ember_hex", "power-hungry").
#
#   learn <skill> [rank], forget <skill>      learned (a rank past the skill's cap: expanded)
#   stat <str/dex/con/int/wis/cha/mov/reach/energy> <n>, level <n>, hp <n>   expanded (R32)
#   temper <behaviour|none>, also <behaviour>, adjective <word>, property <id>, clout <faction> <n>, grudge <word>, fancy <word>, appearance <word>   its bio (a blank one first)
#   look <png|none>, vibe <word|none>, aura <-2..2>

const STATS := {"str": &"strength", "dex": &"dexterity", "con": &"constitution", "int": &"intelligence", "wis": &"wisdom", "cha": &"charisma",
		"mov": &"movement", "reach": &"reach", "energy": &"max_energy"}  # a stat's word and its field (the full name, "strength", reads too)
const STAT_MAX := 99  # the most a stat, level or HP may be said to be
const RANK_MAX := 9  # the most a rank may be said to be, past the skill's own cap or none
const CLOUT_MAX := 9  # standing with a side, either way
const LISTS := {&"also": &"also", &"adjective": &"adjectives", &"property": &"properties", &"grudge": &"grudges", &"fancy": &"fancies"}  # list verb -> the bio field it adds to


static func verbs() -> Dictionary:
	return {
		&"learn": {args = ["skill", "rank"], min = 1, key = 1, title = "Learn", doc = "a skill, at a rank"},
		&"forget": {args = ["skill"], key = 1, title = "Forget", doc = "a skill it no longer has"},
		&"stat": {args = ["stat", "amount"], key = 1, title = "Stat", doc = "one of its stats"},
		&"level": {args = ["level"], title = "Level", doc = "its level"},
		&"hp": {args = ["hp"], title = "HP", doc = "its most HP"},
		&"temper": {args = ["temper"], title = "Temper", doc = "its lead temper"},
		&"also": {args = ["temper"], key = 1, title = "Also", doc = "a temper beside it"},
		&"adjective": {args = ["adjective"], key = 1, title = "Adjective", doc = "what it is called before its noun"},
		&"property": {args = ["property"], key = 1, title = "Property", doc = "what it is made of"},
		&"tag": {args = ["tag"], key = 1, title = "Tag", doc = "a word it is known by (not one a table gives: beard)"},
		&"clout": {args = ["faction", "amount"], key = 1, title = "Clout", doc = "standing with a side"},
		&"grudge": {args = ["name"], key = 1, title = "Grudge", doc = "whom it goes after"},
		&"fancy": {args = ["name"], key = 1, title = "Fancy", doc = "whom it feels for"},
		&"appearance": {args = ["appearance"], title = "Appearance", doc = "what it looks like at a glance"},
		&"look": {args = ["picture"], title = "Look", doc = "its sprite"},
		&"vibe": {args = ["vibe"], title = "Vibe", doc = "the impression it gives off"},
		&"aura": {args = ["aura"], title = "Aura", doc = "ominous -2 to benevolent 2"},
	}


static func owns(verb: StringName) -> bool:
	return verbs().has(verb)


# --- Words

static func words_for(o: SoulOps, verb: StringName, arg: int, said: Array) -> PackedStringArray:
	var u := o.unit()
	var b := u.bio
	match verb:
		&"learn":
			if arg == 0:
				return o._ids(&"Skill")
			var s: Skill = _skill(o, str(said[0])) if said.size() > 0 else null
			var top := s.max_rank if s and s.max_rank > 0 else 3
			return PackedStringArray(range(1, top + 1).map(func(i: int) -> String: return str(i)))
		&"forget":
			var out := PackedStringArray()
			for sl in u.learned:
				if sl and sl.skill:
					out.append(_id(sl.skill))
			return out
		&"stat":
			return PackedStringArray(STATS.keys()) if arg == 0 else PackedStringArray()
		&"temper":
			return PackedStringArray(["none"] + Bio.BEHAVIOURS.map(_s))
		&"also":
			return _menu(PackedStringArray(Bio.BEHAVIOURS.map(_s)), b.also if b else [])
		&"adjective":
			return _menu(PackedStringArray(Bio.ADJECTIVES.keys()), b.adjectives if b else [])
		&"property":
			var held := PackedStringArray()
			for p in (b.properties if b else []):
				held.append(_id(p))
			return _menu(o._ids(&"Property"), held)
		&"clout":
			return o._ids(&"Faction") if arg == 0 else PackedStringArray(range(-2, 3).map(func(i: int) -> String: return str(i)))
		&"tag":
			return _menu(PackedStringArray(), u.tags)
		&"grudge":
			return _menu(PackedStringArray(), b.grudges if b else [])
		&"fancy":
			return _menu(PackedStringArray(), b.fancies if b else [])
		&"look":
			var out := PackedStringArray(["none"])
			for e in Catalogue.pictures():
				out.append(e.path.get_file().get_basename())
			return out
		&"aura":
			return PackedStringArray(range(-2, 3).map(func(i: int) -> String: return str(i)))
	return PackedStringArray()


# menu to add from, then "-word" for each of held to take away.
static func _menu(menu: PackedStringArray, held: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for m in menu:
		if _w(m) not in held.map(_w):
			out.append(m)
	for h in held:
		out.append("-" + _w(str(h)))
	return out


static func shown(o: SoulOps, verb: StringName, word: String) -> String:
	match verb:
		&"learn", &"forget":
			var s: Skill = _skill(o, word)
			return s.title() if s else word
		&"property":
			var p: Resource = o._res(&"Property", word)
			return String(p.get("name")) if p and p.get("name") else word.capitalize()
		&"clout":
			var f: Resource = o._res(&"Faction", word)
			return f.name if f else word
		&"temper", &"also":
			return word.replace("_", " ").capitalize()
	return word.capitalize()


# A form's value as the words that say it (a row routed through a verb: Form option `ops`); a list goes through lines().
static func words_of(verb: StringName, value: Variant) -> Array:
	if value is StringName or value is String:
		return ["none" if str(value) == "" else str(value).replace(" ", "_")]
	if value is Resource:
		return [(value as Resource).resource_path.get_file().get_basename()]
	return [str(value)]


# What a form's whole list (or dictionary) says against what the unit holds: the verb lines that turn one into the other, each [verb, words].
static func lines(o: SoulOps, verb: StringName, value: Variant) -> Array:
	var u := o.unit()
	var out := []
	match verb:
		&"learn":
			var had := {}
			for sl in u.learned:
				if sl and sl.skill:
					had[sl.skill] = sl.rank
			var now := {}
			for sl: Slot in value:
				if sl and sl.skill:
					now[sl.skill] = sl.rank
					if had.get(sl.skill, -1) != sl.rank:
						out.append([&"learn", [_id(sl.skill), str(sl.rank)]])
			for s in had:
				if not now.has(s):
					out.append([&"forget", [_id(s)]])
		&"tag":
			for x in value:
				if _find(u.tags, x) < 0:
					out.append([verb, [_word(x)]])
			for x in u.tags:
				if _find(value, x) < 0:
					out.append([verb, ["-" + _word(x)]])
		&"clout":
			var had: Dictionary = u.bio.clout if u.bio else {}
			for f in value:
				if had.get(f, 0) != value[f]:
					out.append([&"clout", [_id(f), str(value[f])]])
			for f in had:
				if not value.has(f):
					out.append([&"clout", [_id(f), "0"]])
		_:
			var held: Array = u.bio.get(LISTS[verb]) if u.bio and LISTS.has(verb) else []
			for x in value:
				if _find(held, x) < 0:
					out.append([verb, [_word(x)]])
			for x in held:
				if _find(value, x) < 0:
					out.append([verb, ["-" + _word(x)]])
	return out


# --- Plans

static func plan(o: SoulOps, verb: StringName, words: Array) -> Dictionary:
	var u := o.unit()
	var w0 := str(words[0]) if words.size() > 0 else ""
	var w1 := str(words[1]) if words.size() > 1 else ""
	match verb:
		&"learn":
			var s: Skill = _skill(o, w0)
			if s == null:
				return o.refuse(&"bad_word", verb, 0, w0)
			var rank := 1
			if w1 != "":
				if not w1.is_valid_int() or int(w1) < 1 or int(w1) > RANK_MAX:
					return o.refuse(&"bad_word", verb, 1, w1, words)
				rank = int(w1)
				if s.max_rank > 0 and rank > s.max_rank and not Expanded.open(&"soulforge"):
					return o.refuse(&"locked")
			var l: Array[Slot] = u.learned.duplicate()
			var at := _slot(l, s)
			if at >= 0:
				if w1 == "" or l[at].rank == rank:
					return {writes = [], shown = [s.title()], title = "Learn " + s.title()}
				var sl: Slot = ForgeLog.deep(l[at])
				sl.rank = rank
				l[at] = sl
			else:
				var sl := Slot.new()
				sl.skill = s
				sl.rank = rank
				l.append(sl)
			return {writes = [["learned", l]], shown = [s.title() if rank == 1 else "%s %s" % [s.title(), Skill.roman(rank)]], title = "Learn " + s.title()}
		&"forget":
			var s: Skill = _skill(o, w0)
			var l: Array[Slot] = u.learned.duplicate()
			var at := _slot(l, s) if s else -1
			if at < 0:
				return o.refuse(&"bad_word", verb, 0, w0)
			l.remove_at(at)
			return {writes = [["learned", l]], shown = [s.title()], title = "Forget " + s.title()}
		&"stat":
			var f: StringName = STATS.get(w0, &"")
			if f == &"":
				for k in STATS:
					if String(STATS[k]) == w0:
						f = STATS[k]
			if f == &"":
				return o.refuse(&"bad_word", verb, 0, w0)
			return _number(o, verb, f, w1, 1, w0 if w0 in STATS else String(f).substr(0, 3), words)
		&"level":
			return _number(o, verb, &"level", w0, 1, "")
		&"hp":
			return _number(o, verb, &"max_hp", w0, 1, "")
		&"temper":
			var t: Variant = _temper(w0, true)
			if t == null:
				return o.refuse(&"bad_word", verb, 0, w0)
			return _bio(u, [["bio/behaviour", t]], [shown(o, verb, w0)])
		&"also", &"adjective", &"property", &"grudge", &"fancy":
			return _list(o, verb, w0)
		&"tag":
			var gone := w0.begins_with("-")
			var word := StringName(w0.trim_prefix("-").replace(" ", "_").to_lower())
			if word == &"":
				return o.refuse(&"bad_word", verb, 0, w0)
			if LookSeam.owns_tag(word):  # (the look's table gives it: `beard short`, not a typed word)
				return o.refuse(&"locked")
			var held: Array[StringName] = u.tags.duplicate()
			if gone != (word in held):
				return o.refuse(&"bad_word", verb, 0, w0) if gone else {writes = [], shown = [String(word)]}
			if gone:
				held.erase(word)
			else:
				held.append(word)
			return {writes = [["tags", held]], shown = [("-" if gone else "") + String(word)], title = "Tag " + String(word)}
		&"clout":
			var f: Faction = o._res(&"Faction", w0) as Faction
			if f == null:
				return o.refuse(&"bad_word", verb, 0, w0)
			if not w1.is_valid_int() or absi(int(w1)) > CLOUT_MAX:
				return o.refuse(&"bad_word", verb, 1, w1, words)
			var c: Dictionary[Faction, int] = {}
			if u.bio:
				c.assign(u.bio.clout)
			if int(w1) == 0:
				c.erase(f)
			else:
				c[f] = int(w1)
			return _bio(u, [["bio/clout", c]], [f.name, w1])
		&"appearance":
			var a := " ".join(PackedStringArray(words.map(func(x: Variant) -> String: return str(x).replace("_", " ").capitalize())))
			return _bio(u, [["bio/appearance", "" if w0 == "none" else a]], [a])
		&"look":
			if w0 == "none":
				return {writes = [["look", null]], shown = ["None"]}
			var tex: Resource = null
			for e in Catalogue.pictures():
				if Catalogue.id_of(e.path.get_file().get_basename()) == Catalogue.id_of(w0):
					tex = e.get_value()
					break
			return {writes = [["look", tex]], shown = [w0.capitalize()]} if tex else o.refuse(&"bad_word", verb, 0, w0)
		&"vibe":
			var v := "" if w0 == "none" else w0.replace("_", " ").capitalize()
			return {writes = [["vibe", v]], shown = [v if v != "" else "None"]}
		&"aura":
			if not w0.is_valid_int() or absi(int(w0)) > 2:
				return o.refuse(&"bad_word", verb, 0, w0)
			return {writes = [["aura", int(w0)]], shown = [w0]}
	return {why = &"unknown"}


# A whole number into a unit field, behind the key (expanded, R32).
static func _number(o: SoulOps, verb: StringName, field: StringName, w: String, low: int, key: String, said: Array = []) -> Dictionary:
	var arg := 1 if key != "" else 0
	if not w.is_valid_float() or float(w) < low or float(w) > STAT_MAX or (field != &"reach" and not w.is_valid_int()):
		return o.refuse(&"bad_word", verb, arg, w, said)
	if not Expanded.open(&"soulforge"):
		return o.refuse(&"locked")
	var n: Variant = float(w) if field == &"reach" else int(w)
	return {writes = [[String(field), n]], shown = [w], title = String(field).capitalize().replace("_", " ") if key != "" else ""}  # (a stat is titled by its name: "Strength")


# Writes onto the unit's bio, a blank one first when it has none (the Persona button's event, in the same group).
static func _bio(u: Unit, writes: Array, shown_words: Array) -> Dictionary:
	var out := [["bio", Bio.new()]] if u.bio == null else []
	return {writes = out + writes, shown = shown_words}


# A temper word as a BEHAVIOURS id ("power-hungry" -> power_hungry), &"" for none, null for a word that names none.
static func _temper(w: String, allow_none: bool) -> Variant:
	if w == "none" and allow_none:
		return &""
	var id := StringName(Catalogue.id_of(w))
	return id if id in Bio.BEHAVIOURS else null


# An add (or a "-" take away) on one of a bio's lists.
static func _list(o: SoulOps, verb: StringName, w: String) -> Dictionary:
	var u := o.unit()
	var gone := w.begins_with("-")
	var word := w.trim_prefix("-")
	var field := "bio/" + String(LISTS[verb])
	var held: Array = u.bio.get(LISTS[verb]).duplicate() if u.bio else []
	var item: Variant
	match verb:
		&"also":
			item = _temper(word, false)
			if item == null or (u.bio and item == u.bio.behaviour):
				return o.refuse(&"bad_word", verb, 0, word)
		&"property":
			item = o._res(&"Property", word)
			if item == null:
				return o.refuse(&"bad_word", verb, 0, word)
		&"adjective":
			item = word.replace("_", " ").capitalize()
			if item == "":
				return o.refuse(&"bad_word", verb, 0, word)
		_:
			item = word.replace("_", " ")
			if item == "":
				return o.refuse(&"bad_word", verb, 0, word)
	var at := _find(held, item)
	if gone:
		if at < 0:
			return o.refuse(&"bad_word", verb, 0, w)
		held.remove_at(at)
	elif at < 0:
		held.append(item)
	else:
		return {writes = [], shown = [str(_word(item))]}
	if verb == &"property":
		var typed: Array[Property] = []
		typed.assign(held)
		held = typed
	elif verb == &"also":
		var typed: Array[StringName] = []
		typed.assign(held)
		held = typed
	else:
		var typed: Array[String] = []
		typed.assign(held)
		held = typed
	return _bio(u, [[field, held]], [("-" if gone else "") + shown(o, verb, _word(item))])


# --- Small tables

# The index of x in list (a word by its lower case, a resource by its file), -1 if none.
static func _find(list: Array, x: Variant) -> int:
	for i in list.size():
		if _w(list[i]) == _w(x):
			return i
	return -1


# A list entry as a comparable word.
static func _w(x: Variant) -> String:
	if x is Resource:
		return _id(x)
	return str(x).to_lower().replace("_", " ")


# An entry as the word that says it: a resource's file id, a string's own words with `_` for a space.
static func _word(x: Variant) -> String:
	return _id(x) if x is Resource else str(x).replace(" ", "_")


static func _id(r: Resource) -> String:
	return r.resource_path.get_file().get_basename()


static func _s(x: Variant) -> String:
	return String(x)


# A skill by its file id or its shown name ("Ember Hex ??" as ember_hex): the file first, then the names of every skill, read once.
static var _by_name := {}


static func _skill(o: SoulOps, w: String) -> Skill:
	var s: Skill = o._res(&"Skill", w)
	if s or w.strip_edges() == "":
		return s
	if _by_name.is_empty():
		for e in Catalogue.of(&"Skill"):
			var sk: Skill = load(e.path)
			if sk:
				_by_name[Catalogue.id_of(sk.title().replace("??", ""))] = sk
	return _by_name.get(Catalogue.id_of(w.replace("??", "")))


static func _slot(l: Array, s: Skill) -> int:
	for i in l.size():
		if l[i] and l[i].skill == s:
			return i
	return -1
