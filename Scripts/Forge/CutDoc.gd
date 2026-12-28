class_name CutDoc
extends RefCounted

# What Bioforge's Cut tab edits (docs/plans/bio-cut.md): a sprite imported and cut into folk part slots. CutOps' verbs change it by ForgeLog
# paths, so a box dragged, a brush stroke, a recipe replayed headless (Util/recipe.gd cut) and an agent's line make the same events and undo:
#   source        the image: a PNG path, or "path@x,y,w,h" for one frame of a sheet (set: the image loads)
#   mask:<slot>   which source pixels the slot takes (PackedByteArray, w*h, 1 = its): a pixel is one slot's at most
#   over:<slot>   pixels the slot has that the source doesn't show (gap fills, the cleanup brush): RGBA8, w*h*4, alpha 0 = none
#   hole:<slot>   cells hidden under a covering part, to be filled (w*h, 1 = hole); empty: `fill` works it out (CutPx.auto_hole)
#   tones         "own" (the sprite's own colours, four a material, declared as its tones: 1 to 1 with the art) or "ramp" (snapped to
#                 a material's ramp in ramps.json); either way every pixel is a declared tone, so a dye recolours it
#   outs          the save lines said: [slot, name, class] each; the screen or the CLI writes them (CutPx.save), then clears it
# Held arrays are never changed in place (ForgeLog keeps packed arrays by reference): every write sets a fresh one.

const SLOTS := ["head", "hair", "helmet", "torso", "arm_upper", "arm_fore", "thigh", "shin", "weapon", "offhand"]

var source := "":
	set(v):
		source = v
		src = CutPx.load_source(v)
		dirty["source"] = true
var src: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
var masks := {}  # slot -> PackedByteArray
var overs := {}
var holes := {}
var tones := "own":
	set(v):
		tones = v
		dirty["tones"] = true
var outs: Array = []
var dirty := {}

var w: int:
	get:
		return src.get_width()
var h: int:
	get:
		return src.get_height()


func _get(property: StringName) -> Variant:
	var s := String(property)
	for k: String in ["mask:", "over:", "hole:"]:
		if s.begins_with(k):
			return _held(k).get(s.substr(k.length()), PackedByteArray())
	return null


func _set(property: StringName, value: Variant) -> bool:
	var s := String(property)
	for k: String in ["mask:", "over:", "hole:"]:
		if s.begins_with(k):
			var held := _held(k)
			var slot := s.substr(k.length())
			if value == null or (value as PackedByteArray).is_empty():
				held.erase(slot)
			else:
				held[slot] = (value as PackedByteArray).duplicate()
			dirty["regions"] = true
			return true
	return false


func _held(k: String) -> Dictionary:
	return masks if k == "mask:" else (overs if k == "over:" else holes)


# --- reading

func mask(slot: String) -> PackedByteArray:
	return masks.get(slot, PackedByteArray())


func over(slot: String) -> PackedByteArray:
	return overs.get(slot, PackedByteArray())


func hole(slot: String) -> PackedByteArray:
	return holes.get(slot, PackedByteArray())


func inside(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < w and p.y < h


# The slot whose mask holds p, or "".
func owner_at(p: Vector2i) -> String:
	if not inside(p):
		return ""
	var i := p.y * w + p.x
	for s: String in masks:
		if (masks[s] as PackedByteArray)[i]:
			return s
	return ""


# The slot's pixels at the source's size: its over where set, else the source under its mask.
func layer(slot: String) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var m := mask(slot)
	var o := over(slot)
	for y in h:
		for x in w:
			var i := y * w + x
			if not o.is_empty() and o[i * 4 + 3] > 0:
				img.set_pixel(x, y, Color8(o[i * 4], o[i * 4 + 1], o[i * 4 + 2], o[i * 4 + 3]))
			elif not m.is_empty() and m[i]:
				img.set_pixel(x, y, src.get_pixel(x, y))
	return img


# Slots that have any pixel (mask or over), in SLOTS order.
func used() -> PackedStringArray:
	var out := PackedStringArray()
	for s: String in SLOTS:
		if mask(s).has(1) or CutPx.any_alpha(over(s)):
			out.append(s)
	return out
