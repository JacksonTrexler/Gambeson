class_name PartData
extends RefCounted

# The tables a figure is posed and recolored by, read once from JSON (the contract is docs/sprite-components.md; Util/parts.py
# writes and checks them): bodies.json (rig points per body type, slot canvases), anims.json (frame tables), weapons.json
# (weapon classes), ramps.json (material ramps). Nothing here knows a game; DIR is where a project keeps them.

const DIR := "res://Assets/parts/"
static var _t := {}


static func table(name: String) -> Dictionary:
	if not _t.has(name):
		var path := DIR + name + ".json"
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_t[name] = parsed if parsed is Dictionary else {}
	return _t[name]


static func reload() -> void:
	_t.clear()
	BodyParams._made.clear()


static func v2(a: Variant) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1])) if a is Array and a.size() >= 2 else Vector2i.ZERO


# ---- bodies ----
static func bodies() -> PackedStringArray:
	return PackedStringArray(table("bodies").get("bodies", {}).keys())


static func cell(body: StringName) -> int:
	return int(table("bodies").get("bodies", {}).get(String(body), {}).get("cell", 32))


# A body type's attach points relative to the origin O (the ground point under the centre line): name -> Vector2i.
static func rig(body: StringName) -> Dictionary:
	var out := {}
	var r: Dictionary = table("bodies").get("bodies", {}).get(String(body), {}).get("rig", {})
	for k: String in r:
		out[k] = v2(r[k])
	return out


# A body type's seam deltas from medium: torso_w, torso_h, leg_h, arm_h, limb_w (rows and columns added or removed at a part's seams),
# projected from its body parameters (BodyParams.delta, section 12).
static func delta(body: StringName) -> Dictionary:
	return BodyParams.delta(body)


# Where a slot's drawing repeats or drops lines to take another body (canvas coordinates of the medium part): {h, w, wl, wr}; a part's sidecar
# `seams.knee` is a leg's own h.
static func seams(slot: StringName) -> Dictionary:
	return table("bodies").get("seams", {}).get(String(slot), {})


# A slot's canvas: {size, attach, offset, pivot}; its top-left lies at the attach point + offset.
static func slot(name: StringName) -> Dictionary:
	var s: Dictionary = table("bodies").get("slots", {}).get(String(name), {})
	return {"size": v2(s.get("size")), "attach": s.get("attach", "origin"), "attach_r": s.get("attach_r", ""), "offset": v2(s.get("offset")), "pivot": v2(s.get("pivot"))}


# ---- weapon classes ----
static func weapon_class(name: StringName) -> Dictionary:
	return table("weapons").get("classes", {}).get(String(name), {})


static func classes() -> PackedStringArray:
	return PackedStringArray(table("weapons").get("classes", {}).keys())


static func grip() -> Vector2i:
	return v2(table("weapons").get("grip", [8, 8]))


# ---- animations ----
static func animations() -> Dictionary:
	return table("anims").get("animations", {})


# An animation by name (`like` follows another): {fps, loop, frames}; empty if there is none.
static func animation(name: String) -> Dictionary:
	var a: Dictionary = animations().get(name, {})
	if a.has("like"):
		return animation(a["like"])
	return a


# A head pose's offset for a head that doesn't draw it (anims.json head_poses: back lifts a pixel, down drops one).
static func head_pose_d(pose: String) -> Vector2i:
	return v2(table("anims").get("head_poses", {}).get(pose, {}).get("d"))


static func unit_states() -> Dictionary:
	return table("anims").get("unit_states", {})


# ---- ramps ----
static func materials() -> PackedStringArray:
	return PackedStringArray(table("ramps").get("materials", {}).keys())


static func ramp_names(material: String) -> PackedStringArray:
	return PackedStringArray(table("ramps").get("materials", {}).get(material, {}).keys())


# A named ramp's tones, dark to light; empty for no such ramp (a part keeps its own colours). A name "#rrggbb" is a dye:
# PartOps.dye_ramp, any colour at all.
static func ramp(material: String, name: String) -> Array[Color]:
	if name.begins_with("#"):
		return PartOps.dye_ramp(Color(name))
	var out: Array[Color] = []
	for h: String in table("ramps").get("materials", {}).get(material, {}).get(name, []):
		out.append(Color(h))
	return out


# ---- sprite tags (sprite_tags.json, section 11): composable and inherited, like Scripts/Tags.gd PARENT ----
# A sprite's tags and every parent's, own first then parents breadth-first.
static func tag_closure(tags: Array) -> Array:
	var known: Dictionary = table("sprite_tags").get("tags", {})
	var out := []
	var todo := tags.duplicate()
	while not todo.is_empty():
		var t: String = todo.pop_front()
		if t not in out:
			out.append(t)
			todo.append_array(known.get(t, {}).get("parents", []))
	return out


# A default the first resolved tag that names it gives (monster: eyes); null for none.
static func tag_default(tags: Array, key: String) -> Variant:
	var known: Dictionary = table("sprite_tags").get("tags", {})
	for t: String in tag_closure(tags):
		if known.get(t, {}).has(key):
			return known[t][key]
	return null
