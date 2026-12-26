class_name Paperdoll
extends Resource

# A composed figure (a humanoid by default; `slots` and `rig` make it a quadruped or anything else): parts in named slots, layered in a fixed z-order onto one cell, posed by a rig of
# per-slot offsets. compose() makes one pose's image, frames() a SpriteFrames whose animations are the ones
# Util/anim.py makes (default, waiting, attacking, hit, investigating), so it drops into an AnimatedSprite2D
# (PaperdollSprite) or is baked to Units/<Name>*.png by Util/paperdoll.py and played the usual way.

const SLOTS: Array[StringName] = [&"legs", &"boots", &"armor", &"gloves", &"head", &"helmet", &"accessory"]  # bottom to top
const POSES: Array[StringName] = [&"neutral", &"left", &"right", &"idle1", &"idle2"]
# Where the poses go in files and states, as Util/anim.py has it: neutral is <Name>.png, left and right are -left, -right,
# the idle cycle -1, -2. state -> [poses, frames a second, loops].
const STATES := {
	&"default": [[&"neutral"], 5.0, true],
	&"waiting": [[&"idle1", &"idle2"], 4.0, true],
	&"attacking": [[&"left", &"right"], 6.0, false],
	&"hit": [[&"left"], 6.0, false],
	&"investigating": [[&"right"], 3.0, false],
}
# pose -> slot -> pixels moved. The upper body leans, the feet stay; a cape (key `back`) trails behind the lean.
const RIG := {
	&"left": {&"armor": Vector2i(-1, 0), &"gloves": Vector2i(-1, 0), &"head": Vector2i(-1, 0), &"helmet": Vector2i(-1, 0), &"accessory": Vector2i(-1, 0), &"back": Vector2i(-2, 0)},
	&"right": {&"armor": Vector2i(1, 0), &"gloves": Vector2i(1, 0), &"head": Vector2i(1, 0), &"helmet": Vector2i(1, 0), &"accessory": Vector2i(1, 0), &"back": Vector2i(2, 0)},
	&"idle2": {&"armor": Vector2i(0, 1), &"gloves": Vector2i(0, 1), &"head": Vector2i(0, 1), &"helmet": Vector2i(0, 1), &"accessory": Vector2i(0, 1), &"back": Vector2i(0, 1)},
}

@export var cell := Vector2i(24, 32)  # every part is placed on a cell this size
@export var armor_set: ArmorSet  # its defaults fill the slots below
@export var head: SpritePart  # the face (eyes: 2 px tall for humans, 1 px for small folk)
@export var parts: Array[SpritePart] = []  # a part of its own for a slot beats the set's; accessories all stack
@export var bare: Array[StringName] = []  # slots left empty, whatever the set or parts say (no helmet today)
@export var slots: Array[StringName] = []  # the z-order of its slots, bottom to top (a quadruped: tail, legs, body, head); empty: SLOTS
@export var rig: Dictionary = {}  # pose -> slot -> Vector2i moved, as RIG; empty: RIG. A slot not named stays put


# Every layer drawn, bottom to top: the `behind` accessories, then each slot's part, then the accessories.
func layers() -> Array[SpritePart]:
	var chosen := {}
	if armor_set:
		chosen.merge(armor_set.parts(), true)
	if head:
		chosen[&"head"] = head
	var behind: Array[SpritePart] = []
	var front: Array[SpritePart] = []
	for p in parts:
		if not p:
			continue
		if p.slot == &"accessory":
			(behind if p.behind else front).append(p)
		else:
			chosen[p.slot] = p
	for s in bare:
		chosen.erase(s)
	var out: Array[SpritePart] = behind
	for s in slots if not slots.is_empty() else SLOTS:
		if s != &"accessory" and chosen.has(s):
			out.append(chosen[s])
	out.append_array(front)
	return out


# Whether a part dresses this figure (DollLook.frames asks before wearing()): any but a UV figure's (a texture piece, or a part of a rig).
func takes(p: SpritePart) -> bool:
	return p != null and not UvDoll.is_piece(p.info()) and not p.info().has("rig")


# This figure wearing more parts (a copy; the original is untouched): theirs beat its own for a slot, accessories stack,
# and a slot they fill is no longer bare.
func wearing(more: Array[SpritePart]) -> Paperdoll:
	var d := Paperdoll.new()
	d.cell = cell
	d.armor_set = armor_set
	d.head = head
	d.slots = slots.duplicate()
	d.rig = rig
	d.parts = parts.duplicate()
	d.parts.append_array(more)
	d.bare = bare.filter(func(s: StringName) -> bool: return not more.any(func(p: SpritePart) -> bool: return p and p.slot == s and s != &"accessory"))
	return d


func compose(pose: StringName = &"neutral") -> Image:
	var img := Image.create_empty(cell.x, cell.y, false, Image.FORMAT_RGBA8)
	for p in layers():
		var src := p.image(pose)
		if not src:
			continue
		var moved: Vector2i = (rig if not rig.is_empty() else RIG).get(pose, {}).get(&"back" if p.behind else p.slot, Vector2i.ZERO) if not p.poses.has(pose) else Vector2i.ZERO
		img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), p.anchor + moved)
	return img


func frames() -> SpriteFrames:
	var tex := {}
	for pose in POSES:
		tex[pose] = ImageTexture.create_from_image(compose(pose))
	var f := SpriteFrames.new()
	for state: StringName in STATES:
		var s: Array = STATES[state]
		if state != &"default":
			f.add_animation(state)
		f.set_animation_speed(state, s[1])
		f.set_animation_loop(state, s[2])
		for pose: StringName in s[0]:
			f.add_frame(state, tex[pose])
	return f
