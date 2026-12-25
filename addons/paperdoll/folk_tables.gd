@tool
class_name FolkTables
extends RefCounted

# The folk composer's shared constant tables (Assets/rigs/tables/folk.json), read here and by Util/folk_tables.py (the baker), so the two
# runtimes hold one copy. JSON numbers parse as floats: whole ones read back as ints here (what Python's json gives), and a build default's
# kind (i or f) says which stay floats. Not a rig: the rig loaders glob Assets/rigs/*.json, not this folder.

const PATH := "res://Assets/rigs/tables/folk.json"
static var _t: Dictionary = {}


# The whole file, parsed once, whole floats made ints.
static func all() -> Dictionary:
	if _t.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_t = fix(parsed) if parsed is Dictionary else {}
		if _t.is_empty():
			push_error("FolkTables: %s is missing or not a JSON object" % PATH)
	return _t


static func fix(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, round(v)) and absf(v) < 1e15:
		return int(v)
	if v is Array:
		return (v as Array).map(fix)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = fix(v[k])
		return out
	return v


# A table by its dotted path ("face.mouths"): a copy, so a caller may change it.
static func at(path: String) -> Variant:
	var v: Variant = all()
	for part in path.split("."):
		v = (v as Dictionary).get(part) if v is Dictionary else null
	return v.duplicate(true) if v is Array or v is Dictionary else v


static func strings(path: String) -> Array:
	return at(path)


# A table keyed by whole numbers (JSON keys are text): {"6": [5, 7]} -> {6: [5, 7]}.
static func int_keys(path: String) -> Dictionary:
	var out := {}
	var d: Dictionary = at(path)
	for k: String in d:
		out[int(k)] = d[k]
	return out


static func vectors(path: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p: Array in at(path):
		out.append(Vector2i(int(p[0]), int(p[1])))
	return out


static func vector_dict(path: String) -> Dictionary:
	var out := {}
	var d: Dictionary = at(path)
	for k: String in d:
		out[k] = Vector2i(int(d[k][0]), int(d[k][1]))
	return out


static func colors(path: String) -> Array:
	return (at(path) as Array).map(func(h: String) -> Color: return Color(h))


# FolkBuild.BUILD: each key's default, an int or a float as its kind says.
static func build() -> Dictionary:
	var out := {}
	for row: Array in at("build.keys"):
		out[row[0]] = float(row[1]) if row[2] == "f" else int(row[1])
	return out
