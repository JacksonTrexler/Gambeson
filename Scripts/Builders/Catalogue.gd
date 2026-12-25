class_name Catalogue
extends RefCounted

# What a builder can pick from, by class: the data files of each kind (Skills/, Effects/, Roles/...), the behaviour scripts,
# the unit scenes, and the drafts saved from the builders (user://forge/drafts/<kind>). One map from a class name to where its
# files live, so every picker (Fields.Pick, Fields.List, the builders' Start from and Open lists) reads the same answer: a
# new kind of data needs one line here, not a picker of its own.

const DRAFTS := "user://forge/drafts"  # (drafts from user://builders are copied here once: Drafts.migrate_old())

# Class name -> the content kind (Content.KINDS) whose folders it lists: the game's, then the player's (Content.dirs(), the one source).
const KINDS := {&"Skill": &"skill", &"Effect": &"effect", &"Item": &"item", &"Terrain": &"terrain", &"ArenaSetup": &"arena", &"Cue": &"cue"}
# Class name -> the folders of a class Content has no kind for.
const DIRS := {
	&"Role": ["res://Roles"],
	"SkillRoot": ["res://Trees"],
	&"Race": ["res://Races"],
	&"Faction": ["res://Factions"],
	&"Reserve": ["res://Reserves"],
	&"Loot": ["res://Loot"],
	&"Formation": ["res://Formations"],
	&"Strategy": ["res://Strategies"],
	&"Property": ["res://Properties"],
}
# Classes a picker may make a new, inline one of (a skill's own effect, tier, check; a unit's slot): small records that belong
# to the thing holding them. The rest are shared files, picked by name.
const INLINE: Array[StringName] = [&"Effect", &"Tier", &"Slot", &"SkillCheck", &"Requirement", &"Downed", &"Bio", &"ArenaSide",
		&"SkillTweak", &"Behaviour", &"Pattern"]
const ICON_DIRS := {"res://Skills": "res://Icons/Skills", "res://Items": "res://Icons/Items", "res://Effects": "res://Icons/Effects"}  # folder -> where its icons are
const PICTURES: Array[String] = ["res://Units", "res://Icons/Skills", "res://Tiles"]  # where a Texture2D field looks

static var _files := {}  # folder -> [file names], read once a run (refresh() forgets)


# An entry a picker offers: what it's called and how to make (or load) it. `id` is its file's name (a tag entry sets its own), `tags`
# and `picture()` are read the first time a picker asks (a file's own `tags`, its icon file), `pin` keeps a special row (None, New)
# on top of an unfiltered list.
class Entry:
	var label := ""
	var path := ""  # the file it loads from; "" for a new one
	var make: Callable
	var id := ""
	var pin := false
	var _tags: Variant = null
	var _pic: Variant = false

	func _init(l: String, p: String, m: Callable) -> void:
		label = l
		path = p
		make = m
		id = p.get_file().get_basename()

	func get_value() -> Variant:
		return make.call()

	# What a recent-picks list remembers it by.
	func key() -> String:
		return path if path != "" else id

	func set_tags(t: Array) -> Entry:
		_tags = t
		return self

	# The tags of the resource it loads (a skill's, an item's), [] for a file with none.
	func tags() -> Array:
		if _tags == null:
			_tags = []
			if path.ends_with(".tres"):
				var r: Variant = load(path)
				if r is Object and "tags" in r:
					_tags = Array(r.get("tags"))
			elif path.ends_with(".gd") and path.begins_with("res://Behaviours/"):
				_tags = Array(Behaviour.hooks_of(load(path)))  # a behaviour's tags are the moments it has a part in (its hook chips)
		return _tags

	# Its icon: the picture itself for a .png, else the icon file beside the kind (Icons/Skills/<id>.png); null: none.
	func picture() -> Texture2D:
		if _pic is bool:
			_pic = null
			if path.ends_with(".png"):
				_pic = load(path)
			elif id != "":
				var dir: String = ICON_DIRS.get(path.get_base_dir(), "")
				var p := dir.path_join(id + ".png")
				if dir != "" and ResourceLoader.exists(p):
					_pic = load(p)
		return _pic


static func refresh() -> void:
	_files.clear()


# The .tres files of class `cls` (by its folders), as entries named by the resource's name, else its file.
static func of(cls: StringName) -> Array[Entry]:
	var out: Array[Entry] = []
	if cls == &"Behaviour":
		return behaviours()
	if cls == &"Texture2D":
		return pictures()
	if cls == &"PackedScene":
		return units()
	for p in paths(cls):
		out.append(Entry.new(_label_of(p), p, func() -> Resource: return Content.load_path(p)))
	return out


# The .tres paths of class `cls`: a Content kind's (the game's, then the player's that pass its scan, read now) and, for skills, the
# builders' drafts; else the class's own folders.
static func paths(cls: StringName) -> Array[String]:
	var out: Array[String] = []
	if KINDS.has(cls):
		for p in Content.all(KINDS[cls]):
			if p.ends_with(".tres"):
				out.append(p)
		if cls == &"Skill":
			out.append_array(_in(DRAFTS + "/skills"))
		return out
	for d: String in DIRS.get(cls, []):
		out.append_array(_in(d))
	return out


static func _in(d: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in files(d, ".tres"):
		out.append(d.path_join(f))
	return out


# Whether a field of this class may make a new one in place.
static func inline(cls: StringName) -> bool:
	return cls in INLINE


# A new, blank one of class `cls` (a script class), or null.
static func blank(cls: StringName) -> Variant:
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if c.class == cls:
			return load(c.path).new()
	return null


# Every behaviour script (Behaviours/*.gd), each entry making a fresh one with its settings at their defaults.
static func behaviours() -> Array[Entry]:
	var out: Array[Entry] = []
	for f: String in files("res://Behaviours", ".gd"):
		var p := "res://Behaviours/" + f
		out.append(Entry.new(f.get_basename().capitalize(), p, func() -> Behaviour: return load(p).new()))
	return out


# Unit scenes: Scenes/ (Army.scenes()) and the unit builder's drafts.
static func units() -> Array[Entry]:
	var out: Array[Entry] = []
	for s: PackedScene in Army.scenes():
		out.append(Entry.new(s.resource_path.get_file().get_basename().capitalize(), s.resource_path, func() -> PackedScene: return s))
	for f: String in files(DRAFTS + "/units", ".tscn"):
		var p := DRAFTS + "/units/" + f
		out.append(Entry.new(f.get_basename().capitalize() + " (draft)", p, func() -> Resource: return load(p)))
	return out


static func pictures() -> Array[Entry]:
	var out: Array[Entry] = []
	for d in PICTURES:
		for f: String in files(d, ".png"):
			var p := d.path_join(f)
			out.append(Entry.new("%s/%s" % [d.get_file(), f.get_basename()], p, func() -> Resource: return load(p)))
	return out


# The files in folder d ending in `ext` (an export's .remap stripped), sorted; [] for a folder that isn't there.
static func files(d: String, ext: String) -> Array[String]:
	var key := d + "|" + ext
	if key not in _files:
		var got: Array[String] = []
		if DirAccess.dir_exists_absolute(d):
			for f in DirAccess.get_files_at(d):
				f = f.trim_suffix(".remap")
				if f.ends_with(ext) and f not in got:
					got.append(f)
		got.sort()
		_files[key] = got
	return _files[key]


# Tags a tag field suggests: every coloured tag word and every parent and child (Tags.gd), sorted.
static func tags() -> Array[StringName]:
	var out: Array[StringName] = []
	for t: StringName in Tags.COLOR:
		out.append(t)
	for k: StringName in Tags.PARENT:
		for t: StringName in [k, Tags.PARENT[k]]:
			if t not in out:
				out.append(t)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


# A thing's name as a picker shows it: its `name`, else its file, capitalised.
static func name_of(r: Object) -> String:
	if r == null:
		return "None"
	if "name" in r and r.get("name") is String and r.get("name") != "":
		return r.get("name")
	if r is Resource and r.resource_path != "" and not r.resource_path.contains("::"):
		return r.resource_path.get_file().get_basename().capitalize()
	if r.get_script():
		return (r.get_script() as Script).resource_path.get_file().get_basename().capitalize()
	return r.get_class()


# What a picker's trigger shows for a value held now: a file's label, else its name.
static func label_of(r: Object) -> String:
	if r is Resource and r.resource_path != "" and not r.resource_path.contains("::"):
		return _label_of(r.resource_path)
	return name_of(r)


# A tag (or any word) as an entry: its own id and its colour chip.
static func word_entry(w: StringName) -> Entry:
	var e := Entry.new(String(w), "", func() -> StringName: return w)
	e.id = String(w)
	return e.set_tags([w])


static func _label_of(p: String) -> String:
	return p.get_file().get_basename().capitalize() + (" (draft)" if p.begins_with("user://") else "")


# A file-safe id from a name a person typed: "Ember Lash" -> "ember_lash".
static func id_of(text: String) -> String:
	var out := ""
	for ch in text.strip_edges().to_lower():
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	return out.trim_prefix("_").trim_suffix("_")


# Whether this run can write the project's own files (a run from the source with the editor build: res:// is the folder).
static func source_run() -> bool:
	return OS.has_feature("editor")
