class_name LitProp
extends Node2D

# A set piece on a map cell, drawn as the Starnest demo draws its star nest (Scripts/FolkDemoDark.gd; docs/plans/starnest-scenario.md):
# its back under the units, its front over whoever sits in it, the pixels of its sidecar's "light" material full-bright (its glints),
# and the light its sidecar's light_tags give off. MapLight lights it (lit()); with no MapLight it draws plain. Looks only: no rule reads it.

const GROUP := &"lit_props"
const T := 32

@export_file("*.json") var sidecar := "res://Assets/props/star-nest-ai.json"  # the prop's sidecar: parts (back, front), feet, materials.light, light_tags
@export var cell := Vector2i.ZERO  # the map cell it stands on: its feet on the cell's foot point (16, 26)
@export var light_at := Vector2(20, 8)  # where its light sits, from its top-left (the nest's heart)

var side := {}
var back: Sprite2D
var front: Sprite2D
var glints: Sprite2D


func _ready() -> void:
	add_to_group(GROUP)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(sidecar)) if FileAccess.file_exists(sidecar) else null
	side = parsed if parsed is Dictionary else {}
	var parts: Array = side.get("parts", [])
	if parts.size() < 2:
		return
	var dir := sidecar.get_base_dir() + "/"
	var feet: Array = side.get("feet", [16, 26])
	position = Vector2(cell * T) + Vector2(16 - int(feet[0]), 26 - int(feet[1]))
	back = _sprite(load(dir + String(parts[0])), 0)
	front = _sprite(load(dir + String(parts[1])), 1)  # over the units (they draw at 0): its near rim over its sitter's feet
	glints = _sprite(glint_texture(back.texture, front.texture, (side.get("materials", {}) as Dictionary).get("light", [])), 2)


# The top-left of its sitter's frame (a unit sat in it: OpeningLooks), in world px: the demo's seat, 4 right and 16 up of its top-left.
func seat() -> Vector2:
	return global_position + Vector2(4, -16)


# Lit by a rig (MapLight): back and front take the map's material, the glints the glowing one, and its light joins the statics.
func lit(rig: FolkLightRig) -> void:
	if back == null:
		return
	back.material = rig.map_mat
	front.material = rig.map_mat
	glints.material = rig.glow_mat
	rig.add_static(global_position + light_at, side.get("light_tags", []))


# The pixels of both parts whose colour is one of `lit` (hex), alone on a clear image: what shines.
static func glint_texture(a_tex: Texture2D, b_tex: Texture2D, lit: Array) -> Texture2D:
	var keep := {}
	for h: Variant in lit:
		keep[Color(String(h)).to_rgba32()] = true
	var a := a_tex.get_image()
	a.convert(Image.FORMAT_RGBA8)
	var img := Image.create_empty(a.get_width(), a.get_height(), false, Image.FORMAT_RGBA8)
	for t: Texture2D in [a_tex, b_tex]:
		var src := t.get_image()
		src.convert(Image.FORMAT_RGBA8)
		for y in mini(src.get_height(), img.get_height()):
			for x in mini(src.get_width(), img.get_width()):
				var c := src.get_pixel(x, y)
				if c.a8 > 0 and keep.has(c.to_rgba32()):
					img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _sprite(tex: Texture2D, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = z
	add_child(s)
	return s
