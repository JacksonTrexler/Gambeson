@tool
class_name SpritePart
extends Resource

# One layer of a composed figure: a small PNG and where it sits. Nothing here knows of a game.

@export var slot: StringName = &"armor"  # one of Paperdoll.SLOTS
@export var texture: Texture2D  # its neutral pose, trimmed to its pixels
@export var anchor := Vector2i.ZERO  # where the texture's top-left lands on the figure's cell
@export var behind := false  # an accessory drawn under every other layer (a cape)
@export var title := ""  # its shown name
@export var ai := false  # AI-made art: shown with " ??" after its name until a person reviews it
@export var poses: Dictionary = {}  # optional hand-drawn frames, pose name -> Texture2D; a pose not here is the texture moved by the rig
@export var sidecar: Dictionary = {}  # a component part's facts (docs/sprite-components.md: materials, hands, seams, covers, class); empty: read them from <texture>.json

static var _read := {}  # sidecar path -> its facts, read once


func shown() -> String:
	return title + (" ??" if ai and not title.ends_with("??") else "")


# The pose's pixels (RGBA8), or null for a part with no texture.
func image(pose: StringName = &"neutral") -> Image:
	var tex: Texture2D = poses.get(pose, texture)
	if not tex:
		return null
	var img := tex.get_image()
	if img == null and tex.resource_path != "":  # a texture whose pixels the renderer can't hand back (seen on long headless runs, review-10)
		img = Image.load_from_file(tex.resource_path)
	if img == null:
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


# The part's sidecar: {title, ai, slot, body, materials (material -> tones dark to light, null for one it lacks), hands, seams, covers, class,
# tolerance}. Empty for a part of the older kind (a plain PNG on a cell, Paperdoll), which the prefab figure doesn't dress.
func info() -> Dictionary:
	if not sidecar.is_empty() or not texture or texture.resource_path.is_empty():
		return sidecar
	var path := texture.resource_path.get_basename() + ".json"
	if not _read.has(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_read[path] = parsed if parsed is Dictionary else {}
	return _read[path]


# Its declared tones as Colors: material -> Array (a Color, or null where the part lacks that tone of the ramp).
func materials() -> Dictionary:
	var out := {}
	var m: Dictionary = info().get("materials", {})
	for k: String in m:
		var ts := []
		for h: Variant in m[k]:
			ts.append(Color(h) if h != null else null)
		out[k] = ts
	return out


# The hand point in a pose, in the part's canvas (an arm).
func hand(pose: String = "down") -> Vector2i:
	var h: Dictionary = info().get("hands", {})
	return PartData.v2(h.get(pose, h.get("down")))
