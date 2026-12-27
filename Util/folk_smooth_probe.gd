extends SceneTree

# Prints FolkSmooth's checks over the spread of figures (every animation each plays, as a unit shows it at 24 fps):
#   godot --headless --path . -s Util/folk_smooth_probe.gd [-- figure-name ... | anims=walk,attack | show=5]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var only: Array = []
	var names: Array = []
	var show := 3
	for a: String in args:
		if a.begins_with("anims="):
			names = Array(a.substr(6).split(","))
		elif a.begins_with("show="):
			show = int(a.substr(5))
		else:
			only.append(a)
	var total := {}
	for k: String in FolkSmooth.KINDS:
		total[k] = 0
	var drawings := 0
	for e: Array in FolkSmooth.spread():
		if not only.is_empty() and not only.has(e[0]):
			continue
		var fig: Dictionary = e[1]
		var use: Array = names.filter(func(n: String) -> bool: return UvFolk.tables(fig, FolkSmooth.held_of(fig)).has(n)) if not names.is_empty() else []
		if not names.is_empty() and use.is_empty():
			continue
		var r := FolkSmooth.survey(fig, use, show)
		drawings += int(r["drawings"])
		var line := "%-26s %3d anims %4d drawings " % [e[0], r["anims"], r["drawings"]]
		for k: String in FolkSmooth.KINDS:
			line += " %s %d" % [k, r["counts"][k]]
			total[k] += int(r["counts"][k])
		print(line)
		for k: String in FolkSmooth.KINDS:
			for x: String in r["some"][k]:
				print("    [%s] %s" % [k, x])
	if names.is_empty():
		for fp: String in ["res://Assets/uv/folk/runtime/u-villager-tired-ai.json", "res://Assets/uv/folk/runtime/u-orc-tiara-ai.json",
				"res://Assets/uv/folk/runtime/u-starman-ai.json"]:
			if not only.is_empty() and not only.has(fp.get_file().get_basename()) and not only.has("emotes"):
				continue
			var r := FolkSmooth.survey_fx(fp, FolkSmooth.EMOTES, show)
			drawings += int(r["drawings"])
			var line := "%-26s %3d emote %4d drawings " % [fp.get_file().get_basename(), r["anims"], r["drawings"]]
			for k: String in FolkSmooth.KINDS:
				line += " %s %d" % [k, r["counts"][k]]
				total[k] += int(r["counts"][k])
			print(line)
			for k: String in FolkSmooth.KINDS:
				for x: String in r["some"][k]:
					print("    [%s] %s" % [k, x])
	var line := "TOTAL %d drawings " % drawings
	for k: String in FolkSmooth.KINDS:
		line += " %s %d" % [k, total[k]]
	print(line)
	quit()
