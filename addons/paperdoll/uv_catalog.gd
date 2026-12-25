class_name UvCatalog
extends RefCounted

# What there is to wear, rig by rig and slot by slot (Util/figure.py pieces lists the same): texture pieces (Assets/uv/pieces/<rig>/, and
# the older outfits in Assets/uv/outfit), a rig's own riding parts in their rest pose (Assets/uv/parts/<rig>/), and on the humanoid the
# prefab heads, hair, helmets, weapons and off-hand props. Each is a SpritePart .tres, the same a UvDoll's pieces and an item's parts hold. The Tavern
# builds its grids from here, so a new piece shows there once its .tres exists (python3 Util/figure.py new-piece, or tres).

const DIRS := ["res://Assets/uv/pieces/", "res://Assets/uv/outfit/", "res://Assets/uv/parts/", "res://Assets/parts-sample/", "res://Assets/parts/weapon/", "res://Assets/parts/offhand/"]
const PREFAB := ["head", "hair", "helmet", "weapon", "offhand"]  # the humanoid's slots its prefab parts fill (folk wear them; an offhand only folk)
static var _all: Array = []  # [rig, slot, SpritePart], read once


# Every SpritePart under a folder (and one level of subfolders), whatever an export renamed them to (.tres.remap).
static func _tres_in(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dirs := [dir]
	for d in DirAccess.get_directories_at(dir):
		dirs.append(dir + d + "/")
	for d: String in dirs:
		for f in DirAccess.get_files_at(d):
			var name := f.trim_suffix(".remap")
			if name.ends_with(".tres"):
				out.append(d + name)
	return out


static func all() -> Array:
	if not _all.is_empty():
		return _all
	var seen := {}
	for dir: String in DIRS:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		for path in _tres_in(dir):
			if seen.has(path):
				continue
			seen[path] = true
			var p: Variant = load(path)
			if not p is SpritePart or not (p as SpritePart).texture:
				continue
			var info := (p as SpritePart).info()
			if info.is_empty() or String(info.get("pose", "rest")) != "rest":
				continue
			var slot := String(info.get("slot", (p as SpritePart).slot))
			var r := String(info.get("rig", "humanoid"))
			if UvDoll.is_piece(info) or info.has("rig") or slot in PREFAB:
				_all.append([r, slot, p])
	return _all


static func reload() -> void:
	_all.clear()


# The parts for one slot of a rig, in file order.
static func options(rig: String, slot: String) -> Array[SpritePart]:
	var out: Array[SpritePart] = []
	for e: Array in all():
		if (e[0] == rig or (rig == UvFolk.RIG and e[0] == "humanoid" and slot in PREFAB)) and e[1] == slot:
			out.append(e[2])  # folk wear the humanoid's heads, hair, helmets and weapons: the same neck and hand anchors
	return out


# A rig's slots the way a person picks them: its piece slots (bottom to top) then its anchored ones, each {slot, title, piece}.
static func slots(rig: String) -> Array:
	var R := UvRig.rig(rig)
	var out := []
	for s: String in R.get("layers", []):
		out.append({"slot": s, "title": String((R["slots"] as Dictionary)[s].get("title", s)), "piece": true})
	for s: String in R.get("anchored", {}):
		out.append({"slot": s, "title": String((R["anchored"] as Dictionary)[s].get("title", s)), "piece": false})
	return out


# The materials a figure shows (those its textures and parts declare, that ramps.json knows): the colours the Tavern offers.
static func materials(fig: Dictionary) -> PackedStringArray:
	var known := PartData.materials()
	if UvFolk.is_folk(fig):  # a folk figure offers its rig's colour slots, all of them, whatever it wears now
		var fo := PackedStringArray()
		for c: Dictionary in UvFolk.R().get("colors", []):
			if String(c["material"]) in known:
				fo.append(String(c["material"]))
		return fo
	var paths: Array = (fig.get("textures", []) as Array).duplicate()
	for k: String in ["head", "hair", "helmet", "weapon", "tail", "horns"]:
		if fig.get(k):
			paths.append(fig[k])
	var out := PackedStringArray()
	for p: String in paths:
		for m: String in UvFigure.part(p).materials():
			if m in known and not m in out:
				out.append(m)
	if fig.get("head") and not UvRig.is_rig(fig) and "eye" in known and not "eye" in out:
		out.append("eye")
	return out
