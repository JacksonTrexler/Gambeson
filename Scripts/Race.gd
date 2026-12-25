class_name Race
extends Resource

@export var name := ""
@export var size := 3  # 2 Small (Halfling), 3 Medium (Human), 4 Large (Golem)
@export var options: Array[Skill] = []  # the species' skills a unit can unlock with skill points (Halfling: Relay)
@export var body: StringName = &""  # its default body type by name (Assets/parts/bodies.json: stout for a dwarf); empty: the body its size gives
@export var beards := ""  # "free" or "unlock" for every presentation, over the species' row in Assets/parts/facial_hair.json; empty: that table
