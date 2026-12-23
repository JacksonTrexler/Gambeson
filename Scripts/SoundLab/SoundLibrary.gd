class_name SoundLibrary
extends RefCounted

# Where the Sound Lab reads and writes (dirs()), what it lists (entries()), how a file becomes a stream (stream()), and the sound
# library's review marks (Assets/Sounds/manifest.json: a list of records {filename, name, username, license, source_url, ...,
# review}). Assets/Sounds/ is the person's library: read-only here, except a person's Keep or Reject writing "review" into its record.

const SOUND_EXT := ["wav", "ogg", "mp3"]
const REVIEWS := ["unreviewed", "kept", "rejected"]


# The folders: a source run (an editor build) writes into the project, an exported game into user://. Tests pass their own.
static func dirs() -> Dictionary:
	var src := OS.has_feature("editor")
	return {
		audio = "res://Assets/Audio/" if src else "user://sounds/",  # baked WAVs (export)
		cues = "res://Cues/" if src else "user://cues/",  # Cue .tres (save, export)
		scenes = "res://Scenes/Sounds/" if src else "user://sounds/",  # ready AudioStreamPlayer .tscn (export)
		library = "res://Assets/Sounds/",  # the person's library: read-only
		manifest = "res://Assets/Sounds/manifest.json",
		user = "user://sounds/",
		user_cues = "user://cues/",
		draft = "user://sound_lab/",
	}


# Everything to list: {path, name, kind (&"cue" or &"sound"), from (the folder's key), record (its manifest record or {})}.
static func entries(d: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	var records := manifest_index(d.manifest)
	for key: String in ["cues", "user_cues"]:
		for f in _files(d.get(key, ""), ["tres"]):
			_add(out, seen, d[key] + f, &"cue", key, {})
	for key: String in ["audio", "library", "user"]:
		for f in _files(d.get(key, ""), SOUND_EXT):
			_add(out, seen, d[key] + f, &"sound", key, records.get(f, {}) if key == "library" else {})
	return out


static func _add(out: Array[Dictionary], seen: Dictionary, path: String, kind: StringName, from: String, record: Dictionary) -> void:
	if seen.has(path):
		return
	seen[path] = true
	out.append({path = path, name = path.get_file().get_basename(), kind = kind, from = from, record = record})


static func _files(dir: String, exts: Array) -> PackedStringArray:
	var out := PackedStringArray()
	if dir == "" or not DirAccess.dir_exists_absolute(dir):
		return out
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() in exts:
			out.append(f)
	out.sort()
	return out


# The entry's review: "unreviewed", "kept", "rejected", or "" (not from the library's manifest).
static func review(e: Dictionary) -> String:
	return String(e.record.get("review", "unreviewed")) if not e.record.is_empty() else ""


# A file as a stream: an imported one through the loader, a raw one (the library before an import, user://) from its bytes.
static func stream(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var r := load(path)
		if r is AudioStream:
			return r
	var abs_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs_path):
		return null
	match path.get_extension().to_lower():
		"wav":
			return AudioStreamWAV.load_from_file(abs_path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(abs_path)
		"mp3":
			return AudioStreamMP3.load_from_file(abs_path)
	return null


static func read_manifest(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Array else []


# filename -> record.
static func manifest_index(path: String) -> Dictionary:
	var out := {}
	for r: Variant in read_manifest(path):
		if r is Dictionary and r.has("filename"):
			out[String(r.filename)] = r
	return out


# Marks a library sound kept or rejected (a person's click): its record's "review", the rest of the file as it was.
static func set_review(path: String, filename: String, value: String) -> bool:
	if not value in REVIEWS:
		return false
	var data := read_manifest(path)
	var hit := false
	for r: Variant in data:
		if r is Dictionary and String(r.get("filename", "")) == filename:
			r.review = value
			hit = true
	if not hit:
		return false
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(_whole(data), "  ", false) + "\n")
	return true


# JSON reads every number as a float: whole ones go back as integers (an id stays 1234, not 1234.0).
static func _whole(v: Variant) -> Variant:
	if v is float and is_finite(v) and v == floorf(v) and absf(v) < 9.0e15:
		return int(v)
	if v is Array:
		return v.map(_whole)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _whole(v[k])
		return out
	return v
