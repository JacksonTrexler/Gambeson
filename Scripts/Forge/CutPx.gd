class_name CutPx
extends RefCounted

# The Cut tab's pixel work (docs/plans/bio-cut.md), apart from the doc and the screen: a best guess of the regions, the 20/80 gap fill, tones
# snapped to the material ramps, each slot snapped to its folk frame, and the part files written. Plain statics on a CutDoc's arrays.

# Slots drawn over each slot (what can hide its pixels): their cells inside its hull are its hole (auto_hole).
const COVERS := {"head": ["hair", "helmet"], "hair": ["helmet"], "helmet": [], "torso": ["hair", "arm_upper", "arm_fore", "weapon", "offhand"],
		"arm_upper": ["weapon", "offhand"], "arm_fore": ["weapon", "offhand"], "thigh": ["torso", "weapon", "offhand"], "shin": ["weapon", "offhand"],
		"weapon": ["arm_fore", "torso"], "offhand": ["arm_fore"]}
const RIDE := ["head", "hair", "helmet"]  # ride the neck: cropped, a joint on the neck (Assets/uv/parts/folk/)
const HELD := ["weapon", "offhand"]  # 24x24, grip at (12,12), turned to the class's rest (Assets/parts/weapon/)
const PIECE := {"torso": ["torso", ["t"]], "arm_upper": ["arms", ["u", "U"]], "arm_fore": ["arms", ["a", "A"]], "thigh": ["legs", ["i", "I"]],
		"shin": ["legs", ["k", "K"]]}  # slot -> [the folk piece slot, its letters on the 16x24 texture (the capital: screen right, mirrored)]
# Materials a slot's colour groups may be (ramps.json), and how many groups it splits into.
const MATS := {"head": ["skin", "hair"], "hair": ["hair"], "helmet": ["metal", "leather", "cloth", "armor", "trim"],
		"torso": ["armor", "armor2", "cloth", "leather", "shirt", "metal"], "arm_upper": ["armor", "cloth", "leather", "shirt", "skin"],
		"arm_fore": ["armor", "cloth", "leather", "shirt", "skin"], "thigh": ["pants", "leather", "armor", "cloth", "skin"],
		"shin": ["pants", "boots", "leather", "armor", "skin"], "weapon": ["metal", "leather", "trim"], "offhand": ["metal", "leather", "cloth", "trim"]}
const GROUPS := {"head": 2, "hair": 1, "helmet": 2, "torso": 2, "arm_upper": 2, "arm_fore": 2, "thigh": 2, "shin": 2, "weapon": 2, "offhand": 2}
const SKIN_TOL := 0.07  # how near (per channel, 0..1) a colour must be to the face's to count as skin in a guess
const GREY_SAT := 0.2  # a guess's weapon: pixels this grey or greyer (metal, steel, wood shadow)
const WEAPON_MIN := 5  # and at least this long
const FILLS := ["mirror", "continue", "tone"]
const EIGHT := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
const FOUR := [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]


# --- loading

# A PNG (res://, user:// or an absolute path), or one frame of a sheet: "path@x,y,w,h".
static func load_source(spec: String) -> Image:
	var path := spec.get_slice("@", 0)
	var img := Image.new()
	if spec == "" or img.load(ProjectSettings.globalize_path(path)) != OK:
		return Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	if spec.contains("@"):
		var r := spec.get_slice("@", 1).split(",")
		if r.size() == 4:
			img = img.get_region(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	return img


static func can_load(spec: String) -> bool:
	var path := spec.get_slice("@", 0)
	return path.get_extension().to_lower() == "png" and FileAccess.file_exists(path if path.begins_with("res://") or path.begins_with("user://") else path)


static func any_alpha(o: PackedByteArray) -> bool:
	for i in range(3, o.size(), 4):
		if o[i] > 0:
			return true
	return false


static func blank(n: int) -> PackedByteArray:
	var a := PackedByteArray()
	a.resize(n)
	a.fill(0)
	return a


static func lum(c: Color) -> float:
	return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b


static func near(a: Color, b: Color, tol: float) -> bool:
	return absf(a.r - b.r) <= tol and absf(a.g - b.g) <= tol and absf(a.b - b.b) <= tol


static func dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()


# The bounding box of a mask's set cells (size 0: none).
static func bbox(m: PackedByteArray, w: int) -> Rect2i:
	var r := Rect2i()
	var any := false
	for i in m.size():
		if m[i]:
			var p := Vector2i(i % w, i / w)
			r = Rect2i(p, Vector2i.ONE) if not any else r.expand(p).merge(Rect2i(p, Vector2i.ONE))
			any = true
	return r


# --- the best guess

# The eyes: the two darkest pixels on one row, 2 to 4 apart, lighter skin between them, in the head's rows (Util/folk.py harvest-head's
# finder). {at = left eye, gap} or {}.
static func find_eyes(img: Image, top := 0, bottom := -1) -> Dictionary:
	var W := img.get_width()
	if bottom < 0:
		bottom = img.get_height() - 1
	var best := {}
	var best_score := INF
	for y in range(top, bottom + 1):
		for x in range(1, W):
			var c := img.get_pixel(x, y)
			if c.a == 0:
				continue
			for d: int in [3, 2, 4]:
				if x + d >= W - 1:
					continue
				var q := img.get_pixel(x + d, y)
				if q.a == 0:
					continue
				var lightest_dark := maxf(lum(c), lum(q))
				var ok := true
				for k in range(1, d):
					var m := img.get_pixel(x + k, y)
					if m.a == 0 or lum(m) - lightest_dark <= 20.0 / 255.0:
						ok = false
						break
				if ok and lum(c) + lum(q) < best_score:
					best_score = lum(c) + lum(q)
					best = {at = Vector2i(x, y), gap = d}
	return best


# Every slot's first guess, from colour clusters and place: the eyes find the face; the skin around them and what lies between is the head;
# what crowns it is a helmet when it has a brim (wider than the face) or a colour of its own, else hair; what frames the face at the sides
# is hair; below, the torso is the head's width and a little more, down about a third of the figure; a long grey run outside it is the weapon.
# Arms and legs are left to a box or the brush. {slot: mask}.
static func guess(img: Image) -> Dictionary:
	var W := img.get_width()
	var H := img.get_height()
	var used := img.get_used_rect()
	var out := {}
	if used.size == Vector2i.ZERO:
		return out
	var top := used.position.y
	var bottom := used.end.y - 1
	var fig_h := bottom - top + 1
	var e := find_eyes(img, top + 1, top + int(fig_h * 0.45))
	var eye_row: int = e.at.y if not e.is_empty() else top + int(fig_h * 0.18)
	var width := func(y: int) -> int:
		var n := 0
		for x in W:
			if img.get_pixel(x, y).a > 0:
				n += 1
		return n
	# the head's last row: down from the eyes while the rows stay about the face's width (the shoulders are wider)
	var head_bottom := eye_row
	var w0: int = width.call(eye_row)
	for y in range(eye_row + 1, mini(eye_row + 5, bottom + 1)):
		if width.call(y) > w0 + 1:
			break
		head_bottom = y
	var seeds: Array[Color] = []
	if not e.is_empty():
		for x in range(e.at.x + 1, e.at.x + e.gap):
			seeds.append(img.get_pixel(x, e.at.y))
	var eyes := {}
	if not e.is_empty():
		eyes[e.at] = true
		eyes[e.at + Vector2i(e.gap, 0)] = true
	# the forehead: rows straight above the eyes that show skin between them and are no wider than the eye row (two at most); above it
	# is the crown (a cap the skin's colour still stops at its brim)
	var ex0: int = e.at.x if not e.is_empty() else 0
	var ex1: int = e.at.x + e.gap if not e.is_empty() else W - 1
	var s0 := eye_row
	for y in range(eye_row - 1, maxi(top, eye_row - 2) - 1, -1):
		var skin_between := false
		for x in range(ex0 + 1, ex1):
			if img.get_pixel(x, y).a > 0 and _skin(img.get_pixel(x, y), seeds):
				skin_between = true
		if not skin_between or width.call(y) > w0 + 1:
			break
		s0 = y
	if e.is_empty():
		s0 = top
	var crown: Array[Vector2i] = []
	var crown_cols: Array[Color] = []
	var hx0 := W
	var hx1 := -1
	for y in range(top, head_bottom + 1):
		for x in W:
			var c := img.get_pixel(x, y)
			if c.a == 0:
				continue
			hx0 = mini(hx0, x)
			hx1 = maxi(hx1, x)
			if y < s0:
				crown.append(Vector2i(x, y))
				if not c in crown_cols:
					crown_cols.append(c)
	# the face's rows: skin and eyes are the head; beside the eyes, the crown's colours are its sides (a hood's) and the rest down to just
	# below the eyes is hair; outside the face's columns, hair; the rest (a mouth, a beard) the head
	var fx0 := ex0
	var fx1 := ex1
	for y in range(s0, head_bottom + 1):
		for x in W:
			if img.get_pixel(x, y).a > 0 and _skin(img.get_pixel(x, y), seeds):
				fx0 = mini(fx0, x)
				fx1 = maxi(fx1, x)
	var head := blank(W * H)
	var hair := blank(W * H)
	var sides: Array[Vector2i] = []
	for y in range(s0, head_bottom + 1):
		for x in W:
			var c := img.get_pixel(x, y)
			if c.a == 0:
				continue
			var beside := x < ex0 or x > ex1
			if eyes.has(Vector2i(x, y)) or _skin(c, seeds) or e.is_empty():
				head[y * W + x] = 1
			elif beside and _skin(c, crown_cols):
				sides.append(Vector2i(x, y))
			elif (beside and y <= eye_row + 1) or x < fx0 or x > fx1:
				hair[y * W + x] = 1
			else:
				head[y * W + x] = 1
	if not crown.is_empty():
		var widest := 0
		var mean := Color(0, 0, 0)
		for y in range(top, s0):
			widest = maxi(widest, crown.filter(func(p: Vector2i) -> bool: return p.y == y).size())
		for p in crown:
			mean += img.get_pixel(p.x, p.y)
		mean /= float(crown.size())
		var side_mean := Color(0, 0, 0)
		var n := 0
		for i in hair.size():
			if hair[i]:
				side_mean += img.get_pixel(i % W, i / W)
				n += 1
		var own_colour := n > 0 and dist(mean, side_mean / float(n)) > 0.19
		var helmet := widest >= fx1 - fx0 + 2 or own_colour
		var crown_mask := blank(W * H)
		for p in crown + sides:
			crown_mask[p.y * W + p.x] = 1
		if helmet:
			out["helmet"] = crown_mask
		else:
			for p in crown + sides:
				hair[p.y * W + p.x] = 1
	else:
		for p in sides:
			hair[p.y * W + p.x] = 1
	out["head"] = head
	if hair.has(1):
		out["hair"] = hair
	# below the head: the weapon first (a long grey run reaching outside the torso's columns), then the torso
	var tx0 := hx0 - 1
	var tx1 := hx1 + 1
	var taken := {}
	var best: Array = []
	for y in range(head_bottom + 1, H):
		for x in W:
			var p := Vector2i(x, y)
			var c := img.get_pixel(x, y)
			if taken.has(p) or c.a == 0 or c.s > GREY_SAT or _skin(c, seeds):
				continue
			var comp: Array = [p]
			taken[p] = true
			var k := 0
			while k < comp.size():
				for d: Vector2i in EIGHT:
					var q: Vector2i = comp[k] + d
					if q.x < 0 or q.y <= head_bottom or q.x >= W or q.y >= H or taken.has(q):
						continue
					var qc := img.get_pixel(q.x, q.y)
					if qc.a > 0 and qc.s <= GREY_SAT and not _skin(qc, seeds):
						taken[q] = true
						comp.append(q)
				k += 1
			var r := Rect2i(comp[0], Vector2i.ONE)
			for q: Vector2i in comp:
				r = r.expand(q).merge(Rect2i(q, Vector2i.ONE))
			var outside := comp.any(func(q: Vector2i) -> bool: return q.x < tx0 or q.x > tx1)
			if outside and maxi(r.size.x, r.size.y) >= WEAPON_MIN and comp.size() > best.size():
				best = comp
	var weapon := blank(W * H)
	for q: Vector2i in best:
		weapon[q.y * W + q.x] = 1
	if not best.is_empty():
		out["weapon"] = weapon
	var torso := blank(W * H)
	var t_end := mini(bottom, head_bottom + int(round(fig_h * 9.0 / 24.0)))
	for y in range(head_bottom + 1, t_end + 1):
		for x in range(maxi(tx0, 0), mini(tx1, W - 1) + 1):
			if img.get_pixel(x, y).a > 0 and not weapon[y * W + x]:
				torso[y * W + x] = 1
	if torso.has(1):
		out["torso"] = torso
	return out


static func _skin(c: Color, seeds: Array[Color]) -> bool:
	for s in seeds:
		if near(c, s, SKIN_TOL):
			return true
	return false


# --- the gap fill (20/80)

# Cells of the slots drawn over `slot` inside its hull (its known pixels' box; a head or hair reaches up to its covers' top too: hair under a
# helmet), less its own: what a covering part hid.
static func auto_hole(doc: CutDoc, slot: String) -> PackedByteArray:
	var W := doc.w
	var own := doc.layer(slot)
	var r := own.get_used_rect()
	var hole := blank(W * doc.h)
	if r.size == Vector2i.ZERO:
		return hole
	var cover := blank(W * doc.h)
	for c: String in COVERS.get(slot, []):
		var m := doc.mask(c)
		for i in m.size():
			if m[i]:
				cover[i] = 1
	var y0 := r.position.y
	if slot in ["head", "hair"]:
		for i in cover.size():
			if cover[i] and i % W >= r.position.x and i % W < r.end.x:
				y0 = mini(y0, i / W)
	for y in range(y0, r.end.y):
		for x in range(r.position.x, r.end.x):
			var i := y * W + x
			if cover[i] and own.get_pixel(x, y).a == 0:
				hole[i] = 1
	return hole


# The slot's over with its hole cells estimated: `mirror` (across the slot's axis: a head's centre for what rides the head), then `continue`
# (the column, else the row, continued from the nearest pixels the sprite shows, reflected about the edge so stripes and shading carry on),
# then `tone` (the nearest tones, picked in a fixed scatter so the patch has texture, not a flat smear). Each falls through to the next where it
# finds nothing. Cells go nearest-first, so a patch grows in from its edge.
static func fill(doc: CutDoc, slot: String, how: String) -> PackedByteArray:
	var W := doc.w
	var H := doc.h
	var hl := doc.hole(slot)
	if hl.is_empty() or not hl.has(1):
		hl = auto_hole(doc, slot)
	var img := doc.layer(slot)
	var orig := blank(W * H)  # what the sprite (or an earlier fill) shows of the slot
	for i in W * H:
		if img.get_pixel(i % W, i / W).a > 0 and not hl[i]:
			orig[i] = 1
	var known := orig.duplicate()
	var order := _nearest_first(hl, known, W, H)
	var o := doc.over(slot)
	o = o.duplicate() if not o.is_empty() else blank(W * H * 4)
	var ax := axis(doc, slot, hl)
	var scalp := Color(0, 0, 0, 0)  # under hair or a helmet a head is skin (split-head's scalp): the skin between its eyes, else its commonest
	if slot == "head":
		var e := find_eyes(img)
		scalp = img.get_pixel(e.at.x + 1, e.at.y) if not e.is_empty() else _commonest(img, orig)
	for p: Vector2i in order:
		var c := scalp
		if c.a == 0 and how == "mirror":
			var q := Vector2i(roundi(2.0 * ax - p.x), p.y)
			if q.x >= 0 and q.x < W and orig[q.y * W + q.x]:
				c = img.get_pixel(q.x, q.y)
		if c.a == 0 and how in ["mirror", "continue"]:
			c = _along(img, orig, p, W, H)
		if c.a == 0:
			c = _tone(img, known, p, W, H)
		if c.a == 0:
			continue
		var i := p.y * W + p.x
		img.set_pixel(p.x, p.y, c)
		known[i] = 1
		o[i * 4] = c.r8
		o[i * 4 + 1] = c.g8
		o[i * 4 + 2] = c.b8
		o[i * 4 + 3] = 255
	return o


# The colour the most known pixels show.
static func _commonest(img: Image, known: PackedByteArray) -> Color:
	var n := {}
	var best := Color(0, 0, 0, 0)
	for i in known.size():
		if known[i]:
			var c := img.get_pixel(i % img.get_width(), i / img.get_width())
			n[c] = n.get(c, 0) + 1
			if best.a == 0 or n[c] > n[best]:
				best = c
	return best


# The hole's cells by their 4-step distance from what's known (cells no path reaches last, in reading order).
static func _nearest_first(hl: PackedByteArray, known: PackedByteArray, W: int, H: int) -> Array[Vector2i]:
	var dist_of := {}
	var queue: Array[Vector2i] = []
	for i in hl.size():
		if hl[i]:
			var p := Vector2i(i % W, i / W)
			for d: Vector2i in FOUR:
				var q := p + d
				if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and known[q.y * W + q.x] and not hl[q.y * W + q.x]:
					dist_of[p] = 1
					queue.append(p)
					break
	var k := 0
	while k < queue.size():
		var p := queue[k]
		k += 1
		for d: Vector2i in FOUR:
			var q := p + d
			if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and hl[q.y * W + q.x] and not dist_of.has(q):
				dist_of[q] = dist_of[p] + 1
				queue.append(q)
	for i in hl.size():
		if hl[i] and not dist_of.has(Vector2i(i % W, i / W)):
			queue.append(Vector2i(i % W, i / W))
	return queue


# The column continued, else the row: from the nearest shown pixel q, the run of shown pixels beyond it read as a repeating pattern (period 1
# to 3, the one its pixels agree with best) and carried on back to the cell, so stripes, checks and a row's shading continue, not smear.
static func _along(img: Image, orig: PackedByteArray, p: Vector2i, W: int, H: int) -> Color:
	for axis_step: Array in [[Vector2i(0, 1), Vector2i(0, -1)], [Vector2i(1, 0), Vector2i(-1, 0)]]:
		var lim := H if axis_step[0].y != 0 else W
		for d in range(1, lim):
			var run: Array[Color] = []  # the longer of the two runs met at this distance
			for s: Vector2i in axis_step:
				var q := p + s * d
				var one: Array[Color] = []
				var r := q
				while one.size() < 6 and r.x >= 0 and r.y >= 0 and r.x < W and r.y < H and orig[r.y * W + r.x]:
					one.append(img.get_pixel(r.x, r.y))
					r += s
				if one.size() > run.size():
					run = one
			if not run.is_empty():
				var period := 1
				var best := -1.0
				for P in range(1, 4):
					if run.size() < P + 1:
						break
					var agree := 0
					for k in run.size() - P:
						if run[k].is_equal_approx(run[k + P]):
							agree += 1
					var score := agree / float(run.size() - P)
					if score > best + 1e-6:
						best = score
						period = P
				return run[(period - d % period) % period]
	return Color(0, 0, 0, 0)


# The tones of the nearest ring of known pixels, one picked by the cell's place (a fixed scatter: texture, not a smear).
static func _tone(img: Image, known: PackedByteArray, p: Vector2i, W: int, H: int) -> Color:
	for r in range(1, maxi(W, H)):
		var ring: Array[Color] = []
		for y in range(p.y - r, p.y + r + 1):
			for x in range(p.x - r, p.x + r + 1):
				if maxi(absi(x - p.x), absi(y - p.y)) != r or x < 0 or y < 0 or x >= W or y >= H or not known[y * W + x]:
					continue
				ring.append(img.get_pixel(x, y))
		if not ring.is_empty():
			ring.sort_custom(func(a: Color, b: Color) -> bool: return lum(a) < lum(b))
			return ring[(p.x * 7 + p.y * 13) % ring.size()]
	return Color(0, 0, 0, 0)


# The mirror's axis: the head's centre column for what rides the head (hair, helmet), else the slot's own (shown and hole cells together).
static func axis(doc: CutDoc, slot: String, hl: PackedByteArray) -> float:
	var of := "head" if slot in RIDE and doc.mask("head").has(1) else slot
	var r := doc.layer(of).get_used_rect()
	if of == slot:
		var hr := bbox(hl, doc.w)
		r = hr if r.size == Vector2i.ZERO else (r.merge(hr) if hr.size != Vector2i.ZERO else r)
	return (r.position.x + r.end.x - 1) / 2.0


# --- tones on the material ramps

# Colour groups (k-means on RGB, seeded by brightness), largest first: [{colours: {Color: count}, n}].
static func groups(counts: Dictionary, k: int) -> Array:
	var cs: Array = counts.keys()
	cs.sort_custom(func(a: Color, b: Color) -> bool: return lum(a) < lum(b))
	k = mini(k, cs.size())
	if k <= 1:
		return [{colours = counts, n = counts.values().reduce(func(a: int, b: int) -> int: return a + b, 0)}]
	var cent: Array = []
	for j in k:
		cent.append(cs[roundi(j * (cs.size() - 1) / float(k - 1))])
	var gs: Array = []
	for _it in 12:
		gs = []
		for j in k:
			gs.append({})
		for c: Color in cs:
			var best := 0
			for j in range(1, k):
				if dist(c, cent[j]) < dist(c, cent[best]):
					best = j
			gs[best][c] = counts[c]
		for j in k:
			if gs[j].is_empty():
				continue
			var s := Color(0, 0, 0, 0)
			var n := 0
			for c: Color in gs[j]:
				s += c * gs[j][c]
				n += gs[j][c]
			cent[j] = s / n
	var out: Array = []
	for g: Dictionary in gs:
		if not g.is_empty():
			out.append({colours = g, n = g.values().reduce(func(a: int, b: int) -> int: return a + b, 0)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.n > b.n)
	return out


# A group's colours onto n tones by brightness rank (one colour: the base tone, the third of four).
static func by_rank(colours: Array, n: int) -> Dictionary:
	var cs := colours.duplicate()
	cs.sort_custom(func(a: Color, b: Color) -> bool: return lum(a) < lum(b))
	var out := {}
	for i in cs.size():
		out[cs[i]] = mini(n - 1, n / 2) if cs.size() == 1 else roundi(i * (n - 1) / float(cs.size() - 1))
	return out


# The slot's colours as material tones: {map: {Color: Color}, materials: {material: [hex]}, skin: Color}. "ramp": each group takes the
# ramp (of the slot's materials) it sits nearest by rank, a material once; "own": its own colours, merged to four by brightness.
static func tones_of(counts: Dictionary, slot: String, mode: String) -> Dictionary:
	var out := {map = {}, materials = {}, skin = Color(0, 0, 0, 0)}
	if counts.is_empty():
		return out
	var taken := {}
	for g: Dictionary in groups(counts, GROUPS.get(slot, 2)):
		var cols: Array = g.colours.keys()
		var best := ["", "", INF]
		for m: String in MATS.get(slot, ["cloth"]):
			if taken.has(m):
				continue
			for rn in PartData.ramp_names(m):
				var ramp := PartData.ramp(m, rn)
				var rank := by_rank(cols, ramp.size())
				var cost := 0.0
				for c: Color in cols:
					cost += dist(c, ramp[rank[c]]) * g.colours[c]
				if cost < best[2]:
					best = [m, rn, cost]
		if best[0] == "":
			continue
		var m: String = best[0]
		taken[m] = true
		var tones: Array[Color] = []
		if mode == "own":
			cols.sort_custom(func(a: Color, b: Color) -> bool: return lum(a) < lum(b))
			if cols.size() > 4:
				for i in 4:
					tones.append(cols[roundi(i * (cols.size() - 1) / 3.0)])
			else:
				tones.assign(cols)
			for c: Color in cols:
				var t := tones[0]
				for u in tones:
					if absf(lum(u) - lum(c)) < absf(lum(t) - lum(c)):
						t = u
				out.map[c] = Color(t, 1.0)
		else:
			tones = PartData.ramp(m, best[1])
			var rank := by_rank(cols, tones.size())
			for c: Color in cols:
				out.map[c] = tones[rank[c]]
		out.materials[m] = Array(tones).map(func(t: Color) -> String: return "#" + t.to_html(false))
		if m == "skin":
			out.skin = tones[mini(tones.size() - 1, 2)]
	return out


# --- snapping a slot to its folk frame

# The neck in source pixels: under the head's middle (its own box when there's no head), where head, hair and helmet all hang from.
static func neck(doc: CutDoc, slot: String) -> Vector2i:
	var r := doc.layer("head").get_used_rect()
	if r.size == Vector2i.ZERO:
		r = doc.layer(slot).get_used_rect()
	return Vector2i((r.position.x + r.end.x) / 2, r.end.y)


# A held thing's class: the one asked, else by its length (weapons.json bands).
static func class_of(slot: String, length: int, asked := "") -> String:
	if asked != "":
		return asked
	if slot == "offhand":
		return "shield"
	if length <= 8:
		return "dagger"
	if length <= 14:
		return "blade"
	if length <= 17:
		return "heavy"
	return "polearm"


# The slot as its part: {img, side (the sidecar), dir (under the project root), file, poses {name: Image}} or {} when it has no pixels.
static func snap(doc: CutDoc, slot: String, cls := "") -> Dictionary:
	var lay := doc.layer(slot)
	var r := lay.get_used_rect()
	if r.size == Vector2i.ZERO:
		return {}
	var eyes := {}
	if slot == "head":
		eyes = find_eyes(lay, r.position.y, r.end.y - 1)
	var eye_px := {}  # the eyes found, and the same colour straight above or below (a two-row eye): the eye layer draws them
	if not eyes.is_empty():
		for at: Vector2i in [eyes.at, eyes.at + Vector2i(eyes.gap, 0)]:
			var ec := lay.get_pixel(at.x, at.y)
			for dy in [-1, 0, 1]:
				var q: Vector2i = at + Vector2i(0, dy)
				if doc.inside(q) and lay.get_pixel(q.x, q.y).is_equal_approx(ec):
					eye_px[q] = true
	var counts := {}
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := lay.get_pixel(x, y)
			if c.a > 0 and not eye_px.has(Vector2i(x, y)):
				counts[c] = counts.get(c, 0) + 1
	var t := tones_of(counts, slot, doc.tones)
	var toned := Image.create_empty(doc.w, doc.h, false, Image.FORMAT_RGBA8)
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := lay.get_pixel(x, y)
			if c.a > 0:
				toned.set_pixel(x, y, t.skin if eye_px.has(Vector2i(x, y)) else t.map.get(c, t.skin))  # the eyes: the skin's base (the eye layer draws them at eye_at)
	var side := {"title": "", "ai": true, "slot": slot, "cut": doc.source, "tolerance": 0, "materials": t.materials}
	if slot in RIDE:
		var img := toned.get_region(r)
		var j := neck(doc, slot) - r.position
		side.merge({"rig": UvFolk.RIG, "kind": "head" if slot == "head" else ("hair" if slot == "hair" else "part"), "joint": [j.x, j.y]})
		if slot == "head" and not eyes.is_empty():
			side.merge({"eye_at": [eyes.at.x - r.position.x, eyes.at.y - r.position.y], "eye_gap": eyes.gap, "skin": "#" + t.skin.to_html(false)})
		if slot == "helmet":
			side["covers"] = "hair"
		return {img = img, side = side, dir = "Assets/uv/parts/folk/", file = slot, poses = {}}
	if slot in HELD:
		return _held(doc, slot, toned, side, cls)
	return _piece(slot, toned, r, side)


# A held thing on the 24x24 canvas: its grip (the pixel the hand touches most) at (12,12), turned by a flip or a quarter turn (no pixel
# lost) so its tip points the class's rest way; a blade or dagger also draws `ne` (weapons.json drawn), a nearest-pixel turn of 22.5 degrees.
static func _held(doc: CutDoc, slot: String, toned: Image, side: Dictionary, cls: String) -> Dictionary:
	var m := doc.layer(slot)
	var px: Array[Vector2i] = []
	var sum := Vector2.ZERO
	var opaque := 0
	for y in doc.h:
		for x in doc.w:
			if m.get_pixel(x, y).a > 0:
				px.append(Vector2i(x, y))
			if doc.src.get_pixel(x, y).a > 0:
				sum += Vector2(x, y)
				opaque += 1
	var grip := px[0]
	var most := -1
	var centre := sum / maxi(opaque, 1)
	for p in px:
		var touch := 0
		for d: Vector2i in EIGHT:
			var q := p + d
			if doc.inside(q) and doc.src.get_pixel(q.x, q.y).a > 0 and m.get_pixel(q.x, q.y).a == 0:
				touch += 1
		if touch > most or (touch == most and Vector2(p).distance_to(centre) < Vector2(grip).distance_to(centre)):
			most = touch
			grip = p
	var tip := grip
	for p in px:
		if p.distance_squared_to(grip) > tip.distance_squared_to(grip):
			tip = p
	var r := m.get_used_rect()
	var wc: Dictionary = PartData.table("weapons")
	var c := class_of(slot, maxi(r.size.x, r.size.y), cls)
	var spec: Dictionary = (wc.get("classes", {}) as Dictionary).get(c, {})
	var rest := String(spec.get("rest", "nne"))
	var want := _compass(rest)
	var ops := [[1, 0, 0, 1], [-1, 0, 0, 1], [1, 0, 0, -1], [-1, 0, 0, -1], [0, 1, 1, 0], [0, -1, 1, 0], [0, 1, -1, 0], [0, -1, -1, 0]]
	var best: Array = ops[0]
	var d0 := Vector2(tip - grip)
	for o: Array in ops:
		var v := Vector2(o[0] * d0.x + o[1] * d0.y, o[2] * d0.x + o[3] * d0.y)
		var bv := Vector2(best[0] * d0.x + best[1] * d0.y, best[2] * d0.x + best[3] * d0.y)
		if v.normalized().dot(want) > bv.normalized().dot(want) + 1e-6:
			best = o
	var g: Array = wc.get("grip", [12, 12])
	var cv: Array = wc.get("canvas", [24, 24])
	var img := Image.create_empty(int(cv[0]), int(cv[1]), false, Image.FORMAT_RGBA8)
	for p in px:
		var q := p - grip
		var x: int = int(g[0]) + best[0] * q.x + best[1] * q.y
		var y: int = int(g[1]) + best[2] * q.x + best[3] * q.y
		if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
			img.set_pixel(x, y, toned.get_pixel(p.x, p.y))
	if cls == "":  # the class by the length as drawn on the canvas (what parts.py check measures)
		var placed := img.get_used_rect()
		var c2 := class_of(slot, maxi(placed.size.x, placed.size.y))
		var spec2: Dictionary = (wc.get("classes", {}) as Dictionary).get(c2, {})
		if String(spec2.get("rest", "nne")) == rest:
			c = c2
			spec = spec2
	side.merge({"body": "medium", "class": c, "rig": UvFolk.RIG})
	var poses := {}
	for o: String in spec.get("drawn", []):
		poses[o] = turned(img, Vector2i(int(g[0]), int(g[1])), _compass(o).angle_to(want))
	return {img = img, side = side, dir = "Assets/parts/weapon/", file = rest, poses = poses}


# A compass name as a screen direction (y down): n = (0, -1), nne 22.5 degrees east of it, ...
static func _compass(name: String) -> Vector2:
	var names := ["n", "nne", "ne", "ene", "e", "ese", "se", "sse", "s", "ssw", "sw", "wsw", "w", "wnw", "nw", "nnw"]
	var k := maxi(names.find(name), 0)
	var a := deg_to_rad(22.5 * k)
	return Vector2(sin(a), -cos(a))


# img turned by angle (radians, screen y down) about c, each pixel from its nearest source pixel.
static func turned(img: Image, c: Vector2i, angle: float) -> Image:
	var out := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var v := Vector2(x - c.x, y - c.y).rotated(angle)
			var sx := c.x + roundi(v.x)
			var sy := c.y + roundi(v.y)
			if sx >= 0 and sy >= 0 and sx < img.get_width() and sy < img.get_height():
				out.set_pixel(x, y, img.get_pixel(sx, sy))
	out.set_pixel(c.x, c.y, img.get_pixel(c.x, c.y))
	return out


# A torso, arm or leg cut resampled into its letters on the 16x24 folk texture (nearest pixel, as Util/folk.py harvest-torso); the screen-right
# letter mirrored.
static func _piece(slot: String, toned: Image, r: Rect2i, side: Dictionary) -> Dictionary:
	var tex: Array = UvFolk.R()["texture"]
	var img := Image.create_empty(int(tex[0]), int(tex[1]), false, Image.FORMAT_RGBA8)
	var spec: Array = PIECE[slot]
	for ch: String in spec[1]:
		var lr := letter_rect(ch)
		var mirror := ch == ch.to_upper()
		for j in lr.size.y:
			for i in lr.size.x:
				var si := int(i * r.size.x / float(lr.size.x))
				if mirror:
					si = r.size.x - 1 - si
				var c := toned.get_pixel(r.position.x + si, r.position.y + int(j * r.size.y / float(lr.size.y)))
				if c.a > 0:
					img.set_pixel(lr.position.x + i, lr.position.y + j, c)
	side.merge({"rig": UvFolk.RIG, "kind": "piece", "slot": spec[0]})
	return {img = img, side = side, dir = "Assets/uv/pieces/folk/", file = slot, poses = {}}


# A letter's texels' box on the folk rest layout.
static func letter_rect(ch: String) -> Rect2i:
	var rows: Array = UvFolk.R()["rest"]
	var r := Rect2i()
	var any := false
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == ch:
				r = Rect2i(x, y, 1, 1) if not any else r.merge(Rect2i(x, y, 1, 1))
				any = true
	return r


# --- writing

# Where a slot saved as name lands, under root (the project, or a --to dir laid out like it): the PNG path.
static func path_of(slot: String, name: String, cls := "", doc: CutDoc = null) -> String:
	if slot in RIDE:
		return "Assets/uv/parts/folk/%s-%s-ai.png" % [name, slot]
	if slot in HELD:
		var rest := "nne"
		if doc:
			var s := snap(doc, slot, cls)
			rest = String(s.get("file", rest))
		return "Assets/parts/weapon/%s-%s-ai.png" % [name, rest]
	return "Assets/uv/pieces/folk/%s-%s-ai.png" % [name, slot]


# Whether a file there is a shipped part (one the cut tool didn't write): never overwritten.
static func shipped(path: String) -> bool:
	var side := "res://" + path.get_basename() + ".json"
	if not FileAccess.file_exists("res://" + path):
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(side)) if FileAccess.file_exists(side) else null
	return not (d is Dictionary and d.has("cut"))


# The slot written as a folk part under root: PNG, sidecar, SpritePart .tres (its paths are res:// ones, as if root were the project: a --to
# dir is a staging copy to lay over it). The paths written.
static func save(doc: CutDoc, slot: String, name: String, root := "res://", cls := "") -> PackedStringArray:
	var s := snap(doc, slot, cls)
	if s.is_empty():
		return PackedStringArray()
	root = root.trim_suffix("/") + "/"
	var rel := path_of(slot, name, cls, doc)
	var side: Dictionary = s.side
	side["title"] = "%s %s ??" % [name.replace("-", " "), slot.replace("_", " ")]
	var out := PackedStringArray()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root + rel.get_base_dir()))
	(s.img as Image).save_png(root + rel)
	_json(root + rel.get_basename() + ".json", side)
	out.append(root + rel)
	var poses := ""
	var exts := ""
	var n := 3
	for o: String in s.poses:
		var prel := "%s/%s-%s-ai.png" % [rel.get_base_dir(), name, o]
		(s.poses[o] as Image).save_png(root + prel)
		_json(root + prel.get_basename() + ".json", side.merged({"pose": o}, true))
		out.append(root + prel)
		exts += '[ext_resource type="Texture2D" path="res://%s" id="%d_%s"]\n' % [prel, n, o]
		poses += '&"%s": ExtResource("%d_%s")\n' % [o, n, o]
		n += 1
	var f := FileAccess.open(root + rel.get_basename() + ".tres", FileAccess.WRITE)
	f.store_string('[gd_resource type="Resource" script_class="SpritePart" format=3]\n\n[ext_resource type="Script" path="%s" id="1_part"]\n[ext_resource type="Texture2D" path="res://%s" id="2_tex"]\n%s\n[resource]\nscript = ExtResource("1_part")\nslot = &"%s"\ntexture = ExtResource("2_tex")\ntitle = %s\nai = true\n%s' % [(SpritePart as Script).resource_path, rel, exts, String(side["slot"]), JSON.stringify(side["title"]), ("poses = {\n%s}\n" % poses) if poses != "" else ""])
	f.close()
	out.append(root + rel.get_basename() + ".tres")
	return out


static func _json(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d, " ") + "\n")
	f.close()
