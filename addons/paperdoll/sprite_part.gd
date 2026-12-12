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


func shown() -> String:
	return title + (" ??" if ai and not title.ends_with("??") else "")


# The pose's pixels (RGBA8), or null for a part with no texture.
func image(pose: StringName = &"neutral") -> Image:
	var tex: Texture2D = poses.get(pose, texture)
	if not tex:
		return null
	var img := tex.get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img
