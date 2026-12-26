extends Builder

# A builder of Tests/probe_thing.gd for the forge shell's test (Tests/forge_shell.tscn): one expanded prop, no rules but a name.


func kind() -> String:
	return "probe"


func blank() -> Object:
	return load("res://Tests/probe_thing.gd").new()


func expanded() -> Array[StringName]:
	return [&"power"]


func keeps_drafts() -> bool:
	return false


func save_draft() -> String:
	return Builder.write(item, Drafts.drafts() + "/probes", Catalogue.id_of(item_name()))
