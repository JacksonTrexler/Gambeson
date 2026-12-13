class_name DollLook
extends RefCounted

# Where a unit meets its doll (Unit.doll, addons/paperdoll): the parts what it has equipped shows (Item.parts)
# put on its figure, and the frames that makes. The addon knows no unit or item; this is the whole of the glue.


# What a unit shows: the parts of whatever it wears in its armor, weapon and trinket slots and in the armor slots
# its skills give (Unit.plating), in that order (a later one beats an earlier for a slot).
static func worn(u: Unit) -> Array[SpritePart]:
	var out: Array[SpritePart] = []
	var items: Array = [u.armor, u.weapon, u.trinket] + u.plating.values()
	for it: Item in items:
		if it:
			out.append_array(it.parts.filter(func(p: SpritePart) -> bool: return p != null))
	return out


# Its doll dressed in them, as the frames Unit plays (Paperdoll.frames()).
static func frames(u: Unit) -> SpriteFrames:
	return u.doll.wearing(worn(u)).frames()
