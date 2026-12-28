extends Test

# What the authoring tools (Util/*.py, .claude/skills/) promise: every skill has an icon, a tile with
# its own art paints anywhere, and each tool's check passes.

func test_icons() -> void:
	var missing: Array[String] = []
	for f in DirAccess.get_files_at("res://Skills"):
		# Source file plus its .import, not load(): a worktree's .godot import cache can be stale (new art not imported yet)
		var id := f.get_basename()
		if f.ends_with(".tres") and not (FileAccess.file_exists("res://Icons/Skills/%s.png" % id) and FileAccess.file_exists("res://Icons/Skills/%s.png.import" % id)):
			missing.append(f)
	ok(missing.is_empty(), "every skill has an icon (python3 Util/icon.py skills): %s" % ", ".join(missing))
	ok(Skill.new().icon() == null, "a skill with no file has none: its mark is drawn instead")


func test_paint_look() -> void:
	var t := Terrain.new()
	t.name = "Probe"
	t.look = load("res://Icons/Skills/kick.png")
	var before := b.map.tile_set.get_source_count()
	b.paint(Vector2i(2, 2), t)
	ok(b.terrain(Vector2i(2, 2)) == t and b.map.tile_set.get_source_count() == before + 1, "a terrain with its own art paints as a source of its own")
	b.paint(Vector2i(3, 2), t)
	ok(b.map.tile_set.get_source_count() == before + 1 and b.terrain(Vector2i(3, 2)) == t, "and again from that source")


func test_checks() -> void:
	for tool in ["tile", "role", "unit", "mechanic", "item", "sprites", "parts", "body", "sfx"]:
		tool_check(tool)


# Every standalone sim (Tests/sims/*.gd) loads cold, in a process of its own (Tests/sims/load_only.gd), with no script error: a
# preload of a Resource whose script is still compiling (Effect, Skill, a .tscn of Unit) makes a load cycle that only shows
# when something other than the museum loads the scripts first. Loading, not running: a second or two, not the sims' minutes.
func test_sims_load() -> void:
	var paths: Array[String] = []
	for f in DirAccess.get_files_at("res://Tests/sims"):
		if f.ends_with(".gd") and f != "load_only.gd":
			paths.append("res://Tests/sims/" + f)
	paths.sort()
	var args: Array = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://Tests/sims/load_only.gd", "--"]
	args.append_array(paths)
	var out := []
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	var text := "".join(out)
	var bad: Array[String] = []
	for line in text.split("\n"):
		if line.begins_with("SCRIPT ERROR") or line.begins_with("LOAD FAIL") or "Parse Error" in line or "Failed loading resource" in line:
			bad.append(line.strip_edges())
	ok(code == 0 and bad.is_empty() and text.count("LOAD ok") == paths.size(), "every standalone sim loads cold: %s" % "; ".join(bad.slice(0, 3)))


# item.py new writes an Item Godot loads as asked: ?? on a made-up name, the quality and scope tags, a lent
# skill, a loot table entry; it refuses enchanted with honed. A dry run, saved under user:// and loaded.
func test_item_tool() -> void:
	var py := ProjectSettings.globalize_path("res://Util/item.py")
	var out := []
	var code := OS.execute("python3", [py, "new", "zz_probe", "--slot", "trinket", "--rarity", "rare", "--enchanted", "--skill", "kick",
			"--emblem", "rho_up", "--scope", "sigil", "--loot", "alabaster:2", "--dry-run"], out, true)
	if code == -1 or code == 127:
		print("tooling_test: no python3, skipped")
		return
	var text := "".join(out)
	ok(code == 0, "item.py new runs: %s" % text)
	var body := text.get_slice("--- would write Items/zz_probe.tres ---\n", 1).get_slice("\n--- would write", 0)
	var probe := "user://zz_probe_%d.tres" % OS.get_process_id()  # this process's own file: two suites at once share user://
	var f := FileAccess.open(probe, FileAccess.WRITE)
	f.store_string(body)
	f.close()
	var it := ResourceLoader.load(probe, "", ResourceLoader.CACHE_MODE_IGNORE) as Item
	DirAccess.remove_absolute(ProjectSettings.globalize_path(probe))
	ok(it != null and it.name == "Zz Probe ??" and it.slot == "trinket" and it.rarity == "rare", "an Item, its made-up name marked ??")
	ok(it != null and it.enchanted() and &"sigil" in it.tags and it.emblem == &"rho_up" and it.ranked() == 2, "enchanted (rank +1), an emblem with its scope as a tag")
	ok(it != null and it.skills.size() == 1 and it.skills[0].resource_path == "res://Skills/kick.tres", "it lends the skill")
	ok('res://Items/zz_probe.tres' in text and "1.0, 2.0])" in text, "the loot table gains it at its weight")
	out.clear()
	code = OS.execute("python3", [py, "new", "zz_probe", "--slot", "trinket", "--tags", "enchanted,honed", "--dry-run"], out, true)
	ok(code != 0 and "exclude" in "".join(out), "enchanted and honed together are refused")


# skill.py tag edits a skill's tags line: +t adds, -t takes off (a dry run prints the file), a tag it lacks is refused.
func test_skill_tag_tool() -> void:
	var py := ProjectSettings.globalize_path("res://Util/skill.py")
	var out := []
	var code := OS.execute("python3", [py, "tag", "pet", "+zz_probe", "-nature", "--dry-run"], out, true)
	if code == -1 or code == 127:
		print("tooling_test: no python3, skipped")
		return
	var text := "".join(out)
	ok(code == 0 and '&"zz_probe"' in text and '&"bond"' in text, "tag +t adds a tag and keeps the rest: %s" % text)
	ok('&"nature"' not in text.get_slice("\n[resource]", 1).get_slice("tags = ", 1).get_slice("\n", 0), "tag -t takes one off")
	out.clear()
	code = OS.execute("python3", [py, "tag", "pet", "-zz_probe", "--dry-run"], out, true)
	ok(code != 0 and "has no tag" in "".join(out), "taking off a tag it lacks is refused")


# unit.py new --pack writes the carried items (Unit.pack) as a typed Item array; an item that isn't a file is refused.
func test_unit_pack_tool() -> void:
	var py := ProjectSettings.globalize_path("res://Util/unit.py")
	var base := ["new", "zz_probe", "--human", "--role", "fighter", "--faction", "unaligned", "--behaviour", "pragmatic", "--appearance", "Soldier", "--color", "#aabbcc", "--dry-run"]
	var out := []
	var code := OS.execute("python3", [py] + base + ["--pack", "life_by_the_gavel", "--pack", "brigandine"], out, true)
	if code == -1 or code == 127:
		print("tooling_test: no python3, skipped")
		return
	var text := "".join(out)
	ok(code == 0 and "pack = Array[ExtResource(" in text and text.count("res://Items/") == 2, "--pack lists each item in a typed array: %s" % text)
	out.clear()
	code = OS.execute("python3", [py] + base + ["--pack", "no_such_item"], out, true)
	ok(code != 0 and "no Items/no_such_item.tres" in "".join(out), "an item that isn't a file is refused")


# unit.py new --say forwards to god build unit (one entry for the verb layer): its flags with a verb become lines before the words; same unit file either way.
func test_unit_say_forwards() -> void:
	var py := ProjectSettings.globalize_path("res://Util/unit.py")
	var god := ProjectSettings.globalize_path("res://Util/god")
	var a := OS.get_temp_dir().path_join("zz_say_a")
	var b := OS.get_temp_dir().path_join("zz_say_b")
	var out := []
	if OS.execute("python3", [py, "new", "zz_say", "--human", "--role", "fighter", "--level", "3", "--say", "species dwarf", "--to", a], out, true) != 0:
		ok(false, "unit.py new --say failed: %s" % "".join(out))
		return
	OS.execute("bash", [god, "build", "unit", "--say", "name Zz Say", "--say", "class fighter", "--say", "level 3", "--say", "species dwarf", "--to", b], out, true)
	var ids := RegEx.create_from_string("(_[0-9a-z]{5}\"|unique_id=\\d+|gid = \"[0-9a-f]+\")")  # random ids aside
	var ta := ids.sub(FileAccess.get_file_as_string(a.path_join("Scenes/zz_say.tscn")), "#", true)
	ok(ta.length() > 100 and ta == ids.sub(FileAccess.get_file_as_string(b.path_join("Scenes/zz_say.tscn")), "#", true), "unit.py --say and god build unit --say write the same unit")
	out.clear()
	var code := OS.execute("python3", [py, "new", "zz_say2", "--say", "species dwarf", "--weapon", "x"], out, true)
	ok(code != 0 and "no verb for: --weapon" in "".join(out), "a flag with no verb is refused beside --say")
	for d in [a, b]:
		OS.execute("rm", ["-rf", d])
