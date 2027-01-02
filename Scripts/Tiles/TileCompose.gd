class_name TileCompose
extends RefCounted

# Parts -> pixels (docs/plans/tileparts.md 2.1, 2.4), the runtime twin of Util/tileforge.py, held at 0 px parity by
# Tests/tilecompose_test.gd against the reference sheets tileforge writes (Assets/tiles/ref/). Change one side, change both,
# op for op: all maths is + - * / on doubles and 32-bit integer hashes (no trig, no libm, no Battle.rng), and noise that feeds a
# threshold goes through snap() (folk.snap's rule), so every platform draws the same pixels.
# Pure and static: caches (macro textures, masks, lattices) are keyed by the settings that shape them.

const TILE := 32  # px a tile (Assets/tiles/tiles.json "tile")
const SNAP := 1e6
const INSIDE := 1e-9
const M32 := 0xFFFFFFFF
const MARK := 5  # ints a halo or prop mark takes in its PackedInt32Array: byte index, r, g, b, weight (0: set)
const RAMP_FILES: Array[String] = ["res://Assets/parts/ramps.json", "res://Assets/tiles/ramps.json"]  # tile families last: they win a clash
static var jitter := float(OS.get_environment("TILE_JITTER"))  # a test hook: every noise value nudged by this much first

static var _knobs := {}
static var _ramps := {}
static var _lattice := {}
static var _macro := {}
static var _masks := {}
static var _mask_images := {}
static var _grid_masks := {}  # grid edges' look masks (look_mask)
static var _halos := {}  # (edges, masks) -> halo marks (compose_frames)
static var _props := {}  # [look key, corner, variant, window] -> prop marks (prop_marks)
static var _full := {}  # look key / window / variant / frame -> Image: a field's cells recompose from these by native blits


# ---- data ----
static func knobs() -> Dictionary:
	if _knobs.is_empty():
		_knobs = JSON.parse_string(FileAccess.get_file_as_string("res://Assets/tiles/tiles.json"))
		var d := "res://Assets/tiles/tiles.d"
		var names := Array(DirAccess.get_files_at(d)) if DirAccess.dir_exists_absolute(d) else []
		names.sort()
		for f: String in names:
			if f.ends_with(".json"):
				_merge(_knobs, JSON.parse_string(FileAccess.get_file_as_string(d + "/" + f)))
	return _knobs


static func _merge(a: Dictionary, b: Dictionary) -> void:
	for k in b:
		if b[k] is Dictionary and a.get(k) is Dictionary:
			_merge(a[k], b[k])
		else:
			a[k] = b[k]


static func macro_size() -> int:
	return int(knobs()["macro"])


# "family.name" -> its tones dark to light, each [r, g, b].
static func ramps() -> Dictionary:
	if _ramps.is_empty():
		for f in RAMP_FILES:
			var mats: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(f))["materials"]
			for fam: String in mats:
				for n: String in mats[fam]:
					var tones := []
					for h: String in mats[fam][n]:
						var c := Color.html(h)
						tones.append([c.r8, c.g8, c.b8])
					_ramps["%s.%s" % [fam, n]] = tones
	return _ramps


static func ramp(part: TilePart, slot: StringName, look: TileLook) -> Array:
	var n := String(part.ramp_for(slot, look.ramps))
	if n.begins_with("#") and Color.html_is_valid(n):  # a hex said as a tint (TileOps): dyed into a ramp, as folk dyes (PartOps.dye_ramp)
		return PartOps.dye_ramp(Color.html(n)).map(func(c: Color) -> Array: return [c.r8, c.g8, c.b8])
	assert(ramps().has(n), "tile part %s: slot %s names ramp %s, in no ramps file" % [part.id, slot, n])
	return ramps().get(n, [[255, 0, 255]])


# ---- maths, op for op with tileforge.py ----
static func snap(x: float) -> float:
	var q := floorf((x + jitter) * SNAP + 0.5) / SNAP
	return q - INSIDE if q > 0.0 else (q + INSIDE if q < 0.0 else q)


static func _mix(h: int, x: int) -> int:
	return ((h ^ (x & M32)) * 16777619) & M32


static func _fin(h: int) -> int:
	h ^= h >> 15
	h = (h * 0x2C1B3C6D) & M32
	h ^= h >> 12
	h = (h * 0x297A2D39) & M32
	h ^= h >> 15
	return h


static func h3(a: int, b: int, c: int) -> int:
	return _fin(_mix(_mix(_mix(2166136261, a), b), c))


static func h4(a: int, b: int, c: int, d: int) -> int:
	return _fin(_mix(_mix(_mix(_mix(2166136261, a), b), c), d))


static func _grid(seed: int, cells: int) -> PackedFloat64Array:  # the lattice's values, unit(h32(seed, i, j)) at j * cells + i
	var k := "%d/%d" % [seed, cells]
	if not _lattice.has(k):
		var g := PackedFloat64Array()
		g.resize(cells * cells)
		for j in cells:
			for i in cells:
				g[j * cells + i] = h3(seed, i, j) / 4294967296.0
		_lattice[k] = g
	return _lattice[k]


static func noise(seed: int, cells: int, gx: float, gy: float) -> float:
	var g := _grid(seed, cells)
	var i := int(floorf(gx))
	var j := int(floorf(gy))
	var fx := gx - i
	var fy := gy - j
	var i0 := posmod(i, cells)
	var i1 := posmod(i + 1, cells)
	var j0 := posmod(j, cells)
	var j1 := posmod(j + 1, cells)
	var sx := fx * fx * (3.0 - 2.0 * fx)
	var sy := fy * fy * (3.0 - 2.0 * fy)
	var a := g[j0 * cells + i0]
	var b := g[j0 * cells + i1]
	var c := g[j1 * cells + i0]
	var d := g[j1 * cells + i1]
	return (a * (1.0 - sx) + b * sx) * (1.0 - sy) + (c * (1.0 - sx) + d * sx) * sy


# ---- parts ----
# The ground part's periodic macro texture: a tone index per px, P x P (P = TILE * MACRO).
static func macro_key(g: TilePart) -> String:
	return "%s/%d/%d/%d/%s/%s" % [g.id, g.noise_seed, g.scale, g.octaves, g.gain, g.cuts]


static func macro_tones(g: TilePart) -> PackedByteArray:
	var key := macro_key(g)
	if _macro.has(key):
		return _macro[key]
	var out := PackedByteArray()
	out.resize(TILE * macro_size() * TILE * macro_size())
	macro_rows(g, out, 0, TILE * macro_size())
	_macro[key] = out
	return out


# Rows y0 up to y1 of g's macro tones into out (P x P bytes): macro_tones() in one go, GroundLayer.prewarm() in bands (put_macro() keeps it).
static func macro_rows(g: TilePart, out: PackedByteArray, y0: int, y1: int) -> void:
	var P := TILE * macro_size()
	for y in range(y0, y1):
		for x in P:
			var v := 0.0
			var amp := 1.0
			var tot := 0.0
			var cells := g.scale
			for o in g.octaves:
				v += amp * noise(g.noise_seed + o * 101, cells, (x + 0.5) * cells / P, (y + 0.5) * cells / P)
				tot += amp
				amp *= g.gain
				cells *= 2
			v = snap(v / tot)
			var k := 0
			for c in g.cuts:
				if v >= c:
					k += 1
			out[y * P + x] = k


static func put_macro(g: TilePart, out: PackedByteArray) -> void:
	_macro[macro_key(g)] = out


# The 16 dual-grid masks of an edge profile, bits TL=1 TR=2 BL=4 BR=8, each TILE*TILE bytes (1 inside). A px samples
# x / (TILE - 1), so a mask's edge column is exactly its neighbour's: masks meet with no step.
static func masks(edge: TilePart) -> Array[PackedByteArray]:
	return masks_v(edge, 0)


# Key of an edge's 16 masks at mask variant mv in the cache.
static func masks_key(edge: TilePart, mv: int) -> String:
	if mv <= 0:
		return "%s/%d/%s/%d/%d%s" % [edge.id, edge.noise_seed, edge.rough, edge.lumps, edge.min_island, _bleed_key(edge)]
	return "%s/%d/%s/%d/%d%s/v%d" % [edge.id, edge.noise_seed, edge.rough, edge.lumps, edge.min_island, _bleed_key(edge), mv]


static func _bleed_key(edge: TilePart) -> String:  # (a mask cache key part only when the edge pushes its boundary: older keys unchanged)
	return "" if edge.bleed == 0.0 else "/b%s" % edge.bleed


# One of the 16 masks (bits TL=1 TR=2 BL=4 BR=8) of an edge at mask variant mv (0: the plain one); masks_v() is 16 of these,
# GroundLayer.prewarm() one at a time (about 2.6 ms each).
static func mask_one(edge: TilePart, mv: int, bits: int) -> PackedByteArray:
	var n := edge.lumps
	var tl := bits & 1
	var tr := (bits >> 1) & 1
	var bl := (bits >> 2) & 1
	var br := (bits >> 3) & 1
	var vary := float(knobs().get("mask_vary", 0.2))
	var vs := edge.noise_seed + 7919 * mv
	var m := PackedByteArray()
	m.resize(TILE * TILE)
	for y in TILE:
		var v := float(y) / (TILE - 1)
		for x in TILE:
			var u := float(x) / (TILE - 1)
			var f := (tl * (1.0 - u) + tr * u) * (1.0 - v) + (bl * (1.0 - u) + br * u) * v
			f += edge.bleed
			f += (noise(edge.noise_seed, n, u * n, v * n) - 0.5) * edge.rough * 2.0
			if mv > 0:
				f += (noise(vs, n, u * n, v * n) - 0.5) * vary * 2.0 * (16.0 * u * (1.0 - u) * v * (1.0 - v))
			m[y * TILE + x] = 1 if snap(f) >= 0.5 else 0
	return despeckle(m, edge.min_island if mv <= 0 else maxi(edge.min_island, int(knobs().get("mask_min_island", 0))))


# Flips every 4-connected patch under `least` px that doesn't touch the border (the border is shared with the neighbour).
static func despeckle(m: PackedByteArray, least: int) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(TILE * TILE)
	var flips := PackedInt32Array()
	for y0 in TILE:
		for x0 in TILE:
			if seen[y0 * TILE + x0]:
				continue
			var val := m[y0 * TILE + x0]
			var stack := PackedInt32Array([y0 * TILE + x0])
			seen[y0 * TILE + x0] = 1
			var patch := PackedInt32Array()
			var edge := false
			while not stack.is_empty():
				var at := stack[stack.size() - 1]
				stack.resize(stack.size() - 1)
				patch.append(at)
				var x := at % TILE
				var y := at / TILE
				edge = edge or x == 0 or y == 0 or x == TILE - 1 or y == TILE - 1
				for nb: Vector2i in [Vector2i(x + 1, y), Vector2i(x - 1, y), Vector2i(x, y + 1), Vector2i(x, y - 1)]:
					if nb.x >= 0 and nb.x < TILE and nb.y >= 0 and nb.y < TILE:
						var ni := nb.y * TILE + nb.x
						if not seen[ni] and m[ni] == val:
							seen[ni] = 1
							stack.append(ni)
			if not edge and patch.size() < least:
				flips.append_array(patch)
	for at in flips:
		m[at] ^= 1
	return m


static func streak_dir(angle: int) -> Vector2i:  # integer steps across streaks: no trig
	match posmod(angle, 180):
		0: return Vector2i(0, 1)
		45: return Vector2i(1, 1)
		90: return Vector2i(1, 0)
		135: return Vector2i(1, -1)
	assert(false, "streak angle %d: a multiple of 45" % angle)
	return Vector2i(1, 1)


# Sheen / liquid: raises tones along diagonal streaks in world px (periodic over the macro texture).
static func streaks(tones: PackedByteArray, part: TilePart, window: Vector2i, frame: int, top: int, lift: int) -> void:
	var dir := streak_dir(part.angle)
	var per := part.period
	var P := TILE * macro_size()
	var shift := frame * per / part.frames if part.kind == &"liquid" else 0
	var cells := part.scale
	for y in TILE:
		var Y := window.y * TILE + y
		for x in TILE:
			var X := window.x * TILE + x
			var s := posmod(X * dir.x + Y * dir.y + shift, per)
			if s >= part.width:
				continue
			var gx := (posmod(X + shift, P) + 0.5) * cells / P
			var n := snap(noise(part.noise_seed, cells, gx, (Y + 0.5) * cells / P))
			if n < 1.0 - part.strength:
				continue
			var k := tones[y * TILE + x] + (lift if s == 0 else 1)
			tones[y * TILE + x] = k if k < top else top


const DECAL := {  # generator -> [dx, dy, tone]: tone indexes the decal's own ramp (0 darkest); tileforge.DECAL
	&"dot": [[0, 0, 2], [1, 0, 3], [0, 1, 2], [1, 1, 1], [0, 2, 0], [1, 2, 0]],
	&"tuft": [[0, 0, 3], [-1, 1, 2], [1, 1, 2], [0, 1, 2], [-2, 0, 3], [2, 0, 3], [0, 2, 1]],
	&"crack": [[0, 0, 0], [1, 1, 0], [2, 1, 0], [3, 2, 0], [1, 0, 2], [3, 1, 2]],
	&"flake": [[1, 0, 2], [0, 1, 2], [1, 1, 3], [2, 1, 2], [1, 2, 2], [3, 3, 1], [-1, -1, 1]],  # frost: a small rime star (wt2-dress)
	# wt2b-art (dx -2..3, dy -3..5 keep every mark inside the tile)
	&"blade": [[0, -3, 3], [0, -2, 3], [0, -1, 2], [0, 0, 2], [0, 1, 2], [0, 2, 1], [0, 3, 1], [-1, -1, 3], [-1, 0, 2], [-2, -2, 3],
		[-1, 2, 1], [1, 0, 3], [1, 1, 2], [2, -1, 3], [1, 3, 1], [-1, 3, 0], [1, 4, 0], [0, 4, 0]],  # tall grass: three leaning blades
	&"reed": [[0, -3, 0], [0, -2, 0], [0, -1, 2], [0, 0, 2], [0, 1, 1], [0, 2, 1], [0, 3, 1], [2, -2, 0], [2, -1, 0], [2, 0, 3],
		[2, 1, 2], [2, 2, 1], [2, 3, 1], [1, 4, 1], [-1, 1, 3], [-1, 2, 2], [-2, 0, 3], [3, 4, 1]],  # two stalks with dark heads, a leaf
	&"leaf": [[1, -1, 2], [0, 0, 2], [1, 0, 3], [2, 0, 2], [0, 1, 3], [1, 1, 2], [2, 1, 1], [-1, 1, 2], [0, 2, 1], [1, 2, 0]],  # a fallen leaf
	&"thorn": [[-2, 0, 0], [-1, 0, 1], [0, 1, 1], [1, 1, 0], [2, 2, 1], [3, 2, 0], [0, -1, 0], [1, -2, 1], [1, -3, 0], [0, 2, 0],
		[-1, 3, 1], [-2, 4, 0], [-1, -1, 3], [2, 1, 3], [0, 3, 3], [1, -1, 2]],  # a tangle of stems, pale thorns
	&"star": [[0, 0, 3], [1, 0, 2], [-1, 0, 2], [0, 1, 2], [0, -1, 2], [2, 0, 1], [-2, 0, 1], [0, 2, 1], [0, -2, 1]],  # a four-point sparkle
	&"pin": [[0, 0, 2]],  # wt9-starsky: one px, a faint star (a shape no wider than a px scatters over the whole tile)
	&"glint": [[0, 0, 3], [-1, -1, 1], [1, -1, 1], [-1, 1, 1], [1, 1, 1]],  # a star that twinkles: a diagonal cross, never a plus (the heal sigil's shape)
	&"bubble": [[0, -1, 3], [1, -1, 3], [-1, 0, 3], [2, 0, 1], [-1, 1, 2], [2, 1, 0], [0, 2, 1], [1, 2, 0]],  # a ring lit top-left
}


static func _set_px(px: PackedByteArray, x: int, y: int, c: Array) -> void:
	var i := (y * TILE + x) * 4
	px[i] = c[0]
	px[i + 1] = c[1]
	px[i + 2] = c[2]
	px[i + 3] = 255


static func _get_px(px: PackedByteArray, x: int, y: int) -> Array:
	var i := (y * TILE + x) * 4
	return [px[i], px[i + 1], px[i + 2]]


# One mark px (x, y) in colour c at weight w (256: set over, less: blended with what is there), as a size x size block; off the tile: skipped.
static func _mark(px: PackedByteArray, x: int, y: int, c: Array, w: int, s: int) -> void:
	for by in s:
		for bx in s:
			var X := x + bx
			var Y := y + by
			if X >= 0 and X < TILE and Y >= 0 and Y < TILE:
				_set_px(px, X, Y, c if w >= 256 else _blend(_get_px(px, X, Y), c, w))


static var _sprites := {}  # texture path | ramp size -> [dx, dy, tone] cells (sprite_cells)


# A hand-drawn sprite as marks in a ramp of n tones, [dx, dy, tone] from its centre: each px by its luma (299 587 114, integers: tileforge.sprite_cells),
# so a tint recolours it and it never leaves its ramp; px under half alpha are clear.
static func sprite_cells(tex: Texture2D, n: int) -> Array:
	var k := "%s|%d" % [tex.resource_path, n]
	if not _sprites.has(k):
		var img := tex.get_image()
		img.convert(Image.FORMAT_RGBA8)
		var w := img.get_width()
		var h := img.get_height()
		var d := img.get_data()
		var out := []
		for y in h:
			for x in w:
				var i := (y * w + x) * 4
				if d[i + 3] >= 128:
					out.append([x - w / 2, y - h / 2, (d[i] * 299 + d[i + 1] * 587 + d[i + 2] * 114) * n / 256000])
		_sprites[k] = out
	return _sprites[k]


# Scattered marks by hash, kept off the cell's edges, in the decal's own (first) slot's ramp. density 0: one at the tile's centre + offset.
# A decal with sprites draws one of them (by hash) instead of its generator.
static func decals(px: PackedByteArray, part: TilePart, look: TileLook, window: Vector2i, variant: int, frame := 0) -> void:
	assert(not part.slots.is_empty(), "decal %s: no slot" % part.id)
	var r := ramp(part, part.slots.keys()[0], look)
	var top := r.size() - 1
	assert(not part.sprites.is_empty() or DECAL.has(part.generator), "decal %s: generator %s (%s)" % [part.id, part.generator, ", ".join(DECAL.keys())])
	var w := window.x + window.y * macro_size()
	var n := 1 if part.density <= 0 else h4(part.noise_seed, variant, w, 0) % (part.density + 1)
	var s := clampi(part.size, 1, 3)
	var wt := part.weight()
	var pf := maxi(1, part.pulse_frames)
	for k in n:
		var h := h4(part.noise_seed, variant, w, k + 1)
		var shape: Array = sprite_cells(part.sprites[h % part.sprites.size()], r.size()) if not part.sprites.is_empty() else DECAL.get(part.generator, [])
		var ext := 0  # how far the shape reaches from its spot: under 2 scatters nearer the tile's edge (its marks never cross it), a wider one keeps 3 px off
		for d: Array in shape:
			ext = maxi(ext, maxi(absi(d[0]), absi(d[1])))
		var m := 3 if ext >= 2 else 1 + ext * s
		var ox := 3 + h % (TILE - 8) if ext >= 2 else m + h % (TILE - 2 * m)
		var oy := 3 + (h >> 8) % (TILE - 8) if ext >= 2 else m + (h >> 8) % (TILE - 2 * m)
		var flip := (h >> 16) & 1
		if part.density <= 0:
			ox = TILE / 2
			oy = TILE / 2
			flip = 0
		ox += part.offset.x
		oy += part.offset.y
		var tw := 0  # a twinkler's tone this frame: -1, 0, +1, 0 round its loop, at the mark's own phase
		if k < part.twinkle and pf > 1:
			var t := (frame + (h >> 20)) % pf
			tw = mini(t, pf - t) - 1
		for d: Array in shape:
			var x: int = ox + (-d[0] if flip else d[0]) * s + (3 if flip and ext >= 2 else 0)
			_mark(px, x, oy + d[1] * s, r[clampi(d[2] + part.shift + tw, 0, top)], wt, s)


# A drawn part's canvas (`pixels`, TILE x TILE RGBA) in its first slot's ramp, each px with alpha 128 or more by its luma like a sprite's (299 587 114,
# integers: tileforge.pixels), + offset, tones shifted, at the part's alpha; drawn before its strokes. density and size don't apply to a canvas.
static func canvas(px: PackedByteArray, part: TilePart, look: TileLook) -> void:
	var d := part.canvas_bytes()
	if d.is_empty():
		return
	assert(not part.slots.is_empty(), "drawn %s: no slot" % part.id)
	var r := ramp(part, part.slots.keys()[0], look)
	var top := r.size() - 1
	var w := part.pixels.get_width()
	var wt := part.weight()
	for i in d.size() / 4:
		if d[i * 4 + 3] >= 128:
			var tone: int = (d[i * 4] * 299 + d[i * 4 + 1] * 587 + d[i * 4 + 2] * 114) * r.size() / 256000
			_mark(px, i % w + part.offset.x, i / w + part.offset.y, r[clampi(tone + part.shift, 0, top)], wt, 1)


# A drawn part's strokes: polylines "tone x,y x,y ..." in tile px (+ offset), a pen `size` wide, in its first slot's ramp. density 0: every
# stroke; n: n of them, from one the hash picks, so a field of cracks varies cell to cell.
static func strokes(px: PackedByteArray, part: TilePart, look: TileLook, window: Vector2i, variant: int) -> void:
	var n := part.strokes.size()
	if n == 0:
		return
	assert(not part.slots.is_empty(), "drawn %s: no slot" % part.id)
	var r := ramp(part, part.slots.keys()[0], look)
	var top := r.size() - 1
	var w := window.x + window.y * macro_size()
	var count := n if part.density <= 0 else mini(part.density, n)
	var start := 0 if part.density <= 0 else h4(part.noise_seed, variant, w, 200) % n
	var s := clampi(part.size, 1, 3)
	var wt := part.weight()
	for j in count:
		var ws := part.strokes[(start + j) % n].split(" ", false)
		var c: Array = r[clampi(int(ws[0]) + part.shift, 0, top)]
		var pts: Array[Vector2i] = []
		for q in range(1, ws.size()):
			var xy := ws[q].split(",")
			pts.append(Vector2i(int(xy[0]) + part.offset.x, int(xy[1]) + part.offset.y))
		if pts.size() == 1:
			_mark(px, pts[0].x - (s - 1) / 2, pts[0].y - (s - 1) / 2, c, wt, s)
		for q in range(1, pts.size()):
			_line(px, pts[q - 1], pts[q], c, wt, s)


# Bresenham from a to b, both ends drawn, a pen s px wide (tileforge.line).
static func _line(px: PackedByteArray, a: Vector2i, b: Vector2i, c: Array, wt: int, s: int) -> void:
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var err := dx + dy
	var x := a.x
	var y := a.y
	while true:
		_mark(px, x - (s - 1) / 2, y - (s - 1) / 2, c, wt, s)
		if x == b.x and y == b.y:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			x += sx
		if e2 <= dx:
			err += dx
			y += sy


static func _blend(c: Array, g: Array, w: int) -> Array:
	return [(c[0] * (256 - w) + g[0] * w) >> 8, (c[1] * (256 - w) + g[1] * w) >> 8, (c[2] * (256 - w) + g[2] * w) >> 8]


# Emissive specks with a halo; the halo's weight pulses with the frame.
static func glow(px: PackedByteArray, part: TilePart, window: Vector2i, variant: int, frame: int) -> void:
	var col := [part.colour.r8, part.colour.g8, part.colour.b8]
	var pf := maxi(1, part.pulse_frames)
	var f := frame % pf
	var w := mini(48 + 32 * part.glow_level + 24 * mini(f, pf - f), 256)
	var wi := window.x + window.y * macro_size()
	var wash := 24 * part.glow_level + (w - 48 - 32 * part.glow_level) / 6  # the whole tile a touch lighter, so it reads at 1x
	for i in TILE * TILE:
		var c := _blend(_get_px(px, i % TILE, i / TILE), col, wash)
		_set_px(px, i % TILE, i / TILE, c)
	for k in 2 * part.glow_level:
		var h := h4(part.noise_seed, variant, wi, 100 + k)
		var x := 2 + h % (TILE - 4)
		var y := 2 + (h >> 8) % (TILE - 4)
		glow_halo(px, x, y, col, w)


# One speck's halo (it has to read at 1x): a diamond four px out, each ring weaker (4/5 down to 1/5 of the weight w), the speck itself brightest.
static func glow_halo(px: PackedByteArray, x: int, y: int, col: Array, w: int) -> void:
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var d := absi(dx) + absi(dy)
			if d == 0 or d > 4 or x + dx < 0 or x + dx >= TILE or y + dy < 0 or y + dy >= TILE:
				continue
			_set_px(px, x + dx, y + dy, _blend(_get_px(px, x + dx, y + dy), col, w * (5 - d) / 5))
	_set_px(px, x, y, _blend(_get_px(px, x, y), col, mini(w + 64, 256)))


# ---- compose ----
static func win_of(look: TileLook, window: Vector2i) -> Vector2i:  # variation < 16 folds the macro windows onto fewer
	var M := macro_size()
	var i := (posmod(window.x, M) + posmod(window.y, M) * M) % maxi(1, mini(look.variation, M * M))
	return Vector2i(i % M, i / M)


# One look over a whole tile, as RGBA8 bytes.
static func full_bytes(look: TileLook, window := Vector2i.ZERO, variant := 0, frame := 0) -> PackedByteArray:
	window = win_of(look, window)
	var g := look.ground()
	assert(g != null, "tile look %s: no ground part" % look.key())
	var r := ramp(g, &"ground", look)
	var mt := macro_tones(g)
	var P := TILE * macro_size()
	var tones := PackedByteArray()
	tones.resize(TILE * TILE)
	for y in TILE:
		for x in TILE:
			tones[y * TILE + x] = mt[(window.y * TILE + y) * P + window.x * TILE + x]
	var top := r.size() - 1
	for p in look.parts:
		if p.kind == &"sheen" or p.kind == &"liquid":
			streaks(tones, p, window, frame, top, 2 if p.kind == &"liquid" else 1)
	var px := PackedByteArray()
	px.resize(TILE * TILE * 4)
	var sh := g.shift
	for i in TILE * TILE:
		var c: Array = r[clampi(tones[i] + sh, 0, top)]
		px[i * 4] = c[0]
		px[i * 4 + 1] = c[1]
		px[i * 4 + 2] = c[2]
		px[i * 4 + 3] = 255
	for p in look.parts:
		if p.kind == &"decal":
			decals(px, p, look, window, variant, frame)
		elif p.kind == &"drawn":
			canvas(px, p, look)
			strokes(px, p, look, window, variant)
		elif p.kind == &"glow":
			glow(px, p, window, variant, frame)
	return px


# A prop's px as [dx, dy, [r, g, b]] from its centre: tiles.json "props" rows ("." clear, 0-3 tones of its first slot's ramp), or its sprite by
# luma; each px a size x size block, tones shifted.
static func prop_cells(part: TilePart, look: TileLook) -> Array:
	assert(not part.slots.is_empty(), "prop %s: no slot" % part.id)
	var r := ramp(part, part.slots.keys()[0], look)
	var top := r.size() - 1
	var cells := []  # [dx, dy, tone] from its centre
	if part.sprite:
		cells = sprite_cells(part.sprite, r.size())
	else:
		var rows: Array = knobs().get("props", {}).get(String(part.pattern), [])
		assert(not rows.is_empty(), "prop %s: pattern %s not in tiles.json props" % [part.id, part.pattern])
		var W := 0
		for row: String in rows:
			W = maxi(W, row.length())
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				var ch := row.unicode_at(x) - 48
				if ch >= 0 and ch <= 3:
					cells.append([x - W / 2, y - rows.size() / 2, ch])
	var s := clampi(part.size, 1, 3)
	var out := []
	for c: Array in cells:
		var col: Array = r[clampi(c[2] + part.shift, 0, top)]
		for by in s:
			for bx in s:
				out.append([c[0] * s + bx, c[1] * s + by, col])
	return out


# A prop part's px in the display tile at corner k's quarter (its world cell's corner there), [x, y, [r, g, b]], never past that quarter:
# density 0 centred on the world cell (+ offset), n up to n copies placed by hash (of the window, the variant and the quarter) wholly inside
# the quarter, fewer by tiles.json "prop_skip" (tileforge.prop_px).
static func prop_px(part: TilePart, look: TileLook, k: int, variant: int, window := Vector2i.ZERO) -> Array:
	var h := TILE / 2
	var x0 := (k & 1) * h
	var y0 := (k >> 1) * h
	var cells := prop_cells(part, look)
	var out := []
	if part.density <= 0:
		var cx := (k & 1) * TILE + part.offset.x
		var cy := (k >> 1) * TILE + part.offset.y
		for c: Array in cells:
			var x: int = cx + c[0]
			var y: int = cy + c[1]
			if x >= x0 and x < x0 + h and y >= y0 and y < y0 + h:
				out.append([x, y, c[2]])
		return out
	if cells.is_empty():
		return out
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for c: Array in cells:
		lo = Vector2i(mini(lo.x, c[0]), mini(lo.y, c[1]))
		hi = Vector2i(maxi(hi.x, c[0]), maxi(hi.y, c[1]))
	var room := Vector2i(h - (hi.x - lo.x + 1), h - (hi.y - lo.y + 1))
	if room.x < 0 or room.y < 0:
		return out
	var M := macro_size()
	var at := (posmod(window.x, M) + posmod(window.y, M) * M) * 4 + k
	var skip := int(knobs().get("prop_skip", 0))
	var n := maxi(0, h4(part.noise_seed, variant, at, 0) % (part.density + 1 + skip) - skip)
	for i in n:
		var hh := h4(part.noise_seed, variant, at, i + 1)
		var px0 := x0 - lo.x + hh % (room.x + 1)
		var py0 := y0 - lo.y + (hh >> 8) % (room.y + 1)
		for c: Array in cells:
			out.append([px0 + c[0], py0 + c[1], c[2]])
	return out


# A corner's props as marks for compose_frames (MARK ints a px: byte index, r, g, b, weight (0: set); its quarter only), cached by look key, corner and variant.
static func prop_marks(look: TileLook, key: String, k: int, variant := 0, window := Vector2i.ZERO) -> PackedInt32Array:
	var still := true  # (no scattered prop: the marks are the same at every window and variant, one cache entry)
	for p in look.parts:
		still = still and (p.kind != &"prop" or p.density <= 0)
	var ck := [key, k, 0 if still else variant, Vector2i.ZERO if still else window]
	if not _props.has(ck):
		var out := PackedInt32Array()
		for p in look.parts:
			if p.kind == &"prop":
				var wt := p.weight()
				for c: Array in prop_px(p, look, k, variant, window):
					out.append_array([(c[1] * TILE + c[0]) * 4, c[2][0], c[2][1], c[2][2], 0 if wt >= 256 else wt])
		_props[ck] = out
	return _props[ck]


static func has_props(corners: Array) -> bool:
	for lk: TileLook in corners:
		if lk:
			for p in lk.parts:
				if p.kind == &"prop":
					return true
	return false


# A look whose edge has a halo glows on its own px touching a higher look's (8 neighbours, clamped at the tile's edge, whose px equal
# the next tile's: seamless). owner: per px the index in `present` drawn there (-1: none). Appends its marks (MARK ints each). tileforge.halo.
static func halo_marks(owner: PackedInt32Array, present: Array, out: PackedInt32Array) -> void:
	for y in TILE:
		for x in TILE:
			var o := owner[y * TILE + x]
			if o < 0:
				continue
			var e: TilePart = present[o].edge_part()
			if e.halo <= 0:
				continue
			var near := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if owner[clampi(y + dy, 0, TILE - 1) * TILE + clampi(x + dx, 0, TILE - 1)] > o:
						near = true
			if near:
				out.append_array([(y * TILE + x) * 4, e.colour.r8, e.colour.g8, e.colour.b8, e.halo])


static func _before(a: TileLook, b: TileLook) -> bool:  # draw order: (priority, key)
	return a.priority < b.priority or a.priority == b.priority and a.key() < b.key()


# A dual-grid display tile: its four corner looks (TL, TR, BL, BR; null: nothing), the macro window (x, y in 0..MACRO-1),
# a variant picked by cell hash (decals), a 4-bit "corner higher than the lowest" mask, and the animation frame.
static func compose(corners: Array, window := Vector2i.ZERO, variant := 0, heights := 0, frame := 0, mv := 0) -> Image:
	return _compose(corners, window, variant, heights, frame, false, mv)


# compose() where a null corner stays see-through: the lowest look draws only through its own corners' mask too, so ground drawn
# beneath (a terrain with no art, on the map's own layer) shows there. With four looks it is compose() exactly (GroundLayer).
static func compose_open(corners: Array, window := Vector2i.ZERO, variant := 0, heights := 0, frame := 0, mv := 0) -> Image:
	return _compose(corners, window, variant, heights, frame, true, mv)


static func _compose(corners: Array, window: Vector2i, variant: int, heights: int, frame: int, open: bool, mv := 0) -> Image:
	return compose_frames(corners, window, variant, heights, [frame], open, mv)[0]


# _compose for several animation frames at once: the order, masks, halo px and prop px are worked out once, then each frame is
# its looks' full tiles blitted through them (GroundLayer composes every frame of an animated signature).
# corner_keys: each corner look's key() when the caller keeps them (GroundLayer, for a layer's life), else asked here.
static func compose_frames(corners: Array, window: Vector2i, variant: int, heights: int, frame_list: Array, open: bool, mv := 0, corner_keys := []) -> Array[Image]:
	composes += 1
	var keys := []  # the distinct looks' keys in draw order (priority, key): an insertion sort of at most four, no lambdas (it runs per signature)
	var present := []
	var ck := [-1, -1, -1, -1]  # each corner's look, as its key for now
	for k in 4:
		var lk: TileLook = corners[k]
		if lk == null:
			continue
		var key: String = corner_keys[k] if not corner_keys.is_empty() else lk.key()
		ck[k] = key
		if key in keys:
			continue
		var at := keys.size()
		while at > 0 and (present[at - 1].priority > lk.priority or present[at - 1].priority == lk.priority and keys[at - 1] > key):
			at -= 1
		keys.insert(at, key)
		present.insert(at, lk)
	for k in 4:  # ...then as its index in present
		ck[k] = keys.find(ck[k]) if ck[k] is String else -1
	var haloed := false
	for n in present.size() - 1:
		haloed = haloed or present[n].edge_part().halo > 0
	var masks_at: Array[Image] = []
	var all_bits := []
	var bleed_at := []  # per look: the corners of lower looks its grid edge creeps into (-1: not a grid edge)
	for n in present.size():
		var bits := 15
		if n > 0 or open:
			bits = 0
			for k in 4:
				if ck[k] >= n:
					bits |= 1 << k
		all_bits.append(bits)
		var bb := bleed_bits(present, ck, n)
		bleed_at.append(bb)
		masks_at.append(look_mask_image(present[n].edge_part(), bits, bb, mv))
	var marks := PackedInt32Array()  # MARK ints a px (byte index, r, g, b, weight): halo blends (weight > 0), then prop px (weight 0: set), the same every frame
	if haloed:
		var hk := [mv]  # the halo px depend only on each look's edge and mask: cached by those
		for n in present.size():
			var e: TilePart = present[n].edge_part()
			hk.append_array([e.id, e.noise_seed, e.rough, e.lumps, e.min_island, e.halo, e.colour, all_bits[n], bleed_at[n]])
		if not _halos.has(hk):
			var owner := PackedInt32Array()
			owner.resize(TILE * TILE)
			owner.fill(-1)
			for n in present.size():
				var m: PackedByteArray = look_mask(present[n].edge_part(), all_bits[n], bleed_at[n], mv)
				for i in TILE * TILE:
					if m[i]:
						owner[i] = n
			var hm := PackedInt32Array()
			halo_marks(owner, present, hm)
			_halos[hk] = hm
		marks.append_array(_halos[hk])
	for k in 4:
		if ck[k] >= 0:
			marks.append_array(prop_marks(present[ck[k]], keys[ck[k]], k, variant, window))
	var cp: TilePart = null
	if not present.is_empty() and heights != 0 and heights != 15:
		cp = TilePart.new()
		for p in present[present.size() - 1].parts:
			if p.kind == &"cliff":
				cp = p
				break
	var pre := []
	for n in present.size():
		pre.append(full_prefix(present[n], keys[n], window, variant))
	var outs: Array[Image] = []
	for frame: int in frame_list:
		var out := Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)
		for n in present.size():
			out.blit_rect_mask(full_at(present[n], pre[n], window, variant, frame), masks_at[n], Rect2i(0, 0, TILE, TILE), Vector2i.ZERO)
		if not marks.is_empty() or cp:
			var px := out.get_data()
			if not marks.is_empty():
				var src := px.duplicate()
				for j in range(0, marks.size(), MARK):  # (packed ints, _blend inlined: no arrays a mark)
					var i := marks[j]
					var w := marks[j + 4]
					if w == 0:
						px[i] = marks[j + 1]
						px[i + 1] = marks[j + 2]
						px[i + 2] = marks[j + 3]
					else:
						px[i] = (src[i] * (256 - w) + marks[j + 1] * w) >> 8
						px[i + 1] = (src[i + 1] * (256 - w) + marks[j + 2] * w) >> 8
						px[i + 2] = (src[i + 2] * (256 - w) + marks[j + 3] * w) >> 8
					px[i + 3] = 255
			if cp:
				cliff(px, present[present.size() - 1].edge_part(), cp, heights, mv)
			out.set_data(TILE, TILE, false, Image.FORMAT_RGBA8, px)
		outs.append(out)
	return outs


# A lit rim on the high side, a shadow on the low side below the drop (top-down, 2.5).
# ---- grid edges (board-game tiles: docs/folk/demo.md, the Starnest style guide) ----
# The corners (bits) of looks below present[n] whose ground its grid edge bleeds into; -1 when its edge isn't a grid edge.
static func bleed_bits(present: Array, ck: Array, n: int) -> int:
	var e: TilePart = present[n].edge_part()
	if not e.grid:
		return -1
	var bb := 0
	if not e.bleeds.is_empty():
		for k in 4:
			if ck[k] >= 0 and ck[k] < n:
				var g: TilePart = present[ck[k]].ground()
				if g and g.id in e.bleeds:
					bb |= 1 << k
	return bb


# The quadrants of the set corners, whole: a grid edge's own cells, square at the grid line.
static func square_mask(bits: int) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(TILE * TILE)
	var h := TILE / 2
	for y in TILE:
		for x in TILE:
			m[y * TILE + x] = (bits >> ((1 if x >= h else 0) + (2 if y >= h else 0))) & 1
	return m


# What a look draws through over the looks below it: its edge's mask, or for a grid edge (bb >= 0) its own quadrants whole plus its
# rough mask where it lies over the corners in bb (the creep). Grid masks meet seamlessly: on a tile's edge column both sides see the
# same two corners. tileforge.look_mask.
static func look_mask(edge: TilePart, bits: int, bb: int, mv: int) -> PackedByteArray:
	if bb < 0:
		return masks_v(edge, mv)[bits]
	var k := "grid|%s|%d|%d|%d" % [masks_key(edge, maxi(mv, 0)), bits, bb, mv]
	if not _grid_masks.has(k):
		var m := square_mask(bits)
		if bb > 0:
			var r: PackedByteArray = masks_v(edge, mv)[bits]
			var q := square_mask(bb)
			for i in TILE * TILE:
				if r[i] and q[i]:
					m[i] = 1
		_grid_masks[k] = m
	return _grid_masks[k]


static func look_mask_image(edge: TilePart, bits: int, bb: int, mv: int) -> Image:
	if bb < 0:
		return mask_image_v(edge, bits, mv)
	var k := ["grid", masks_key(edge, maxi(mv, 0)), bits, bb, mv]
	if not _mask_images.has(k):
		var m := look_mask(edge, bits, bb, mv)
		var px := PackedByteArray()
		px.resize(TILE * TILE * 4)
		for i in TILE * TILE:
			px[i * 4 + 3] = 255 * m[i]
		_mask_images[k] = Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGBA8, px)
	return _mask_images[k]


static func cliff(px: PackedByteArray, edge: TilePart, c: TilePart, hb: int, mv := 0) -> void:
	var hm: PackedByteArray = masks_v(edge, mv)[hb]
	var src := px.duplicate()
	for y in TILE:
		for x in TILE:
			var i := (y * TILE + x) * 4
			var on := hm[y * TILE + x] == 1
			if on and ((y + 1 < TILE and not hm[(y + 1) * TILE + x]) or (x + 1 < TILE and not hm[y * TILE + x + 1])):
				for ch in 3:
					px[i + ch] = mini(src[i + ch] + c.rim, 255)
			elif not on:
				var under := false
				for d in range(1, c.face + 2):
					if y - d >= 0 and hm[(y - d) * TILE + x]:
						under = true
						break
				if under:
					for ch in 3:
						px[i + ch] = int(src[i + ch] * c.shadow)


# cliff() as two see-through layers for a tile composed with heights 0 (GroundLayer: a height edge then never multiplies the
# tiles to compose): [rim: rim grey where the high side's edge is lit, to add; shade: black at 1 - shadow below the drop].
static func cliff_layers(edge: TilePart, c: TilePart, hb: int, mv := 0) -> Array[Image]:
	var hm: PackedByteArray = masks_v(edge, mv)[hb]
	var rim := PackedByteArray()
	rim.resize(TILE * TILE * 4)
	var shade := PackedByteArray()
	shade.resize(TILE * TILE * 4)
	var r := mini(c.rim, 255)
	var a := clampi(roundi(255.0 * (1.0 - c.shadow)), 0, 255)
	for y in TILE:
		for x in TILE:
			var i := (y * TILE + x) * 4
			var on := hm[y * TILE + x] == 1
			if on and ((y + 1 < TILE and not hm[(y + 1) * TILE + x]) or (x + 1 < TILE and not hm[y * TILE + x + 1])):
				rim[i] = r
				rim[i + 1] = r
				rim[i + 2] = r
				rim[i + 3] = 255
			elif not on:
				for d in range(1, c.face + 2):
					if y - d >= 0 and hm[(y - d) * TILE + x]:
						shade[i + 3] = a
						break
	return [Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGBA8, rim), Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGBA8, shade)]


# A look's cliff part (a plain one when it has none: compose()'s default).
static func cliff_of(look: TileLook) -> TilePart:
	for p in look.parts:
		if p.kind == &"cliff":
			return p
	return TilePart.new()


# One look filling a whole tile (all four corners the same). Cached: treat the Image as read-only (duplicate() to draw on it).
static func full(look: TileLook, window := Vector2i.ZERO, variant := 0, frame := 0) -> Image:
	return full_at(look, full_prefix(look, look.key(), window, variant), window, variant, frame)


# full()'s cache key less the frame, for a look whose key() is in hand (compose_frames asks once for all its frames).
static func full_prefix(look: TileLook, key: String, window: Vector2i, variant: int) -> String:
	return "%s/%s/%d/" % [key, win_of(look, window), variant]


static func full_at(look: TileLook, prefix: String, window: Vector2i, variant: int, frame: int) -> Image:
	var k := prefix + str(frame if frame == 0 or look.animated() else 0)  # a still look is one image in every frame
	var img: Image = _full.get(k)
	if img == null:
		img = Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGBA8, full_bytes(look, window, variant, frame))
		_full[k] = img
	return img


# A mask as an image for Image.blit_rect_mask: alpha 255 inside, 0 outside.
static func mask_image(edge: TilePart, bits: int) -> Image:
	var k := [edge.id, edge.noise_seed, edge.rough, edge.lumps, edge.min_island, bits, 0]
	if not _mask_images.has(k):
		var m: PackedByteArray = masks(edge)[bits]
		var px := PackedByteArray()
		px.resize(TILE * TILE * 4)
		for i in TILE * TILE:
			px[i * 4 + 3] = 255 * m[i]
		_mask_images[k] = Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGBA8, px)
	return _mask_images[k]


# Its 1x icon, Terrain.look's picture: the full tile at window 0, variant 0, frame 0.
static func icon(look: TileLook) -> ImageTexture:
	return ImageTexture.create_from_image(icon_image(look))


# The icon's picture: the full tile with its props centred (tileforge.icon).
static func icon_image(look: TileLook) -> Image:
	var img: Image = full(look).duplicate()
	var px := img.get_data()
	var src := px.duplicate()
	for k in 4:  # (the world cell's four quarters, each as its display tile draws it at variant 0)
		var dx := TILE / 2 - (k & 1) * TILE
		var dy := TILE / 2 - (k >> 1) * TILE
		for p in look.parts:
			if p.kind == &"prop":
				var wt := p.weight()
				for c: Array in prop_px(p, look, k, 0):
					var x: int = c[0] + dx
					var y: int = c[1] + dy
					_set_px(px, x, y, c[2] if wt >= 256 else _blend(_get_px(src, x, y), c[2], wt))
	img.set_data(TILE, TILE, false, Image.FORMAT_RGBA8, px)
	return img


# Frames in its animation loop (1: still).
static func frames(look: TileLook) -> int:
	var n := 1
	for p in look.parts:
		if p.kind == &"liquid":
			n = maxi(n, p.frames)
		elif p.animated():  # a glow's pulse, a twinkling decal's loop
			n = maxi(n, p.pulse_frames)
	return n


# ---- wt2-dress (docs/plans/wt2-dress.md): mask variants, the tag dresser ----
# Mask variant mv of an edge profile (mv 0: masks() itself). A second periodic noise reshapes each mask's inside, weighted by
# a bump that is 0 on the tile's border (16 u (1-u) v (1-v)), so every variant's edge px equal variant 0's: any variants meet with no
# step, and a display cell picks one by its hash (GroundLayer), so a lone cell's silhouette differs place to place.
static func masks_v(edge: TilePart, mv: int) -> Array[PackedByteArray]:
	var key := masks_key(edge, maxi(mv, 0))
	if _masks.has(key):
		return _masks[key]
	var out: Array[PackedByteArray] = []
	for bits in 16:
		out.append(mask_one(edge, maxi(mv, 0), bits))
	_masks[key] = out
	return out


static func put_masks(edge: TilePart, mv: int, out: Array[PackedByteArray]) -> void:
	_masks[masks_key(edge, mv)] = out


# mask_image() of a mask variant.
static func mask_image_v(edge: TilePart, bits: int, mv: int) -> Image:
	if mv <= 0:
		return mask_image(edge, bits)
	var k := [edge.id, edge.noise_seed, edge.rough, edge.lumps, edge.min_island, bits, mv]  # (an Array hashes faster than a formatted key)
	if not _mask_images.has(k):
		var m: PackedByteArray = masks_v(edge, mv)[bits]
		var px := PackedByteArray()
		px.resize(TILE * TILE * 4)
		for i in TILE * TILE:
			px[i * 4 + 3] = 255 * m[i]
		_mask_images[k] = Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGBA8, px)
	return _mask_images[k]


static func mask_variants() -> int:  # how many a display cell picks from (tiles.json "mask_variants"; 1: masks() only)
	return maxi(1, int(knobs().get("mask_variants", 1)))


static var _dress_parts := {}  # part id -> TilePart (Assets/tiles/parts)
static var _dressed := {}  # look key | tags -> TileLook
static var composes := 0  # compose_frames() calls (a test reads: work counts hold under load, where wall-clock budgets can't)
static var dress_builds := 0  # dressed looks built (dress() cache misses; a test reads)


# The tag dresser (tileparts 2.3; tiles.d/20-dress.json "dress": tag -> part ids): `look` with the parts its tile's tags call for,
# on top (before its glow, if any: a glow stays brightest), skipping a part whose tag a part of the look already carries
# (water's Ripple is already wet-looking: no Sheen) or that it already has. The same look back when nothing is added.
static func dress(look: TileLook, tags: Array) -> TileLook:
	if look == null or tags.is_empty():
		return look
	var table: Dictionary = knobs().get("dress", {})
	var add: Array[TilePart] = []
	var have := look.tags()
	var ids := {}
	for p in look.parts:
		if p:
			ids[p.id] = true
	var shown: Dictionary = knobs().get("sigil_shown", {})  # word -> parts that already say it (a board-game tile's own symbol): no sigil over them
	for t in tags:
		if not table.has(String(t)) or StringName(t) in have:
			continue
		if shown.get(String(t), []).any(func(pid: String) -> bool: return ids.has(StringName(pid))):
			continue
		for pid: String in table[String(t)]:
			var p := dress_part(StringName(pid))
			if p and not ids.has(p.id):
				ids[p.id] = true
				add.append(p)
	if add.is_empty():
		return look
	var key := look.key() + "|" + ",".join(add.map(func(p: TilePart) -> String: return String(p.id)))
	if not _dressed.has(key):
		dress_builds += 1
		var d := look.duplicate() as TileLook
		var parts: Array[TilePart] = []
		parts.append_array(look.parts)
		var lit: Array[TilePart] = []
		for p in add:
			(lit if p.kind == &"glow" else parts).append(p)
		var glows := parts.filter(func(p: TilePart) -> bool: return p.kind == &"glow")
		for p in glows:
			parts.erase(p)
		parts.append_array(glows)
		parts.append_array(lit)
		d.parts = parts
		_dressed[key] = d
	return _dressed[key]


static func dress_part(id: StringName) -> TilePart:
	if not _dress_parts.has(id):
		var path := "res://Assets/tiles/parts/%s.tres" % id
		_dress_parts[id] = load(path) if ResourceLoader.exists(path) else null
		assert(_dress_parts[id] != null, "tiles.d dress: part %s has no Assets/tiles/parts file" % id)
	return _dress_parts[id]


# ---- wt5-powerlook (docs/plans/wt5-powerlook.md): powered tiles read at a glance ----
# The words a terrain's effects (effects, afflicts, at_end) add to its view tags, so the tag dresser draws their sigil
# (tiles.d/25-sigils.json): each effect not quiet (its stat in `sigil_quiet`: the ground's look already says it) gives the
# `sigils` word of its first key '<tag><sign>', '<stat><sign>', '<sign>' (sign: Effect.helps()). One helpful word and one
# harmful word at most, the first of each. Call it on the terrain a cell shows (a concealed trap's looks_like): no tell.
static func power_words(t: Terrain) -> Array[StringName]:
	var out: Array[StringName] = []
	if t == null or t.effects.is_empty() and t.afflicts.is_empty() and t.at_end.is_empty():  # (most ground: no lookups, look_of runs a cell at a time)
		return out
	var table: Dictionary = knobs().get("sigils", {})
	var quiet: Array = knobs().get("sigil_quiet", [])
	var signs := {}
	for group: Array[Effect] in [t.effects, t.afflicts, t.at_end]:
		for e in group:
			if e == null or String(e.stat) in quiet:
				continue
			var s := "+" if e.helps() > 0 else "-"
			if signs.has(s):
				continue
			var keys: Array = e.tags.map(func(g: StringName) -> String: return String(g) + s)
			keys.append_array([String(e.stat) + s, s])
			for k: String in keys:
				if table.has(k):
					signs[s] = true
					out.append(StringName(table[k]))
					break
	return out


# A terrain's look dressed for `tags` (its view tags: Terrain.tags, or a cell's run-time ones) and its power words.
static func dress_terrain(t: Terrain, tags: Array) -> TileLook:
	if t == null or t.art == null:
		return null
	if t.effects.is_empty() and t.afflicts.is_empty() and t.at_end.is_empty():
		return dress(t.art, tags)
	var words := power_words(t)
	if words.is_empty():
		return dress(t.art, tags)
	var all := tags.duplicate()
	all.append_array(words)
	return dress(t.art, all)
