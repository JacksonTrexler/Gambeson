extends SceneTree

# Review capture for the folk wiring (docs/folk/tree.md "In battle"): the Tavern building a cleric from its beard, hair, hat and robe
# choices, and two battle units drawn on the live part tree (Unit.live_folk) walking past each other and casting, overlapping without
# interleaving. Needs a display (xvfb):
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 960x540 -s Util/folk_wire_capture.gd
# Writes PNG frames to /tmp/folk-wire/<name>/ and GIFs to /mnt/project-files/screenshots/tavern/wire-<name>.gif (ffmpeg). Prints
# "WIRE ..." lines; one compares a tree unit's pixels on screen with a baked unit's.

const OUT := "/mnt/project-files/screenshots/tavern/"
const TMP := "/tmp/folk-wire/"
const FIGS := "res://Assets/uv/folk/figures/%s.json"

var _shot := 0


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _grab(dir: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s%s/%04d.png" % [TMP, dir, _shot])
	_shot += 1


func _hold(dir: String, shots: int, every := 3) -> void:
	for i in shots:
		await _frames(every)
		await _grab(dir)


func _gif(dir: String, fps: int) -> void:
	var out := OUT + "wire-%s.gif" % dir
	var args := ["-y", "-loglevel", "error", "-framerate", str(fps), "-i", TMP + dir + "/%04d.png", "-vf",
		"split[a][b];[a]palettegen=max_colors=128:stats_mode=full[p];[b][p]paletteuse=dither=none", out]
	var code := OS.execute("ffmpeg", args)
	print("WIRE gif %s (%s)" % [out, "ok" if code == 0 else "ffmpeg failed %d" % code])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for d in ["tavern-cleric", "battle-tree"]:
		DirAccess.make_dir_recursive_absolute(TMP + d)
		for f in DirAccess.get_files_at(TMP + d):
			DirAccess.remove_absolute(TMP + d + "/" + f)
	await _tavern()
	await _battle()
	quit()


# ---- the Tavern: a cleric from components

func _tavern() -> void:
	var was := Game.roster.duplicate(true)
	Game.roster.assign([{"faction": "res://Factions/lancin.tres", "role": "res://Roles/cleric.tres" if ResourceLoader.exists("res://Roles/cleric.tres") else "res://Roles/fighter.tres", "name": "Aldric", "level": 1}])
	var t: Tavern = load(Tavern.SCENE).instantiate()
	t.travels = false
	root.add_child(t)
	_shot = 0
	var dir := "tavern-cleric"
	await _hold(dir, 4, 6)
	t.show_slot("head")
	await _hold(dir, 3, 6)
	for p: SpritePart in UvCatalog.options("folk", "head"):  # a clean-shaven face to grow a white beard on
		if p.texture.resource_path.get_file().begins_with("smooth-face"):
			t.pick("head", p)
	t.show_slot("head")
	await _hold(dir, 3, 6)
	t.anim = "walk"
	t._show()
	t.show_slot("hair")
	await _hold(dir, 3, 6)
	t.pick_spec("hair", {"style": "straight", "length": "shoulder", "ramp": "white", "seed": 4})
	t.show_slot("hair")
	await _hold(dir, 4, 6)
	t.show_slot("beard")
	await _hold(dir, 3, 6)
	t.pick("beard", load("res://Assets/uv/parts/folk/gen-beard-sage-white-ai.tres"))
	t.show_slot("beard")
	await _hold(dir, 4, 6)
	t.show_slot("robe")
	await _hold(dir, 3, 6)
	var alb: Dictionary = (FolkGarb.samples("robes")["cleric-white"] as Dictionary).duplicate(true)
	alb["id"] = "cleric-white"
	t.pick_garb("robe", alb)
	await _hold(dir, 4, 6)
	t.set_garb("robe", "trim", "#d8a838")
	await _hold(dir, 3, 6)
	t.show_slot("hat")
	await _hold(dir, 3, 6)
	var mitre: Dictionary = (FolkGarb.samples("hats")["mitre-white-gold"] as Dictionary).duplicate(true)
	mitre["id"] = "mitre-white-gold"
	t.pick_garb("hat", mitre)
	await _hold(dir, 4, 6)
	t.set_garb("hat", "pattern", "cross")
	await _hold(dir, 4, 6)
	t.anim = "cast"
	t._show()
	await _hold(dir, 8, 5)
	t.save_look()
	print("WIRE tavern saved: %s" % JSON.stringify(Game.roster[0].get("figure", {}).get("garb", {})))
	t.queue_free()
	await _frames(2)
	Game.roster.assign(was)
	await _gif(dir, 6)


# ---- a battle stage: two units on the live tree, overlapping, and a baked one for comparison

func _unit(fig: String, live: bool, at: Vector2) -> Unit:
	var u := Battle.from_role(load("res://Factions/lancin.tres"), load("res://Roles/fighter.tres"), fig)
	var d := UvDoll.new()
	d.figure = FIGS % fig
	u.doll = d
	u.live_folk = live
	u.position = at
	return u


func _battle() -> void:
	var stage := Node2D.new()
	root.add_child(stage)
	var cam := Camera2D.new()
	cam.zoom = Vector2(3, 3)
	cam.position = Vector2(56, 34)
	stage.add_child(cam)
	var ground := ColorRect.new()
	ground.color = Color("#5f7f3e")
	ground.position = Vector2(-200, -200)
	ground.size = Vector2(600, 400)
	ground.z_index = -10
	stage.add_child(ground)
	var tiles := Node2D.new()
	tiles.z_index = -9
	stage.add_child(tiles)
	for x in range(-4, 12):
		for y in range(-3, 6):
			var r := ColorRect.new()
			r.color = Color("#6a8a46") if (x + y) % 2 == 0 else Color("#5f7f3e")
			r.position = Vector2(x * 16, y * 16)
			r.size = Vector2(16, 16)
			tiles.add_child(r)
	var units := Node2D.new()
	units.y_sort_enabled = true
	stage.add_child(units)
	var cleric := _unit("j-cleric-sun-ai", true, Vector2(40, 40))
	var warlock := _unit("k-warlock-violet-ai", true, Vector2(120, 42))
	var baked := _unit("j-cleric-sun-ai", false, Vector2(-24, 40))  # the same figure baked, behind it (four tiles left: the same ground under it): for the pixel check
	for u: Unit in [cleric, warlock, baked]:
		units.add_child(u)
	await _frames(3)
	print("WIRE units: cleric tree %s, warlock tree %s, baked tree %s" % [cleric.folk_tree != null, warlock.folk_tree != null, baked.folk_tree != null])
	_shot = 0
	var dir := "battle-tree"
	warlock.sprite.flip_h = true
	cleric.sprite.play(&"walk")
	warlock.sprite.play(&"walk")
	baked.sprite.play(&"walk")
	for i in 36:  # they walk toward each other and overlap
		cleric.position.x += 1.0
		baked.position.x += 1.0
		warlock.position.x -= 1.0
		await _frames(4)
		await _grab(dir)
		if i == 20:
			await _compare(cleric, baked)
	cleric.animate(&"cast")
	warlock.animate(&"attacking")
	await _hold(dir, 14, 4)
	cleric.sprite.play(&"idle")
	warlock.sprite.play(&"idle")
	await _hold(dir, 10, 4)
	stage.queue_free()
	await _frames(2)
	await _gif(dir, 12)


# The tree unit on screen against the baked one on screen (the same figure, same frame): their sprite rects in the screenshot.
func _compare(tree_u: Unit, baked_u: Unit) -> void:
	baked_u.sprite.frame = tree_u.sprite.frame
	baked_u.sprite.flip_h = tree_u.sprite.flip_h
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var xf := root.get_final_transform() * root.get_canvas_transform()  # world to the window's pixels (the stretch, then the camera)
	var sz := Vector2(48, 32)
	var diff := 0
	var seen := 0
	for y in 32:
		for x in range(8, 40):  # the 32 px cell (the pads either side may hold a neighbour walking in)
			var p := Vector2(x, y) - sz / 2.0 + Vector2(0.5, 0.5)
			var a := xf * (tree_u.sprite.global_position + p)
			var b := xf * (baked_u.sprite.global_position + p)
			if a.x < 0 or a.y < 0 or b.x < 0 or b.y < 0 or a.x >= img.get_width() or a.y >= img.get_height() or b.x >= img.get_width() or b.y >= img.get_height():
				continue
			seen += 1
			if img.get_pixelv(Vector2i(a)).to_rgba32() != img.get_pixelv(Vector2i(b)).to_rgba32():
				diff += 1
	var s := xf.get_scale().x
	var at := Vector2i(xf * (tree_u.sprite.global_position - sz / 2.0))
	var bt := Vector2i(xf * (baked_u.sprite.global_position - sz / 2.0))
	img.get_region(Rect2i(at, Vector2i(sz * s))).save_png(TMP + "cmp-tree.png")
	img.get_region(Rect2i(bt, Vector2i(sz * s))).save_png(TMP + "cmp-baked.png")
	print("WIRE on screen: the tree unit vs the baked unit (same figure, same frame), %d of %d sampled pixels differ" % [diff, seen])
