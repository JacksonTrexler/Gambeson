class_name StatIcons
extends RefCounted

# Stat, buff and debuff icons composed from parts (w66): a stat's glyph (Icons/Stats/<glyph>-<size>-ai.png) with modifiers
# (mod-<name>-<size>-ai.png) laid over it, each in its corner, so a heart and a green plus read "max HP raised":
#   StatIcons.icon(&"health", [&"plus"], 16)    # max HP+;  [&"regen"]: HP regen;  StatIcons.icon(&"strength", [&"down"], 8): STR lowered
# A stat goes by its own name, an alias (hp, movement) or one of its alternate glyphs (wisdom-eye); Icons/Stats/stat-icons.json lists
# them (Util/stat_art.py writes it). Composing: each modifier's pixels over what is there, its 4-neighbours cleared to a 1 px gap,
# the same rule as `icon.py stat` (Tests/stat_icons_test.gd holds the two pixel-equal). Composed icons are cached.

const DIR := "res://Icons/Stats/"
const SIZES: Array[int] = [32, 16, 8]

static var _meta := {}
static var _cache := {}  # "glyph|mod,mod|size" -> ImageTexture


static func meta() -> Dictionary:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string(DIR + "stat-icons.json"))
	return _meta


# The glyph a stat, alias or glyph name shows as; &"" for none.
static func glyph(stat: StringName) -> String:
	var m := meta()
	var s := String(m.aliases.get(String(stat), String(stat)))
	if m.stats.has(s):
		return m.stats[s].default
	return s if m.glyphs.has(s) else ""


# The icon at size (32, 16 or 8) with mods (plus, regen, minus, decay, down, up) laid over in order; null for an unknown stat or size.
static func icon(stat: StringName, mods: Array = [], size := 16) -> Texture2D:
	var g := glyph(stat)
	if g == "" or size not in SIZES:
		return null
	var key := "%s|%s|%d" % [g, ",".join(mods.map(func(x: Variant) -> String: return String(x))), size]
	if not _cache.has(key):
		var img := compose(g, mods, size)
		_cache[key] = ImageTexture.create_from_image(img) if img else null
	return _cache[key]


# The composed Image (RGBA8, clear pixels (0, 0, 0, 0)): the glyph, then each modifier in turn.
static func compose(g: String, mods: Array, size: int) -> Image:
	var img := _image("%s%s-%d-ai.png" % [DIR, g, size])
	if img == null:
		return null
	for m: Variant in mods:
		if not meta().mods.has(String(m)):
			push_warning("StatIcons: no modifier %s" % m)
			continue
		var over := _image("%smod-%s-%d-ai.png" % [DIR, m, size])
		var on := {}
		for y in size:
			for x in size:
				if over.get_pixel(x, y).a > 0.0:
					on[Vector2i(x, y)] = true
		for p: Vector2i in on:
			for q: Vector2i in [p + Vector2i.RIGHT, p + Vector2i.LEFT, p + Vector2i.DOWN, p + Vector2i.UP]:
				if not on.has(q) and q.x >= 0 and q.y >= 0 and q.x < size and q.y < size:
					img.set_pixelv(q, Color(0, 0, 0, 0))
		for p: Vector2i in on:
			img.set_pixelv(p, over.get_pixelv(p))
	for y in size:
		for x in size:
			if img.get_pixel(x, y).a == 0.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return img


static func _image(path: String) -> Image:
	var t := load(path) as Texture2D
	if t == null:
		return null
	var img := t.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img
