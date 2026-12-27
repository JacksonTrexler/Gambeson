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
const RAMP_FILES: Array[String] = ["res://Assets/parts/ramps.json", "res://Assets/tiles/ramps.json"]  # tile families last: they win a clash
static var jitter := float(OS.get_environment("TILE_JITTER"))  # a test hook: every noise value nudged by this much first

static var _knobs := {}
static var _ramps := {}
static var _lattice := {}
static var _macro := {}
static var _masks := {}
static var _mask_images := {}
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
static func macro_tones(g: TilePart) -> PackedByteArray:
	var key := "%s/%d/%d/%d/%s/%s" % [g.id, g.noise_seed, g.scale, g.octaves, g.gain, g.cuts]
	if _macro.has(key):
		return _macro[key]
	var P := TILE * macro_size()
	var out := PackedByteArray()
	out.resize(P * P)
	for y in P:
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
	_macro[key] = out
	return out


# The 16 dual-grid masks of an edge profile, bits TL=1 TR=2 BL=4 BR=8, each TILE*TILE bytes (1 inside). A px samples
# x / (TILE - 1), so a mask's edge column is exactly its neighbour's: masks meet with no step.
static func masks(edge: TilePart) -> Array[PackedByteArray]:
	var key := "%s/%d/%s/%d/%d" % [edge.id, edge.noise_seed, edge.rough, edge.lumps, edge.min_island]
	if _masks.has(key):
		return _masks[key]
	var out: Array[PackedByteArray] = []
	var n := edge.lumps
	for bits in 16:
		var tl := bits & 1
		var tr := (bits >> 1) & 1
		var bl := (bits >> 2) & 1
		var br := (bits >> 3) & 1
		var m := PackedByteArray()
		m.resize(TILE * TILE)
		for y in TILE:
			var v := float(y) / (TILE - 1)
			for x in TILE:
				var u := float(x) / (TILE - 1)
				var f := (tl * (1.0 - u) + tr * u) * (1.0 - v) + (bl * (1.0 - u) + br * u) * v
				f += (noise(edge.noise_seed, n, u * n, v * n) - 0.5) * edge.rough * 2.0
				m[y * TILE + x] = 1 if snap(f) >= 0.5 else 0
		out.append(despeckle(m, edge.min_island))
	_masks[key] = out
	return out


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


# Scattered marks by hash, kept off the cell's edges, in the decal's own (first) slot's ramp.
static func decals(px: PackedByteArray, part: TilePart, look: TileLook, window: Vector2i, variant: int) -> void:
	assert(not part.slots.is_empty(), "decal %s: no slot" % part.id)
	var r := ramp(part, part.slots.keys()[0], look)
	assert(DECAL.has(part.generator), "decal %s: generator %s (dot, tuft, crack)" % [part.id, part.generator])
	var shape: Array = DECAL.get(part.generator, [])
	var w := window.x + window.y * macro_size()
	var n := h4(part.noise_seed, variant, w, 0) % (part.density + 1)
	for k in n:
		var h := h4(part.noise_seed, variant, w, k + 1)
		var ox := 3 + h % (TILE - 8)
		var oy := 3 + (h >> 8) % (TILE - 8)
		var flip := (h >> 16) & 1
		for d: Array in shape:
			var x: int = ox + (-d[0] if flip else d[0]) + (3 if flip else 0)
			_set_px(px, x, oy + d[1], r[mini(d[2], r.size() - 1)])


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
	for i in TILE * TILE:
		var c: Array = r[mini(tones[i], top)]
		px[i * 4] = c[0]
		px[i * 4 + 1] = c[1]
		px[i * 4 + 2] = c[2]
		px[i * 4 + 3] = 255
	for p in look.parts:
		if p.kind == &"decal":
			decals(px, p, look, window, variant)
		elif p.kind == &"glow":
			glow(px, p, window, variant, frame)
	return px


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
	var by_key := {}
	for lk: TileLook in corners:
		if lk:
			by_key[lk.key()] = lk
	var present: Array = by_key.values()
	present.sort_custom(_before)
	var out := Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)
	for n in present.size():
		var lk: TileLook = present[n]
		var bits := 15
		if n > 0 or open:
			bits = 0
			for k in 4:
				if corners[k] and not _before(corners[k], lk):
					bits |= 1 << k
		out.blit_rect_mask(full(lk, window, variant, frame), mask_image_v(lk.edge_part(), bits, mv), Rect2i(0, 0, TILE, TILE), Vector2i.ZERO)
	if not present.is_empty() and heights != 0 and heights != 15:
		var top: TileLook = present[present.size() - 1]
		var c := TilePart.new()
		for p in top.parts:
			if p.kind == &"cliff":
				c = p
				break
		var px := out.get_data()
		cliff(px, top.edge_part(), c, heights, mv)
		out.set_data(TILE, TILE, false, Image.FORMAT_RGBA8, px)
	return out


# A lit rim on the high side, a shadow on the low side below the drop (top-down, 2.5).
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
	var k := "%s/%s/%d/%d" % [look.key(), win_of(look, window), variant, frame]
	if not _full.has(k):
		_full[k] = Image.create_from_data(TILE, TILE, false, Image.FORMAT_RGBA8, full_bytes(look, window, variant, frame))
	return _full[k]


# A mask as an image for Image.blit_rect_mask: alpha 255 inside, 0 outside.
static func mask_image(edge: TilePart, bits: int) -> Image:
	var k := "%s/%d/%s/%d/%d/%d" % [edge.id, edge.noise_seed, edge.rough, edge.lumps, edge.min_island, bits]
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
	return ImageTexture.create_from_image(full(look).duplicate())


# Frames in its animation loop (1: still).
static func frames(look: TileLook) -> int:
	var n := 1
	for p in look.parts:
		if p.kind == &"liquid":
			n = maxi(n, p.frames)
		elif p.kind == &"glow":
			n = maxi(n, p.pulse_frames)
	return n


# ---- wt2-dress (docs/plans/wt2-dress.md): mask variants, the tag dresser ----
# Mask variant mv of an edge profile (mv 0: masks() itself). A second periodic noise reshapes each mask's inside, weighted by
# a bump that is 0 on the tile's border (16 u (1-u) v (1-v)), so every variant's edge px equal variant 0's: any variants meet with no
# step, and a display cell picks one by its hash (GroundLayer), so a lone cell's silhouette differs place to place.
static func masks_v(edge: TilePart, mv: int) -> Array[PackedByteArray]:
	if mv <= 0:
		return masks(edge)
	var key := "%s/%d/%s/%d/%d/v%d" % [edge.id, edge.noise_seed, edge.rough, edge.lumps, edge.min_island, mv]
	if _masks.has(key):
		return _masks[key]
	var vary := float(knobs().get("mask_vary", 0.2))
	var n := edge.lumps
	var vs := edge.noise_seed + 7919 * mv
	var out: Array[PackedByteArray] = []
	for bits in 16:
		var tl := bits & 1
		var tr := (bits >> 1) & 1
		var bl := (bits >> 2) & 1
		var br := (bits >> 3) & 1
		var m := PackedByteArray()
		m.resize(TILE * TILE)
		for y in TILE:
			var v := float(y) / (TILE - 1)
			for x in TILE:
				var u := float(x) / (TILE - 1)
				var f := (tl * (1.0 - u) + tr * u) * (1.0 - v) + (bl * (1.0 - u) + br * u) * v
				f += (noise(edge.noise_seed, n, u * n, v * n) - 0.5) * edge.rough * 2.0
				f += (noise(vs, n, u * n, v * n) - 0.5) * vary * 2.0 * (16.0 * u * (1.0 - u) * v * (1.0 - v))
				m[y * TILE + x] = 1 if snap(f) >= 0.5 else 0
		out.append(despeckle(m, maxi(edge.min_island, int(knobs().get("mask_min_island", 0)))))
	_masks[key] = out
	return out


# mask_image() of a mask variant.
static func mask_image_v(edge: TilePart, bits: int, mv: int) -> Image:
	if mv <= 0:
		return mask_image(edge, bits)
	var k := "%s/%d/%s/%d/%d/%d/v%d" % [edge.id, edge.noise_seed, edge.rough, edge.lumps, edge.min_island, bits, mv]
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
	for t in tags:
		if not table.has(String(t)) or StringName(t) in have:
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
