extends SceneTree

# The game's content rules (Scripts/Forge/ContentCheck.gd) on every shipped file, printed the way the Python
# checks print theirs ("Skills/kick.tres: no icon (icon)"), so Util/parity.sh can hold the two side by side.
#   godot --headless --path . -s Util/forge_check.gd [-- skill item ...]   (no kinds: all; exit 1 on a problem)

var _first: Test  # names Test first, or the class scripts load in a cycle and hang (floater rules)

const DIRS := {"skill": ["Skills", "tres"], "behaviour": ["Behaviours", "gd"], "unit": ["Scenes", "tscn"], "item": ["Items", "tres"],
	"terrain": ["Terrain", "tres"], "effect": ["Effects", "tres"], "property": ["Properties", "tres"]}


func _init() -> void:
	var kinds: Array = OS.get_cmdline_user_args()
	if kinds.is_empty():
		kinds = DIRS.keys()
	var bad := 0
	for kind: String in kinds:
		var dir: String = DIRS[kind][0]
		var files := Array(DirAccess.get_files_at("res://" + dir)).filter(func(f: String) -> bool: return f.get_extension() == DIRS[kind][1])
		files.sort()
		for f: String in files:
			var path := "res://%s/%s" % [dir, f]
			var res: Variant = load(path) if ResourceLoader.exists(path) else null
			if kind == "unit" and not (res and ContentCheck.is_unit(res)):
				continue
			for p in ContentCheck.problems(kind, res, path):
				print("%s/%s: %s" % [dir, f, p])
				bad += int(p.level == "bad")
	print("forge_check: %s" % ("%d problem%s" % [bad, "" if bad == 1 else "s"] if bad else "ok"))
	quit(1 if bad else 0)
