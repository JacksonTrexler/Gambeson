extends SceneTree

# Captures the Starnest demo (docs/folk/demo.md, Scenes/folk_demo_dark.tscn) as Godot draws it, lights and all. Needs a display (xvfb):
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 480x270 -s Util/folk_demo_capture.gd [-- main=r16-demo crops=0]
# Steps the scene by hand at 24 fps (the trees draw their in-betweens) for one 8 s loop, saves each 480 x 270 frame to /tmp/folk-demo/, then (ffmpeg) the GIF at 3x and
# close-ups at 4x, nearest-neighbour, and a 3x still, to /mnt/project-files/screenshots/tavern/starnest-*. The GIF is written at exactly
# 24 fps (ffmpeg keeps each frame's time in centiseconds from its timestamp: delays of 4 and 5 cs, 8.0 s a loop).

const OUT := "/mnt/project-files/screenshots/tavern/"
const TMP := "/tmp/folk-demo/"
const FPS := 24
const SECONDS := 8.0
# close-ups: name -> [x, y, w, h] in game px, scale
const CROPS := {"nest": [[168, 16, 144, 160], 4], "west": [[0, 72, 144, 160], 4], "east": [[320, 72, 160, 160], 4]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main := "starnest-demo"  # user args: main=<name> (the 3x GIF's name), crops=0 (no close-ups or still)
	var crops := true
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("main="):
			main = a.substr(5)
		elif a == "crops=0":
			crops = false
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
	_gif(main, "scale=1440:810:flags=neighbor")
	if not crops:
		quit()
		return
	for nm: String in CROPS:
		var r: Array = CROPS[nm][0]
		var s := int(CROPS[nm][1])
		_gif("starnest-" + nm, "crop=%d:%d:%d:%d,scale=%d:%d:flags=neighbor" % [r[2], r[3], r[0], r[1], r[2] * s, r[3] * s])
	var still := Image.load_from_file(TMP + "%04d.png" % 62)
	still.resize(1440, 810, Image.INTERPOLATE_NEAREST)
	still.save_png(OUT + "starnest-demo.png")
	print("DEMO still ", OUT + "starnest-demo.png")
	quit()


func _gif(name: String, vf: String) -> void:
	var out := OUT + name + ".gif"
	var args := ["-y", "-loglevel", "error", "-framerate", str(FPS), "-i", TMP + "%04d.png", "-vf",
		vf + ",split[a][b];[a]palettegen=max_colors=200:stats_mode=full[p];[b][p]paletteuse=dither=none", out]
	var code := OS.execute("ffmpeg", args)
	print("DEMO gif %s (%s)" % [out, "ok" if code == 0 else "ffmpeg failed %d" % code])
