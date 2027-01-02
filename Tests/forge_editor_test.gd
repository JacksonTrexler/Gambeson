extends Test

# The forges in the Godot editor (addons/forges, Scripts/Forge/ForgeEditor.gd; docs/plans/w97-editor.md): the Crucible screen plays a forge and has the editor scan
# what it wrote; Add to game writes the game's own folder, wires the skill through skill.py (text edits only), checks with the tool and shows its count; an
# agent's work carries ??; an AI-made skill keeps its mark until its name is edited; Try it hands the editor's played scene a setup; a recipe rebuilds a skill
# headless. One test a seam; the editor itself is a stand-in (ForgeEditor.interface), the plugin loading is a smoke run.

const FORGE := "res://Scenes/Forges/skillforge.tscn"
var SCRATCH := "user://forge_editor_test_%d/" % OS.get_process_id()  # (a folder per run: concurrent suites share user://)

var _debug := Expanded.debug


# What the editor offers a plugin: it plays a scene, says whether one plays, and scans its file system.
class FakeEditor:
	extends RefCounted
	var played: Array[String] = []
	var playing := false
	var scans := 0

	func play_custom_scene(path: String) -> void:
		played.append(path)

	func is_playing_scene() -> bool:
		return playing

	func get_resource_filesystem() -> FakeEditor:
		return self

	func scan() -> void:
		scans += 1


func _forge() -> ForgeShell:
	var s: ForgeShell = load(FORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	b.get_parent().add_child(s)  # (the test's scene frees it: nothing left on the root, Tests/leaks.txt)
	await tree.process_frame
	return s


func _clean() -> void:
	ForgeEditor.interface = null
	ForgeEditor.runner = Callable()
	ForgeEditor.root = "res://"
	IconBuilder.res_root = "res://"
	Expanded.debug = _debug
	_rm(SCRATCH.trim_suffix("/"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ForgeEditor.try_path()))


func _rm(path: String) -> void:
	for d in DirAccess.get_directories_at(path):
		_rm(path + "/" + d)
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + "/" + f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# A skill with a name, a damage type and an intensity: nothing bad.
func _skill(forge: ForgeShell, name: String) -> SkillBuilder:
	var sb: SkillBuilder = forge.current
	sb.name_box.text_changed.emit(name)
	sb.compose.toggle_damage(&"fire")
	sb.compose.set_intensity(&"strong")
	sb.item.no_density = "probe"  # (nothing here trades on Density)
	sb._changed(&"no_density")
	return sb


func test_the_crucible_screen_plays_a_forge_and_scans_when_it_stops() -> void:
	var ed := FakeEditor.new()
	var screen: Control = load("res://addons/forges/screen.gd").new()
	screen.interface = ed
	tree.root.add_child(screen)
	await tree.process_frame
	ok(screen.buttons.has(&"crucible") and screen.buttons.has(&"skillforge") and screen.buttons.has(&"allforge"), "a button for the hub and each forge whose scene exists (%s)" % [screen.buttons.keys()])
	screen.buttons[&"skillforge"].pressed.emit()
	ok(ed.played == ["res://Scenes/Forges/skillforge.tscn"], "pressing one has the editor play its scene (%s)" % [ed.played])
	ed.playing = true
	screen.watch()
	ok(ed.scans == 0, "nothing is scanned while it plays")
	ed.playing = false
	screen.watch()
	screen.watch()
	ok(ed.scans == 1, "the editor scans once when it stops (%d)" % ed.scans)
	screen.free()


func test_add_to_game_writes_wires_checks_and_signs() -> void:
	Expanded.debug = true
	var ed := FakeEditor.new()
	ForgeEditor.interface = ed
	ForgeEditor.root = SCRATCH
	IconBuilder.res_root = SCRATCH
	var calls := []
	ForgeEditor.runner = func(tool: String, args: Array) -> Dictionary:
		calls.append([tool, args])
		return {code = 1 if args[0] == "check" else 0, out = "skill.py check: 2 problems"}
	var forge := await _forge()
	var sb := _skill(forge, "Editor Probe")
	sb.teach = true
	ok(sb.problems().is_empty(), "a named skill with a damage type and an intensity has nothing bad (%s)" % [sb.problems()])
	var path := sb.add_now()
	ok(path == SCRATCH + "Skills/editor_probe.tres" and FileAccess.file_exists(path) and FileAccess.file_exists(path.get_basename() + ".recipe.json"), "Add to game writes the skill under the editor's root, its recipe beside it (%s)" % path)
	ok(FileAccess.file_exists(SCRATCH + "Icons/Skills/editor_probe.png") and Catalogue.of("SkillRoot").size() > 40, "...with a placeholder icon, and Learned by can pick a tree (%d)" % Catalogue.of("SkillRoot").size())
	ok(not (load(path) as Skill).ai and (load(path) as Skill).name == "Editor Probe", "a person's name is as typed, no mark")
	ok(calls[0] == ["skill", ["wire", "editor_probe", "--role", "adventurer"]], "its class learns it through skill.py wire, not a resource saver (%s)" % [calls])
	ok(sb._tool_bad == 2 and calls.any(func(c: Array) -> bool: return c[1] == ["check"]), "the tool that covers it checks after (%s)" % [calls.map(func(c: Array) -> Array: return c[1])])
	sb._add()
	ok(sb.project_button.text == "Add to game (2)", "its count is on the Add to game badge (%s)" % sb.project_button.text)
	sb._changed(&"name")
	ok(sb._tool_bad == 0, "...until the next edit")
	ok(ForgeEditor.scan("res://Skills/x.tres") and ed.scans == 1 and not ForgeEditor.scan("user://x.tres"), "a res:// write has the editor scan; a draft's does not")
	# an agent driving the forge signs what it makes
	var agent := _skill(await _forge(), "Agent Probe")
	agent.author = ForgeEditor.AGENT
	var made := load(agent.add_now()) as Skill
	ok(made.ai and made.title() == "Agent Probe ??", "an agent's skill is ai, ?? on its shown name (%s)" % made.title())
	var thing := Item.new()
	thing.name = "Agent Thing"
	ForgeEditor.credit(thing, ForgeEditor.AGENT)
	ForgeEditor.credit(thing, ForgeEditor.AGENT)
	ok(thing.name == "Agent Thing ??", "a thing with no ai flag carries ?? in its name, once (%s)" % thing.name)
	_clean()


# An item's "Drops from": Add to game has item.py loot put it in the table (text edits); the tool itself adds one line to the table, once.
func test_an_item_drops_through_item_py_loot() -> void:
	Expanded.debug = true
	ForgeEditor.root = SCRATCH
	IconBuilder.res_root = SCRATCH
	var calls := []
	ForgeEditor.runner = func(tool: String, args: Array) -> Dictionary:
		calls.append([tool, args])
		return {code = 0, out = ""}
	var shell: ForgeShell = load("res://Scenes/Forges/allforge.tscn").instantiate()
	shell.back_scene = ""
	shell.play_scene = ""
	b.get_parent().add_child(shell)
	await tree.process_frame
	var ib: ItemBuilder = shell.current
	ib.name_box.text_changed.emit("Drop Probe")
	ib.drops = load("res://Loot/alabaster.tres")
	var path := ib.add_now()
	ok(path != "" and calls.any(func(c: Array) -> bool: return c == ["item", ["loot", "drop_probe", "--table", "alabaster:1.0"]]), "Add to game files it through item.py loot, not a resource saver (%s)" % [calls])
	ForgeEditor.runner = Callable()
	var r := ForgeEditor.run("item", ["loot", "atlas", "--table", "alabaster:2", "--dry-run"])
	var text: String = r.out
	var was := FileAccess.get_file_as_string("res://Loot/alabaster.tres").split("\n")
	var now := text.substr(text.find("---\n", text.find("would write")) + 4).split("\n")
	var fresh := Array(now).filter(func(l: String) -> bool: return l != "" and not was.has(l))
	ok(r.code == 0 and text.contains("would write Loot/alabaster.tres") and fresh.size() == 3, "item.py loot adds an ext_resource, its item and its weight, nothing else (%s)" % [fresh])
	_clean()


func test_an_ai_made_skill_keeps_its_mark_until_its_name_is_edited() -> void:
	var forge := await _forge()
	var sb: SkillBuilder = forge.current
	for i in sb.start.item_count:
		if sb.start.get_item_text(i) == "Arcana":
			sb._start_from(i)
	ok(sb.item.ai and sb.item.title().ends_with("??"), "a copy of an AI's skill keeps ai (%s)" % sb.item.title())
	sb.name_box.text_changed.emit(sb.item.name)
	ok(sb.item.ai, "...an edit that leaves the name alone keeps it")
	sb.name_box.text_changed.emit("Arcana Mine")
	ok(not sb.item.ai and sb.item.title() == "Arcana Mine", "...editing the name is the review (%s)" % sb.item.title())
	_clean()


# skill.py wire: only the lines a skill adds are changed (read from its --dry-run, against the file as it is).
func test_wire_changes_only_the_lines_it_adds() -> void:
	for args in [["kick", "--role", "fighter"], ["wary", "--tree", "general_martial", "--after", "brutal_strike"]]:
		var r := ForgeEditor.run("skill", ["wire"] + args + ["--dry-run"])
		var target := "Roles/fighter.tres" if args[1] == "--role" else "Trees/general_martial.tres"
		var was: Array = Array(FileAccess.get_file_as_string("res://" + target).split("\n"))
		var text: String = r.out
		var now: Array = Array(text.substr(text.find("---\n", text.find("would write")) + 4).split("\n"))
		now = now.filter(func(l: String) -> bool: return l != "")
		was = was.filter(func(l: String) -> bool: return l != "")
		var left := {}  # the file's lines no longer in it, and the new file's lines that were not there
		for l in was:
			left[l] = int(left.get(l, 0)) + 1
		var added := 0
		for l in now:
			if int(left.get(l, 0)) > 0:
				left[l] -= 1
			else:
				added += 1
		var gone: int = left.values().reduce(func(s: int, n: int) -> int: return s + n, 0)
		ok(r.code == 0 and text.contains("would write " + target) and gone == 1 and added == (2 if args[1] == "--role" else 5), "%s: the rest of the file is as it was (%d lines gone, %d new)" % [args, gone, added])
	var again := ForgeEditor.run("skill", ["wire", "strike", "--role", "fighter"])
	ok(again.code == 0 and again.out.contains("already has"), "a skill already there is left alone")


func test_try_it_in_the_editor_hands_the_played_scene_its_setup() -> void:
	Arena.chosen = null  # (a static an earlier test's Play.go leaves set: the order dependence of a subset run)
	var ed := FakeEditor.new()
	var forge := await _forge()
	var sb: SkillBuilder = forge.current
	sb.play_scene = "res://Scenes/arena.tscn"
	ok(not ForgeEditor.has_try(), "no setup waits to begin with")
	ForgeEditor.interface = ed
	sb.name_box.text_changed.emit("Try Probe")
	sb.try_it()
	ok(ed.played == [Play.SCENE] and ForgeEditor.has_try() and Arena.chosen == null, "Try it has the editor play the arena and leaves the setup in user://forge/try.tres (%s)" % [ed.played])
	ok(ForgeEditor.try_map() == "res://Scenes/arena.tscn", "...with the map it is played on")
	var setup := ForgeEditor.take_try()
	ok(setup != null and setup.sides.size() == 2 and setup.sides[0].player and not ForgeEditor.has_try(), "the arena takes it, and it is used up")
	_clean()


# The recipe a forge saves beside a skill, replayed by `god build skill --recipe` (Util/recipe.gd), is that skill.
func test_a_recipe_rebuilds_the_skill_headless() -> void:
	Expanded.debug = true
	var forge := await _forge()
	var sb := _skill(forge, "Recipe Probe")
	var recipe := SCRATCH + "recipe_probe.recipe.json"
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Drafts.write_text(recipe, sb.history.recipe_text("skill"))
	var out := []
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://Util/recipe.gd", "--", "skill", "--recipe", ProjectSettings.globalize_path(recipe), "--to", ProjectSettings.globalize_path(SCRATCH)]
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	var built := ResourceLoader.load(SCRATCH + "Skills/recipe_probe.tres", "", ResourceLoader.CACHE_MODE_IGNORE) as Skill
	ok(code == 0 and built != null and ForgeLog.same_state(built, sb.item), "the skill it adds equals the original (exit %d, %s)" % [code, "".join(out).left(300)])
	_clean()


# The same for a unit made in Soulforge: `god build unit --recipe` adds Scenes/<id>.tscn as an instance of unit.tscn (R68) that equals the original; --agent
# marks its shown name (the nick) ??, not the node's.
func test_a_recipe_rebuilds_the_unit_headless() -> void:
	Expanded.debug = true
	var s: ForgeShell = load("res://Scenes/Forges/soulforge.tscn").instantiate()
	s.back_scene = ""
	s.play_scene = ""
	b.get_parent().add_child(s)
	await tree.process_frame
	var ub: UnitBuilder = s.current
	ub.name_box.text_changed.emit("Recipe Hob")
	ub.form.fields[&"role"].write(load("res://Roles/fighter.tres"))
	ub.form.fields[&"strength"].write(14)
	s.select(1)
	await tree.process_frame
	var persona: UnitBuilder = s.current
	persona._give()
	persona.form.fields[&"behaviour"].write(&"brave")
	persona.form.fields[&"appearance"].write("Warden")
	s.select(2)
	await tree.process_frame
	(s.current as UnitBuilder).form.fields[&"look"].write(load("res://Units/Bellows.png"))
	var recipe := SCRATCH + "recipe_hob.recipe.json"
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Drafts.write_text(recipe, ub.history.recipe_text("unit"))
	var res := ProjectSettings.globalize_path("res://")
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", res, "-s", "res://Util/recipe.gd", "--", "unit", "--recipe", ProjectSettings.globalize_path(recipe), "--to", ProjectSettings.globalize_path(SCRATCH)], out, true)
	var path := SCRATCH + "Scenes/recipe_hob.tscn"
	var built: Unit = (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate() if FileAccess.file_exists(path) else null
	ok(code == 0 and built != null and built.nick == "Recipe Hob" and built.strength == 14 and built.bio.behaviour == &"brave", "the unit it adds has what was picked (exit %d, %s)" % [code, "".join(out).left(300)])
	if built:
		ub.item.remove_meta(&"gid")
		built.remove_meta(&"gid")
		ok(ForgeLog.same_state(built, ub.item), "...and equals the original")
		var st := (load(path) as PackedScene).get_state()
		ok(st.get_node_instance(0) != null and st.get_node_instance(0).resource_path == "res://Scenes/unit.tscn", "...written as an instance of unit.tscn (R68)")
		ok(ContentCheck.problems("unit", load(path), path).filter(func(p: ContentCheck.Problem) -> bool: return p.level == "bad").is_empty(), "...and passes ContentCheck")
		built.free()
	# --agent: the shown name is marked, as a person's own is not
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	code = OS.execute(OS.get_executable_path(), ["--headless", "--path", res, "-s", "res://Util/recipe.gd", "--", "unit", "--recipe", ProjectSettings.globalize_path(recipe), "--agent", "--to", ProjectSettings.globalize_path(SCRATCH)], out, true)
	var agent: Unit = (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene).instantiate() if FileAccess.file_exists(path) else null
	ok(code == 0 and agent != null and agent.nick == "Recipe Hob ??" and agent.name == &"Unit", "--agent marks the nick ??, not the node")
	if agent:
		agent.free()
	_clean()


# Every example recipe in docs/recipes/ (one a kind, saved from a real forge build) still adds its thing: the examples the Help points at stay true.
func test_every_example_recipe_adds_its_thing() -> void:
	var res := ProjectSettings.globalize_path("res://")
	var to := ProjectSettings.globalize_path(SCRATCH)
	var kinds := ["skill", "effect", "item", "terrain", "unit", "setpiece", "journey", "scenario", "map", "icon", "bioforge"]
	for kind: String in kinds:
		var out := []
		var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", res, "-s", "res://Util/recipe.gd", "--", kind, "--recipe", res + "docs/recipes/%s-example.json" % kind, "--to", to], out, true)
		var said := "".join(out)
		ok(code == 0 and said.contains("added "), "%s-example.json adds a %s (exit %d: %s)" % [kind, kind, code, said.left(200)])
	_clean()


# The words recipes (a `say` list): one row a kind that has an Ops verb layer. Replaying the recipe is typing its lines (same document, same recipe
# text), and a line that names nothing refuses the whole batch: `god build` exits 1 and adds nothing. (Icon's row is below: its target is the pixel canvas, not a Builder's item.)
func test_words_recipes_replay_as_typed_and_refuse_whole() -> void:
	var res := ProjectSettings.globalize_path("res://")
	var to := ProjectSettings.globalize_path(SCRATCH)
	var rows := [
		{kind = "scenario", cls = ScenarioTab, lines = ["name Words Row", "map duel", "goal Hold the shrine"], bad = "map nowhere_at_all", dir = "Scenarios"},
		{kind = "map", cls = ScenarioBuilder, lines = ["name Words Row", "paint stone 3,4-8,4"], bad = "paint nothing_such 3,4", dir = "Arenas"},
	]
	for row: Dictionary in rows:
		var kind: String = row.kind
		var rb: Builder = row.cls.new()
		var typed: Builder = row.cls.new()
		var th := ForgeLog.new()
		var made := typed.blank()
		var tops := typed.ops_for(made, th)
		var all_said := true
		for l: String in row.lines:
			all_said = tops.say(l).ok and all_said
		ok(all_said and rb.rebuild(JSON.stringify({kind = kind, say = row.lines})) and rb.refused.is_empty(), "%s: the lines are all taken" % kind)
		ok(ForgeLog.same_state(rb.item, made) and rb.history.recipe_text(kind) == th.recipe_text(kind), "%s: replaying the recipe is typing its lines" % kind)
		var bad: Builder = row.cls.new()
		ok(bad.rebuild(JSON.stringify({kind = kind, say = row.lines + [row.bad]})) and not bad.refused.is_empty(), "%s: a bad word is refused (%s)" % [kind, bad.refused])
		var recipe := SCRATCH + "words_%s.recipe.json" % kind
		Drafts.write_text(recipe, JSON.stringify({kind = kind, say = row.lines + [row.bad]}))
		var out := []
		var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", res, "-s", "res://Util/recipe.gd", "--", kind, "--recipe", ProjectSettings.globalize_path(recipe), "--to", to], out, true)
		ok(code == 1 and not FileAccess.file_exists(SCRATCH + "%s/words_row.tres" % row.dir), "%s: nothing is added when one line is refused (exit %d)" % [kind, code])
		for b: Builder in [rb, typed, bad]:
			b.free()
		if made is Node:
			made.free()
	_icon_words_row(res, to)
	_clean()


# The icon row: IconOps on a PixelCanvas. The recipe's lines replayed (`god build icon`'s own path, ForgeLog.apply_recipe) are the lines typed; a bad word
# refuses the whole batch from the CLI and saves no icon.
func _icon_words_row(res: String, to: String) -> void:
	var lines := ["pen e0705a 1,1 5,1 5,5", "fill mirror 74b4e8 12,12", "line white 0,15 15,0", "pen clear 3,1"]
	var typed := PixelCanvas.new()
	var replayed := PixelCanvas.new()
	var tops := IconOps.new(typed, typed.history)
	var all_said := true
	for l: String in lines:
		all_said = tops.say(l).ok and all_said
	var rops := IconOps.new(replayed, replayed.history)
	ok(all_said and ForgeLog.apply_recipe(replayed, JSON.stringify({kind = "icon", say = lines}), rops) and rops.refused.is_empty(), "icon: the lines are all taken")
	ok(typed.pixels == replayed.pixels and typed.history.recipe_text("icon") == replayed.history.recipe_text("icon") and typed.history.events.size() == lines.size(), "icon: replaying the recipe is typing its lines (a line, an event)")
	var bad := IconOps.new(typed, typed.history)
	var before := typed.pixels
	ok(not bad.say("pen nosuchcolour 1,1").ok and not bad.say("pen white 99,99").ok and typed.pixels == before, "icon: a bad colour or a cell off the canvas is refused and changes nothing (%s)" % [bad.refused])
	var recipe := SCRATCH + "words_icon.recipe.json"
	Drafts.write_text(recipe, JSON.stringify({"kind": "icon", "for": "skill:hex", "say": lines + ["pen nosuchcolour 1,1"]}))
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", res, "-s", "res://Util/recipe.gd", "--", "icon", "--recipe", ProjectSettings.globalize_path(recipe), "--to", to], out, true)
	ok(code == 1 and not FileAccess.file_exists(SCRATCH + "Icons/Skills/hex.png"), "icon: nothing is saved when one line is refused (exit %d)" % code)
	typed.free()
	replayed.free()


# The plugin loads in an editor with no script error (the project enables it).
func test_the_plugin_loads_in_the_editor() -> void:
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--editor", "--headless", "--path", ProjectSettings.globalize_path("res://"), "--quit-after", "200"], out, true)
	var log := "".join(out)
	var bad := Array(log.split("\n")).filter(func(l: String) -> bool: return l.contains("SCRIPT ERROR") or l.contains("Parse Error") or l.contains("Failed to load script"))
	ok(code == 0 and bad.is_empty(), "the editor starts with the Crucible plugin enabled and no script error (exit %d: %s)" % [code, bad])
	ok("res://addons/forges/plugin.cfg" in str(ProjectSettings.get_setting("editor_plugins/enabled")), "the project enables it")
