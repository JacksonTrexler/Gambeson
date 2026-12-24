extends SceneTree

# `Util/god build <kind> --recipe <file>` (R21-R24: humans and agents work from event titles): replays a forge's recipe headless and does its Add to game.
#   godot --headless --path . -s Util/recipe.gd -- <kind> --recipe <file> [--agent] [--to <dir>] [--role R] [--tree T --after S]
# The recipe is what a forge writes beside a saved thing (<file>.recipe.json: titles with their values). The thing is blank() with each event applied in
# order, then added as the forge's Add to game does: the game's own folder (or --to <dir>/), its tool's `check` after it. --agent: ai = true, ?? on
# the shown name (CLAUDE.md). --role / --tree --after: where a skill is learned (skill.py wire). Exit 0 when it was added.

var builders := {"skill": SkillBuilder, "effect": EffectBuilder, "item": ItemBuilder, "terrain": TerrainBuilder, "unit": UnitBuilder, "setpiece": SetPieceBuilder, "journey": JourneyBuilder}


func _initialize() -> void:
	quit(_build(OS.get_cmdline_user_args()))


func _build(args: PackedStringArray) -> int:
	var kind := args[0] if args.size() > 0 else ""
	if kind not in builders:
		printerr("god build <kind> --recipe <file>: kind is one of %s" % [builders.keys()])
		return 2
	var opt := _options(args)
	if not opt.has("recipe") or not FileAccess.file_exists(str(opt.recipe)):
		printerr("god build %s --recipe <file>: no such recipe" % kind)
		return 2
	var b: Builder = builders[kind].new()
	b.author = ForgeEditor.AGENT if opt.has("agent") else "person"
	if opt.has("to"):
		ForgeEditor.root = str(opt.to).trim_suffix("/") + "/"
		IconBuilder.res_root = ForgeEditor.root
		TerrainBuilder.res_root = ForgeEditor.root
		SetPieceBuilder.res_root = ForgeEditor.root
	if not b.rebuild(FileAccess.get_file_as_string(str(opt.recipe))):
		printerr("%s: not a recipe" % opt.recipe)
		return 2
	if kind == "skill":  # where it is learned: the builder's Learned by, through skill.py wire
		var sb := b as SkillBuilder
		if opt.has("role"):
			sb.teach = true
			sb.role = load("res://Roles/%s.tres" % opt.role)
		if opt.has("tree") and opt.has("after"):
			sb.tree = load("res://Trees/%s.tres" % opt.tree) if ResourceLoader.exists("res://Trees/%s.tres" % opt.tree) else load("res://Roles/%s.tres" % opt.tree)
			sb.after = load("res://Skills/%s.tres" % opt.after)
	var path := b.add_now()
	if path == "":
		printerr("not added: %s" % [", ".join(b.problems()) if not b.problems().is_empty() else "name taken or not writable"])
		return 1
	print("added %s%s" % [path, " (the tool's check found %d)" % b._tool_bad if b._tool_bad > 0 else ""])
	b.free()
	return 0


# `--name value` pairs, and bare `--flag`s as true.
func _options(args: PackedStringArray) -> Dictionary:
	var out := {}
	var i := 1
	while i < args.size():
		var key := args[i].trim_prefix("--")
		if i + 1 < args.size() and not args[i + 1].begins_with("--"):
			out[key] = args[i + 1]
			i += 2
		else:
			out[key] = true
			i += 1
	return out
