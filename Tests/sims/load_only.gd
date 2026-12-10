extends SceneTree

# Loads (never runs) each script path given after `--`, cold, and prints `LOAD ok <path>` or `LOAD FAIL <path>` for each: the
# guard behind tooling_test.test_sims_load, so a script load cycle (a preload of a .tres or .tscn whose script is mid-compile)
# can't come back in the standalone sims unnoticed. A run of its own so nothing else has loaded the scripts first.
#   godot --headless --path . -s Tests/sims/load_only.gd -- res://Tests/sims/ai_sim.gd ...


func _initialize() -> void:
	for p in OS.get_cmdline_user_args():
		var s: Variant = load(p)
		print("LOAD %s %s" % ["ok" if s is GDScript and s.can_instantiate() else "FAIL", p])
	quit()
