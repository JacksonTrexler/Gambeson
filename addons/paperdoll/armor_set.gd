class_name ArmorSet
extends Resource

# The defaults a set of armor brings: body armor, leg armor, boots and gloves, and a helmet only where it has one.
# A Paperdoll wearing the set fills those slots unless it names a part of its own for one.

@export var title := ""
@export var ai := false  # AI-made: shown with " ??"
@export var armor: SpritePart
@export var legs: SpritePart
@export var boots: SpritePart
@export var gloves: SpritePart
@export var helmet: SpritePart  # optional


func shown() -> String:
	return title + (" ??" if ai and not title.ends_with("??") else "")


# slot -> part, for the slots the set fills.
func parts() -> Dictionary:
	var out := {}
	for s: StringName in [&"armor", &"legs", &"boots", &"gloves", &"helmet"]:
		var p: SpritePart = get(s)
		if p:
			out[s] = p
	return out
