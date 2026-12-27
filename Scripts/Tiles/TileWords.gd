class_name TileWords
extends RefCounted

# The words a tile is said in (docs/plans/tileparts.md 2.2), so "green wet glowy" works: the table is `words` in Assets/tiles/tiles.d/10-words.json
# (TileCompose.knobs() merges it), the rest is what the game already has - ramps (TileCompose.ramps()), the tags the rules know
# (ContentCheck.known, Tags, Glossary), tile parts (Assets/tiles/parts/), effects (Effects/*.tres by id, shown name, then Effect stat).
# A bare word resolves colour, adjective, tag, part, effect, first match wins (line()); one that names nothing resolves to nothing, and the
# verb that meets it refuses it with the nearest words (Ops.suggest): nothing is invented.

const PARTS := "res://Assets/tiles/parts"
const EFFECTS := "res://Effects"
const NOT_A_COLOUR := Color(0.123, 0.456, 0.789, 0.0123)  # Color.from_string's answer for a name it doesn't know


static func table() -> Dictionary:
	var w: Variant = TileCompose.knobs().get("words", {})
	return w if w is Dictionary else {}


static func colours() -> Dictionary:
	return table().get("colours", {})


static func adjectives() -> Dictionary:
	return table().get("adjectives", {})


# The named starting points the Tile tab's Start from offers: name -> the lines said (recipes in the words table).
static func recipes() -> Dictionary:
	var r: Variant = table().get("recipes", {})
	return r if r is Dictionary else {}


# The verb lines a bare word stands for ("green": ["tint green"], "glowy": ["glow 1"]), or [] when it names nothing.
static func line(word: String) -> PackedStringArray:
	var w := word.to_lower()
	if table_ramp(w) != &"":
		return PackedStringArray(["tint " + w])
	if adjectives().has(w):
		return PackedStringArray(adjectives()[w])
	if is_tag(w):
		return PackedStringArray(["tag " + w])
	var p := part(w)
	if p:
		return PackedStringArray(["%s %s" % ["ground" if p.kind == &"ground" else ("edge" if p.kind == &"edge" else "part"), p.id]])
	if effect(w):
		return PackedStringArray(["while_on " + w])
	if ramp(w) != &"":  # (last: a Godot colour name never takes a word the game already means)
		return PackedStringArray(["tint " + w])
	return PackedStringArray()


# Every word line() knows that a person would say (for a refusal's nearest): colours, adjectives, chip tags, parts, effects.
static func vocabulary() -> PackedStringArray:
	var out := PackedStringArray(colours().keys() + adjectives().keys())
	out.append_array(PackedStringArray(table().get("tag_chips", [])))
	out.append_array(part_ids())
	out.append_array(effect_ids())
	out.append_array(PackedStringArray(effect_aliases().keys()))
	return out


# --- Colours

# A colour word, a ramp's own name ("plant.moss"), a hex ("#5a8a3a") or any colour name Godot knows ("purple": its hex), dyed by TileCompose
# as the ramp a look's slot names; &"" for none. The table's words win (table_ramp).
static func ramp(w: String) -> StringName:
	var r := table_ramp(w)
	if r != &"":
		return r
	if w.begins_with("#"):
		return &""
	var c := Color.from_string(w, NOT_A_COLOUR)  # (a bare hex-looking word like "bad" is a word, not a colour: only names here)
	if c != NOT_A_COLOUR and not Color.html_is_valid(w):
		return StringName("#" + c.to_html(false))
	return &""


# The table's colour words, a ramp's own name or a #rrggbb hex.
static func table_ramp(w: String) -> StringName:
	if colours().has(w):
		return StringName(colours()[w])
	if TileCompose.ramps().has(w):
		return StringName(w)
	if w.begins_with("#") and w.length() == 7 and Color.html_is_valid(w):
		return StringName(w)
	return &""


# --- Tags

static var _tags: Dictionary = {}


# The tags the rules know: the words ContentCheck knows a skill's tags by (skill.py known-tags), Tags' coloured words, Glossary's terms.
static func tags() -> Dictionary:
	if _tags.is_empty():
		var snake := RegEx.create_from_string("^[a-z][a-z0-9_]*$")
		for t: Variant in ContentCheck.known("skills").keys() + Tags.COLOR.keys() + Glossary.TERMS.keys():
			if snake.search(str(t)):
				_tags[str(t)] = true
	return _tags


static func is_tag(w: String) -> bool:
	return tags().has(w)


# --- Parts

static var _parts: Dictionary = {}


static func parts() -> Dictionary:
	if _parts.is_empty():
		for f in Catalogue.files(PARTS, ".tres"):
			var p: TilePart = load(PARTS + "/" + f)
			if p:
				_parts[String(p.id)] = p
	return _parts


static func part_ids(kinds: Array = []) -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in parts():
		if kinds.is_empty() or (parts()[id] as TilePart).kind in kinds:
			out.append(id)
	return out


# A part by its id or shown name ("pebbles", "Pebbles ??"), or null.
static func part(w: String) -> TilePart:
	if parts().has(w):
		return parts()[w]
	for p: TilePart in parts().values():
		if Catalogue.id_of(ContentCheck.bare(p.name)) == Catalogue.id_of(w):
			return p
	return null


# --- Effects

static func effect_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for f in Catalogue.files(EFFECTS, ".tres"):
		out.append(f.get_basename())
	return out


# The effect a word names, most exact first: its file name, a declared alias (`effects` in the words table: "damage" is venom, since the stat
# "damage" is a buff), its shown name, the same word's stem ("daze" is Dazed; the shortest file that shares it), then an Effect stat
# ("poison" is venom's). The stat is last and loosest: it says what an effect changes, not whether it helps. Null for none.
static func effect(w: String) -> Effect:
	var id := Catalogue.id_of(w)
	if id == "":
		return null
	var alias := str(effect_aliases().get(id, ""))
	for pick: String in [id, alias]:
		if pick != "" and ResourceLoader.exists("%s/%s.tres" % [EFFECTS, pick]):
			return load("%s/%s.tres" % [EFFECTS, pick])
	var all: Array[Effect] = []
	for f in effect_ids():  # (shortest id first: "dazed" before "dazed_dex")
		all.append(load("%s/%s.tres" % [EFFECTS, f]))
	all.sort_custom(func(a: Effect, b: Effect) -> bool: return a.resource_path.length() < b.resource_path.length())
	for e in all:
		if Catalogue.id_of(ContentCheck.bare(e.name)) == id:
			return e
	var st := stem(id)
	for e in all:
		if stem(e.resource_path.get_file().get_basename()) == st or stem(Catalogue.id_of(ContentCheck.bare(e.name))) == st:
			return e
	for e in all:
		if e.stat == id:
			return e
	return null


# word -> effect file id: what the table says a word means when its stat would say the opposite (words.effects).
static func effect_aliases() -> Dictionary:
	var a: Variant = table().get("effects", {})
	return a if a is Dictionary else {}


# A word without its ending ("daze", "dazed" and "dazing" are "daz"), so a verb and its status meet.
static func stem(id: String) -> String:
	for suffix: String in ["ing", "ed", "es", "e", "s", "d"]:
		if id.ends_with(suffix) and id.length() - suffix.length() >= 3:
			return id.trim_suffix(suffix)
	return id


# The Effect stats there are (Effect.stat's enum): what an inline effect may say ("regen 0.1").
static func stats() -> PackedStringArray:
	for p in Effect.new().get_property_list():
		if p.name == "stat":
			return PackedStringArray(str(p.hint_string).split(","))
	return PackedStringArray()
