extends SceneTree

# Writes every drawing a unit shows at 24 fps (the timing track and the tree's in-betweens, as FolkSmooth.trace plays them) for the
# smoothness samples: <dir>/<figure>-<anim>-NNN.png and <figure>-<anim>.json (each drawing's joints). Util/folk_smooth_samples.py makes
# the before/after GIFs and the onion-skin PNG from two such folders.
#   godot --headless --path . -s Util/folk_smooth_capture.gd -- <dir>

const PLAN := [["u-barbarian-greataxe-ai", ["walk", "attacking", "idle", "cast"]], ["u-orc-cleric-symbol-ai", ["walk", "attack", "cast", "idle"]],
	["u-wizard-classic-ai", ["walk", "cast", "idle"]], ["u-starman-ai", ["walk", "idle", "cast"]], ["u-fighter-curly-ai", ["idle", "walk"]]]


func _initialize() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/folk-smooth"
	DirAccess.make_dir_recursive_absolute(dir)
	for e: Array in PLAN:
		var fig := UvFigure.json("res://Assets/uv/folk/runtime/%s.json" % e[0])
		var held: StringName = &"unarmed" if not fig.get("weapon") else StringName(UvFigure.part(fig["weapon"]).info().get("class", "blade"))
		for an: String in e[1]:
			_capture(fig, held, an, "%s/%s-%s" % [dir, e[0], an])
		FolkTree.forget()
	quit()


func _capture(fig: Dictionary, held: StringName, anim: String, stem: String) -> void:
	var clk := FolkRuntime.clock(fig, held, 8)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = clk
	var t := FolkTree.new()
	s.add_child(t)
	t.build(fig)
	var tables := UvFolk.tables(fig, held)
	if not tables.has(anim):
		s.free()
		return
	t.follow(s, tables, 8)
	var n: int = (tables[anim]["frames"] as Array).size()
	var loop: bool = tables[anim]["loop"]
	s.play(StringName(anim))
	var steps := maxi(1, roundi(24.0 / clk.get_animation_speed(StringName(anim))))
	var joints: Array = []
	var k := 0
	for i in n:
		for st in steps:
			if i == n - 1 and not loop and st > 0:
				break
			s.set_frame_and_progress(i, (float(st) + 0.5) / float(steps))
			t.sync_host()
			t.render().save_png("%s-%03d.png" % [stem, k])
			var J := {}
			for j: String in t.current["joints"]:
				J[j] = [t.current["joints"][j].x, t.current["joints"][j].y]
			joints.append({"key": i, "step": st, "joints": J})
			k += 1
	var f := FileAccess.open(stem + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"frames": joints, "loop": loop, "steps": steps}))
	s.free()
