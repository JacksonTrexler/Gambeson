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


# The action a unit plays for a skill it used: the first of anims.json's `actions.rules` whose words all hold, else its fallback.
# A word is a tag, kind or posture the skill fits (Skill.fits: offensive, supportive...), "role:<id>" for the user's class, or
# "!<word>" for one that doesn't hold. Content joins by its tags; a figure without the action plays attacking (Unit.animate).
static func action(u: Unit, skill: Skill) -> StringName:
	var acts: Dictionary = PartData.table("anims").get("actions", {})
	if skill:
		for r: Dictionary in acts.get("rules", []):
			if (r.get("when", []) as Array).all(func(w: String) -> bool: return _holds(u, skill, w)):
				return StringName(r["action"])
	return StringName(acts.get("fallback", "attacking"))


static func _holds(u: Unit, skill: Skill, word: String) -> bool:
	if word.begins_with("!"):
		return not _holds(u, skill, word.substr(1))
	if word.begins_with("role:"):
		return u.role != null and u.role.resource_path.get_file().get_basename() == word.trim_prefix("role:")
	return skill.fits(StringName(word), u)
