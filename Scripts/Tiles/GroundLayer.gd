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
# wt2-dress (docs/plans/wt2-dress.md): a cell's look is dressed by the tags of its view (its terrain's and its layers': a flooded
# cell is wet, so Sheen; TileCompose.dress, tiles.d/20-dress.json); layers with art of their own (Flood) draw on the Over ?? child
# through the same masks, alpha by depth, animated as TileSet frames; heights draw as a wash (with shadows) and rims on the dual grid
# too, every level step through the masks (no square grid), for art and plain ground alike; a mask variant by cell hash.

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
static var _cliffs := {}  # edge / cliff part / bits / mask variant -> [rim, shade] (_cliff())
static var _plain_cliff: TilePart  # the cliff of ground with no art (TileCompose's default)
static var _solids := {}  # level / height_step -> a tile of its wash (_solid())
static var _alts := {}  # (source, atlas coords, alpha in 32nds) -> its alternative tile (_alt()): an Over tile's depth

var map: TileMapLayer  # the logic grid: its cells' "terrain" custom data, as every rule reads it
var heights: Dictionary = {}  # Battle.heights (shared, not copied)
var stacks: Dictionary = {}  # Battle.layers (shared, not copied): cell -> its layers, top first; their tags dress the look, their art draws on Over
var wash: TileMapLayer  # the height wash (LookTuning.height_step) on the dual grid: each level through the masks, with each step's shadow, over the ground (overlay_heights off)
var over_layer: TileMapLayer  # Over ??: layers with art (Flood) through the same masks, alpha by depth (LookTuning over_*), animated as TileSet frames
var rims: TileMapLayer  # ...and their lit rims, added (an additive material): a height edge never multiplies the ground tiles to compose
var _clip: FogMask.Clip  # Over's parent: lays the cells Over may show (clip_children; FogMask.lay)
var _seen: Variant = null  # Dictionary of cells Over may show (Overlay.fog_of_war's sight), or null: all of the map
var touched := 0  # display cells the last flush() recomposed (a test reads)
var composed := 0  # signatures the last flush() had to compose (the rest were in the atlas)
var _pending: Dictionary[Vector2i, bool] = {}
var _step_keys := {}  # top look (or null) -> [its steps' signature prefix, edge, cliff part], for this layer's life
var _washes := {}  # height - height_flat -> its whole-cell wash slot, for this layer's life
var _looks := {}  # world cell -> look_of(), for one flush (each is a corner of 4 display cells)
var _overs := {}  # world cell -> over_of(), likewise
var _queued := false
var _drain: Node  # the Drain at work, while a queue() is
var _fp := {}  # TileLook -> its fingerprint, for this layer's life
var _keys := {}  # TileLook -> its key(), likewise


# Whether battles draw it: the knob, and a screen to draw on (headless test runs never compose; a test calls setup() itself).
static func wanted() -> bool:
	return LookTuning.current().ground_layer and DisplayServer.get_name() != "headless"


# The Ground layer for `m`, placed just over it and composed now. `h`: the battle's heights.
static func over(m: TileMapLayer, h: Dictionary, st: Dictionary = {}) -> GroundLayer:
	var g := GroundLayer.new()
	g.name = &"Ground"
	g.setup(m, h, st)
	return g


func setup(m: TileMapLayer, h: Dictionary, st: Dictionary = {}) -> void:
	map = m
	heights = h
	stacks = st
	_washes.clear()  # (slots of an atlas that may since have been forgotten)
	if _slots.size() > MAX_SLOTS:
		forget()
	if _saved < 0 and disk:
		load_cache()
	tile_set = _tileset()
	texture_filter = m.texture_filter
	position = -Vector2(m.tile_set.tile_size) / 2.0
	if get_parent() == null:
		m.add_child(self)  # the map's child: drawn over it and under whatever comes after it (the Overlay, the units), wherever that's put
	if rims == null:
		wash = _child(&"Wash", Vector2.ZERO)
		rims = _child(&"Rims", Vector2.ZERO)
		_clip = FogMask.Clip.new(&"OverClip")  # Over shows only where its viewer sees (show_only()): a layer laid out of sight isn't drawn there
		add_child(_clip)  # last: water lies over the banks' rims
		over_layer = _child(&"Over", Vector2.ZERO)
		over_layer.reparent(_clip, false)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		rims.material = add
	for l in [wash, rims, over_layer]:
		l.tile_set = tile_set  # (the shared atlas may have started over since they were made)
	for c in m.get_used_cells():
		for t in TOUCH:
			_pending[c + t] = true
	flush()
	show_only(_seen)


func _child(n: StringName, at: Vector2) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = n
	l.tile_set = tile_set
	l.texture_filter = texture_filter
	l.position = at
	add_child(l)
	return l


# Over (layers laid on the ground) shows only on `cells` (a Dictionary: cell -> anything; the fog of war's sight), or on the whole map (null):
# ground out of sight shows what was last seen of it (Overlay's memory), and ground never seen shows no layer laid there since.
# The clip's shape (FogMask.lay): the whole map, or the cells in sight with the ground's soft edge, as the complement of the cells out of
# sight so it meets Overlay's memory of them, laid through the same masks, exactly.
func show_only(cells: Variant) -> void:
	_seen = cells
	if cells == null:  # all of the map: no clip (asked every frame where sight isn't limited)
		if _clip.clip_children != CanvasItem.CLIP_CHILDREN_DISABLED:
			_clip.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
			_clip.tiles.clear()
			_clip.queue_redraw()
		return
	_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	FogMask.lay(_clip, map.get_used_rect(), cells, true, true)


# Battle.painted: c changed; its 4 display cells recompose at the end of the frame (a fill of many cells composes once).
func repaint(c: Vector2i) -> void:
	for t in TOUCH:
		_pending[c + t] = true
	if not _queued:
		_queued = true
		flush.call_deferred()


# Cells whose ground was laid out of band (the Meadows' chunks as they stream in; docs/plans/wt4-scale.md): their 4 display cells each
# compose over the next frames, ground_slice_ms of each, so a chunk never holds a frame (tileparts 3: under 30 ms a chunk on the target).
func queue(cells: Array) -> void:
	for c: Vector2i in cells:
		for t in TOUCH:
			_pending[c + t] = true
	if _drain == null and not _pending.is_empty():
		_drain = Drain.new()
		_drain.layer = self
		add_child(_drain)


# A child that runs only while a queue() is being drained (the layer itself has no _process: a battle with nothing queued costs no CPU a frame).
class Drain extends Node:
	var layer: GroundLayer

	func _process(_dt: float) -> void:
		layer.flush(LookTuning.current().ground_slice_ms)
		if layer._pending.is_empty():
			layer._drain = null
			queue_free()


# Recomposes every pending display cell now; with `budget` (ms), as many as fit in it (at least one), the rest left pending (queue()'s).
func flush(budget := 0.0) -> void:
	_queued = false
	var t0 := Time.get_ticks_usec()
	var todo: Array = _pending.keys()
	var done := 0
	touched = todo.size()
	composed = 0
	var lt := LookTuning.current()
	for d in todo:
		if budget > 0.0 and done > 0 and (Time.get_ticks_usec() - t0) / 1000.0 > budget:
			break
		done += 1
		_pending.erase(d)
		var looks := []
		var any := false
		for k in 4:
			var c: Vector2i = d + CORNERS[k]
			if not _looks.has(c):
				_looks[c] = look_of(c)
			var lk: TileLook = _looks[c]
			looks.append(lk)
			any = any or lk != null
		var mv := mask_variant(d)
		if any:
			var s := _sig(looks, d)
			var at: Array = _slot(s[0], looks, s[1], s[2], s[4])
			set_cell(d, at[0], at[1])
		else:
			erase_cell(d)
		if lt.overlay_heights:
			_lay(wash, d, null)
			_lay(rims, d, null)
		else:
			var hl: Array = _height_slots(d, looks, mv)
			_lay(wash, d, hl[0])
			_lay(rims, d, hl[1])
		_lay(over_layer, d, _over_slot(d))
	_looks.clear()
	_overs.clear()
	_upload()


func _lay(l: TileMapLayer, d: Vector2i, at: Variant) -> void:
	if at == null:
		l.erase_cell(d)
	else:
		l.set_cell(d, at[0], at[1], at[2] if at.size() > 2 else 0)


# Display cell d's mask variant (TileCompose.masks_v), by its hash: never Battle.rng.
static func mask_variant(d: Vector2i) -> int:
	return TileCompose.h3(LookTuning.current().ground_seed + 0x51ED, d.x, d.y) % TileCompose.mask_variants()


# The art a world cell shows: its terrain's, or for a concealed one the art of what it looks like (no tell); null: none (the map's tile).
func look_of(c: Vector2i) -> TileLook:
	var d := map.get_cell_tile_data(c)
	var t: Terrain = d.get_custom_data("terrain") if d else null
	if t == null:
		return null
	if t.looks_like != &"" and t.concealment > 0:
		t = named(t.looks_like, t)
	if t.art == null:
		return null
	return TileCompose.dress_terrain(t, view_tags(c, t))


# The art a terrain shows with no map under it (a painter's cell: wt3-painter-preview): look_of's rule for a cell with no layers.
static func look_for(t: Terrain) -> TileLook:
	if t == null:
		return null
	if t.looks_like != &"" and t.concealment > 0:
		t = named(t.looks_like, t)
	return TileCompose.dress_terrain(t, t.tags)


# Display cell d's tile for corner looks (TL TR BL BR) with no map or scene: [atlas texture, its region in px] (the first frame). The shared atlas
# composes it once and keeps it, so a painter and a battle draw the one tile for one signature (docs/plans/wt3-painter-preview.md).
func tile_of(looks: Array, d: Vector2i) -> Array:
	if _saved < 0 and disk:
		load_cache()
	_tileset()
	var s := _sig(looks, d)
	var at: Array = _slot(s[0], looks, s[1], s[2], s[4])
	_upload()
	var T := TileCompose.TILE
	return [(_tiles.get_source(at[0]) as TileSetAtlasSource).texture, Rect2(Vector2(at[1]) * T, Vector2(T, T))]


# The signature tile_of lays for these corner looks at d (`signature` reads a map's).
func signature_of(looks: Array, d: Vector2i) -> String:
	return _sig(looks, d)[0]


# The tags a world cell's look is dressed by (TileCompose.dress): its terrain's, then each layer's laid on it (a soaking: wet), as
# Battle.terrain()'s view composes them. Left out: an illusion's and a concealed layer's (they fool or hide from some, not all), and a
# layer with art of its own (a Flood): it draws itself on Over, and its parts already carry its tags (Ripple is wet), the dresser's own
# rule (a part whose tag the look carries is skipped), so nothing is drawn twice under the water.
func view_tags(c: Vector2i, t: Terrain) -> Array[StringName]:
	var out: Array[StringName] = t.tags.duplicate()
	for l in stacks.get(c, []):
		var lt: Terrain = l.terrain
		if lt.concealment > 0 or &"illusion" in lt.tags or lt.art:
			continue
		for g in lt.tags:
			if g not in out:
				out.append(g)
	return out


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
	return s[0]


func _sig(looks: Array, d: Vector2i) -> Array:  # [ground signature, window, variant, 0 (heights: _height_slots), mask variant]
	var M := TileCompose.macro_size()
	var lt := LookTuning.current()
	var window := Vector2i(posmod(d.x, M), posmod(d.y, M))
	var variant := TileCompose.h3(lt.ground_seed, d.x, d.y) % maxi(1, lt.ground_variants)
	var parts := PackedStringArray()
	var mixed := false
	for lk: TileLook in looks:
		parts.append(_fingerprint(lk) if lk else "-")
		mixed = mixed or lk != looks[0]
	var mv := mask_variant(d) if mixed else 0  # one look all round draws no mask
	return ["%s|%d,%d|%d|%d" % ["/".join(parts), window.x, window.y, variant, mv], window, variant, 0, mv]


# A look's key() (TileLook.key), kept for this layer's life as its fingerprint is ("" for none).
func _key(lk: Variant) -> String:
	if lk == null:
		return ""
	if not _keys.has(lk):
		_keys[lk] = (lk as TileLook).key()
	return _keys[lk]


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
func _slot(sig: String, looks: Array, window: Vector2i, variant: int, mv := 0) -> Array:
	if _slots.has(sig):
		return _slots[sig]
	composed += 1
	var n := 1
	var fps := LookTuning.current().ground_glow_fps
	for lk: TileLook in looks:
		if lk:
			n = maxi(n, TileCompose.frames(lk))
			for p in lk.parts:
				if p.kind == &"liquid" and p.frames > 1 or p.kind == &"decal" and p.animated():
					fps = p.fps
	n = mini(n, PAGE)
	_slots[sig] = _put(TileCompose.compose_frames(looks, window, variant, 0, range(n), true, mv, looks.map(_key)), fps)
	return _slots[sig]


# [wash and shadow, rim] slots (each null: nothing) of display cell d's corner heights: the lowest level's wash all over, each higher level's
# through the masks of the corners at or above it (TileCompose.masks_v, the top look's edge, else the soft default), so steps follow
# the ground's own edges and never a square grid; a rim and shadow at every step (cliff_layers), so a cell's height reads.
func _height_slots(d: Vector2i, looks: Array, mv: int) -> Array:
	var flat := LookTuning.current().height_flat
	var hs := PackedInt32Array([heights.get(d + CORNERS[0], flat), heights.get(d + CORNERS[1], flat), heights.get(d + CORNERS[2], flat), heights.get(d + CORNERS[3], flat)])
	if hs[0] == hs[1] and hs[0] == hs[2] and hs[0] == hs[3]:
		return [null if hs[0] == flat else _wash_slot(hs[0] - flat), null]
	var lv := {hs[0]: true, hs[1]: true, hs[2]: true, hs[3]: true}
	var levels: Array = lv.keys()
	levels.sort()
	var top: TileLook = null
	for lk: TileLook in looks:
		if lk and lk != top and (top == null or TileCompose._before(top, lk)):
			top = lk
	var st: Array = _step_keys.get(top, [])
	if st.is_empty():
		if _plain_cliff == null:
			_plain_cliff = TilePart.new()
		var e: TilePart = top.edge_part() if top else load(TileLook.EDGE_DEFAULT)
		var c := TileCompose.cliff_of(top) if top else _plain_cliff
		st = ["steps|%s/%d/%s/%d/%d|%d,%d,%s|%s|" % [e.id, e.noise_seed, e.rough, e.lumps, e.min_island, c.rim, c.face, c.shadow, LookTuning.current().height_step], e, c]
		_step_keys[top] = st
	var sk: String = st[0]
	var edge: TilePart = st[1]
	var cp: TilePart = st[2]
	var sig := sk + str(hs[0] - flat) + "," + str(hs[1] - flat) + "," + str(hs[2] - flat) + "," + str(hs[3] - flat) + "|" + str(mv)
	if not _slots.has(sig):
		composed += 1
		var T := TileCompose.TILE
		var all := Rect2i(0, 0, T, T)
		var w := _solid(levels[0] - flat).duplicate() as Image
		var rim := Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
		for i in range(1, levels.size()):
			var bits := 0
			for k in 4:
				if hs[k] >= levels[i]:
					bits |= 1 << k
			w.blit_rect_mask(_solid(levels[i] - flat), TileCompose.mask_image_v(edge, bits, mv), all, Vector2i.ZERO)
			var cl := _cliff(sk, edge, cp, bits + 16 * mv)
			rim.blend_rect(cl[0], all, Vector2i.ZERO)
			w.blend_rect(cl[1], all, Vector2i.ZERO)  # the step's shadow, on its low side: outside every higher level's mask
		_slots[sig] = [_put([w], 0.0), _put([rim], 0.0)]
	return _slots[sig]


# TileCompose.cliff_layers, kept: a step's rim and shade depend only on its mask (at most 16 x variants an edge and cliff part).
static func _cliff(sk: String, edge: TilePart, cp: TilePart, at: int) -> Array:
	var by: Dictionary = _cliffs.get_or_add(sk, {})
	if not by.has(at):
		by[at] = TileCompose.cliff_layers(edge, cp, at % 16, at / 16)
	return by[at]


static func _solid(dh: int) -> Image:  # a whole tile of one level's wash (kept)
	var k := "%d/%s" % [dh, LookTuning.current().height_step]
	if not _solids.has(k):
		var T := TileCompose.TILE
		_solids[k] = Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
		_solids[k].fill(_wash_colour(dh))
	return _solids[k]


static func _wash_colour(dh: int) -> Color:  # Overlay.height_shade's: white above height_flat, black below, clear at it
	var a := LookTuning.current().height_step * absi(dh)
	return Color(1, 1, 1, a) if dh > 0 else Color(0, 0, 0, a if dh < 0 else 0.0)


func _wash_slot(dh: int) -> Array:  # a whole cell at one level
	if _washes.has(dh):
		return _washes[dh]
	var sig := "wash|%d|%s" % [dh, LookTuning.current().height_step]
	if not _slots.has(sig):
		composed += 1
		var T := TileCompose.TILE
		var w := Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
		w.fill(_wash_colour(dh))
		_slots[sig] = _put([w], 0.0)
	_washes[dh] = _slots[sig]
	return _slots[sig]


# What world cell c's layers draw on Over: [the top layer with art's look, its alpha], or [] for none. Water (a Flood: depth) goes by its
# rank; any other layer by its look's alpha (fog thin, glass clear, leaves whole). An illusion draws as what it shows, for every viewer,
# as Overlay drew its look before it had art (wt2b-art); a concealed layer doesn't.
func over_of(c: Vector2i) -> Array:
	for l in stacks.get(c, []):
		var t: Terrain = l.terrain
		if t.art and t.concealment <= 0:
			var lt := LookTuning.current()
			if t.depth > 0:
				return [t.art, minf(lt.over_alpha + lt.over_step * maxi(l.rank - 1, 0), lt.over_max)]
			return [t.art, t.art.alpha]
	return []


# Display cell d's Over slot (null: nothing), as [source, atlas coords, alternative]: the corners' layer art through the masks of the corners
# holding any (the lowest priority first, a higher one through its own corners'), so water spreads with the ground's own soft edges; every
# frame of its animation laid in a row (TileSet frames: the GPU plays it, no CPU a frame). Depth is the tile's alpha, an alternative tile
# modulated to the mean of its corners' (quantised to 1/32): a depth step shades smoothly across the cell, and one composition serves all depths.
func _over_slot(d: Vector2i) -> Variant:
	var mv := 0  # water edges keep the base masks: Over composes every animation frame, so fewer signatures (wt2-dress perf)
	var cs := []
	var any := false
	var a := 0.0
	var n := 0
	for k in 4:
		var c: Vector2i = d + CORNERS[k]
		if not _overs.has(c):
			_overs[c] = over_of(c)
		var o: Array = _overs[c]
		cs.append(o)
		if not o.is_empty():
			any = true
			a += o[1]
			n += 1
	if not any:
		return null
	var M := TileCompose.macro_size()
	var window := Vector2i(posmod(d.x, M), posmod(d.y, M))
	var parts := PackedStringArray()
	for o: Array in cs:
		parts.append(_fingerprint(o[0]) if not o.is_empty() else "-")
	if parts[0] == parts[1] and parts[0] == parts[2] and parts[0] == parts[3]:
		mv = 0  # one layer all round draws no mask
	var sig := "over|%s|%d,%d|%d" % ["/".join(parts), window.x, window.y, mv]
	if not _slots.has(sig):
		composed += 1
		var by := {}
		for k in 4:
			if not cs[k].is_empty():
				by[parts[k]] = cs[k][0]
		var frames := 1
		var fps := LookTuning.current().ground_glow_fps
		for lk: TileLook in by.values():
			frames = maxi(frames, TileCompose.frames(lk))
			for p in lk.parts:
				if p.kind == &"liquid" and p.frames > 1 or p.kind == &"decal" and p.animated():
					fps = p.fps
		frames = mini(frames, PAGE)
		var looks := cs.map(func(o: Array) -> Variant: return null if o.is_empty() else o[0])  # (props too: a generator's pylon on its own cell)
		var imgs := TileCompose.compose_frames(looks, window, 0, 0, range(frames), true, mv, looks.map(_key))
		_slots[sig] = _put(imgs, fps)
	var at: Array = _slots[sig]
	return [at[0], at[1], _alt(at[0], at[1], roundi(a / n * 32.0))]


# The alternative of atlas tile `at` in source `src` modulated to alpha q/32 (made once; the atlas keeps them while it lives).
static func _alt(src: int, at: Vector2i, q: int) -> int:
	if q >= 32:
		return 0
	var k := Vector3i(src, at.x * 65536 + at.y, q)
	if not _alts.has(k):
		var s := _tiles.get_source(src) as TileSetAtlasSource
		var alt := s.create_alternative_tile(at)
		s.get_tile_data(at, alt).modulate = Color(1, 1, 1, q / 32.0)
		_alts[k] = alt
	return _alts[k]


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
	_alts.clear()
	_used = 0
	_saved = -1
	_named.clear()


# Warms the composer's caches while the game idles: what a first-ever battle's compose (the atlas not yet on disk) spends nearly all its
# time on is each look's macro noise, its whole-tile image at each macro window and variant (and animation frame), and each edge's masks;
# a signature's own compose is then native blits. Each shipped terrain with art in turn, grass first, ground_slice_ms of a frame at a time.
# The atlas itself is not composed here (which signatures a map needs is its own), so a battle composes in a few ms a thousand cells.
static var warmed := false  # prewarm() has begun
static var warmed_done := false  # ...and finished
static var warm_worst := 0.0  # the most ms of one frame the last prewarm() worked
static var warm_steps := 0  # the last prewarm()'s steps (a test reads)

static func prewarm(tree: SceneTree, budget_ms := -1.0) -> void:
	if warmed or not wanted():
		return
	warmed = true
	warmed_done = false
	warm_steps = 0
	warm_worst = 0.0
	var slice := budget_ms if budget_ms >= 0.0 else LookTuning.current().ground_slice_ms  # (a step may run past it: up to 3.7 ms)
	var lt := LookTuning.current()
	var M := TileCompose.macro_size()
	var from := Time.get_ticks_usec()
	await tree.process_frame  # (the work starts next frame: the screen that asked draws first)
	from = Time.get_ticks_usec()
	var shipped: Array[Terrain] = []  # (the shipped terrains loaded a file a step, and kept as named() has them)
	var files := DirAccess.get_files_at("res://Terrain")
	files.sort()
	for f in files:
		if f.ends_with(".tres") or f.ends_with(".tres.remap"):
			var t: Terrain = load("res://Terrain/" + f.trim_suffix(".remap"))
			if t and not _named.has(StringName(t.name)):
				_named[StringName(t.name)] = t
			if t and t.art:
				shipped.append(t)
			from = await _breathe(tree, from, slice)
	var base: TileLook = null
	var grass := named(&"Grass")
	if grass and grass.art:
		base = TileCompose.dress_terrain(grass, grass.tags)
	from = await _breathe(tree, from, slice)
	shipped.sort_custom(func(a: Terrain, b: Terrain): return (a.name != &"Grass") < (b.name != &"Grass"))
	var done := {}  # look key -> true: terrains share looks
	while not shipped.is_empty():
		var t: Terrain = shipped.pop_at(_next_warm(shipped))
		var lk := TileCompose.dress_terrain(t, t.tags)
		if done.has(lk.key()):
			continue
		done[lk.key()] = true
		var steps: Array[Callable] = []
		var g := lk.ground()
		if not TileCompose._macro.has(TileCompose.macro_key(g)):  # its noise in bands of rows: one look's is 50 ms whole
			var P := TileCompose.TILE * M
			var out := PackedByteArray()
			out.resize(P * P)
			for y in range(0, P, 4):
				steps.append(TileCompose.macro_rows.bind(g, out, y, mini(y + 4, P)))
			steps.append(TileCompose.put_macro.bind(g, out))
		for f in mini(TileCompose.frames(lk), PAGE):
			for w in M * M:
				for v in maxi(1, lt.ground_variants):
					steps.append(TileCompose.full.bind(lk, Vector2i(w % M, w / M), v, f))
		if TileCompose.has_props([lk]):  # its props' marks at each window and variant, 4 corners a step (a first battle's compose read them all cold)
			var key := lk.key()
			for w in M * M:
				for v in maxi(1, lt.ground_variants):
					steps.append(func(): for k in 4: TileCompose.prop_marks(lk, key, k, v, Vector2i(w % M, w / M)))
		var edge := lk.edge_part()
		for mv in TileCompose.mask_variants():
			if not TileCompose._masks.has(TileCompose.masks_key(edge, mv)):  # the 16 masks one at a time (a whole set is 40 ms)
				var set: Array[PackedByteArray] = []
				for bits in 16:
					steps.append(func(): set.append(TileCompose.mask_one(edge, mv, bits)))
				steps.append(TileCompose.put_masks.bind(edge, mv, set))
			for bits in 16:
				steps.append(TileCompose.mask_image_v.bind(edge, bits, mv))
		if base and lk != base and (lk.edge_part().halo > 0 or TileCompose.has_props([lk])):  # halo and prop marks, per corner pattern against grass
			for mv in TileCompose.mask_variants():
				for bits in range(1, 15):
					var cs := []
					for k in 4:
						cs.append(lk if bits & (1 << k) else base)
					steps.append(TileCompose.compose_frames.bind(cs, Vector2i.ZERO, 0, 0, [0], true, mv, cs.map(func(x: TileLook): return x.key())))
		for st in steps:
			st.call()
			warm_steps += 1
			from = await _breathe(tree, from, slice)
		from = await _breathe(tree, from, slice)
	warmed_done = true


# Which of the terrains left to warm goes next: the one warm_first() named earliest (the next battle's likely ground), else the first left.
static func _next_warm(left: Array[Terrain]) -> int:
	if left[0].name == &"Grass":
		return 0  # (every map's base: always first)
	var at := 0
	var best := 1 << 30
	for i in left.size():
		var rank: int = _first.get(left[i].resource_path, best)
		if rank < best:
			at = i
			best = rank
	return at


# The terrains (resource paths) the next battle likely draws, most wanted first (Scenario.terrains_in): the prewarm takes them next, before the rest.
# Asked again, the newest wins.
static func warm_first(paths: PackedStringArray) -> void:
	_first.clear()
	for p in paths:
		if not _first.has(p):
			_first[p] = _first.size()


static var _first := {}  # resource path -> its place in the order asked (warm_first())


# Lets the frame go once `slice` ms of it are spent (from: usec its work began); returns when the next one's work begins.
static func _breathe(tree: SceneTree, from: int, slice: float) -> int:
	var spent := (Time.get_ticks_usec() - from) / 1000.0
	if spent <= slice:
		return from
	warm_worst = maxf(warm_worst, spent)
	await tree.process_frame
	while _busy(tree):  # a scene change or a battle's own load: the work waits, its frames are not shared
		await tree.process_frame
	return Time.get_ticks_usec()


# A scene is being swapped in: the current one is not ready, or it came within the last 30 frames (its own load and first draws).
static func _busy(tree: SceneTree) -> bool:
	var sc := tree.current_scene
	if sc == null:
		return false  # (a sim or tool with no current scene)
	if not sc.is_node_ready():
		return true
	if sc.get_instance_id() != _scene_id:
		_scene_id = sc.get_instance_id()
		_scene_from = Engine.get_frames_drawn()
	return Engine.get_frames_drawn() - _scene_from < 30


static var _scene_id := 0
static var _scene_from := 0


# The shipped terrains with art, in a fixed order.
static func _shipped() -> Array[Terrain]:
	named(&"")  # (fills _named)
	var out: Array[Terrain] = []
	var names := _named.keys()
	names.sort()
	for n in names:
		var t: Terrain = _named[n]
		if t.art:
			out.append(t)
	return out


# How many signatures the shared atlas holds.
static func slots() -> int:
	return _slots.size()
