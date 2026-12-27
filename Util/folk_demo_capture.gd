extends SceneTree

# Captures the dark demo (docs/folk/demo.md, Scenes/folk_demo_dark.tscn) as Godot draws it, lights and all. Needs a display (xvfb):
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 480x270 -s Util/folk_demo_capture.gd
# Steps the scene by hand at 24 fps (the trees draw their in-betweens) for one 8 s loop, saves each 480 x 270 frame to /tmp/folk-demo/, then (ffmpeg) the GIF at 3x and
# close-ups at 6x, nearest-neighbour, and a 3x still, to /mnt/project-files/screenshots/tavern/demo-*.

const OUT := "/mnt/project-files/screenshots/tavern/"
const TMP := "/tmp/folk-demo/"
const FPS := 24
const SECONDS := 8.0
# close-ups: name -> [x, y, w, h] in game px, scale
const CROPS := {"deathknight": [[212, 0, 80, 64], 6], "starmen": [[160, 84, 160, 90], 4], "fighter-hair": [[346, 150, 72, 56], 6]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(TMP)
	for f in DirAccess.get_files_at(TMP):
		DirAccess.remove_absolute(TMP + f)
	root.size = Vector2i(480, 270)
	var demo: FolkDemoDark = load(FolkDemoDark.SCENE).instantiate()
	demo.manual = true
	root.add_child(demo)
	for i in 4:
		await process_frame
	var n := int(SECONDS * FPS)
	for i in n:
		demo.advance(1.0 / FPS)
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img.get_size() != Vector2i(480, 270):
			img.resize(480, 270, Image.INTERPOLATE_NEAREST)
		img.save_png("%s%04d.png" % [TMP, i])
	print("DEMO frames ", n, " size ", root.get_texture().get_image().get_size())
	_gif("demo-dark", "scale=1440:810:flags=neighbor")
	for nm: String in CROPS:
		var r: Array = CROPS[nm][0]
		var s := int(CROPS[nm][1])
		_gif("demo-" + nm, "crop=%d:%d:%d:%d,scale=%d:%d:flags=neighbor" % [r[2], r[3], r[0], r[1], r[2] * s, r[3] * s])
	var still := Image.load_from_file(TMP + "%04d.png" % 62)
	still.resize(1440, 810, Image.INTERPOLATE_NEAREST)
	still.save_png(OUT + "demo-dark.png")
	print("DEMO still ", OUT + "demo-dark.png")
	quit()


func _gif(name: String, vf: String) -> void:
	var out := OUT + name + ".gif"
	var args := ["-y", "-loglevel", "error", "-framerate", str(FPS), "-i", TMP + "%04d.png", "-vf",
		vf + ",split[a][b];[a]palettegen=max_colors=200:stats_mode=full[p];[b][p]paletteuse=dither=none", out]
	var code := OS.execute("ffmpeg", args)
	print("DEMO gif %s (%s)" % [out, "ok" if code == 0 else "ffmpeg failed %d" % code])
