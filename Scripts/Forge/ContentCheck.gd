class_name ContentCheck
extends RefCounted

# One rule set the game runs on content, shipped or a player's (docs/plans/forges.md 4.3): the forges show
# its problems as marks, Util/forge_check.gd prints them for every shipped file, and Util/parity.sh holds it
# to the Python checks (skill.py, unit.py, item.py, tile.py, mechanic.py), whose file-level rules (refs,
# uids, stubs, git) stay theirs. Each rule is a small function named after its Python twin.
#   ContentCheck.problems("skill", load("res://Skills/kick.tres"), "res://Skills/kick.tres") -> [Problem]
# Kinds: skill, behaviour (a Script), unit (a PackedScene), item, terrain, effect, property.
# A problem's word is two or three words, shown as a mark, never a sentence (R19). No StringName literals
# here: skill.py's known tags are every &"word" in Scripts/.

const KNOWN := "res://Assets/content/known_tags.json"  # skill.py known-tags writes it for exports; a source run computes the list live
# What a behaviour does, in a cast or outside one: apply, dealt (after an active's damage lands) and the hooks
# Battle and Unit call. skill.py's check_behaviours reads this list too (one list for both).
const DOES := ["apply", "dealt", "act", "chains", "riding", "passive_act", "aided", "blown", "cursed", "takes", "won", "prevails", "apply_at", "lets_word", "hurt", "healing", "affinity", "command_mod", "ordered", "step_cost", "aim", "edge", "guard", "bonus", "felled", "held", "refunds", "unguarded", "foresee", "reprisal", "revives", "strides", "react", "neutralized", "wearing", "striking", "adds", "spared", "armor", "summon_ap", "armor_slot", "slot_works", "slot_defense", "slot_blocked", "slot_toll", "disabling", "slain", "slots_taken", "opening", "passed", "rolls", "evading", "docking", "illusory", "gripping", "cast_at", "unchanneled"]
const FLAVOUR := ["idealism", "lawful"]  # tags only lore reads, for now (skill.py FLAVOUR)
const TAPPING := ["helpless", "sleep"]  # Effect stats that take a unit's actions away (skill.py TAPPING)
const NUMERALS := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
const SKILL_ICONS := "res://Icons/Skills/"
const ITEM_ICONS := "res://Icons/Items/"
const UNIT_SCENE := "res://Scenes/unit.tscn"


class Problem:
	var prop: String  # the field it marks ("" for the whole thing)
	var level: String  # "bad" (it can't publish) or "warn"
	var word: String  # two or three words

	func _init(p: String, w: String, l := "bad") -> void:
		prop = p
		word = w
		level = l

	func _to_string() -> String:
		return "%s (%s)%s" % [word, prop, "" if level == "bad" else " [warn]"]


static var _known := {}  # "skills" / "scripts" -> {tag: true}
static var _names := {}  # shown name, lower, ?? off -> [res path] of shipped skills
static var _reached := {}  # res://Skills/<id>.tres -> true: on a tree, role, item, unit or granted by a skill


# Everything wrong with res, a `kind` of content at `path` (res:// shipped, user:// a player's). others: shown
# names of player skills to keep unique against, beside the shipped ones (none given: the player's own, from Content).
static func problems(kind: String, res: Variant, path: String, others: Array = []) -> Array:
	var out: Array = []
	if res == null:
		out.append(Problem.new("", "won't load"))
		return out
	match kind:
		"skill":
			_skill(out, res, path, others)
		"behaviour":
			_behaviour(out, res)
		"unit":
			_unit(out, res)
		"item":
			_item(out, res, path)
		"terrain":
			check_look(out, res)
			_tagged(out, res)
		"effect":
			check_stats(out, [res])
			_tagged(out, res)
		"property":
			check_does(out, res)
			check_stats(out, res.effects)
			_tagged(out, res)
	return out


# The tag rules every kind shares (mechanic.py check_tag_ids, check_colours), on it and what it embeds.
static func _tagged(out: Array, res: Object) -> void:
	check_tag_ids(out, res)
	check_colours(out, res)


# --- skill (skill.py check)

static func _skill(out: Array, s: Skill, path: String, others: Array) -> void:
	check_names(out, s, path, others)
	check_name_shape(out, s)
	check_tags(out, s)
	check_behaviours(out, s)
	check_check_tags(out, s)
	check_difficulty_words(out, s, ["difficulty"])
	check_qualities(out, s)
	if not path.begins_with("res://"):  # shipped free actives (Attack, Hold, Retreat) are design; a player's needs a price
		check_cost(out, s)
	if s.stub == "":  # terms.gd skips stubs too
		check_knobs(out, s)
		check_density(out, s)
		check_gists(out, s)
	check_icons(out, path, SKILL_ICONS)
	if path.begins_with("res://"):
		check_reachable(out, path)
	_tagged(out, s)


static func check_names(out: Array, s: Skill, path: String, others: Array) -> void:
	var n := bare(s.name)
	if n == "":
		out.append(Problem.new("name", "no name"))
		return
	var clash: Array = _shipped_names().get(n.to_lower(), []).filter(func(p: String) -> bool: return p != path)
	var theirs: Array = others if not others.is_empty() else _player_names(path)
	if not clash.is_empty() or theirs.any(func(x: String) -> bool: return bare(x).to_lower() == n.to_lower()):
		out.append(Problem.new("name", "name taken"))


static func check_name_shape(out: Array, s: Skill) -> void:
	var words := bare(s.name).split(" ", false)
	if words.size() > 1 and words[-1] in NUMERALS:
		out.append(Problem.new("name", "rank numeral"))
	if words.size() > 5:
		out.append(Problem.new("name", "name too long"))


static func check_tags(out: Array, s: Skill) -> void:
	for t in s.tags:
		if not known("skills").has(String(t)):
			out.append(Problem.new("tags", "unknown tag"))
			return


# Its behaviours are code-owned scripts in res://Behaviours (a player file embedding its own script is refused),
# and one that reacts makes the skill a reaction (skill.py check_behaviours' skill side).
static func check_behaviours(out: Array, s: Skill) -> void:
	for b in s.behaviours:
		var sc: Script = b.get_script() if b else null
		if sc == null or not sc.resource_path.begins_with("res://Behaviours/"):
			out.append(Problem.new("behaviours", "foreign behaviour"))
		elif "react" in Behaviour.hooks_of(sc) and not s.tags.has(StringName("reaction")):
			out.append(Problem.new("tags", "needs reaction"))


# A skill that can tap a unit carries taps, one that executes carries execute (skill.py check_check_tags).
static func check_check_tags(out: Array, s: Skill) -> void:
	var stats := {}
	var scripts := {}
	for r in _embedded(s, true):
		if r is Effect:
			stats[r.stat] = true
		elif r is Behaviour:
			var sc: Script = r.get_script()
			scripts[sc.resource_path] = true
			for v in sc.get_script_constant_map().values():
				if v is Effect:
					stats[v.stat] = true
	if TAPPING.any(func(x: String) -> bool: return stats.has(x)) and not s.tags.has(StringName("taps")):
		out.append(Problem.new("tags", "needs taps"))
	if scripts.has("res://Behaviours/slay.gd") and not s.tags.has(StringName("execute")):
		out.append(Problem.new("tags", "needs execute"))


static func check_difficulty_words(out: Array, r: Object, fields: Array) -> void:
	for f: String in fields:
		var w := String(r.get(f))
		if w != "" and Difficulty.word(w) == StringName():
			out.append(Problem.new(f, "difficulty is not a known word"))


static func check_qualities(out: Array, r: Object) -> void:  # mechanic.py / item.py: enchanted and honed exclude each other
	if r.tags.has(StringName("enchanted")) and r.tags.has(StringName("honed")):
		out.append(Problem.new("tags", "enchanted and honed"))


static func check_cost(out: Array, s: Skill) -> void:  # SkillBuilder's rule: an active costs something
	if not s.passive and not s.priced() and s.ap <= 0.0 and s.cost <= 0 and not s.auto:
		out.append(Problem.new("cost", "no cost"))


static func check_knobs(out: Array, s: Skill) -> void:  # SkillTerms.knob_problems(), as terms.gd knobs-check
	if not SkillTerms.of(s).knob_problems(s).is_empty():
		out.append(Problem.new("scaling", "scaling or β/d tag with nothing to tune"))


static func check_density(out: Array, s: Skill) -> void:  # SkillTerms.density_why() against no_density, as terms.gd density-check
	var why := SkillTerms.of(s).density_why()
	if why != "" and s.no_density == "":
		out.append(Problem.new("no_density", "no_density note missing"))
	elif s.no_density != "" and why == "":
		out.append(Problem.new("no_density", "no_density note not needed"))


static func check_gists(out: Array, s: Skill) -> void:  # Gist.of() says something, without digits, as terms.gd gist-check
	var said := Glossary.plain(Gist.of(s))
	if said.strip_edges() == "" or RegEx.create_from_string("\\d").search(said):
		out.append(Problem.new("gist", "gist is empty or has a number"))


static func check_icons(out: Array, path: String, dir: String) -> void:  # a player's may wait for art: a warning
	if path.begins_with("res://"):
		if not ResourceLoader.exists(dir + path.get_file().get_basename() + ".png"):
			out.append(Problem.new("icon", "no icon"))
	else:  # a player's icon is where Content puts it (icons/<kind>/<id>.png under its root), as the Icon tab writes it
		var kind: StringName = &"skill" if dir == SKILL_ICONS else &"item"
		if not FileAccess.file_exists(Content.icon_path(kind, path.get_file().get_basename(), true)):
			out.append(Problem.new("icon", "no icon", "warn"))


static func check_reachable(out: Array, path: String) -> void:
	if not _reachable().has(path):
		out.append(Problem.new("", "unreachable"))


# --- behaviour (skill.py check_behaviours' file side): a Script in res://Behaviours

static func _behaviour(out: Array, sc: Script) -> void:
	var h := Behaviour.hooks_of(sc)
	if not ("describe" in h or "describe_as" in h):
		out.append(Problem.new("describe", "says nothing"))
	if not DOES.any(func(x: String) -> bool: return x in h):
		out.append(Problem.new("apply", "does nothing"))


# --- unit (unit.py check): the root node's own properties in its scene

static func _unit(out: Array, ps: PackedScene) -> void:
	var p := _root_props(ps)
	var bio: Bio = p.get("bio")
	if bio:
		check_bio(out, p, bio)
	check_slot_room(out, p)
	check_tag_ids(out, p.get("tags", []))
	check_colours(out, p.get("tags", []))
	for v in p.values():
		for r in (v if v is Array else [v]):
			if r is Resource and (r.resource_path == "" or "::" in r.resource_path):  # its bio, slots: what the scene holds itself
				_tagged(out, r)


static func check_bio(out: Array, p: Dictionary, bio: Bio) -> void:
	for k in ["faction", "look"]:
		if p.get(k) == null:
			out.append(Problem.new(k, "no " + k))
	var sides: Array = bio.clout.keys() + ([p.faction] if p.get("faction") else [])
	var moody := sides.any(func(f: Variant) -> bool: return f is Faction and not f.temperaments.is_empty())  # its side hands out the temper
	if bio.behaviour == StringName() and not moody:
		out.append(Problem.new("behaviour", "no behaviour"))
	elif bio.behaviour != StringName() and bio.behaviour not in Bio.BEHAVIOURS:
		out.append(Problem.new("behaviour", "unknown behaviour"))
	if bio.appearance == "":
		out.append(Problem.new("appearance", "no appearance"))
	for x in bio.also:
		if x not in Bio.BEHAVIOURS:
			out.append(Problem.new("also", "unknown behaviour"))
	if bio.spec != StringName() and bio.spec not in Bio.SPECS:
		out.append(Problem.new("spec", "unknown spec"))
	for f in bio.clout:
		if not (f is Faction and _is_content(f.resource_path, "Factions")):
			out.append(Problem.new("clout", "clout key is not a faction"))


static func check_slot_room(out: Array, p: Dictionary) -> void:  # what it learned fits its slots, traits aside, unless a class sets them
	if p.get("role"):
		return
	var need := 0
	for sl in p.get("learned", []):
		if not (sl and sl.skill and sl.skill.tags.has(StringName("trait"))):
			need += 1
	if need > 4 + int(p.get("level", 1)) / 4 + int(p.get("extra_slots", 0)):
		out.append(Problem.new("learned", "too many skills"))


# --- item (item.py problems())

static func _item(out: Array, it: Item, path: String) -> void:
	if not String(it.slot) in _enum(it, "slot"):
		out.append(Problem.new("slot", "slot is not a known slot"))
	if not String(it.rarity) in _enum(it, "rarity"):
		out.append(Problem.new("rarity", "rarity is not a known rarity"))
	for t in it.tags:
		if not known("scripts").has(String(t)):
			out.append(Problem.new("tags", "unknown tag"))
			break
	check_qualities(out, it)
	check_book(out, it)
	check_study(out, it)
	check_emblem(out, it)
	check_lent(out, it)
	check_difficulty_words(out, it, ["picks", "prised"])
	check_icons(out, path, ITEM_ICONS)
	_tagged(out, it)


static func check_book(out: Array, it: Item) -> void:
	if (it.temper or it.leans or it.favours) and not (it.slot == "consumable" and it.tags.has(StringName("book"))):
		out.append(Problem.new("slot", "not a book"))
	if it.temper and it.temper not in Bio.BEHAVIOURS:
		out.append(Problem.new("temper", "unknown temper"))
	if it.favours and not ResourceLoader.exists("res://Gods/%s.tres" % it.favours):
		out.append(Problem.new("favours", "no such god"))


static func check_study(out: Array, it: Item) -> void:
	if it.study and not ResourceLoader.exists("res://Trees/%s.tres" % it.study):
		out.append(Problem.new("study", "no such tree"))
	if it.study and it.slot != "consumable":
		out.append(Problem.new("slot", "not consumable"))


static func check_emblem(out: Array, it: Item) -> void:
	if (it.emblem == StringName()) != (it.scope == StringName()):
		out.append(Problem.new("scope" if it.emblem else "emblem", "emblem and scope need each other"))
	if it.emblem and it.emblem not in Modifiers.SYMBOLS and not Tags.coloured(it.emblem):
		out.append(Problem.new("emblem", "emblem is not a symbol or colour tag"))
	if it.scope and it.scope not in Modifiers.SCOPES:
		out.append(Problem.new("scope", "scope is not a known scope"))


# What it lends: skills, optional ones among them and never equipment or traits, and armor lends an equipment
# skill for its Defense.
static func check_lent(out: Array, it: Item) -> void:
	for s in it.skills:
		if not (s is Skill and _is_content(s.resource_path, "Skills")):
			out.append(Problem.new("skills", "not a skill"))
	for s in it.optional:
		if s not in it.skills:
			out.append(Problem.new("optional", "optional skill is not lent"))
		elif s and s.tags.has(StringName("equipment")):
			out.append(Problem.new("optional", "optional equipment"))
		elif s and s.tags.has(StringName("trait")):
			out.append(Problem.new("optional", "optional trait"))
	if it.slot == "armor" and not it.skills.any(func(s: Skill) -> bool: return s != null and s.tags.has(StringName("equipment"))):
		out.append(Problem.new("skills", "no equipment"))


# --- terrain (tile.py check), effect and property (mechanic.py check)

static func check_look(out: Array, t: Terrain) -> void:
	if t.look and t.look.resource_path != "" and not ResourceLoader.exists(t.look.resource_path):
		out.append(Problem.new("look", "look file not found"))


static func check_does(out: Array, p: Property) -> void:
	if p.effects.is_empty() and p.tags.is_empty():
		out.append(Problem.new("effects", "does nothing"))


static func check_stats(out: Array, effects: Array) -> void:
	for e in effects:
		if e and not e.stat in _enum(e, "stat"):
			out.append(Problem.new("stat", "stat is not an Effect stat"))
			return


# --- tags, on anything (mechanic.py): a tag id is lower_snake (a ?? goes on a shown name only), and every tag
# has a colour, its own or its parent's. r: a resource (its tags and bears, and what it embeds) or a tag list.

static func check_tag_ids(out: Array, r: Variant) -> void:
	var snake := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
	for t in _tags(r, true):
		if not snake.search(String(t)):
			out.append(Problem.new("tags", "tag id is not lower_snake"))
			return


static func check_colours(out: Array, r: Variant) -> void:
	var word := RegEx.create_from_string("^\\w+$")
	for t in _tags(r, false):
		if word.search(String(t)) and not Tags.coloured(t):
			out.append(Problem.new("tags", "tag has no colour"))
			return


static func _tags(r: Variant, bears: bool) -> Array:
	if r is Array:
		return r
	var out: Array = []
	for x in [r] + _embedded(r):
		if x is Object:
			for f in ["tags", "bears"] if bears else ["tags"]:
				var v: Variant = x.get(f)
				if v is Array:
					out.append_array(v)
	return out


# --- shared

# The words the rules know (skill.py known-tags): "skills" for a skill's tags (scripts, class names, tags two
# skills share, flavour), "scripts" for an item's. Computed live from the scripts' text when it is readable (a
# source or editor run: no list to go stale in a merge); an exported build has no .gd text and reads KNOWN.
static func known(which: String) -> Dictionary:
	if _known.is_empty():
		var live := _live_known()
		if live.is_empty():
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(KNOWN)) if FileAccess.file_exists(KNOWN) else null
			for k in ["skills", "scripts"]:
				live[k] = {}
				for t in (d.get(k, []) if d is Dictionary else []):
					live[k][t] = true
		_known = live
	return _known[which]


# skill.py known_tags() and script_tags(), on the text: every &"word" in Scripts/ and Behaviours/, FLAVOUR, tags
# two or more skills share, the roles' file names. {} when no script text is there (an export).
static func _live_known() -> Dictionary:
	var rx := RegEx.create_from_string("&\"(\\w+)\"")
	var scripts := {}
	for f in _files("res://Scripts", ["gd"]) + _files("res://Behaviours", ["gd"]):
		for m in rx.search_all(FileAccess.get_file_as_string(f)):
			scripts[m.get_string(1)] = true
	if scripts.is_empty():
		return {}
	var skills := scripts.duplicate()
	for w in FLAVOUR:
		skills[w] = true
	var counts := {}
	for f in _files("res://Skills", ["tres"]):
		var seen := {}
		for m in rx.search_all(FileAccess.get_file_as_string(f)):
			seen[m.get_string(1)] = true
		for w in seen:
			counts[w] = counts.get(w, 0) + 1
	for w in counts:
		if counts[w] > 1:
			skills[w] = true
	for f in _files("res://Roles", ["tres"]):
		skills[f.get_file().get_basename()] = true
	return {skills = skills, scripts = scripts}


# The shown names of the player's saved skills (Content.all), but the one at `path`.
static func _player_names(path: String) -> Array:
	var out: Array = []
	for p in Content.all(&"skill"):
		if p.begins_with("user://") and p != path:
			var s := Content.load_path(p) as Skill
			if s:
				out.append(s.name)
	return out


static func bare(n: String) -> String:  # a shown name without an AI's ??
	return n.strip_edges().trim_suffix("??").strip_edges()


static func _shipped_names() -> Dictionary:
	if _names.is_empty():
		for f in ResourceLoader.list_directory("res://Skills/"):
			if f.ends_with(".tres"):
				var s := load("res://Skills/" + f) as Skill
				if s:
					var k := bare(s.name).to_lower()
					_names[k] = _names.get(k, []) + ["res://Skills/" + f]
	return _names


# Every res://Skills path named by a tree, role, item, unit, script or behaviour, or by another skill (Stonegift:
# Stoneskin): skill.py check_reachable, on the text of the project's files.
static func _reachable() -> Dictionary:
	if _reached.is_empty():
		var rx := RegEx.create_from_string("res://Skills/\\w+\\.tres")
		for f in _files("res://", ["tres", "tscn"]) + _files("res://Scripts", ["gd"]) + _files("res://Behaviours", ["gd"]):
			for m in rx.search_all(FileAccess.get_file_as_string(f)):
				if m.get_string() != f:
					_reached[m.get_string()] = true
	return _reached


static func _files(dir: String, exts: Array) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.get_extension() in exts:
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with("."):
			out.append_array(_files(dir.path_join(sub), exts))
	return out


# The resources it embeds (sub-resources, not files of their own), depth first: what skill.py and mechanic.py
# read in its text. effects: with the Effects files it names (skill.py check_check_tags reads their stats).
static func _embedded(r: Object, effects := false, depth := 0) -> Array:
	var out: Array = []
	if depth > 5:
		return out
	for p in r.get_property_list():
		if not (p.usage & PROPERTY_USAGE_STORAGE) or p.name in ["script", "resource_local_to_scene"]:
			continue
		var v: Variant = r.get(p.name)
		for x in (v if v is Array else (v.values() if v is Dictionary else [v])):
			if x is Resource and not x is Script and x != r:
				var inline: bool = x.resource_path == "" or "::" in x.resource_path
				if inline or (effects and x is Effect):
					out.append(x)
				if inline:
					out.append_array(_embedded(x, effects, depth + 1))
	return out


static func _is_content(path: String, dir: String) -> bool:  # a shipped file of that kind, or a player's
	return path.begins_with("res://%s/" % dir) or path.begins_with("user://")


static func _enum(r: Object, field: String) -> PackedStringArray:
	for p in r.get_property_list():
		if p.name == field:
			return String(p.hint_string).split(",")
	return PackedStringArray()


# The root node's own properties in a scene (its overrides, as unit.py reads the scene's text).
static func _root_props(ps: PackedScene) -> Dictionary:
	var st := ps.get_state()
	var out := {}
	for i in st.get_node_property_count(0):
		out[String(st.get_node_property_name(0, i))] = st.get_node_property_value(0, i)
	return out


# Every shipped file of these kinds (all: none given), sorted, as [kind, res path]: a scene only when it is a unit.
# player: the player's files too (Content.all(kind), those the scan lets load), after the shipped ones of each kind.
const DIRS := {"skill": ["Skills", "tres"], "behaviour": ["Behaviours", "gd"], "unit": ["Scenes", "tscn"], "item": ["Items", "tres"],
	"terrain": ["Terrain", "tres"], "effect": ["Effects", "tres"], "property": ["Properties", "tres"]}


static func shipped(kinds: Array = [], player := false) -> Array:
	var out: Array = []
	for kind: String in (kinds if not kinds.is_empty() else DIRS.keys()):
		var files := Array(DirAccess.get_files_at("res://" + DIRS[kind][0])).filter(func(f: String) -> bool: return f.get_extension() == DIRS[kind][1])
		files.sort()
		for f: String in files:
			var path := "res://%s/%s" % [DIRS[kind][0], f]
			var ps: Variant = load(path) if kind == "unit" else null
			if kind != "unit" or is_unit(ps) or (ps == null and _names_unit(path)):  # a unit that won't load is reported
				out.append([kind, path])
		if player and Content.KINDS.has(StringName(kind)):
			for path: String in Content.all(StringName(kind)):
				if path.begins_with("user://"):
					out.append([kind, path])
	return out


static func _names_unit(path: String) -> bool:  # unit.py's test, on the text of a scene that won't load
	var text := FileAccess.get_file_as_string(path)
	return text.contains("instance=ExtResource") and text.contains(UNIT_SCENE)


# Whether a scene is a unit: its root an instance of the unit scene.
static func is_unit(ps: PackedScene) -> bool:
	var base := ps.get_state().get_node_instance(0) if ps and ps.get_state().get_node_count() > 0 else null
	return base != null and base.resource_path == UNIT_SCENE
