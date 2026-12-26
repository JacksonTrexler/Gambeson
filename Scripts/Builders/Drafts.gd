class_name Drafts
extends RefCounted

# Drafts never lost (docs/plans/forges.md 3; the forge kit): what a builder is building is written to user://forge/autosave/<kind>.tres
# a moment after each edit (ForgeTuning.autosave_delay), through a temp file and a rename so a crash leaves the last whole one,
# with its history beside it (<kind>.log.json). Opening a builder resumes it; Try it, Back and closing write it first. Save keeps a
# named draft in user://forge/drafts/<kind>s (Drafts.drafts(); user://builders drafts are copied there once: migrate_old()) with its recipe, and the whole log goes to user://forge/logs/<id>.json.
# Drafts from before this lived in user://builders: migrate_old() copies them over once.

static var root := "user://forge"  # (a test points it at a folder of its own)
static var old := "user://builders"  # where the first builders kept drafts


# Where the named drafts are kept: under root, so a test's own folder holds them too (a run's drafts never mix with another run's or the player's).
static func drafts() -> String:
	return root + "/drafts"


# The file that exists once the old drafts were copied: under root too, so a test's own folder holds its own mark.
static func mark() -> String:
	return root + "/migrated"


static func dir() -> String:
	return root + "/autosave"


# Where kind's autosave is (a scene, a unit, is a .tscn: a PackedScene can't be saved as text resource); .tres when there is none.
static func item_path(kind: String) -> String:
	var scene := "%s/%s.tscn" % [dir(), kind]
	return scene if FileAccess.file_exists(scene) else "%s/%s.tres" % [dir(), kind]


# Where the autosave's "copied from" ref is: {from: the copied thing's file, came: its shown name} (a builder that measures against its source).
static func ref_path(kind: String) -> String:
	return "%s/%s.ref.json" % [dir(), kind]


static func log_path(kind: String) -> String:
	return "%s/%s.log.json" % [dir(), kind]


static func has(kind: String) -> bool:
	return FileAccess.file_exists(item_path(kind))


# Writes o (a Node as a scene) and its history as the autosave of `kind`: whether both were written.
static func save(kind: String, o: Object, history: ForgeLog, ref: Dictionary = {}) -> bool:
	var r: Resource = o as Resource
	if o is Node:
		var p := PackedScene.new()
		if p.pack(o) != OK:
			return false
		r = p
	if r == null:
		return false
	DirAccess.make_dir_recursive_absolute(dir())
	var ext := "tscn" if r is PackedScene else "tres"
	var tmp := "%s/%s.tmp.%s" % [dir(), kind, ext]
	if ResourceSaver.save(r, tmp) != OK:
		return false
	if ref.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ref_path(kind)))
	elif not write_text(ref_path(kind), JSON.stringify(ref)):
		return false
	return write_text(log_path(kind), history.to_text()) and _rename(tmp, "%s/%s.%s" % [dir(), kind, ext])


# The autosave of `kind`, a fresh copy (not the cached file): null if there is none.
static func load_item(kind: String) -> Resource:
	if not has(kind):
		return null
	var r := ResourceLoader.load(item_path(kind), "", ResourceLoader.CACHE_MODE_IGNORE)
	if r and not r is PackedScene:
		r.resource_path = ""
	return r


static func load_log(kind: String) -> ForgeLog:
	var f := FileAccess.open(log_path(kind), FileAccess.READ)
	return ForgeLog.from_text(f.get_as_text()) if f else null


# The autosave's "copied from" ref: {} if it has none.
static func load_ref(kind: String) -> Dictionary:
	var f := FileAccess.open(ref_path(kind), FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	return d if d is Dictionary else {}


static func clear(kind: String) -> void:
	for p in [item_path(kind), log_path(kind), ref_path(kind)]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


# Puts the autosave aside as <kind>.prev (New starts over; the last one is still there).
static func retire(kind: String) -> void:
	if has(kind):
		_rename(item_path(kind), "%s/%s.prev.%s" % [dir(), kind, item_path(kind).get_extension()])
		_rename(log_path(kind), "%s/%s.prev.log.json" % [dir(), kind])
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ref_path(kind)))


# A saved thing's recipe beside it (<file>.recipe.json, next to the .tres or .tscn) and its whole log under logs/, named by the thing's id.
static func write_sidecars(path: String, kind: String, o: Object, history: ForgeLog) -> void:
	if path == "":
		return
	write_text(path.get_basename() + ".recipe.json", history.recipe_text(kind))
	write_text("%s/logs/%s.json" % [root, key_of(o, path.get_file().get_basename())], history.to_text())


# What a thing's log is filed under: its hidden id (Content.gid) once it has one, else the id of its file.
static func key_of(o: Object, fallback: String) -> String:
	return Content.gid(o) if o != null and o.has_meta(&"gid") else fallback


static func write_text(path: String, text: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return _rename(tmp, path)


static func _rename(from: String, to: String) -> bool:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to)) == OK


# Copies the old builders' drafts (old/<kind>s/*) into `to`/<kind>s, once, leaving any file already there.
static func migrate_old(to: String = Drafts.drafts()) -> void:
	if FileAccess.file_exists(mark()) or not DirAccess.dir_exists_absolute(old):
		return
	for sub in DirAccess.get_directories_at(old):
		DirAccess.make_dir_recursive_absolute("%s/%s" % [to, sub])
		for f in DirAccess.get_files_at("%s/%s" % [old, sub]):
			var dest := "%s/%s/%s" % [to, sub, f]
			if not FileAccess.file_exists(dest):
				DirAccess.copy_absolute("%s/%s/%s" % [old, sub, f], dest)
	write_text(mark(), "migrated")
	Catalogue.refresh()


# Removes root and everything under it (a test's folder).
static func wipe() -> void:
	_remove(root)


static func _remove(path: String) -> void:
	for d in DirAccess.get_directories_at(path):
		_remove(path + "/" + d)
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + "/" + f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
