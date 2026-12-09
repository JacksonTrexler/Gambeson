class_name AP
extends RefCounted

# One pool of action points. `only` limits what it can pay for (&"move", &"skill");
# empty pays for anything. A unit's AP is a list of these, refilled each turn.
const CON := &"con"  # Con AP: absorbs AP penalties (Unit.dock_ap()); pays for nothing else, but walking with Endurance Runner

var amount: float
var only: StringName


func _init(a: float, o := &"") -> void:
	amount = a
	only = o
