@tool
class_name FolkLayers
extends RefCounted

# Pose layers: small named pieces of motion laid over any key pose, each scaled by a strength (docs/folk/impact.md; AI-authored ??).
# Jackson, 2026-12-30: "use composition of what is being made, what parts can be reused later as components for other animations?"
#
# A sub-frame's `lay` ([[name, strength], ...]) lays each layer over the pose its a/k names, in order (UvFolk.pose_of, through
# FolkCombat.before_grip, before the grip solve and the holds, so a shield, a two-handed grip or an orb's palm stay right). The layers are
# data (combat.layers, Assets/rigs/folk.d/91-impact.json):
#   add:  numbers (lean, x, roll, w, air) and limbs ([upper, fore]: al, ar, ll, lr; head [dx, dy]) added, times the strength;
#   set:  keys put in place (squint, mouth, hair) once the strength reaches their at (default 0.5);
#   ops:  lift_front [thigh, shin] (the leg further forward lifted and swung back: a step back), lift_back (the leg further back swung
#         forward: a step forward), swap_legs (the legs exchanged: a foot planted on the other side, the stance turned over).
# Nothing here knows about guards: the guard impact (FolkImpact) is one user of them; a hurt, a landing, a shove or a slip can be another.

const LIMBS := ["al", "ar", "ll", "lr", "head"]
const NUMS := ["lean", "x", "roll", "w", "air"]


static func L() -> Dictionary:
	return FolkCombat.C().get("layers", {})


static func names() -> Array:
	var out: Array = []
	for n: String in L():
		if not n.begins_with("_"):
			out.append(n)
	out.sort()
	return out


# The pose with each layer of lay laid over it ([[name, strength], ...]; an unknown name or a strength of 0 lays nothing).
static func applied(p: Dictionary, lay: Variant) -> Dictionary:
	if not lay is Array or (lay as Array).is_empty():
		return p
	var out := p.duplicate(true)
	for e: Variant in lay:
		if not e is Array or (e as Array).size() < 2:
			continue
		out = layer(out, String(e[0]), float(e[1]))
	return out


static func layer(p: Dictionary, name: String, s: float) -> Dictionary:
	if name == "_x":  # a place along the ground (a step's, a stagger's): the pose's x set, not a layer
		p["x"] = float(p.get("x", 0.0) if p.get("x") != null else 0.0) + s
		return p
	if name == "_no_energy":  # nothing held in the air any more (a ward's barrier gone with the broken guard)
		p.erase("energy")
		return p
	if name == "_staff_free":  # the staff kept as the key holds it, not grounded key by key (a reaction's layered keys: no flicker)
		p["staff_free"] = true
		return p
	var D: Dictionary = L().get(name, {})
	if D.is_empty() or is_zero_approx(s):
		return p
	var out := p
	var A: Dictionary = D.get("add", {})
	for k: String in A:
		if k in NUMS:
			out[k] = float(out.get(k, 0.0) if out.get(k) != null else 0.0) + float(A[k]) * s
		elif k in LIMBS:
			var base: Array = out.get(k, [0, 0]) if out.get(k) is Array else [0, 0]
			out[k] = [float(base[0]) + float(A[k][0]) * s, float(base[1]) + float(A[k][1]) * s]
	var S: Dictionary = D.get("set", {})
	var AT: Dictionary = D.get("at", {})
	for k: String in S:
		if absf(s) >= float(AT.get(k, 0.5)):
			out[k] = (S[k] as Array).duplicate() if S[k] is Array else S[k]
	for op: Variant in D.get("ops", []):
		out = _op(out, op as Array, s)
	return out


static func _op(p: Dictionary, op: Array, s: float) -> Dictionary:
	if op.is_empty() or not (p.get("ll") is Array and p.get("lr") is Array):
		return p
	var ll: Array = p["ll"]
	var lr: Array = p["lr"]
	match String(op[0]):
		"swap_legs":
			p["ll"] = lr.duplicate()
			p["lr"] = ll.duplicate()
		"lift_front", "lift_back":
			var fore := "lr" if float(lr[0]) >= float(ll[0]) else "ll"
			var leg := fore if String(op[0]) == "lift_front" else ("ll" if fore == "lr" else "lr")
			var d: Array = op[1] if op.size() > 1 else [0, 0]
			var v: Array = p[leg]
			p[leg] = [float(v[0]) + float(d[0]) * s, float(v[1]) + float(d[1]) * s]
	return p
