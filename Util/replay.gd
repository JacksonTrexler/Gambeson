extends SceneTree

# Plays a saved battle replay (Journal.save(): JSON under user://replays/) headless and reports how it came out.
#   godot --headless --path . -s Util/replay.gd -- [file]    the file (a path, or a name in user://replays/); none: the newest there
# Prints the entries played, the drift (entries the replay began from another rng state than the record, with nothing drawn
# between actions there: it went its own way) and the end-state digest (Journal.digest()), which a share can be checked by.


func _initialize() -> void:
	await process_frame  # the tree runs: a battle added now gets its _ready()
	Stats.persist = false  # a replay is not a battle fought: nothing goes to the stats store
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if not args.is_empty() else _newest()
	if path != "" and not path.contains("/"):
		path = Journal.DIR + path
	var data := Journal.read(path) if path != "" else {}
	if data.is_empty():
		print("replay: no replay at '%s' (or another version)" % path)
		quit(1)
		return
	var b := Journal.play(data, root)
	if b == null:
		print("replay: its scene (%s) is gone" % data.start.scene)
		quit(1)
		return
	print("replay %s: %s, seed %s, %d entries, drift %d, phase %s, digest %d" % [path.get_file(), data.start.scene.get_file(), data.start.seed,
			data.entries.size(), b.journal.drift, Battle.Phase.keys()[b.phase], Journal.digest(b)])
	quit(0)


func _newest() -> String:
	var files := Array(DirAccess.get_files_at(Journal.DIR)).filter(func(f: String): return f.ends_with(".json"))
	files.sort()
	return Journal.DIR + files.back() if not files.is_empty() else ""
