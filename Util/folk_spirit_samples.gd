extends SceneTree

# Review samples of the spirits and the siphon's look (docs/folk/spirits.md), drawn on the CPU from the live tree (FolkTree.render), the
# halo (FolkSpirit.halo), the tether (FolkSpirit.motes) and pallor (FolkSpirit.pale), on a night backdrop, lit as the demo lights a unit
# (FolkLight.shade: the night's ambient, the figure's own lights; what shines full-bright):
#   godot --headless --path . -s Util/folk_spirit_samples.gd [-- out_dir]
# Writes (ffmpeg, nearest-neighbour, 24 fps) to /mnt/project-files/screenshots/tavern/:
#   spirit-lightning.gif  the Starman's own art (Units/Starman.png), the Starman drawn on the folk skeleton (FolkSpirit.line_image), the
#                         composed Spirit of Lightning; floating, glowing at level 3; idle, a cast, a walk (6x)
#   spirit-types.gif      every spirit type: its line version over its composed one, each in its own glow colour (4x)
#   spirit-glow.png       the Starman's glow at levels 0 to 4 (8x)
#   siphon.gif            a starman (level 4) draining five villagers, pallor 0 to 4 left to right: tethers of glitter from each siphoned
#                         one, paler and slower the more it has lost (5x)

const OUT := "/mnt/project-files/screenshots/tavern/"
const TMP := "/tmp/folk-spirit/"
const FPS := 24
const BG := Color("#14182c")
const FLOOR := Color("#232846")
var out_dir := OUT


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if not a.is_empty():
		out_dir = a[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_lightning()
	_types()
	_glow_levels()
	_siphon()
	quit()


static func _tree(fig: Dictionary, holder: Node) -> FolkTree:
	var t := FolkTree.new()
	holder.add_child(t)
	t.build(fig)
	t.play("idle", 12)
	return t


static func _blend(img: Image, at: Vector2i, c: Color) -> void:
	if at.x < 0 or at.y < 0 or at.x >= img.get_width() or at.y >= img.get_height() or c.a8 == 0:
		return
	var b := img.get_pixelv(at)
	img.set_pixelv(at, Color(lerpf(b.r, c.r, c.a), lerpf(b.g, c.g, c.a), lerpf(b.b, c.b, c.a), 1.0))


# The night backdrop, lit by `lights` ([{at, color, radius, power}], canvas px) as the demo's map is (FolkLight.level: stepped pools).
static func _backdrop(w: int, h: int, rows: int, lights: Array = []) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var amb := Color(String(FolkLight.C().get("ambient", "#6a7096")))
	for y in h:
		for x in w:
			var c := FLOOR if rows > 0 and (y % 32) == 27 and y / 32 < rows else BG
			if not lights.is_empty():
				var L := FolkLight.level(lights, Vector2(x, y), amb)
				c = Color(minf(c.r * L.r / amb.r, 1.0), minf(c.g * L.g / amb.g, 1.0), minf(c.b * L.b / amb.b, 1.0))
			img.set_pixel(x, y, c)
	return img


static func _pool(at: Vector2, lv: int) -> Array:
	var l := FolkSpirit.light(lv)
	if l.is_empty():
		return []
	l["at"] = at
	return [l]


# A figure's drawing lit as the demo lights it (the night's ambient, its own lights; what shines full-bright), at a pallor step.
static func _lit(t: FolkTree, steps := 0) -> Image:
	var img := t.render()
	if steps > 0:
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a8 > 0:
					img.set_pixel(x, y, FolkSpirit.pale(c, steps))
	var amb := Color(String(FolkLight.C().get("ambient", "#6a7096")))
	var L: Array = []
	for l: Dictionary in t.current.get("lights", []):
		var w := l.duplicate()
		w["owner"] = 0
		L.append(w)
	return FolkLight.shade(img, Vector2.ZERO, L, amb, FolkLight.glow_px(t.current), -1, -1, 0)


# Light added over the canvas (the halo and the motes: FolkSpiritFx draws them additively).
static func _add(img: Image, at: Vector2i, c: Color) -> void:
	if at.x < 0 or at.y < 0 or at.x >= img.get_width() or at.y >= img.get_height() or c.a8 == 0:
		return
	var b := img.get_pixelv(at)
	img.set_pixelv(at, Color(minf(b.r + c.r * c.a, 1.0), minf(b.g + c.g * c.a, 1.0), minf(b.b + c.b * c.a, 1.0), 1.0))


# A drawing and its halo put on the canvas at `at` (the halo first, under it).
static func _put(canvas: Image, img: Image, at: Vector2i, lv: int, tick: int, seed: int, inner := "", outer := "") -> void:
	var H := FolkSpirit.halo(FolkSpirit.opaque(img), lv, tick, seed, inner, outer)
	for k: Vector2i in H:
		_add(canvas, at + k, H[k])
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a8 > 0:
				_blend(canvas, at + Vector2i(x, y), c)


static func _starman_img() -> Image:
	var img: Image = (load("res://Units/Starman.png") as Texture2D).get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


static func _bob(t: float, j := 0) -> int:
	var bob: Array = UvFolk.R().get("combat", {}).get("float", {}).get("bob", [0, 0, 1, 1, 1, 1, 0, 0])
	return int(bob[posmod(int(t * 4.0) + j * 3, bob.size())])


func _frames(name: String) -> String:
	var d := TMP + name + "/"
	DirAccess.make_dir_recursive_absolute(d)
	for f in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d + f)
	return d


func _gif(name: String, d: String, w: int, h: int, s: int) -> void:
	var out := out_dir + name + ".gif"
	var args := ["-y", "-loglevel", "error", "-framerate", str(FPS), "-i", d + "%04d.png", "-vf",
		"scale=%d:%d:flags=neighbor,split[a][b];[a]palettegen=max_colors=200:stats_mode=full[p];[b][p]paletteuse=dither=none" % [w * s, h * s], out]
	var code := OS.execute("ffmpeg", args)
	print("SPIRIT %s (%s)" % [out, "ok" if code == 0 else "ffmpeg failed %d" % code])


# A plan of animations over the sample: [[seconds, anim]], each played from its time (a one-shot back to idle when it ends).
static func _step(t: FolkTree, plan: Array, now: float, dt: float, speed := 1.0) -> void:
	for p: Array in plan:
		if now <= float(p[0]) and float(p[0]) < now + dt:
			t.play(String(p[1]), 12)
	t.advance(dt * speed)
	if not t.loops() and not t.playing and t.anim != "idle":
		t.play("idle", 12)


func _lightning() -> void:
	var d := _frames("lightning")
	var comp := FolkSpirit.figure("lightning")
	var line := comp.duplicate(true)
	line["modifiers"] = ["float", "star_arms"]
	var holder := Node.new()
	root.add_child(holder)
	var tl := _tree(line, holder)
	var tc := _tree(comp, holder)
	var col := Color(String(FolkSpirit.line_colors(comp)["color"]))
	var star := _starman_img()
	var plan := [[2.0, "cast"], [4.0, "walk"]]
	var n := 6 * FPS
	for i in n:
		var now := float(i) / FPS
		var tick := int(now * 8.0)
		var canvas := _backdrop(3 * 32 + 8, 32, 1, _pool(Vector2(16, 16), 3) + _pool(Vector2(52, 16), 3))
		var sb := 27 - 13 - 3 - _bob(now)  # Starman.png's feet (row 13) the float's air over the floor line, bobbing
		_put(canvas, star, Vector2i(9, sb), 3, tick, 11)
		_put(canvas, FolkSpirit.line_image(tl.current, col), Vector2i(36, -1), 3, tick, 12)
		_put(canvas, _lit(tc), Vector2i(72, -1), 0, tick, 13)  # (the composed spirit glows by its own tags: crown, aura, robe)
		canvas.save_png(d + "%04d.png" % i)
		_step(tl, plan, now, 1.0 / FPS)
		_step(tc, plan, now, 1.0 / FPS)
	_gif("spirit-lightning", d, 3 * 32 + 8, 32, 6)
	holder.free()


func _types() -> void:
	var d := _frames("types")
	var holder := Node.new()
	root.add_child(holder)
	var K := FolkSpirit.kinds()
	var lines: Array = []
	var comps: Array = []
	for k: String in K:
		var f := FolkSpirit.figure(k)
		var lf := f.duplicate(true)
		lf["modifiers"] = ["float", "star_arms"]
		lines.append(_tree(lf, holder))
		comps.append(_tree(f, holder))
	var plan := [[2.0, "cast"]]
	var n := 4 * FPS
	for i in n:
		var now := float(i) / FPS
		var tick := int(now * 8.0)
		var canvas := _backdrop(K.size() * 34 + 2, 64, 2)
		for j in K.size():
			var f := FolkSpirit.figure(String(K[j]))
			var C := FolkSpirit.line_colors(f)
			var inner := String(C["glow"])
			var outer := "#" + Color(inner).darkened(0.35).to_html(false)
			_put(canvas, FolkSpirit.line_image((lines[j] as FolkTree).current, Color(String(C["color"]))), Vector2i(1 + j * 34, -1), 2, tick, 20 + j, inner, outer)
			_put(canvas, _lit(comps[j]), Vector2i(1 + j * 34, 31), 0, tick, 40 + j, inner, outer)
			_step(lines[j], plan, now, 1.0 / FPS)
			_step(comps[j], plan, now, 1.0 / FPS)
		canvas.save_png(d + "%04d.png" % i)
	_gif("spirit-types", d, K.size() * 34 + 2, 64, 4)
	holder.free()


func _glow_levels() -> void:
	var star := _starman_img()
	var P: Array = []
	for lv in 5:
		P.append_array(_pool(Vector2(11 + lv * 22, 12), lv))
	var canvas := _backdrop(5 * 22, 22, 0, P)
	for lv in 5:
		_put(canvas, star, Vector2i(4 + lv * 22, 5), lv, 0, 11)
	canvas.resize(canvas.get_width() * 8, canvas.get_height() * 8, Image.INTERPOLATE_NEAREST)
	canvas.save_png(out_dir + "spirit-glow.png")
	print("SPIRIT ", out_dir + "spirit-glow.png")


func _siphon() -> void:
	var d := _frames("siphon")
	var holder := Node.new()
	root.add_child(holder)
	var fig := UvFigure.json("res://Assets/uv/folk/runtime/u-villager-tired-ai.json")
	var vs: Array = []
	for s in 5:
		vs.append(_tree(fig, holder))
	var star := _starman_img()
	var w := 5 * 32
	var n := 6 * FPS
	for i in n:
		var now := float(i) / FPS
		var sb := 27 - 13 - 3 - _bob(now)
		var sat := Vector2i(w / 2 - 7, sb - 4)
		var canvas := _backdrop(w, 64, 2, _pool(Vector2(w / 2, 14), 4))
		_put(canvas, star, sat, 4, int(now * 8.0), 11)
		for s in 5:
			_put(canvas, _lit(vs[s], s), Vector2i(s * 32, 31), 0, 0, 0)
			(vs[s] as FolkTree).advance(1.0 / FPS * FolkSpirit.speed(s))
		var tick := int(now * 12.0)
		for s in range(1, 5):
			for m: Array in FolkSpirit.motes(Vector2(s * 32 + 16, 31 + 18), Vector2(sat) + Vector2(7, 6), tick, 31 + s * 13):
				_add(canvas, m[0], m[1])
		canvas.save_png(d + "%04d.png" % i)
	_gif("siphon", d, w, 64, 5)
	holder.free()
