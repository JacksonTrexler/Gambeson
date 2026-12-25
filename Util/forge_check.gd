extends SceneTree

# The game's content rules (Scripts/Forge/ContentCheck.gd) on every shipped file, printed the way the Python
# checks print theirs ("Skills/kick.tres: no icon (icon)"), so Util/parity.sh can hold the two side by side.
#   godot --headless --path . -s Util/forge_check.gd [-- skill item ...]   (no kinds: all; exit 1 on a problem)

var _first: Test  # names Test first, or the class scripts load in a cycle and hang (floater rules)


func _init() -> void:
	var bad := 0
	for kp: Array in ContentCheck.shipped(OS.get_cmdline_user_args()):
		var path: String = kp[1]
		for p in ContentCheck.problems(kp[0], load(path) if ResourceLoader.exists(path) else null, path):
			print("%s: %s" % [path.trim_prefix("res://"), p])
			bad += int(p.level == "bad")
	print("forge_check: %s" % ("%d problem%s" % [bad, "" if bad == 1 else "s"] if bad else "ok"))
	quit(1 if bad else 0)
