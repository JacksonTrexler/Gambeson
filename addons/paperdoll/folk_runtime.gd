@tool
class_name FolkRuntime
extends RefCounted

# Runtime composition of folk units (docs/folk/runtime.md; Jackson, 2026-12-27: "basically no baked frames at this point in time:
# composition unit animation system using tags and component parts ... manipulate sprites at runtime for now", and "dont toss baking
# system exports as png /spritesheet are a 'nice to have'"). A folk unit draws as its live part tree (FolkTree): every part a sprite on a
# joint, posed live, in-betweens at whole-pixel steps. Nothing is baked to play it:
#
# - clock(): the timing track a unit's AnimatedSprite2D plays: SpriteFrames with the animations, frame counts, rates and loops
#   UvFolk.tables gives, every frame one shared blank texture (no frame composed), so Unit.animate keeps every rule of when and what
#   (lead-ins, flourishes, fallbacks, animation_finished); the tree draws how, by the track's frame and progress (FolkTree.follow).
#   "default" carries the tree's own drawing of the first idle frame (portraits); a key frame's blank is given the tree's drawing the
#   first time it shows (FolkTree._fill_clock), for what reads the sprite's texture (a ghost of it as it falls, a stack's echo).
# - sheet() / save_sheet(): the export (a PNG strip or sheet of any composed unit, from the tree's render()); baking kept as a tool.
# - live(): the project setting gambeson/folk/live_tree, now on by default; off, units bake their SpriteFrames as before (fallback).

const SETTING := "gambeson/folk/live_tree"
static var _clocks := {}  # figure text + held -> SpriteFrames
const CLOCKS_MAX := 64


# Whether folk units draw on the live tree (the default) rather than baked frames.
static func live() -> bool:
	return bool(ProjectSettings.get_setting(SETTING, true))


static func forget() -> void:
	_clocks.clear()


# The timing track for a figure: UvFolk.tables's animations as SpriteFrames of blank frames (each marked folk_blank), "default" drawn.
static func clock(fig: Dictionary, held: StringName, pad := 8) -> SpriteFrames:
	var key := JSON.stringify(fig, "", true) + "|" + String(held) + "|%d" % pad
	if _clocks.has(key):
		return _clocks[key]
	var cell := int(UvFolk.R()["cell"])
	var blank := ImageTexture.create_from_image(Image.create_empty(cell + 2 * pad, cell, false, Image.FORMAT_RGBA8))
	blank.set_meta(&"folk_blank", true)
	var f := SpriteFrames.new()
	var all := UvFolk.tables(fig, held)
	for n: String in all:
		var a: Dictionary = all[n]
		if n != "default":
			f.add_animation(n)
		f.set_animation_speed(n, float(a.get("fps", 8)))
		f.set_animation_loop(n, bool(a.get("loop", false)) and n != "default")
		for _sub: Dictionary in a["frames"]:
			f.add_frame(n, blank)
	if f.get_frame_count(&"default") > 0:
		f.set_frame(&"default", 0, ImageTexture.create_from_image(still(fig, pad)))
	f.set_meta(&"folk_clock", true)
	if _clocks.size() >= CLOCKS_MAX:
		_clocks.clear()
	_clocks[key] = f
	return f


static func is_clock(f: SpriteFrames) -> bool:
	return f != null and f.has_meta(&"folk_clock")


# The figure standing (its first idle frame) as the tree draws it, padded pad columns each side.
static func still(fig: Dictionary, pad := 8) -> Image:
	var t := FolkTree.new()
	t.build(fig)
	var img := _padded(t.render(), pad)
	t.free()
	return img


static func _padded(cell_img: Image, pad: int) -> Image:
	var cell := cell_img.get_height()
	var img := Image.create_empty(cell_img.get_width() + 2 * pad, cell, false, Image.FORMAT_RGBA8)
	img.blit_rect(cell_img, Rect2i(Vector2i.ZERO, cell_img.get_size()), Vector2i(pad, 0))
	return img


# Each frame of an animation (any name a unit plays) as the tree draws it at a frame rate, in-betweens and all: cell images.
static func frames_of(fig: Dictionary, anim: String, rate := 12.0) -> Array[Image]:
	var t := FolkTree.new()
	t.build(fig)
	t.play(anim, rate)
	var out: Array[Image] = []
	for i in t.frame_count():
		t._i = i
		t._pose_frame(t._frames[i])
		out.append(t.render())
	t.free()
	return out


# The export: one row per animation, its frames left to right (cell + 2 pad wide each), from the tree's render(). Also returns the
# layout {anims: [[name, frames]], cell, pad, fps} as meta "layout" on the image.
static func sheet(fig: Dictionary, anims: Array, rate := 12.0, pad := 0) -> Image:
	var rows: Array = []
	var wide := 1
	for a: Variant in anims:
		var fr := frames_of(fig, String(a), rate)
		rows.append([String(a), fr])
		wide = maxi(wide, fr.size())
	var cell := int(UvFolk.R()["cell"])
	var cw := cell + 2 * pad
	var img := Image.create_empty(cw * wide, cell * maxi(1, rows.size()), false, Image.FORMAT_RGBA8)
	var layout: Array = []
	for r in rows.size():
		var fr: Array = rows[r][1]
		for i in fr.size():
			img.blit_rect(fr[i], Rect2i(0, 0, cell, cell), Vector2i(i * cw + pad, r * cell))
		layout.append([rows[r][0], fr.size()])
	img.set_meta(&"layout", {"anims": layout, "cell": cell, "pad": pad, "fps": rate})
	return img


# The export written: a PNG sheet at path (res:// or user:// or absolute) and its layout beside it (<path>.json). Returns the error.
static func save_sheet(fig: Dictionary, anims: Array, path: String, rate := 12.0, pad := 0) -> Error:
	return write_sheet(sheet(fig, anims, rate, pad), path)


static func write_sheet(img: Image, path: String) -> Error:
	var err := img.save_png(path)
	if err != OK:
		return err
	var f := FileAccess.open(path.get_basename() + ".json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(img.get_meta(&"layout"), " ", false))
	return OK
