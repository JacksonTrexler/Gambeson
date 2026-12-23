class_name TileDraft
extends Terrain

# A tile being made (TerrainBuilder): a Terrain whose look is drawn, so the kit's one history can undo a stroke the way it undoes a field. `pixels` is
# the look as a string (what PixelCanvas records a stroke as: a base64 RGBA8 image), written through to the texture, so ForgeLog writes it back on
# undo, redo and replay. Not what is saved: made() is the plain Terrain the game loads.

const SIZE := Vector2i(32, 32)  # a tile's art is the tile set's size

var pixels: String:
	get:
		var img := image()
		return Marshalls.raw_to_base64(img.get_data()) if img else ""
	set(v):
		var raw := Marshalls.base64_to_raw(v)
		var size := image().get_size() if image() else SIZE
		if raw.size() == size.x * size.y * 4:
			look = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, raw))


# The look as an RGBA8 image (a copy), or a blank tile when it has none.
func image() -> Image:
	var img: Image = look.get_image() if look else null
	if img == null:
		return null
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	return img


# A flat tile of one colour (the placeholder a new tile starts as).
static func flat(color: Color) -> ImageTexture:
	var img := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(color)
	return ImageTexture.create_from_image(img)


# A draft of `o`'s fields (Terrain or draft), its look copied: edit this, never the file.
static func of(o: Terrain) -> TileDraft:
	var d := TileDraft.new()
	for p in Form.properties(o):
		d.set(p.name, ForgeLog.copy(o.get(p.name)))
	if d.look == null:
		d.look = flat(Color("#8a8f7a"))
	return d


# The plain Terrain it makes: the same fields, a Terrain script, no drafting.
func made() -> Terrain:
	var t := Terrain.new()
	for p in Form.properties(self):
		t.set(p.name, ForgeLog.copy(get(p.name)))
	for k in get_meta_list():
		t.set_meta(k, get_meta(k))
	return t
