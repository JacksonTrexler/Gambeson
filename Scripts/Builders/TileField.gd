class_name TileField
extends Control

# The Tile tab's three views of a tile (docs/plans/tileparts.md 2.6), drawn by the game's own composer (TileCompose: the dual-grid masks, so the
# edges are the ones a battle draws): a FIELD (6x6 display tiles of it, a corner of the neighbour at two ends, so the variation and the blend show),
# an ISLAND (a 5x5 patch of it in the neighbour: its transition; INLET is the neighbour in it, the other way by priority) and ONE (the tile at 1x
# with a unit-sized silhouette on it: does a figure read?). A tile with no art (hand drawn) repeats its look, with no blend. Nearest-filtered,
# a whole number of pixels a tile.

const FIELD := &"field"
const ISLAND := &"island"
const INLET := &"inlet"
const ONE := &"one"
const T := 32  # px a tile (TileCompose.TILE)
const ROWS := {  # cells ("#" the tile, "." the neighbour): n cells make n - 1 display tiles a side
	&"field": ["#######", "#######", "#######", "#######", "#######", "#######", "#######"],
	&"island": [".......", "..###..", ".#####.", ".#####.", ".#####.", "..###..", "......."],
}
const FIELD_OTHER := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(6, 6)]  # the field's neighbour cells
const FIGURE := Color(0.08, 0.08, 0.1)  # the silhouette: a dark unit, the worst case on most ground

var view := FIELD
var image: Image
var zoom := 1
var _tex: ImageTexture


func _init(v: StringName = FIELD, tile: Terrain = null, other: Terrain = null) -> void:
	view = v
	image = make(v, tile, other)
	_tex = ImageTexture.create_from_image(image)
	custom_minimum_size = Vector2(image.get_size()) * zoom
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = String(v).capitalize()


func _draw() -> void:
	if image == null:
		return
	draw_texture_rect(_tex, Rect2(Vector2.ZERO, Vector2(image.get_size()) * zoom), false)
	if view == ONE:  # (the silhouette: legs, body, head, centred on the middle tile)
		var c := Vector2(T * 1.5, T) * zoom
		draw_rect(Rect2(c + Vector2(-5, 2) * zoom, Vector2(4, 8) * zoom), FIGURE)
		draw_rect(Rect2(c + Vector2(1, 2) * zoom, Vector2(4, 8) * zoom), FIGURE)
		draw_rect(Rect2(c + Vector2(-6, -8) * zoom, Vector2(12, 10) * zoom), FIGURE)
		draw_rect(Rect2(c + Vector2(-4, -15) * zoom, Vector2(8, 7) * zoom), FIGURE)


# The view's picture: `tile` (and `other` around it: its neighbour; null: itself) as it is composed.
static func make(v: StringName, tile: Terrain, other: Terrain) -> Image:
	if v == ONE:
		var one := Image.create_empty(T * 3, T, false, Image.FORMAT_RGBA8)
		for i in 3:
			one.blit_rect(_full(tile), Rect2i(0, 0, T, T), Vector2i(i * T, 0))
		return one
	var rows: Array = ROWS[ISLAND if v == INLET else v]
	var a := tile
	var b := other if other else tile
	if v == INLET:
		a = other if other else tile
		b = tile
	var n: int = rows.size() - 1
	var out := Image.create_empty(n * T, n * T, false, Image.FORMAT_RGBA8)
	for j in n:
		for i in n:
			var cell := func(x: int, y: int) -> Terrain:
				var inside: bool = rows[y][x] == "#" and not (v == FIELD and Vector2i(x, y) in FIELD_OTHER)
				return a if inside else b
			var cs: Array = [cell.call(i, j), cell.call(i + 1, j), cell.call(i, j + 1), cell.call(i + 1, j + 1)]
			out.blit_rect(_display(cs, i, j), Rect2i(0, 0, T, T), Vector2i(i * T, j * T))
	return out


# One display tile of the four corner terrains (TL, TR, BL, BR): composed when each has art, else the first corner's look, flat.
static func _display(cs: Array, i: int, j: int) -> Image:
	var M := TileCompose.macro_size()
	var looks: Array = cs.map(func(t: Terrain) -> Variant: return TileCompose.dress_terrain(t, t.tags) if t and t.art else null)  # dressed as a battle shows it (its sigils too)
	if not looks.has(null):
		return TileCompose.compose(looks, Vector2i(i % M, j % M), (i * 5 + j * 3) & 15)
	return _full(cs[0])


static func _full(t: Terrain) -> Image:
	if t and t.art:
		return TileCompose.full(t.art)
	var tex := RowsView.look_of(t) if t else null
	var img: Image = tex.get_image() if tex else null
	if img == null:
		img = Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	if img.get_size() != Vector2i(T, T):
		img.resize(T, T, Image.INTERPOLATE_NEAREST)
	return img


# A part's thumbnail: the look's own ground with just that part on it (the ground itself alone), as a texture for a card.
static func thumb(lk: TileLook, p: TilePart) -> Texture2D:
	var g := lk.ground()
	if g == null or p == null:
		return null
	var one := TileLook.new()
	one.parts.append(g)
	if p != g:
		one.parts.append(p)
	one.ramps = lk.ramps.duplicate()
	return TileCompose.icon(one)


# A ramp's swatch (a chip's icon): its tones as bands; null for a ramp that isn't there.
static func swatch(ramp_name: StringName, size := Vector2i(14, 10)) -> Texture2D:
	var tones: Array = []
	var s := String(ramp_name)
	if s.begins_with("#"):
		tones = PartOps.dye_ramp(Color.html(s)).map(func(c: Color) -> Array: return [c.r8, c.g8, c.b8])
	elif TileCompose.ramps().has(s):
		tones = TileCompose.ramps()[s]
	if tones.is_empty():
		return null
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for x in size.x:
		var c: Array = tones[x * tones.size() / size.x]
		img.fill_rect(Rect2i(x, 0, 1, size.y), Color8(c[0], c[1], c[2]))
	return ImageTexture.create_from_image(img)
