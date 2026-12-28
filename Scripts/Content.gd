class_name Content
extends RefCounted

# Where each kind of content lives: the game's own (res://, which the editor's forges write) and the player's (user://content/<kind>/,
# which the in-game forges publish to), so every resolve site (Skill.by_id, Item.icon, Save, Unit's bar, Army.scenes, ArenaSetup) asks
# one table (docs/plans/forges.md 4.1). A file's id is its basename; a player file's is "user:<basename>", so a save names it beside
# the game's ids and an old save reads unchanged. A player file is scanned before it loads: one with a script outside res://Scripts,
# res://Behaviours or res://addons (an embedded GDScript included) is refused (players compose; they don't ship code).
# Hidden ids (R26-R28): gid() is a resource's unique id in its metadata, never shown; mark_keyed() marks one made with expanded options.
# Seam: Catalogue.DIRS (the builders' pickers) keeps its own folders until w95-skillforge points it here.

const PREFIX := "user:"  # a player id as a save names it
const SAFE: Array[String] = ["res://Scripts/", "res://Behaviours/", "res://addons/"]  # where a player file's scripts may live
# kind -> res dir, user subdir, extension, icon (res pattern, user subdir; "" none). A new kind is one line.
const KINDS := {
	&"skill": {res = "res://Skills", user = "skills", ext = "tres", icon = "res://Icons/Skills/%s.png", icons = "icons/skills"},
	&"effect": {res = "res://Effects", user = "effects", ext = "tres", icon = "res://Icons/Effects/%s.png", icons = "icons/effects"},
	&"unit": {res = "res://Scenes", user = "units", ext = "tscn", icon = "res://Units/%s.png", icons = "icons/units"},
	&"item": {res = "res://Items", user = "items", ext = "tres", icon = "res://Icons/Items/%s.png", icons = "icons/items"},
	&"terrain": {res = "res://Terrain", user = "terrain", ext = "tres", icon = "res://Tiles/%s.png", icons = "icons/tiles"},
	&"setpiece": {res = "res://SetPieces", user = "setpieces", ext = "tres", icon = "", icons = ""},
	&"arena": {res = "res://Arenas", user = "arenas", ext = "tres", icon = "", icons = "", legacy = "user://arenas"},
	&"scenario": {res = "res://Scenarios", user = "scenarios", ext = "tres", icon = "", icons = ""},
	&"journey": {res = "res://Journeys", user = "journeys", ext = "tres", icon = "", icons = ""},
	&"doll": {res = "res://Dolls", user = "dolls", ext = "tres", icon = "", icons = ""},
	&"cue": {res = "res://Cues", user = "cues", ext = "tres", icon = "", icons = ""},
}

# The player's content folder. Tests point it at one of their own (Tests/run.gd), as Save.PATH.
static var ROOT := "user://content"
static var stamp := 0  # bumped by refresh(): a reader that caches a listing (Army.scenes) reads again when it changes
static var _safe := {}  # player path -> [its text's md5, whether it passed the scan] (a file rewritten is scanned again)
static var _icons := {}  # icon path -> Texture2D or null


# The folders of a kind: the game's, then the player's (and, for arenas, the older user://arenas).
static func dirs(kind: StringName) -> Array[String]:
	var k: Dictionary = KINDS[kind]
	var out: Array[String] = [k.res, ROOT + "/" + k.user]
	if k.has("legacy"):
		out.append(k.legacy)
	return out


# Removes an id's file from a kind's older folder (arenas: user://arenas) once it has been saved in the Content store: one copy, listed once.
static func drop_legacy(kind: StringName, id: String) -> void:
	var k: Dictionary = KINDS[kind]
	if k.has("legacy"):
		var p := "%s/%s.%s" % [k.legacy, id, k.ext]
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


# The player's folder of a kind: where an in-game forge publishes.
static func user_dir(kind: StringName) -> String:
	return ROOT + "/" + KINDS[kind].user


# Every file of a kind by path, read now: the game's sorted, then the player's sorted (a player file that fails the scan left out).
static func all(kind: StringName) -> Array[String]:
	var out: Array[String] = []
	var ext := "." + str(KINDS[kind].ext)
	for d in dirs(kind):
		if not DirAccess.dir_exists_absolute(d):
			continue
		var files := Array(DirAccess.get_files_at(d)).map(func(f: String): return f.trim_suffix(".remap"))
		files.sort()
		for f: String in files:
			if f.ends_with(ext) and (d.begins_with("res://") or safe(d + "/" + f)):
				out.append(d + "/" + f)
	return out


# The file an id names ("kick" in the game's folder, "user:kick" in the player's), or "" when there's none.
static func path_of(kind: StringName, id: String) -> String:
	if id == "":
		return ""
	var k: Dictionary = KINDS[kind]
	if id.begins_with(PREFIX):
		var bare := id.trim_prefix(PREFIX)
		for d in dirs(kind).slice(1):
			var p := "%s/%s.%s" % [d, bare, k.ext]
			if FileAccess.file_exists(p):
				return p
		return ""
	var p := "%s/%s.%s" % [k.res, id, k.ext]
	return p if ResourceLoader.exists(p) else ""


# The resource an id names, or null (none, or a player file the scan refuses).
static func find(kind: StringName, id: String) -> Resource:
	return load_path(path_of(kind, id))


# load(), but a player file only after it passes the scan. null for nothing there.
static func load_path(path: String) -> Resource:
	if path == "":
		return null
	if path.begins_with("res://"):
		return load(path) if ResourceLoader.exists(path) else null
	if not FileAccess.file_exists(path) or not safe(path):
		return null
	return load(path)


# A resource's id as a save names it: its file's basename, "user:" before it for a player file. "" for one with no file.
static func id_of(res: Resource) -> String:
	if not res or res.resource_path == "":
		return ""
	var bare := res.resource_path.get_file().get_basename()
	return PREFIX + bare if is_player(res) else bare


# id_of(res) when res is one of `kind`'s files (the game's or the player's), else "" (a copy made at run time, a test's own).
static func save_id(kind: StringName, res: Resource) -> String:
	if not res or res.resource_path == "":
		return ""
	var d := res.resource_path.get_base_dir()
	return id_of(res) if d in dirs(kind) else ""


# Whether a resource (or a path) is the player's own content, not the game's.
static func is_player(res_or_path: Variant) -> bool:
	var p: String = res_or_path.resource_path if res_or_path is Resource else str(res_or_path)
	return p.begins_with(ROOT + "/") or p.begins_with("user://arenas/")


# A kind's icon file for an id (bare or "user:"): the game's fixed path, or the player's in ROOT/icons/<kind>/. "" for a kind with none.
static func icon_path(kind: StringName, id: String, player := false) -> String:
	var k: Dictionary = KINDS[kind]
	player = player or id.begins_with(PREFIX)
	var bare := id.trim_prefix(PREFIX)
	if player:
		return "%s/%s/%s.png" % [ROOT, k.icons, bare] if k.icons != "" else ""
	if k.icon == "":
		return ""
	return k.icon % (bare.to_pascal_case() if kind == &"unit" else bare)


# The icon of an id, or null: the game's an imported texture (in a source run the PNG as it is on disk, saved or not yet imported), the player's a PNG read off disk (user:// has no import).
static func icon(kind: StringName, id: String, player := false) -> Texture2D:
	var p := icon_path(kind, id, player)
	if p == "":
		return null
	if not _icons.has(p):
		var tex: Texture2D = null
		if p.begins_with("res://") and not FileAccess.file_exists(p):  # (a built game: only the imported copy exists)
			tex = load(p) if ResourceLoader.exists(p) else null
		elif FileAccess.file_exists(p):  # (a source run reads the PNG itself, so an icon just saved there shows without `god import`)
			var img := Image.load_from_file(p)
			tex = ImageTexture.create_from_image(img) if img else null
		_icons[p] = tex
	return _icons[p]


# Forgets every scan and icon, and tells cached listings (Army.scenes) to read again: a forge published or removed a file.
static func refresh() -> void:
	_safe.clear()
	_icons.clear()
	stamp += 1


# Whether a player file may load: text (.tres/.tscn), every script it names under SAFE (its uid agreeing with its path), no script
# embedded in it, and every player file it names safe too. A refusal says why in the log once.
static func safe(path: String, _depth := 0) -> bool:
	var text := FileAccess.get_file_as_string(path) if path.get_extension() in ["tres", "tscn"] else ""
	var t := text.md5_text()
	if _safe.has(path) and _safe[path][0] == t:
		return _safe[path][1]
	var why := _scan(path, text, _depth)
	if why != "":
		push_warning("Content: %s refused (%s)" % [path, why])
	_safe[path] = [t, why == ""]
	return why == ""


# `pending`: player paths being written in the same import (import_files), taken as scanned: each is scanned in its own turn.
static func _scan(path: String, text: String, depth: int, pending := {}) -> String:
	if depth > 8:
		return "nested too deep"
	if path.get_extension() not in ["tres", "tscn"]:
		return "not a text resource"
	if text == "":
		return "empty or unreadable"
	var inline := RegEx.create_from_string("(?<![A-Za-z_])(Object)\\(\\s*[A-Za-z_]|(?<![A-Za-z_])(Resource)\\(\\s*\"").search(text)
	if inline:  # an object built inline (Object(GDScript, ...)) or a file loaded by path inside a value: never in a file the game writes
		return "builds an inline %s" % inline.get_string(0).left(8)
	var head := RegEx.create_from_string("\\[(gd_resource|gd_scene|sub_resource|ext_resource)\\b([^\\]]*)\\]")
	var attr := func(s: String, key: String) -> String:
		var m := RegEx.create_from_string("(?:^|\\s)" + key + "=\"([^\"]*)\"").search(s)
		return m.get_string(1) if m else ""
	for m in head.search_all(text):
		var tag := m.get_string(1)
		var a := m.get_string(2)
		var type: String = attr.call(a, "type")
		var scripty := type in ["Script", "GDScript", "CSharpScript", "GDExtension"]
		if tag != "ext_resource":
			if scripty:
				return "embeds a %s" % type
			continue
		var p: String = attr.call(a, "path")
		var uid: String = attr.call(a, "uid")
		if ".." in p:
			return "path %s" % p
		if uid != "" and ResourceUID.has_id(ResourceUID.text_to_id(uid)) and ResourceUID.get_id_path(ResourceUID.text_to_id(uid)) != p:
			return "uid %s is not %s" % [uid, p]
		if scripty or p.get_extension() in ["gd", "gdc", "cs", "gdextension"]:
			if not SAFE.any(func(d: String): return p.begins_with(d)):
				return "script %s" % p
		elif p.begins_with("user://") and not (pending.has(p) or safe(p, depth + 1)):
			return "names %s" % p
		elif not (p.begins_with("res://") or p.begins_with("user://")):
			return "path %s" % p
	return ""


# The one write path for imported player files (Bundle.import_bundle, wt4-share): `texts` is path -> text, every path in ROOT. Each text is
# scanned as a player file is before it loads (the others pending), and all are written or none. Returns "" or why it refused.
static func import_files(texts: Dictionary) -> String:
	for p: String in texts:
		if not p.begins_with(ROOT + "/") or ".." in p or p.get_extension() != "tres":
			return "%s is not a player file" % p
	for p: String in texts:
		var why := _scan(p, str(texts[p]), 0, texts)
		if why != "":
			return "%s %s" % [p.get_file(), why]
	for p: String in texts:
		DirAccess.make_dir_recursive_absolute(p.get_base_dir())
		var f := FileAccess.open(p, FileAccess.WRITE)
		if f == null:
			return "could not write %s" % p
		f.store_string(str(texts[p]))
		f.close()
	refresh()
	return ""


# A resource's hidden unique id (R26): 32 hex in its metadata (a unit scene's: its root node's), made once and kept with the file.
# Never shown to a player; the Stash, logs and recipes key on it. Random bytes from Crypto, not the rules' rng.
static func gid(res: Object) -> String:
	if not res.has_meta(&"gid"):
		res.set_meta(&"gid", Crypto.new().generate_random_bytes(16).hex_encode())
	return res.get_meta(&"gid")


# Marks a resource made with expanded options (R27): read by a sharing rule later, never shown.
static func mark_keyed(res: Object) -> void:
	res.set_meta(&"keyed", true)


static func is_keyed(res: Object) -> bool:
	return bool(res.get_meta(&"keyed", false))
