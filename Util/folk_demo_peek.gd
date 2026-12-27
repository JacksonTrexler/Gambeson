extends SceneTree

# Quick look at a figure on the live tree (dev tool for docs/folk/demo.md): renders an animation's frames as a strip.
#   godot --headless --path . -s Util/folk_demo_peek.gd -- <figure.json> <anim> <fps> <out.png> [scale] [emote]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var fig := UvFigure.json(a[0])
	var anim := a[1]
	var rate := float(a[2])
	var sc := int(a[4]) if a.size() > 4 else 6
	var t := FolkTree.new()
	root.add_child(t)
	t.build(fig)
	t.play(anim, rate)
	var steps: Array = []
	if a.size() > 5:
		steps = UvFolk.effect(a[5]).get("steps", [])
	var n := t.frame_count() if steps.is_empty() else steps.size()
	var cell := 32
	var img := Image.create_empty(cell * n, cell, false, Image.FORMAT_RGBA8)
	img.fill(Color("#4a4a5a"))
	for i in n:
		if not steps.is_empty():
			t.set_fx(steps[i])
		var f := t.render_fx()
		img.blend_rect(f, Rect2i(0, 0, cell, cell), Vector2i(i * cell, 0))
		t.advance(1.0 / rate)
	img.resize(img.get_width() * sc, img.get_height() * sc, Image.INTERPOLATE_NEAREST)
	img.save_png(a[3])
	print("PEEK ", n, " frames -> ", a[3])
	quit()
