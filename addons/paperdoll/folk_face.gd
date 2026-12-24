class_name UvFolkFace
extends RefCounted

# Faces on folk heads (docs/folk/face.md): a nose and a mouth drawn as shading on the head's own skin, a pixel or two each, a tone down
# from the skin under them. Placed from the head's eyes (its sidecar's eye_at and eye_gap) unless the sidecar sets "nose" or "mouth"
# ({"at": [x, y], "kind": ...}); a figure's "nose" picks the nose's kind. A pose's "mouth" (closed, open, gasp, smile, grin, frown,
# exhale, grimace) and "nose" (wrinkle) change them for a frame. Only skin pixels take it. Util/folk_face.py is the same, pixel for pixel.

const DEPTH := {1: 224, 2: 188}  # a shade's channels: the skin's own times this / 256

# kind -> {state: [[dx, dy, depth]]} from the nose's spot (on the eyes' lower row, between them, a pixel toward the way it faces)
const NOSES := {
	"button": {"rest": [[0, 0, 1]], "wrinkle": [[0, 0, 1], [-1, -1, 1]]},
	"hook": {"rest": [[0, 0, 1], [1, 1, 1]], "wrinkle": [[0, -1, 1], [0, 0, 1], [1, 1, 1]]},
	"witch": {"rest": [[0, 0, 1], [0, 1, 1], [1, 1, 2]], "wrinkle": [[0, -1, 1], [0, 0, 1], [1, 0, 2], [-1, -1, 1]], "lively": true},
	"none": {},
}
# kind -> [[dx, dy, depth]] from the mouth's spot (the row under the eyes, a pixel behind the nose)
const MOUTHS := {
	"closed": [[0, 0, 1]],
	"open": [[0, 0, 2]],
	"gasp": [[0, 0, 2], [1, 0, 1]],
	"smile": [[0, 0, 1], [1, 0, 1]],
	"grin": [[0, 0, 1], [1, 0, 2], [-1, 0, 1]],
	"frown": [[0, 0, 1], [-1, 1, 1]],
	"exhale": [[1, 0, 2]],
	"grimace": [[-1, 0, 1], [0, 0, 2], [1, 0, 1]],
	"none": [],
}
const LIVELY := ["gasp", "grin", "frown", "grimace"]  # a lively nose (a witch's) wrinkles with these mouths by itself


static func shaded(c: Color, depth: int) -> Color:
	var k: int = DEPTH.get(depth, DEPTH[2])
	return Color8(c.r8 * k / 256, c.g8 * k / 256, c.b8 * k / 256, c.a8)


# The head drawing's skin pixels: raw colours within tolerance of its declared skin tones.
static func skin_mask(path: String) -> Dictionary:
	var p := UvFigure.part(path)
	var tones: Array = (p.materials().get("skin", []) as Array).filter(func(t: Variant) -> bool: return t != null)
	var tol := int(p.info().get("tolerance", PartData.table("spec").get("tolerance", 1)))
	var out := {}
	var raw := PartOps.pixels(p.image())
	for k: Vector2i in raw:
		var c: Color = raw[k]
		for t: Color in tones:
			if maxi(maxi(absi(c.r8 - t.r8), absi(c.g8 - t.g8)), absi(c.b8 - t.b8)) <= tol:
				out[k] = true
				break
	return out


# ctx["face"]: where the nose and mouth sit on the head and what kinds they are ({} : no head, or no skin on it).
static func prepare(fig: Dictionary, ctx: Dictionary) -> void:
	ctx["face"] = {}
	if (ctx["head"] as Dictionary).is_empty() or not fig.get("head"):
		return
	var mask := skin_mask(fig["head"])
	if mask.is_empty():
		return
	var side := UvFigure.part(fig["head"]).info()
	var e: Vector2i = ctx["eye_at"]
	var nose: Dictionary = side.get("nose", {}) if side.get("nose") is Dictionary else {}
	var mouth: Dictionary = side.get("mouth", {}) if side.get("mouth") is Dictionary else {}
	var nx := e.x + (int(ctx["gap"]) + 1) / 2
	ctx["face"] = {"mask": mask, "px": ctx["head"],
		"nose_at": PartData.v2(nose.get("at", [nx, e.y + 1])), "mouth_at": PartData.v2(mouth.get("at", [nx - 1, e.y + 2])),
		"nose": String(fig["nose"]) if fig.get("nose") else String(nose.get("kind", "button")), "mouth": String(mouth.get("kind", "closed"))}


# The face's pixels {Vector2i: Color} in the head drawing's own coordinates, for this pose. head_px: the head as drawn this frame
# (jostled hair): a spot whose pixel moved keeps it.
static func pixels(ctx: Dictionary, pose: Dictionary, head_px: Dictionary) -> Dictionary:
	var f: Dictionary = ctx.get("face", {})
	if f.is_empty():
		return {}
	var mouth := String(pose["mouth"]) if pose.get("mouth") else String(f["mouth"])
	var kind: Dictionary = NOSES.get(f["nose"], NOSES["button"])
	var state := String(pose["nose"]) if pose.get("nose") else ("wrinkle" if kind.get("lively", false) and mouth in LIVELY else "rest")
	var depth := {}
	for pair: Array in [[f["nose_at"], kind.get(state, kind.get("rest", []))], [f["mouth_at"], MOUTHS.get(mouth, MOUTHS["closed"])]]:
		for m: Array in pair[1]:
			var k: Vector2i = (pair[0] as Vector2i) + Vector2i(int(m[0]), int(m[1]))
			depth[k] = maxi(int(depth.get(k, 0)), int(m[2]))
	var px: Dictionary = f["px"]
	var mask: Dictionary = f["mask"]
	var out := {}
	for k: Vector2i in depth:
		if mask.has(k) and px.has(k) and head_px.has(k) and (head_px[k] as Color).to_rgba32() == (px[k] as Color).to_rgba32():
			out[k] = shaded(px[k], depth[k])
	return out


# The face's kinds, for the editor's pickers.
static func mouths() -> PackedStringArray:
	return PackedStringArray(MOUTHS.keys())


static func noses() -> PackedStringArray:
	return PackedStringArray(NOSES.keys())
