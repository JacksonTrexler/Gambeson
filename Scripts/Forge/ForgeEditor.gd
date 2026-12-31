class_name ForgeEditor
extends RefCounted

# The forges as dev tools (the user: "these double as dev tools to create content, they should function in editor as well as in-game";
# docs/plans/forges.md 4.2, docs/plans/w97-editor.md). One seam for what differs when the game's own files are written: from the Godot editor
# (addons/forges: the Crucible main screen plays the forge scenes) or a source run (`Util/god`): where Add to game writes (`root`), the editor's
# file system scanned after it, the Util tools that wire (skill.py wire) and check (`<tool> check`), the setup Try it hands the editor
# (user://forge/try.tres, read by Arena), and who made the thing (a person's name stays as typed; an agent's gets ?? after it).
# Nothing here reads an autoload or EditorInterface at parse: the editor's is found by name at run time, so an exported game parses it too.

const TOOLS := {"skill": "skill", "effect": "mechanic", "item": "item", "terrain": "tile", "unit": "unit"}  # a builder's kind -> the Util tool whose `check` covers it
const AGENT := "agent"  # the author an agent driving a forge passes: ai = true, ?? on the shown name
const REVIEW := " ??"

static var root := "res://"  # where Add to game writes the game's own files (a test points it at a folder of its own)
static var interface: Object  # the editor's stand-in (a test): get_resource_filesystem().scan(), play_custom_scene(path)
static var runner: Callable  # (a test) replaces running a Util tool: (tool, args) -> {code, out}


# The editor's EditorInterface, if this process is the editor itself (a game it plays, or a headless run, has none).
static func editor() -> Object:
	if interface:
		return interface
	return Engine.get_singleton("EditorInterface") if Engine.is_editor_hint() and Engine.has_singleton("EditorInterface") else null


# Has the editor look for the files a save wrote (Add to game, in the editor's own process): whether it did.
static func scan(path: String) -> bool:
	var e := editor()
	if e == null or not path.begins_with("res://"):
		return false
	e.get_resource_filesystem().scan()
	return true


# --- Who made it

# Marks what an agent made: ai = true on a thing that has it (a Skill shows ?? from it), else ?? after its name. A person's stays as typed.
static func credit(r: Object, author: String) -> void:
	if author != AGENT or r == null:
		return
	if "ai" in r:
		r.set("ai", true)
	elif r is Unit:  # (a unit's shown name is its nick: the node's own can't carry the ??)
		r.nick = r.nick.strip_edges() + REVIEW if not r.nick.ends_with("??") else r.nick
	elif r is SetPiece and r.locale:  # (a set piece's shown name is its place's)
		credit(r.locale, author)
	elif "name" in r and not str(r.get("name")).ends_with("??"):
		r.set("name", str(r.get("name")).strip_edges() + REVIEW)


# --- The Util tools

# Runs `python3 Util/<tool>.py <args>`: {code, out}.
static func run(tool: String, args: Array) -> Dictionary:
	if runner.is_valid():
		return runner.call(tool, args)
	var out := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://Util/%s.py" % tool)] + args, out, true)
	return {code = code, out = "".join(out)}


# Puts a skill (Skills/<id>.tres, written) where it is learned: a class's options (`role`), and/or a tree beside `after`. skill.py wire edits
# the text by anchors, so Roles and Trees keep the tool's formatting (a resource saver never rewrites them).
static func wire(id: String, role := "", tree := "", after := "") -> Dictionary:
	var args := ["wire", id]
	if role != "":
		args.append_array(["--role", role])
	if tree != "":
		args.append_array(["--tree", tree])
		if after != "":
			args.append_array(["--after", after])
	return run("skill", args)


# Puts an item (Items/<id>.tres, written) in a loot table: item.py loot edits the table's text, so a shared Loot file keeps the tool's formatting.
static func loot(id: String, table: String, weight := 1.0) -> Dictionary:
	return run("item", ["loot", id, "--table", "%s:%s" % [table, weight]])


# The count of problems the tool that covers `kind` finds (its `check`), -1 when there is none or it didn't run: the count badge's number.
static func verify(kind: String) -> int:
	var tool: String = TOOLS.get(kind, "")
	if tool == "":
		return -1
	var r := run(tool, ["check"])
	if r.code < 0:
		return -1
	return 0 if r.code == 0 else maxi(1, problems_in(r.out))


# The count in a tool's verdict line: "skill.py check: 3 problems" is 3 (0 when it names none).
static func problems_in(out: String) -> int:
	var m := RegEx.create_from_string("(\\d+) problems?\\b").search(out)
	return int(m.get_string(1)) if m else 0


# --- Try it in the editor

# Where the ArenaSetup Try it hands the editor's played scene waits (ArenaSetup.meta `play_scene`: the map), user://forge/try.tres: in the drafts folder, which a test run points at a folder of its own (Tests/run.gd).
static func try_path() -> String:
	return Drafts.root.path_join("try.tres")


# Hands the editor a setup to play: writes it to try_path() (with the map it is played on) and has the editor play `scene` (Play.SCENE). False outside the editor.
static func play_try(setup: ArenaSetup, map: String, scene := Play.SCENE) -> bool:
	var e := editor()
	if e == null:
		return false
	setup.set_meta("play_scene", map)
	DirAccess.make_dir_recursive_absolute(try_path().get_base_dir())
	if ResourceSaver.save(setup, try_path()) != OK:
		return false
	e.play_custom_scene(scene)
	return true


# Whether an editor's Try it is waiting for the next arena (never in an exported game).
static func has_try() -> bool:
	return OS.has_feature("editor") and FileAccess.file_exists(try_path())


# The map the waiting setup is played on (the arena map unless it names one).
static func try_map() -> String:
	var s := _read_try()
	return str(s.get_meta("play_scene", Scenario.ARENA_MAP)) if s else Scenario.ARENA_MAP


# The waiting setup, used up (a later play of an arena is its own again).
static func take_try() -> ArenaSetup:
	var s := _read_try()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(try_path()))
	return s


static func _read_try() -> ArenaSetup:
	return ResourceLoader.load(try_path(), "", ResourceLoader.CACHE_MODE_IGNORE) as ArenaSetup if has_try() else null
