extends SceneTree

# `Util/god build <kind> --recipe <file>` (R21-R24: humans and agents work from event titles): replays a forge's recipe headless and does its Add to game.
#   godot --headless --path . -s Util/recipe.gd -- <kind> --recipe <file> [--agent] [--to <dir>] [--role R] [--tree T --after S]
# The recipe is what a forge writes beside a saved thing (<file>.recipe.json: titles with their values). The thing is blank() with each event applied in
# order, then added as the forge's Add to game does: the game's own folder (or --to <dir>/), its tool's `check` after it. --agent: ai = true, ?? on
# the shown name (CLAUDE.md). --role / --tree --after: where a skill is learned (skill.py wire). Exit 0 when it was added.
# Words (Ops, docs/plans/soulforge-2.md 2.1): `--say "species dwarf"` (repeatable) instead of --recipe, or a recipe with `say` lines, goes through the
# forge's verbs with the gates a player meets (a source run is a debug build: open). --from <scene>: start from that unit. Each refused line prints
# as `line: why (near words)` and nothing is added (exit 1). `-- <kind> --words [verb]`: the verbs, or what each of a verb's words may be (god soul words).
# kind `starter`: the words make a new game's starter (StarterOps) and Begin starts it (Starter.begin: Game, the save), no scene entered.
# kind `scenario`: the Journeyforge Scenario tab (ScenarioOps: map, side, unside, goal, objective, unobjective, name); `god build scenario --say "map duel" --say "goal Hold the shrine"`.
# kind `journey`: the Journey tab (JourneyOps: name, step, unstep, move, party, level, carry); `god build journey --say "step museum" --say "step duel" --say "party 3"`.
# Tiles (TileOps, docs/plans/tileparts.md 2.2): kind `tile` is terrain; `-- tile <name> <words...> [--on-step W] [--on-turn-end W]` (god tile) says
# TileOps.lines_for() of them: "name Bog", "green wet glowy", "on_turn_end poison".
# Worlds (WorldOps, docs/plans/tileparts.md 2.2): kind `map` is scenario (an ArenaSetup, the Map tab), `piece` is setpiece; `-- map <name> <words...>`
# (god map Moat paint stone 3,4-8,4 stamp shrine 10,2) says WorldOps.lines_for(): "name Moat", then the verbs, a line each.
# kind `icon` (IconOps, docs/plans/wt12-iconops.md): the pixel editor's strokes on the icon of a thing, `--for kind:id` (or a recipe's "for"), saved as Save does:
# `god build icon --for skill:hex --say "pen e0705a 1,1 5,1" --say "fill 74b4e8 20,20"`; `god icon words [verb]`. A refused line saves nothing (exit 1).
# kind `bioforge` (BioOps, docs/plans/review-12.md): the lines go through Bioforge's verbs on a BioDoc, then what its Save writes: every frame
# changed into the overlay Assets/rigs/folk.d/50-bioforge.json (Bioforge.save_rig_edit, BioDoc.anim_edit), and a painted piece if any
# (Assets/uv/pieces/folk/<piece>-ai.png), and what its save/export lines say (an Animation, a sheet in user://exports); --to <dir> writes
# them all under dir. `god build bioforge --say "anim walk" --say "frame 3" --say "bend knee_l 20"`.

const ALIASES := {"map": "map", "piece": "setpiece"}  # god map / god piece, god build map|piece (WorldOps); kind `scenario` is the Journeyforge Scenario tab
var builders := {"skill": SkillBuilder, "effect": EffectBuilder, "item": ItemBuilder, "terrain": TerrainBuilder, "unit": UnitBuilder, "setpiece": SetPieceBuilder, "journey": JourneyBuilder, "starter": StarterBuilder, "scenario": ScenarioTab, "map": ScenarioBuilder}


func _initialize() -> void:
	quit(_build(OS.get_cmdline_user_args()))


func _build(args: PackedStringArray) -> int:
	var kind := args[0] if args.size() > 0 else ""
	# --- wt4-share: `god bundle export <journey|scenario|map> <id> [--to dir]` | `god bundle import <file>` (Bundle.cli, the Share menu's calls)
	if kind == "bundle":
		return Bundle.cli(args.slice(1))
	# --- end wt4-share
	if kind == "icon":
		return _icon(args)
	if kind == "bioforge":
		return _bio(_options(args))
	var said: Array = []  # god tile's (god map's, god piece's) name and words, before its first --flag
	var world := false  # said are a map's or a piece's (WorldOps), not a tile's
	if kind in ALIASES:
		world = true
		kind = ALIASES[kind]
	if kind == "tile" or (world and args.size() > 1 and not args[1].begins_with("--")):
		kind = "terrain" if kind == "tile" else kind
		var rest := PackedStringArray([kind])
		var i := 1
		while i < args.size() and not args[i].begins_with("--"):
			said.append(args[i])
			i += 1
		rest.append_array(args.slice(i))
		args = rest
	if kind not in builders:
		printerr("god build <kind> --recipe <file>: kind is one of %s" % [builders.keys()])
		return 2
	var opt := _options(args)
	var b: Builder = builders[kind].new()
	if opt.has("words"):
		return _words(b, str(opt.words) if opt.words is String else "")
	var says: Array = opt.get("say", [])
	if world and not said.is_empty():
		var nw := WorldOps.split_name(said)
		says = Array(WorldOps.lines_for(nw[0], nw[1])) + says
	elif not said.is_empty() or opt.has("on-step") or opt.has("on-turn-end"):
		says = Array(TileOps.lines_for(str(said[0]) if not said.is_empty() else "", said.slice(1), str(opt.get("on-step", "")), str(opt.get("on-turn-end", "")))) + says
	if says.is_empty() and (not opt.has("recipe") or not FileAccess.file_exists(str(opt.recipe))):
		printerr("god build %s --recipe <file> | --say \"<verb> <words>\": no such recipe" % kind)
		return 2
	b.author = ForgeEditor.AGENT if opt.has("agent") else "person"
	if opt.has("to"):
		ForgeEditor.root = str(opt.to).trim_suffix("/") + "/"
		IconBuilder.res_root = ForgeEditor.root
		TerrainBuilder.res_root = ForgeEditor.root
		SetPieceBuilder.res_root = ForgeEditor.root
		ScenarioBuilder.res_root = ForgeEditor.root
		ScenarioTab.res_root = ForgeEditor.root
	var text := FileAccess.get_file_as_string(str(opt.recipe)) if opt.has("recipe") else JSON.stringify({kind = kind, say = says})
	if opt.has("from"):  # a unit to start from (its whole state the first event, as the forge's Start from), then the words
		var from: Variant = load(str(opt.from))
		if from == null:
			printerr("%s: no such scene" % opt.from)
			return 2
		b.item = b.adopt(from)
		b.history = ForgeLog.new()
		b.history.record(ForgeLog.BASE, {}, ForgeLog.state(b.item), "Start from", [str(opt.from).get_file()])
		b.history.seal()
		var ops := b.ops_for(b.item, b.history)
		if ops == null or not ForgeLog.apply_recipe(b.item, text, ops):
			printerr("%s: not a recipe" % kind)
			return 2
		b.refused.assign(ops.refused)
	elif not b.rebuild(text):
		printerr("%s: not a recipe" % opt.get("recipe", "--say"))
		return 2
	if not b.refused.is_empty():
		for r: Dictionary in b.refused:
			printerr("%s: %s%s" % [r.line, r.why, " (%s)" % ", ".join(r.near) if not r.near.is_empty() else ""])
		return 1
	if kind == "skill":  # where it is learned: the builder's Learned by, through skill.py wire
		var sb := b as SkillBuilder
		if opt.has("role"):
			sb.teach = true
			sb.role = load("res://Roles/%s.tres" % opt.role)
		if opt.has("tree") and opt.has("after"):
			sb.tree = load("res://Trees/%s.tres" % opt.tree) if ResourceLoader.exists("res://Trees/%s.tres" % opt.tree) else load("res://Roles/%s.tres" % opt.tree)
			sb.after = load("res://Skills/%s.tres" % opt.after)
	if kind == "starter":  # a new game, as Soulforge's Begin starts one (Game and the save; no scene is entered)
		Starter.begin(b.item, b.item.level)
		print("started %s, %s, level %d" % [b.item.nick, b.item.role.name, b.item.level])
		b.free()
		return 0
	var path := b.add_now()
	if path == "":
		printerr("not added: %s" % [", ".join(b.problems()) if not b.problems().is_empty() else "name taken or not writable"])
		return 1
	print("added %s%s" % [path, " (the tool's check found %d)" % b._tool_bad if b._tool_bad > 0 else ""])
	b.free()
	return 0


# Bioforge's lines (a recipe's or --say's) on a fresh BioDoc, then its edits written as Save writes them. Exit 0 when something was written.
func _bio(opt: Dictionary) -> int:
	var doc := BioDoc.new()
	var ops := BioOps.new(doc, ForgeLog.new())
	if opt.has("words"):
		return _words_of(ops, str(opt.words) if opt.words is String else "")
	var says: Array = opt.get("say", [])
	if says.is_empty() and (not opt.has("recipe") or not FileAccess.file_exists(str(opt.recipe))):
		printerr("god build bioforge --recipe <file> | --say \"<verb> <words>\": no such recipe")
		return 2
	var text := FileAccess.get_file_as_string(str(opt.recipe)) if opt.has("recipe") else JSON.stringify({kind = "bioforge", say = says})
	if not ForgeLog.apply_recipe(doc, text, ops):
		printerr("%s: not a recipe" % opt.get("recipe", "--say"))
		return 2
	if not ops.refused.is_empty():
		for r: Dictionary in ops.refused:
			printerr("%s: %s%s" % [r.line, r.why, " (%s)" % ", ".join(r.near) if not r.near.is_empty() else ""])
		return 1
	var root := str(opt.to).trim_suffix("/") + "/" if opt.has("to") else "res://"
	var wrote := PackedStringArray()
	var edit := doc.edits()
	if not edit.is_empty():
		var path := root + Bioforge.OVERLAY.trim_prefix("res://")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		Bioforge.save_rig_edit(edit, path)
		wrote.append(path)
	if doc.painted():
		wrote.append(BioDoc.write_piece(doc.paint, doc.slot, doc.piece, root + Bioforge.PIECES.trim_prefix("res://")))
	for path in Bioforge.write_outs(doc, root, opt.has("to")):  # the file actions said (save anim, export anim/sheet), as the buttons write them
		if not path in wrote:
			wrote.append(path)
	if wrote.is_empty():
		if doc.edited.values().any(func(h: Dictionary) -> bool: return bool(h.get("shared", false))):
			print("bioforge: the overlay already holds these frames (nothing to write)")  # a move's recipe replayed again: idempotent (docs/folk/moves.md)
			return 0
		printerr("bioforge: the lines changed no frame, painted nothing and wrote no file")
		return 1
	print("added %s%s" % [", ".join(wrote), " (then python3 Util/folk.py bake)" if not edit.is_empty() else ""])
	return 0


# The verbs a builder's Ops has (one a line: the verb, its words, what it does), or what each word of `verb` may be now, on a blank.
func _words(b: Builder, verb: String) -> int:
	return _list(b.ops_for(b.blank(), null), verb)


func _list(o: Ops, verb: String) -> int:
	if o == null:
		printerr("no verbs for this kind yet")
		return 2
	return _words_of(o, verb)


func _words_of(o: Ops, verb: String) -> int:
	var table := o.verbs()
	if verb == "":
		for v: StringName in table:
			print("%s %s: %s" % [v, " ".join(PackedStringArray(table[v].args)), table[v].get("doc", "")])
		return 0
	if not table.has(StringName(verb)):
		printerr("%s: unknown (%s)" % [verb, ", ".join(Ops.nearest(verb, PackedStringArray(table.keys())))])
		return 1
	var args: Array = table[StringName(verb)].args
	for i in args.size():
		print("%s: %s" % [args[i], " ".join(o.words_for(StringName(verb), i))])
	return 0


# kind `icon`: the Icon tab's canvas on the owner's icon (the draft is not resumed), the words said, then Save (IconBuilder.save: the game's icon path, or --to's).
func _icon(args: PackedStringArray) -> int:
	var opt := _options(args)
	if opt.has("words"):
		return _list(IconOps.new(PixelCanvas.new()), str(opt.words) if opt.words is String else "")
	var says: Array = opt.get("say", [])
	var text := JSON.stringify({kind = "icon", say = says})
	var of := str(opt.get("for", ""))
	if opt.has("recipe"):
		if not FileAccess.file_exists(str(opt.recipe)):
			printerr("god build icon --recipe <file>: no such recipe")
			return 2
		text = FileAccess.get_file_as_string(str(opt.recipe))
		var d: Variant = JSON.parse_string(text)
		if d is Dictionary:
			of = of if of != "" else str(d.get("for", ""))
			if not says.is_empty():
				d["say"] = d.get("say", []) + says
				text = JSON.stringify(d)
	elif says.is_empty():
		printerr("god build icon --for kind:id --say \"pen e0705a 1,1\" | --recipe <file>: nothing to say")
		return 2
	if not of.contains(":"):
		printerr("god build icon --for kind:id (skill:hex): whose icon")
		return 2
	if opt.has("to"):
		IconBuilder.res_root = str(opt.to).trim_suffix("/") + "/"
	var b := IconBuilder.new()
	b.open(StringName(of.get_slice(":", 0)), of.substr(of.find(":") + 1), [], "", true)
	var ops := b.ops()
	if not ForgeLog.apply_recipe(b.canvas, text, ops):
		printerr("icon: not a recipe")
		return 2
	if not ops.refused.is_empty():
		for r: Dictionary in ops.refused:
			printerr("%s: %s%s" % [r.line, r.why, " (%s)" % ", ".join(r.near) if not r.near.is_empty() else ""])
		return 1
	var path := b.save()
	if path == "":
		printerr("not added: no icon path for %s" % of)
		return 1
	print("added %s" % path)
	b.free()
	return 0


# `--name value` pairs, and bare `--flag`s as true; `--say` may repeat (a list).
func _options(args: PackedStringArray) -> Dictionary:
	var out := {}
	var i := 1
	while i < args.size():
		var key := args[i].trim_prefix("--")
		if key == "say" and i + 1 < args.size():
			if not out.has("say"):
				out["say"] = []
			out["say"].append(args[i + 1])
			i += 2
		elif i + 1 < args.size() and not args[i + 1].begins_with("--"):
			out[key] = args[i + 1]
			i += 2
		else:
			out[key] = true
			i += 1
	return out
