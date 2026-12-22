class_name BodyParams
extends RefCounted

# A figure's body parameters (docs/sprite-components.md section 12; Util/body.py is the reference): every registry parameter of
# body_params.json at its base, then the layers: the body type (bodies.json bodies.<b>.params), the sprite tags and their parents
# (sprite_tags.json tags.<t>.params, parents first so a tag's own limit wins), then a per-figure override. Deltas and vecs add; choices and
# limits take the last word. Composed sets are cached by their inputs.

const DERIVE := ["neck_h", "shoulder_w", "shoulder_drop", "shoulder_slope", "chest_w", "chest_h", "waist_w", "hips_w", "arm_upper_h",
		"arm_lower_h", "leg_upper_h", "leg_lower_h", "limb_w", "feet_w"]
const ANCHORS := ["neck", "hand_l", "hand_r", "foot_l", "foot_r"]
static var _made := {}


static func registry() -> Dictionary:
	return PartData.table("body_params").get("params", {})


# A parameter's registry entry: its own, else its family's (grip.attack -> grip.*); empty when unknown.
static func spec_of(name: String) -> Dictionary:
	var reg := registry()
	if reg.has(name):
		return reg[name]
	return reg.get(name.get_slice(".", 0) + ".*", {}) if "." in name else {}


static func compose(body: StringName = &"medium", tags: Array = [], override := {}) -> Dictionary:
	var key := "%s|%s|%s" % [body, ",".join(tags), JSON.stringify(override, "", true)]
	if _made.has(key):
		return _made[key]
	var P := {}
	var reg := registry()
	for n: String in reg:
		if not n.ends_with(".*"):
			P[n] = reg[n].get("base")
	var b: Dictionary = PartData.table("bodies").get("bodies", {}).get(String(body) if body != &"" else "medium", {})
	_apply(P, b.get("params", {}))
	var known: Dictionary = PartData.table("sprite_tags").get("tags", {})
	var closure := PartData.tag_closure(tags + b.get("tags", []))
	closure.reverse()
	for t: String in closure:
		_apply(P, known.get(t, {}).get("params", {}))
	_apply(P, override)
	_made[key] = P
	return P


static func _apply(P: Dictionary, layer: Dictionary) -> void:
	for n: String in layer:
		var s := spec_of(n)
		var v: Variant = layer[n]
		match s.get("kind", ""):
			"delta":
				P[n] = int(P.get(n, 0) if P.get(n) != null else 0) + int(v)
			"vec":
				var a: Variant = P.get(n, [0, 0])
				P[n] = [int(a[0]) + int(v[0]), int(a[1]) + int(v[1])]
			"choice", "limit":
				P[n] = v


static func num(P: Dictionary, n: String) -> int:
	var v: Variant = P.get(n, 0)
	return int(v) if v != null and not v is String else 0


# The prefab parts' seam deltas (PartOps.fit) projected from a body's parameters (Util/body.py delta).
static func delta(body: StringName) -> Dictionary:
	var P := compose(body)
	return {"torso_w": num(P, "chest_w"), "torso_h": num(P, "chest_h"), "leg_h": num(P, "leg_upper_h") + num(P, "leg_lower_h"),
		"arm_h": num(P, "chest_h") + num(P, "arm_upper_h") + num(P, "arm_lower_h"), "limb_w": num(P, "limb_w"), "head": P.get("head", "std")}


# What a UV base's derivation reads (Util/body.py relevant): nonzero shape deltas, anchor offsets and the base's own animation details.
static func relevant(P: Dictionary, anim: String) -> Dictionary:
	var out := {}
	for n: String in DERIVE:
		if num(P, n) != 0:
			out[n] = num(P, n)
	for a: String in ANCHORS:
		var v := PartData.v2(P.get("anchor." + a, [0, 0]))
		if v != Vector2i.ZERO:
			out["anchor." + a] = [v.x, v.y]
	for k: String in ["arm_turn", "stride"]:
		var n := "%s.%s" % [anim, k]
		if num(P, n) != 0:
			out[n] = num(P, n)
	return out
