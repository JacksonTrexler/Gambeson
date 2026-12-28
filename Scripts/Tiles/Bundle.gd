class_name Bundle
extends RefCounted

# A world bundle (docs/plans/wt4-share.md; tileparts.md wave 4): the player's tiles, set pieces, map, scenario and journey a thing depends on,
# closed over its references, as one file with their hidden ids (gids), so a player can hand a world to another (D5: a file only). The
# Worldforge's Share menu and `Util/god bundle export|import` both call export_bundle() / import_bundle().
#
#   Bundle.export_bundle(&"scenario", "user:hold", "user://bundles")   # -> {ok, path, files} or {ok = false, why}
#   Bundle.import_bundle("user://bundles/hold.gworld")                 # -> {ok, written, root} or {ok = false, why}
#
# An imported bundle is untrusted data. Nothing in it is loaded or run: each file is read as text, every header and every path in it checked
# (scripts only the game's own Resource classes, other files only the game's existing ones or the bundle's own, no "..", no picture named by
# path), then written through Content.import_files() (Content's scan again, all or nothing). A picture (a player's icon PNG) travels only
# with the Worldkey (D2): decoded, size-capped and re-encoded. Any doubt refuses the whole bundle with the reason, and nothing is written.
# Two forms, one content: the file, and a folder <id>.gworld.d (manifest.json = the file's header with each entry's text/png replaced by a
# `file` path, files/<kind>/<id>.tres, art/<kind>/<id>.png: readable, diffable). import_bundle() takes either; export_bundle(.., folder = true)
# and `god bundle export --folder` write the folder. Folder paths are rebuilt from kind and id and refused on any other spelling.
# File: {bundle = FORMAT, version, root = {kind, id}, files = [{kind, id, gid, keyed, text}], art = [{kind, id, png (base64)}]}.

const FORMAT := "gambeson-world"
const VERSION := 1
const EXT := "gworld"
const DIR_EXT := "gworld.d"  # the folder form's name: <id>.gworld.d
const MANIFEST := "manifest.json"
const OUT := "user://bundles"  # where the Share menu's Export writes
const FORGE := &"worldforge"  # whose key lets pictures travel (Expanded.open)
const LINK := "bundle://"  # a reference from one bundle file to another: bundle://<kind>/<id>
# kind -> the class its file must be. The kinds that travel; another player kind a thing needs refuses the export.
const CLASSES := {&"terrain": "Terrain", &"effect": "Effect", &"setpiece": "SetPiece", &"arena": "ArenaSetup", &"scenario": "Scenario", &"journey": "Journey"}
const SUBS: Array[String] = ["Resource", "Image", "ImageTexture"]  # the inline sub-resource types a bundle file may hold
# A Builder's kind() -> what its tab makes (the Map tab's ScenarioBuilder makes an arena; the Scenario tab says "way").
const TABS := {"terrain": &"terrain", "setpiece": &"setpiece", "scenario": &"arena", "way": &"scenario", "journey": &"journey"}
const MAX_BYTES := 8 * 1024 * 1024  # a bundle file, at most
const MAX_FILES := 256
const ART_MAX := 256  # px a side of an imported picture
const ID := "^[a-z0-9_]{1,64}$"
const GID := "^[0-9a-f]{32}$"

static var _scripts := {}  # path -> allowed (the Resource classes' scripts under Content.SAFE), filled once


# --- Export

# Writes `kind` `id`'s bundle into `to_dir` as <id>.gworld. id: "user:<id>" or a bare one (the player's first, then the game's).
static func export_bundle(kind: StringName, id: String, to_dir := OUT, folder := false) -> Dictionary:
	var got := gather(kind, id)
	if not got.ok:
		return got
	DirAccess.make_dir_recursive_absolute(to_dir)
	if folder:
		var dir := "%s/%s.%s" % [to_dir.trim_suffix("/"), got.root.id, DIR_EXT]
		var why := write_folder(got.bundle, dir)
		if why != "":
			return {ok = false, why = why}
		return {ok = true, path = dir, files = got.bundle.files.size(), art = got.bundle.art.size(), left = got.left}
	var path := "%s/%s.%s" % [to_dir.trim_suffix("/"), got.root.id, EXT]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {ok = false, why = "can't write %s" % path}
	f.store_string(JSON.stringify(got.bundle, "\t"))
	f.close()
	return {ok = true, path = path, files = got.bundle.files.size(), art = got.bundle.art.size(), left = got.left}


# A bundle (the file's data) written as a folder; "" or why not. Old files in it are cleared first so it is exactly the bundle.
static func write_folder(bundle: Dictionary, dir: String) -> String:
	_clear(dir)
	var man := {bundle = bundle.bundle, version = bundle.version, root = bundle.root, files = [], art = []}
	for e: Dictionary in bundle.files:
		var rel := "files/%s/%s.tres" % [e.kind, e.id]
		if not _put(dir + "/" + rel, e.text.to_utf8_buffer()):
			return "can't write %s/%s" % [dir, rel]
		man.files.append({kind = e.kind, id = e.id, gid = e.gid, keyed = e.keyed, file = rel})
	for a: Dictionary in bundle.art:
		var rel := "art/%s/%s.png" % [a.kind, a.id]
		if not _put(dir + "/" + rel, Marshalls.base64_to_raw(a.png)):
			return "can't write %s/%s" % [dir, rel]
		man.art.append({kind = a.kind, id = a.id, file = rel})
	return "" if _put(dir + "/" + MANIFEST, JSON.stringify(man, "\t").to_utf8_buffer()) else "can't write %s" % MANIFEST


static func _put(path: String, bytes: PackedByteArray) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	f.close()
	return true


static func _clear(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub in DirAccess.get_directories_at(dir):
		_clear(dir + "/" + sub)
		DirAccess.remove_absolute(dir + "/" + sub)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)


# A folder bundle read back into the file's data: {ok, data} or {ok = false, why}. Every path comes from the manifest and must be exactly
# files/<kind>/<id>.tres or art/<kind>/<id>.png (kind and id as the checks want them): no "..", no absolute path, nothing outside `dir`.
static func read_folder(dir: String) -> Dictionary:
	var m := FileAccess.open(dir + "/" + MANIFEST, FileAccess.READ)
	if m == null or m.get_length() > MAX_BYTES:
		return _no("no %s in %s" % [MANIFEST, dir.get_file()])
	var man: Variant = JSON.parse_string(m.get_as_text())
	m.close()
	if not man is Dictionary or not man.get("files") is Array or not man.get("art", []) is Array:
		return _no("%s is malformed" % MANIFEST)
	var id_re := RegEx.create_from_string(ID)
	var total := 0
	var data := {bundle = man.get("bundle"), version = man.get("version"), root = man.get("root"), files = [], art = []}
	for part: String in ["files", "art"]:
		for e: Variant in man.get(part, []):
			if not (e is Dictionary and e.get("kind") is String and e.get("id") is String and e.get("file") is String):
				return _no("a %s entry in %s is malformed" % [part, MANIFEST])
			if not id_re.search(e.id) or not id_re.search(e.kind):
				return _no("bad id %s" % str(e.id).c_escape())
			var rel := "%s/%s/%s.%s" % [part, e.kind, e.id, "tres" if part == "files" else "png"]
			if e.file != rel:
				return _no("the path %s isn't allowed (expected %s)" % [e.file.c_escape(), rel])
			var f := FileAccess.open(dir + "/" + rel, FileAccess.READ)
			if f == null:
				return _no("%s is missing" % rel)
			total += f.get_length()
			if total > MAX_BYTES:
				return _no("over %d MB" % (MAX_BYTES >> 20))
			var bytes := f.get_buffer(f.get_length())
			f.close()
			if part == "files":
				data.files.append({kind = e.kind, id = e.id, gid = e.get("gid"), keyed = e.get("keyed"), text = bytes.get_string_from_utf8()})
			else:
				data.art.append({kind = e.kind, id = e.id, png = Marshalls.raw_to_base64(bytes)})
	return {ok = true, data = data}


# The bundle of `kind` `id` as data: {ok, bundle, root, left (pictures left out without the key)} or {ok = false, why}.
static func gather(kind: StringName, id: String) -> Dictionary:
	if not CLASSES.has(kind):
		return {ok = false, why = "a %s doesn't travel: %s" % [kind, ", ".join(CLASSES.keys())]}
	var root := Content.path_of(kind, id)
	if root == "" and not id.begins_with(Content.PREFIX):
		root = Content.path_of(kind, Content.PREFIX + id)
	if root == "" or root.get_extension() != "tres":
		return {ok = false, why = "no %s %s" % [kind, id]}
	var files: Array = []
	var art: Array = []
	var left := 0
	var seen := {}  # path -> its link
	var queue: Array = [root]
	var tags := {}  # set-piece tags the maps and journeys ask for
	while not queue.is_empty():
		var p: String = queue.pop_front()
		if seen.has(p):
			continue
		var k := kind_of(p) if p != root else kind
		if not CLASSES.has(k):
			return {ok = false, why = "it needs the player's %s %s, which doesn't travel" % [k if k != &"" else &"file", p.get_file()]}
		var bare := p.get_file().get_basename()
		seen[p] = LINK + "%s/%s" % [k, bare]
		var res := Content.load_path(p)
		if res == null:
			return {ok = false, why = "%s doesn't load or fails the content scan" % p.get_file()}
		if Content.is_player(p) and not res.has_meta(&"gid"):
			Content.gid(res)  # made once and kept with the file (R26)
			ResourceSaver.save(res, p)
		var text := FileAccess.get_file_as_string(p)
		if text == "":
			return {ok = false, why = "%s isn't a text file" % p.get_file()}
		for dep: String in _ext_paths(text):
			if Content.is_player(dep):
				queue.append(dep)
		_tags_of(res, tags, 0)
		if queue.is_empty():  # the tag-joined set pieces, once the rest is in
			for sp: String in Content.all(&"setpiece"):
				if Content.is_player(sp) and not seen.has(sp):
					var piece := Content.load_path(sp) as SetPiece
					if piece and piece.tags.any(func(t: StringName) -> bool: return tags.has(t)):
						queue.append(sp)
		files.append({kind = String(k), id = bare, gid = str(res.get_meta(&"gid", "")), keyed = Content.is_keyed(res), text = text, _path = p})
		if Content.is_player(p):
			var icon := Content.icon_path(k, Content.PREFIX + bare)
			if icon != "" and FileAccess.file_exists(icon):
				if Expanded.open(FORGE):
					art.append({kind = String(k), id = bare, png = Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(icon))})
				else:
					left += 1
	for e: Dictionary in files:  # links in place of the player's paths; header uids dropped (the gid is the identity)
		e.text = _relink(e.text, seen)
		e.erase("_path")
	var r := {kind = String(kind), id = files[0].id}
	return {ok = true, root = r, left = left, bundle = {bundle = FORMAT, version = VERSION, root = r, files = files, art = art}}


# The kind of a player file by its folder (user://arenas is the maps' older one), or &"".
static func kind_of(path: String) -> StringName:
	if path.begins_with("user://arenas/"):
		return &"arena"
	for k: StringName in Content.KINDS:
		if path.get_base_dir() == Content.user_dir(k):
			return k
	return &""


static func _ext_paths(text: String) -> Array[String]:
	var out: Array[String] = []
	for m in RegEx.create_from_string("\\[ext_resource\\b[^\\]]*\\bpath=\"([^\"]*)\"").search_all(text):
		out.append(m.get_string(1))
	return out


# Gathers the tags a map lays (ArenaSetup.modifiers) and a journey carries, through every resource inside `o`.
static func _tags_of(o: Variant, into: Dictionary, depth: int) -> void:
	if depth > 6 or o == null:
		return
	if o is Array or o is Dictionary:
		for v in (o as Array if o is Array else (o as Dictionary).values()):
			_tags_of(v, into, depth + 1)
		return
	if not o is Resource:
		return
	for t in (o.get(&"modifiers") if o is ArenaSetup else o.get(&"carry") if o is Journey else []):
		into[t] = true
	for prop in (o as Object).get_property_list():
		if prop.usage & PROPERTY_USAGE_STORAGE and prop.type in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY] and prop.name != &"script":
			_tags_of(o.get(prop.name), into, depth + 1)


static func _relink(text: String, links: Dictionary) -> String:
	var lines := text.split("\n")
	for i in lines.size():
		var l := lines[i]
		if l.begins_with("[gd_resource"):
			lines[i] = _drop(l, "uid")
		elif l.begins_with("[ext_resource"):
			var p := _attr(l, "path")
			if links.has(p):
				lines[i] = _drop(l, "uid").replace("path=\"%s\"" % p, "path=\"%s\"" % links[p])
	return "\n".join(lines)


# --- Import

# Imports a bundle file into the player's content. {ok, written (paths), root {kind, id: "user:<id>"}} or {ok = false, why}: nothing written.
static func import_bundle(path: String) -> Dictionary:
	var data: Variant
	if DirAccess.dir_exists_absolute(path):
		var got := read_folder(path)
		if not got.ok:
			return got
		data = got.data
	else:
		if path.get_extension() != EXT or not FileAccess.file_exists(path):
			return {ok = false, why = "not a .%s file or .%s folder: %s" % [EXT, DIR_EXT, path]}
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null or f.get_length() > MAX_BYTES:
			return {ok = false, why = "unreadable or over %d MB" % (MAX_BYTES >> 20)}
		data = JSON.parse_string(f.get_as_text())
		f.close()
	var plan := check(data)
	if not plan.ok:
		return plan
	var why := Content.import_files(plan.texts)
	if why != "":
		return {ok = false, why = why}
	var written: Array = plan.texts.keys()
	for icon: String in plan.icons:
		DirAccess.make_dir_recursive_absolute(icon.get_base_dir())
		(plan.icons[icon] as Image).save_png(icon)
		written.append(icon)
	for p: String in plan.texts:  # a tile with no picture sent: its icon drawn from its look, as the Tile tab publishes it
		var icon := Content.icon_path(kind_of(p), Content.PREFIX + p.get_file().get_basename(), true)
		if kind_of(p) == &"terrain" and not plan.icons.has(icon):
			var t := Content.load_path(p) as Terrain
			var img: Image = t.look.get_image() if t and t.look else null
			if img:
				DirAccess.make_dir_recursive_absolute(icon.get_base_dir())
				img.save_png(icon)
	Content.refresh()
	Catalogue.refresh()
	return {ok = true, written = written, root = plan.root}


# A parsed bundle checked through, nothing written: {ok, texts (target path -> text), icons (path -> Image), root} or {ok = false, why}.
static func check(data: Variant) -> Dictionary:
	if not data is Dictionary or data.get("bundle") != FORMAT:
		return _no("not a world bundle")
	if not (data.get("version") is float and int(data.version) >= 1 and int(data.version) <= VERSION):
		return _no("bundle version %s is newer than this game's" % data.get("version"))
	var files: Variant = data.get("files")
	var art: Variant = data.get("art", [])
	if not files is Array or files.is_empty() or files.size() > MAX_FILES or not art is Array:
		return _no("no files, or more than %d" % MAX_FILES)
	var id_re := RegEx.create_from_string(ID)
	var gid_re := RegEx.create_from_string(GID)
	var targets := {}  # link -> target path
	for e: Variant in files:
		if not (e is Dictionary and e.get("kind") is String and e.get("id") is String and e.get("gid") is String and e.get("text") is String):
			return _no("a file entry is malformed")
		if not CLASSES.has(StringName(e.kind)):
			return _no("a %s doesn't travel" % e.kind)
		if not id_re.search(e.id):
			return _no("bad id %s" % str(e.id).c_escape())
		if not gid_re.search(e.gid):
			return _no("%s has no hidden id" % e.id)
		var link := LINK + "%s/%s" % [e.kind, e.id]
		if targets.has(link):
			return _no("%s twice" % link)
		targets[link] = _target(StringName(e.kind), e.id, e.gid, targets.values())
	var root: Variant = data.get("root")
	var root_link := LINK + "%s/%s" % [root.get("kind"), root.get("id")] if root is Dictionary else ""
	if not targets.has(root_link):
		return _no("its root isn't in it")
	var texts := {}
	for e: Dictionary in files:
		var target: String = targets[LINK + "%s/%s" % [e.kind, e.id]]
		var text: Variant = _vet(e, targets)
		if text is Dictionary:
			return _no("%s: %s" % [e.id, text.why])
		texts[target] = text
	var icons := {}
	if not art.is_empty() and not Expanded.open(FORGE):
		return _no("it carries %d picture(s): importing pictures needs the Worldkey" % art.size())
	for a: Variant in art:
		if not (a is Dictionary and a.get("kind") is String and a.get("id") is String and a.get("png") is String):
			return _no("a picture entry is malformed")
		var link := LINK + "%s/%s" % [a.kind, a.id]
		if not targets.has(link) or Content.KINDS[StringName(a.kind)].icons == "":
			return _no("a picture for %s, which isn't in it" % link.c_escape())
		var img := Image.new()
		var raw := Marshalls.base64_to_raw(a.png)
		if raw.size() > MAX_BYTES or img.load_png_from_buffer(raw) != OK:
			return _no("%s's picture isn't a PNG" % a.id)
		if img.get_width() > ART_MAX or img.get_height() > ART_MAX:
			return _no("%s's picture is over %d px" % [a.id, ART_MAX])
		var target: String = targets[link]
		icons[Content.icon_path(StringName(a.kind), Content.PREFIX + target.get_file().get_basename(), true)] = img
	var rt: String = targets[root_link]
	return {ok = true, texts = texts, icons = icons, root = {kind = root.kind, id = Content.PREFIX + rt.get_file().get_basename()}}


# Where a bundle file goes: the player's file with the same hidden id (the same thing, updated), else its id, else <id>_2, _3...
static func _target(kind: StringName, id: String, gid: String, taken: Array) -> String:
	var dir := Content.user_dir(kind)
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tres") and _gid_in(FileAccess.get_file_as_string(dir + "/" + f)) == gid:
				return dir + "/" + f
	var n := 1
	var p := "%s/%s.tres" % [dir, id]
	while FileAccess.file_exists(p) or p in taken:
		n += 1
		p = "%s/%s_%d.tres" % [dir, id, n]
	return p


static func _gid_in(text: String) -> String:
	var m := RegEx.create_from_string("(?m)^metadata/gid = \"([0-9a-f]{32})\"").search(text)
	return m.get_string(1) if m else ""


# One bundle file's text checked and its links made target paths: the text, or {why}.
static func _vet(e: Dictionary, targets: Dictionary) -> Variant:
	var text: String = e.text
	var lines := text.split("\n")
	if lines.is_empty() or not lines[0].begins_with("[gd_resource "):
		return {why = "not a resource file"}
	if _attr(lines[0], "script_class") != CLASSES[StringName(e.kind)]:
		return {why = "is not a %s" % CLASSES[StringName(e.kind)]}
	if _gid_in(text) != e.gid:
		return {why = "its hidden id doesn't match"}
	var head := RegEx.create_from_string("^\\[([a-z_]+)\\b")
	var quoted := RegEx.create_from_string("\"([^\"\\\\]*(?:\\\\.[^\"\\\\]*)*)\"")
	for i in lines.size():
		var l := lines[i]
		var m := head.search(l)
		if m:
			var tag := m.get_string(1)
			if tag == "gd_resource":
				lines[i] = _drop(l, "uid")
			elif tag == "sub_resource":
				if _attr(l, "type") not in SUBS:
					return {why = "holds a %s" % _attr(l, "type").c_escape()}
			elif tag == "ext_resource":
				var ext: Variant = _vet_ext(l, targets)
				if ext is Dictionary:
					return ext
				lines[i] = ext
			elif tag != "resource":
				return {why = "has a [%s] section" % tag}
			continue
		for q in quoted.search_all(l):  # a path inside a value (Scenario.scene, Terrain.repairs_into): the game's own, existing
			var s := q.get_string(1)
			if "../" in s or "..\\" in s:
				return {why = "names %s" % s.c_escape()}
			if "://" in s and not (s.begins_with("res://") and ResourceLoader.exists(s) and not _scripty(s)):
				return {why = "names %s" % s.c_escape()}
	return "\n".join(lines)


# An ext_resource line checked: the line with its link made a target path, or {why}.
static func _vet_ext(l: String, targets: Dictionary) -> Variant:
	var p := _attr(l, "path")
	var type := _attr(l, "type")
	if ".." in p:
		return {why = "has a .. path (%s)" % p.c_escape()}
	if p.begins_with(LINK):
		if not targets.has(p):
			return {why = "names %s, which isn't in it" % p.c_escape()}
		return _drop(l, "uid").replace("path=\"%s\"" % p, "path=\"%s\"" % targets[p])
	if not p.begins_with("res://"):
		var pic := p.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp", "svg", "bmp", "tga"]
		return {why = "names a picture outside the game (%s)" % p.c_escape() if pic else "names %s outside the game" % p.c_escape()}
	if not ResourceLoader.exists(p):
		return {why = "names %s, which the game doesn't have" % p.c_escape()}
	if type in ["Script", "GDScript", "CSharpScript", "GDExtension"] or _scripty(p):
		if not allowed_script(p):
			return {why = "names the script %s" % p.c_escape()}
	var uid := _attr(l, "uid")
	if uid != "":
		var u := ResourceUID.text_to_id(uid)
		if not ResourceUID.has_id(u) or ResourceUID.get_id_path(u) != p:
			return {why = "uid %s is not %s" % [uid.c_escape(), p.c_escape()]}
	return l


static func _scripty(p: String) -> bool:
	return p.get_extension() in ["gd", "gdc", "cs", "gdextension", "so", "dll", "dylib"]


# Whether a bundle file may name this script: one of the game's Resource classes (Terrain, Locale...) under Content.SAFE, nothing else.
static func allowed_script(path: String) -> bool:
	if _scripts.is_empty():
		var bases := {}
		for c: Dictionary in ProjectSettings.get_global_class_list():
			bases[c.class] = c
		for c: Dictionary in ProjectSettings.get_global_class_list():
			var base: String = c.base
			for i in 32:
				if not bases.has(base):
					break
				base = bases[base].base
			if ClassDB.class_exists(base) and ClassDB.is_parent_class(base, &"Resource") and Content.SAFE.any(func(d: String) -> bool: return str(c.path).begins_with(d)):
				_scripts[c.path] = true
	return _scripts.has(path)


static func _attr(line: String, key: String) -> String:
	var m := RegEx.create_from_string("(?:^|\\s)" + key + "=\"([^\"]*)\"").search(line)
	return m.get_string(1) if m else ""


static func _drop(line: String, key: String) -> String:
	return RegEx.create_from_string("\\s" + key + "=\"[^\"]*\"").sub(line, "", true)


static func _no(why: String) -> Dictionary:
	return {ok = false, why = why}


# --- The Share menu's and the CLI's words

# What a forge tab would export: {kind, id} of the player's published thing the builder shows, or {} (nothing published under its name).
static func root_of(b: Builder) -> Dictionary:
	var kind: StringName = TABS.get(b.kind(), &"")
	var id := Catalogue.id_of(b.item_name())
	if kind == &"" or id == "":
		return {}
	if Content.path_of(kind, Content.PREFIX + id) != "":
		return {kind = kind, id = Content.PREFIX + id}
	return {kind = kind, id = id} if Content.path_of(kind, id) != "" else {}


# `god bundle export <journey|scenario|map|tile|setpiece> <id> [--to dir] [--folder]` | `god bundle import <file|folder>`: prints the outcome, 0 when done.
static func cli(args: PackedStringArray) -> int:
	var verb := args[0] if args.size() > 0 else ""
	if verb == "export" and args.size() >= 3:
		var kind := StringName({"map": "arena", "tile": "terrain"}.get(args[1], args[1]))
		var to := args[args.find("--to") + 1] if args.find("--to") >= 0 and args.find("--to") + 1 < args.size() else OUT
		var r := export_bundle(kind, args[2], to, "--folder" in args)
		if not r.ok:
			printerr("bundle export: %s" % r.why)
			return 1
		print("%s (%d file(s), %d picture(s)%s)" % [ProjectSettings.globalize_path(r.path), r.files, r.art, ", %d left out without the Worldkey" % r.left if r.left else ""])
		return 0
	if verb == "import" and args.size() >= 2:
		var r := import_bundle(args[1])
		if not r.ok:
			printerr("bundle import refused: %s" % r.why)
			return 1
		print("imported %s %s (%d file(s))" % [r.root.kind, r.root.id, r.written.size()])
		return 0
	printerr("god bundle export <journey|scenario|map|tile|setpiece> <id> [--to <dir>] [--folder] | god bundle import <file.%s|folder.%s>" % [EXT, DIR_EXT])
	return 2
