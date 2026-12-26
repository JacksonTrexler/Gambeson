extends SceneTree
# Dumps the folk figures as the game plays them (UvFolk.frames with UvDoll.PAD, the runtime path) for `Util/folk_qa.py check --godot`:
#   godot --headless --path . -s Util/folk_qa_dump.gd -- <out dir> <seed> <random figures>
# Writes <out>/figs.json ([{name, fig, anims: {anim: frame count}}]) and one PNG strip per figure animation (<name>__<anim>.png).
# The figures: every Assets/uv/folk/figures spec, then <random figures> from FolkSampler.figure(seed) (the sampler's own mix of torsos).


func strip(imgs: Array) -> Image:
	var w := 0
	for im: Image in imgs:
		w += im.get_width()
	var s := Image.create_empty(maxi(w, 1), (imgs[0] as Image).get_height(), false, Image.FORMAT_RGBA8)
	var x := 0
	for im: Image in imgs:
		s.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(x, 0))
		x += im.get_width()
	return s


func dump(out: String, name: String, fig: Dictionary, meta: Array) -> void:
	var sf := UvFolk.frames(fig, &"blade", UvDoll.PAD)
	var rows := {}
	for a in sf.get_animation_names():
		var imgs := []
		for k in sf.get_frame_count(a):
			imgs.append((sf.get_frame_texture(a, k) as Texture2D).get_image())
		if not imgs.is_empty():
			strip(imgs).save_png("%s/%s__%s.png" % [out, name, a])
			rows[String(a)] = imgs.size()
	meta.append({"name": name, "fig": fig, "anims": rows})


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://folk_qa"
	var seed_value := int(args[1]) if args.size() > 1 else 1
	var n := int(args[2]) if args.size() > 2 else 6
	DirAccess.make_dir_recursive_absolute(out)
	var meta := []
	var d := DirAccess.open("res://Assets/uv/folk/figures")
	var files := Array(d.get_files())
	files.sort()
	for f: String in files:
		if f.ends_with(".json"):
			dump(out, f.trim_suffix(".json"), JSON.parse_string(FileAccess.get_file_as_string("res://Assets/uv/folk/figures/" + f)), meta)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var kinds: Array = FolkSampler.TORSOS.keys()
	for i in n:
		dump(out, "sample%d-%s" % [i, kinds[i % kinds.size()]], FolkSampler.figure(rng, kinds[i % kinds.size()]), meta)
	var fa := FileAccess.open(out + "/figs.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify(meta))
	fa.close()
	print("folk_qa_dump: %d figures" % meta.size())
	quit()
