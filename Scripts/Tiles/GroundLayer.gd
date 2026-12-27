class_name GroundLayer
extends TileMapLayer

# The Ground ?? layer (docs/plans/tileparts.md 2.4, 2.5, 3; docs/plans/wt1-dualgrid.md): a display-only dual grid half a tile
# up and left of the map, the map's child: drawn just over it and under everything else. Display cell d's four corners are world cells
# d-(1,1), d-(0,1), d-(1,0), d (TL TR BL BR); the terrains with art there (Terrain.art) blend by priority through their edge
# masks (TileCompose.compose_open), so every boundary falls on a cell edge and a unit's own tile reads as its terrain.
# A corner with no art stays see-through: the map's own tile shows there, exactly as before.
# Each unique signature (corner looks, macro window, variant, height mask, wash) is composed once into a shared paged atlas;
# nothing runs per frame (liquids and glows animate as TileSet frames). Variation is a cell hash, never Battle.rng.
# Battle.painted(c) recomposes the 4 display cells touching c, batched to the end of the frame (flush()).

const CACHE := "user://cache/tiles/ground.bin"  # the atlas kept between runs (tileparts 3), keyed by _version(): a run's first battle loads it, not composes
const PAGE := 16  # tiles a side of an atlas page (512 px): a new signature re-uploads one page, not the atlas
const MAX_SLOTS := 4096  # signatures kept across battles before the atlas starts over (about 16 MB)
const CORNERS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]  # world cell = d + this, TL TR BL BR
const TOUCH: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]  # display cells touching world cell c: c + this

# The shared atlas: one TileSet, a source per page, a signature's slot kept for every battle after.
static var _tiles: TileSet
static var _pages: Array[Image] = []
static var _sources: Array[int] = []
static var _dirty_pages := {}  # page index -> true: re-upload at the end of flush()
static var _slots := {}  # signature -> [source id, atlas coords]
static var _used := 0  # slots taken on the last page
static var _saved := -1  # slots when the atlas was last read from or written to disk (-1: not read yet)
static var disk := true  # keep the atlas on disk between runs
static var _named := {}  # Terrain.name -> Terrain (res://Terrain): what a concealed trap looks like
static var _wash_set: TileSet  # a white tile, an alternative per height level modulated to its wash
static var _wash_alt := {}  # height - height_flat -> its alternative

var map: TileMapLayer  # the logic grid: its cells' "terrain" custom data, as every rule reads it
var heights: Dictionary = {}  # Battle.heights (shared, not copied)
var plain: Dictionary[Vector2i, bool] = {}  # world cells with a height but no art: Overlay still draws their cliff lines (LookTuning.overlay_heights off)
var shades: TileMapLayer  # height edges' shadows (TileCompose.cliff_layers), black at their alpha, over the ground
var rims: TileMapLayer  # ...and their lit rims, added (an additive material): a height edge never multiplies the ground tiles to compose
var wash: TileMapLayer  # the height wash (LookTuning.height_step) on the world grid, a static tile a cell, over the ground (overlay_heights off)
var touched := 0  # display cells the last flush() recomposed (a test reads)
var composed := 0  # signatures the last flush() had to compose (the rest were in the atlas)
var _pending: Dictionary[Vector2i, bool] = {}
var _queued := false
var _fp := {}  # TileLook -> its fingerprint, for this layer's life


# Whether battles draw it: the knob, and a screen to draw on (headless test runs never compose; a test calls setup() itself).
static func wanted() -> bool:
	return LookTuning.current().ground_layer and DisplayServer.get_name() != "headless"


# The Ground layer for `m`, placed just over it and composed now. `h`: the battle's heights.
static func over(m: TileMapLayer, h: Dictionary) -> GroundLayer:
	var g := GroundLayer.new()
	g.name = &"Ground"
	g.setup(m, h)
	return g


func setup(m: TileMapLayer, h: Dictionary) -> void:
	map = m
	heights = h
	if _slots.size() > MAX_SLOTS:
		forget()
	if _saved < 0 and disk:
		load_cache()
	tile_set = _tileset()
	texture_filter = m.texture_filter
	position = -Vector2(m.tile_set.tile_size) / 2.0
	if get_parent() == null:
		m.add_child(self)  # the map's child: drawn over it and under whatever comes after it (the Overlay, the units), wherever that's put
	if shades == null:
		shades = _child(&"Shades", Vector2.ZERO)
		rims = _child(&"Rims", Vector2.ZERO)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		rims.material = add
	if not LookTuning.current().overlay_heights:
		_lay_wash()
	for c in m.get_used_cells():
		for t in TOUCH:
			_pending[c + t] = true
	flush()


# The wash: Overlay._heights' per-frame rects as a static layer (the same colours, on art and plain ground alike).
func _lay_wash() -> void:
	if wash == null:
		wash = _child(&"Wash", -position)
		wash.tile_set = _wash_tiles()
	wash.clear()
	var lt := LookTuning.current()
	for c: Vector2i in heights:
		var dh: int = heights[c] - lt.height_flat
		if dh != 0:
			wash.set_cell(c, 0, Vector2i.ZERO, _wash_level(dh))


func _child(n: StringName, at: Vector2) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = n
	l.tile_set = tile_set
	l.texture_filter = texture_filter
	l.position = at
	add_child(l)
	return l


static func _wash_tiles() -> TileSet:
	if _wash_set == null:
		var T := TileCompose.TILE
		_wash_set = TileSet.new()
		_wash_set.tile_size = Vector2i(T, T)
		var img := Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		var src := TileSetAtlasSource.new()
		src.texture = ImageTexture.create_from_image(img)
		src.texture_region_size = Vector2i(T, T)
		_wash_set.add_source(src, 0)
		src.create_tile(Vector2i.ZERO)
		_wash_alt.clear()
	return _wash_set


static func _wash_level(dh: int) -> int:
	if not _wash_alt.has(dh):
		var lt := LookTuning.current()
		var src := _wash_tiles().get_source(0) as TileSetAtlasSource
		var alt := src.create_alternative_tile(Vector2i.ZERO)
		src.get_tile_data(Vector2i.ZERO, alt).modulate = Color(1, 1, 1, lt.height_step * dh) if dh > 0 else Color(0, 0, 0, lt.height_step * -dh)
		_wash_alt[dh] = alt
	return _wash_alt[dh]


# Battle.painted: c changed; its 4 display cells recompose at the end of the frame (a fill of many cells composes once).
func repaint(c: Vector2i) -> void:
	for t in TOUCH:
		_pending[c + t] = true
	if not _queued:
		_queued = true
		flush.call_deferred()


# Recomposes every pending display cell now.
func flush() -> void:
	_queued = false
	touched = _pending.size()
	composed = 0
	for d in _pending:
		var looks := []
		var any := false
		for k in 4:
			var lk := look_of(d + CORNERS[k])
			looks.append(lk)
			any = any or lk != null
		if not any:
			erase_cell(d)
			shades.erase_cell(d)
			rims.erase_cell(d)
			continue
		var s := _sig(looks, d)
		var at: Array = _slot(s[0], looks, s[1], s[2])
		set_cell(d, at[0], at[1])
		if s[3] == 0:
			shades.erase_cell(d)
			rims.erase_cell(d)
		else:
			var top: TileLook = null
			for lk: TileLook in looks:
				if lk and (top == null or TileCompose._before(top, lk)):
					top = lk
			var cl: Array = _cliff_slots(top, s[3])
			shades.set_cell(d, cl[1][0], cl[1][1])
			rims.set_cell(d, cl[0][0], cl[0][1])
	for d in _pending:  # world cell d is the BR corner of display cell d: each pending world cell checked once
		if heights.has(d) and look_of(d) == null:
			plain[d] = true
		else:
			plain.erase(d)
	_pending.clear()
	_upload()


# The art a world cell shows: its terrain's, or for a concealed one the art of what it looks like (no tell); null: none (the map's tile).
func look_of(c: Vector2i) -> TileLook:
	var d := map.get_cell_tile_data(c)
	var t: Terrain = d.get_custom_data("terrain") if d else null
	if t == null:
		return null
	if t.looks_like != &"" and t.concealment > 0:
		t = named(t.looks_like, t)
	return t.art


# The shipped terrain called `n` (Terrain.name), else `fallback`.
static func named(n: StringName, fallback: Terrain = null) -> Terrain:
	if _named.is_empty():
		for f in DirAccess.get_files_at("res://Terrain"):
			if f.ends_with(".tres") or f.ends_with(".tres.remap"):
				var t: Terrain = load("res://Terrain/" + f.trim_suffix(".remap"))
				if t and not _named.has(StringName(t.name)):
					_named[StringName(t.name)] = t
	return _named.get(n, fallback)


# What a display cell draws, as a string: equal signatures draw alike, so one composition serves them all.
func signature(d: Vector2i) -> String:
	var looks := []
	for k in 4:
		looks.append(look_of(d + CORNERS[k]))
	var s := _sig(looks, d)
	return "%s|%d" % [s[0], s[3]]


func _sig(looks: Array, d: Vector2i) -> Array:  # [ground signature, window, variant, height mask (its own layers)]
	var M := TileCompose.macro_size()
	var lt := LookTuning.current()
	var window := Vector2i(posmod(d.x, M), posmod(d.y, M))
	var variant := TileCompose.h3(lt.ground_seed, d.x, d.y) % maxi(1, lt.ground_variants)
	var hs := PackedInt32Array()
	var low := 1 << 30
	for k in 4:
		var h: int = heights.get(d + CORNERS[k], lt.height_flat)
		hs.append(h)
		low = mini(low, h)
	var hb := 0
	for k in 4:
		if hs[k] > low and looks[k]:  # a rim only where art is drawn (a plain corner's cliff is Overlay's line)
			hb |= 1 << k
	var parts := PackedStringArray()
	for lk: TileLook in looks:
		parts.append(_fingerprint(lk) if lk else "-")
	return ["%s|%d,%d|%d" % ["/".join(parts), window.x, window.y, variant], window, variant, hb]


# A look's identity for the cache: its key plus every setting of its parts (an edited part draws anew).
func _fingerprint(lk: TileLook) -> String:
	if not _fp.has(lk):
		var bits := [lk.key(), lk.priority, lk.variation]
		for p: TilePart in lk.parts + [lk.edge_part()]:
			for pr in p.get_property_list():
				if pr.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
					bits.append(p.get(pr.name))
		_fp[lk] = "%s#%x" % [lk.key(), hash(str(bits))]
	return _fp[lk]


# The atlas slot of a ground signature, composing it (all its frames) the first time it's seen.
func _slot(sig: String, looks: Array, window: Vector2i, variant: int) -> Array:
	if _slots.has(sig):
		return _slots[sig]
	composed += 1
	var n := 1
	var fps := LookTuning.current().ground_glow_fps
	for lk: TileLook in looks:
		if lk:
			n = maxi(n, TileCompose.frames(lk))
			for p in lk.parts:
				if p.kind == &"liquid" and p.frames > 1:
					fps = p.fps
	n = mini(n, PAGE)
	var frames: Array[Image] = []
	for f in n:
		frames.append(TileCompose.compose_open(looks, window, variant, 0, f))
	_slots[sig] = _put(frames, fps)
	return _slots[sig]


# [rim slot, shade slot] of a height mask under `top`'s edge and cliff parts.
func _cliff_slots(top: TileLook, hb: int) -> Array:
	var cp := TileCompose.cliff_of(top)
	var sig := "cliff|%s|%d,%d,%s|%d" % [_fingerprint(top), cp.rim, cp.face, cp.shadow, hb]
	if not _slots.has(sig):
		composed += 1
		var im := TileCompose.cliff_layers(top.edge_part(), cp, hb)
		_slots[sig] = [_put([im[0]], 0.0), _put([im[1]], 0.0)]
	return _slots[sig]


# Lays frames in a row on the last page (a new page when full): [source id, atlas coords], animated when more than one.
static func _put(frames: Array[Image], fps: float) -> Array:
	var n := frames.size()
	if _pages.is_empty():
		_new_page()
	if (_used % PAGE) + n > PAGE:
		_used = ceili(float(_used) / PAGE) * PAGE  # a run of frames stays on one row
	if _used + n > PAGE * PAGE:
		_new_page()
	var page := _pages.size() - 1
	var at := Vector2i(_used % PAGE, _used / PAGE)
	var T := TileCompose.TILE
	for f in n:
		_pages[page].blit_rect(frames[f], Rect2i(0, 0, T, T), (at + Vector2i(f, 0)) * T)
	var src := _tiles.get_source(_sources[page]) as TileSetAtlasSource
	src.create_tile(at)
	if n > 1:
		src.set_tile_animation_frames_count(at, n)
		for f in n:
			src.set_tile_animation_frame_duration(at, f, 1.0 / maxf(fps, 0.1))
	_used += n
	_dirty_pages[page] = true
	return [_sources[page], at]


static func _tileset() -> TileSet:
	if _tiles == null:
		_tiles = TileSet.new()
		_tiles.tile_size = Vector2i(TileCompose.TILE, TileCompose.TILE)
	return _tiles


static func _new_page() -> void:
	var T := TileCompose.TILE
	var img := Image.create_empty(PAGE * T, PAGE * T, false, Image.FORMAT_RGBA8)
	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(img)
	src.texture_region_size = Vector2i(T, T)
	_pages.append(img)
	_sources.append(_tileset().add_source(src))
	_used = 0


static func _upload() -> void:
	for p in _dirty_pages:
		var src := _tiles.get_source(_sources[p]) as TileSetAtlasSource
		(src.texture as ImageTexture).update(_pages[p])
	_dirty_pages.clear()


func _exit_tree() -> void:
	if disk:
		save_cache()


# What a cached atlas was drawn by: the engine, the composer's code and knobs, the ramps. Any change: the cache is ignored.
static func _version() -> String:
	var bits := [Engine.get_version_info().string, TileCompose.TILE, TileCompose.knobs()]
	for f in ["res://Scripts/Tiles/GroundLayer.gd", "res://Scripts/Tiles/TileCompose.gd"] + Array(TileCompose.RAMP_FILES):
		bits.append(FileAccess.get_md5(f))
	return "%x" % hash(str(bits))


# Writes the shared atlas to CACHE when it has grown since last read or written (a battle leaving: never at load).
static func save_cache() -> void:
	if _slots.size() == _saved or _tiles == null:
		return
	var pages := []
	for p in _pages.size():
		var src := _tiles.get_source(_sources[p]) as TileSetAtlasSource
		var tiles := []
		for i in src.get_tiles_count():
			var at := src.get_tile_id(i)
			var n := src.get_tile_animation_frames_count(at)
			tiles.append([at, n, src.get_tile_animation_frame_duration(at, 0) if n > 1 else 0.0])
		pages.append({id = _sources[p], data = _pages[p].get_data(), tiles = tiles})
	DirAccess.make_dir_recursive_absolute(CACHE.get_base_dir())
	var f := FileAccess.open(CACHE, FileAccess.WRITE)
	if f:
		f.store_var({version = _version(), used = _used, slots = _slots, pages = pages})
		_saved = _slots.size()


# Reads CACHE into an empty shared atlas, when it was drawn by this version.
static func load_cache() -> void:
	_saved = 0
	if not _slots.is_empty() or not FileAccess.file_exists(CACHE):
		return
	var f := FileAccess.open(CACHE, FileAccess.READ)
	var v: Variant = f.get_var() if f else null
	if not (v is Dictionary and v.get("version") == _version()):
		return
	var T := TileCompose.TILE
	for pg: Dictionary in v.pages:
		var img := Image.create_from_data(PAGE * T, PAGE * T, false, Image.FORMAT_RGBA8, pg.data)
		var src := TileSetAtlasSource.new()
		src.texture = ImageTexture.create_from_image(img)
		src.texture_region_size = Vector2i(T, T)
		_pages.append(img)
		_sources.append(_tileset().add_source(src, pg.id))
		for t: Array in pg.tiles:
			src.create_tile(t[0])
			if t[1] > 1:
				src.set_tile_animation_frames_count(t[0], t[1])
				for k in t[1]:
					src.set_tile_animation_frame_duration(t[0], k, t[2])
	_slots = v.slots
	_used = v.used
	_saved = _slots.size()


# Drops the shared atlas (layers drawing from it go blank until set up again): after art changes in place, or when it's full.
static func forget() -> void:
	_tiles = null
	_pages.clear()
	_sources.clear()
	_dirty_pages.clear()
	_slots.clear()
	_used = 0
	_saved = -1
	_named.clear()


# How many signatures the shared atlas holds.
static func slots() -> int:
	return _slots.size()
