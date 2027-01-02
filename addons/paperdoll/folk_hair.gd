@tool
class_name FolkHair
extends RefCounted

# Procedural hair and beards for folk heads (docs/folk/hair.md). Util/folk_hair.py is the reference: the same spec on the same face
# gives the same pixels here (Tests/folk_hair_test.gd). A hair is drawn for a face (its sidecar's joint and eye_at, its silhouette) from a
# spec: a style (straight, long, curly, coily, wild), a ramp and properties (crown, volume, length, fringe, curl segments, stiffness).
# Every pixel is in one of three layers: the core (firm on the scalp) or the loose strands behind the body ("back") or over it
# ("front"). A beard has its base on the jaw and loose strands below the chin that sway gently sideways with the unit's motion (sway).
# All maths is integer: a 32-bit LCG for the seeded choices, an integer ellipse for the crown, rows then columns for every scan.

const PARTS := "res://Assets/uv/parts/folk/"
# Assets/rigs/tables/folk.json (FolkTables), shared with Util/folk_hair.py. DIRS: 0 east, clockwise on screen (2 is down); LENGTHS: rows the
# loose hair hangs past the jaw; DROOP: a lock bending a step down: [on the back side, on the front].
static var DIRS: Array[Vector2i] = FolkTables.vectors("hair.dirs")
static var N4: Array[Vector2i] = FolkTables.vectors("hair.n4")
static var LENGTHS: Dictionary = FolkTables.at("hair.lengths")
static var BEARDS: Array = FolkTables.strings("hair.beards")
static var CURL: Dictionary = FolkTables.at("hair.curl")
static var STYLES: Array = FolkTables.strings("hair.styles")
static var DROOP: Dictionary = FolkTables.int_keys("hair.droop")


# ---- seeded choices (Util/folk_hair.py fnv, Rng) ----
static func fnv(s: String) -> int:
	var h := 2166136261
	for b in s.to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0xFFFFFFFF
	return h


class Rng:
	var s := 0

	func _init(seed: int) -> void:
		s = seed & 0xFFFFFFFF

	func next() -> int:
		s = (s * 1664525 + 1013904223) & 0xFFFFFFFF
		return s >> 16

	func below(n: int) -> int:
		return next() % n if n > 0 else 0

	func spread(avg: int, v: int) -> int:
		return avg - v + below(2 * v + 1) if v > 0 else avg


# A 0..1 (or 0..100) property as a whole percent (1 and under count as fractions).
static func pct(v: Variant, default: int) -> int:
	if v == null:
		return default
	if float(v) <= 1.0:
		return int(float(v) * 100.0 + 0.5)
	return int(v)


static func _yx(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)


static func _xy(a: Vector2i, b: Vector2i) -> bool:
	return a.x < b.x or (a.x == b.x and a.y < b.y)


static func _sorted(d: Dictionary) -> Array:
	var ks := d.keys()
	ks.sort_custom(_yx)
	return ks


# ---- configuration (Assets/rigs/folk.d/20-hair.json) ----
static func conf() -> Dictionary:
	return UvRig.rig("folk").get("hair_gen", {})


# A hair ramp's 4 tones (dark to light): a name in hair_gen.ramps, or "#rrggbb" (a dye).
static func ramp(name: String) -> Array[Color]:
	if name.begins_with("#"):
		return PartOps.dye_ramp(Color(name))
	var rs: Dictionary = conf().get("ramps", {})
	var r: Array = rs.get(name, rs.get("brunette", []))
	var out: Array[Color] = []
	for h: String in r:
		out.append(Color(h))
	return out


# A beard's length: the spec's own, else the first tag that names one (hair_gen.beard_tags), else short.
static func beard_length(spec: Dictionary, tags: Variant) -> String:
	if String(spec.get("length", "")) in BEARDS:
		return String(spec["length"])
	var bt: Dictionary = conf().get("beard_tags", {})
	if tags is Array:
		for t: Variant in tags:
			if bt.has(String(t)):
				return String(bt[String(t)])
	return "short"


# ---- the face ----
static func face_of(face_px: Dictionary, side: Dictionary) -> Dictionary:
	var lo := 1 << 30
	var hi := -(1 << 30)
	var top := 1 << 30
	var bot := -(1 << 30)
	for k: Vector2i in face_px:
		lo = mini(lo, k.x)
		hi = maxi(hi, k.x)
		top = mini(top, k.y)
		bot = maxi(bot, k.y)
	var ey := int(side["eye_at"][1])
	var ex := int(side["eye_at"][0])
	var gap := int(side.get("eye_gap", 3))
	var F := {}
	for k: Vector2i in face_px:
		F[k] = true
	return {"F": F, "lo": lo, "hi": hi, "top": top, "bot": bot, "ey": ey, "nx": ex + (gap + 1) / 2}


static func boundary(M: Dictionary) -> Array:
	var out := []
	for k: Vector2i in _sorted(M):
		for d in N4:
			if not M.has(k + d):
				out.append(k)
				break
	return out


static func bbox(M: Dictionary) -> Rect2i:
	var x0 := 1 << 30
	var y0 := 1 << 30
	var x1 := -(1 << 30)
	var y1 := -(1 << 30)
	for k: Vector2i in M:
		x0 = mini(x0, k.x)
		y0 = mini(y0, k.y)
		x1 = maxi(x1, k.x)
		y1 = maxi(y1, k.y)
	return Rect2i(x0, y0, x1 - x0, y1 - y0)  # position and the far corner's offset (inclusive)


# Orphans (no 4-neighbour) dropped, pinholes (all 4 neighbours hair) filled with their upper neighbour's tone. keep: never drop.
static func clean(T: Dictionary, keep: Dictionary) -> Dictionary:
	var out := {}
	for k: Vector2i in _sorted(T):
		var has := keep.has(k)
		for d in N4:
			if T.has(k + d):
				has = true
		if has:
			out[k] = T[k]
	if out.is_empty():
		return out
	var b := bbox(out)
	var fills := {}
	for y in range(b.position.y, b.position.y + b.size.y + 1):
		for x in range(b.position.x, b.position.x + b.size.x + 1):
			var p := Vector2i(x, y)
			if out.has(p):
				continue
			var all4 := true
			for d in N4:
				if not out.has(p + d):
					all4 = false
			if all4:
				fills[p] = out[p + Vector2i(0, -1)]
	out.merge(fills, true)
	return out


# ---- hair ----
# The style's defaults under the spec. curl (loose, medium, tight, or 0..100 loose to tight) sets seg_len unless the spec gives one.
static func defaults(spec: Dictionary) -> Dictionary:
	var s: Dictionary = (conf().get("styles", {}).get(String(spec.get("style", "straight")), {}) as Dictionary).duplicate()
	s.merge(spec, true)
	if spec.has("curl") and not spec.has("seg_len"):
		var c: Variant = spec["curl"]
		if c is String or c is StringName:
			s["seg_len"] = int(CURL.get(String(c), s.get("seg_len", 3)))
		else:
			var v := pct(c, 50)
			s["seg_len"] = int(CURL["loose"]) if v < 34 else (int(CURL["medium"]) if v < 67 else int(CURL["tight"]))
	return s


# Rows the loose hair hangs past the jaw: a length name (hair.lengths) or a number of rows (0..12).
static func _length(s: Dictionary) -> int:
	var v: Variant = s.get("length", "short")
	if v is int or v is float:
		return clampi(int(v), 0, 12)
	return int(LENGTHS.get(String(v), 0))


# The dome over the scalp: an integer ellipse rounding over the face, `volume` px wider each side, down to the row over the eyes; a
# window over the forehead at the front (the hairline). Returns [dome, top row, brow row].
static func crown(f: Dictionary, s: Dictionary) -> Array:
	var vol := int(s.get("volume", 1))
	var up := maxi(1, int(s.get("crown", 1)))
	var lo: int = f["lo"]
	var hi: int = f["hi"]
	var top: int = f["top"]
	var ey: int = f["ey"]
	var F: Dictionary = f["F"]
	var cy := ey - 1
	var t0 := mini(mini(top - up, cy - 2), int(f["bot"]) - (hi - lo) - 1 - up)
	var A := hi - lo + 2 * vol + 1
	var B := 2 * (cy - t0) + 1
	var cx2 := lo + hi
	var D := {}
	for y in range(t0, cy + 1):
		for x in range(lo - vol - 1, hi + vol + 2):
			if (2 * x - cx2) * (2 * x - cx2) * B * B + (2 * y - 2 * cy) * (2 * y - 2 * cy) * A * A <= A * A * B * B:
				D[Vector2i(x, y)] = true
	for k: Vector2i in F:
		if k.y <= cy:
			D[k] = true
	var fr := int(s.get("fringe", 1))
	var cx := (lo + hi + 1) / 2
	var win := {}
	if fr < 2:
		for y in range(t0, cy + 1):
			for x in range(cx, hi + 1):
				if F.has(Vector2i(x, y)):
					var rows_down := cy - y
					var reach := 1 if fr == 1 else 2
					if x >= hi - 1 and fr == 0:
						reach += 1
					if rows_down < reach and not (x == cx and rows_down == reach - 1 and reach > 1):
						win[Vector2i(x, y)] = true
	for k: Vector2i in D:
		if k.x > hi and k.y >= top:
			win[k] = true
	for k: Vector2i in win:
		D.erase(k)
	return [D, t0, cy]


# The loose hair below the dome: the back of the head past the ear (short), the curtain past the jaw (shoulder, long).
static func hang(f: Dictionary, s: Dictionary, rng: Rng) -> Dictionary:
	var vol := int(s.get("volume", 1))
	var L := _length(s)
	var lo: int = f["lo"]
	var hi: int = f["hi"]
	var ey: int = f["ey"]
	var bot: int = f["bot"]
	var F: Dictionary = f["F"]
	var cx := (lo + hi) / 2
	var H := {}
	var back := lo + 1 if L == 0 else cx
	var end := ey + 1 if L == 0 else bot + L
	var x0 := lo - vol
	var wave := int(s.get("wave", 1 if String(s.get("style", "")) == "long" else 0))
	var wl := maxi(1, int(s.get("wave_len", 3)))
	var jit := int(s.get("ends", 1))
	for x in range(x0, back + 1):
		var e := end
		if x == x0 or x == back:
			e -= 1 + (1 if L >= 6 else 0)
		if L > 0 and jit != 0:
			e -= rng.below(jit + 1)
		if L == 0 and x > lo:
			e = ey
		for y in range(ey - 1, e + 1):
			if F.has(Vector2i(x, y)) and x > lo + 1:
				continue
			var sx := 0
			if wave == 1 and y > bot:
				sx = -1 if ((y - bot) / 3) % 2 == 1 else 0
			elif wave >= 2 and y > bot:
				sx = [0, -1, -2, -1][((y - bot) / wl) % 4]  # wavy: the curtain swings two columns and back
			H[Vector2i(x + sx, y)] = true
	return H


# A curl's pixels at size s (2..5) as [dx, dy, tone]: an integer disc, its first row's left half lit, its last row and right edge shaded.
static func clump(s: int) -> Array:
	var out := []
	for dy in s:
		for dx in s:
			if (2 * dx - (s - 1)) * (2 * dx - (s - 1)) + (2 * dy - (s - 1)) * (2 * dy - (s - 1)) <= s * s - 2 + (2 if s == 2 else 0):
				var t := 2
				if dy == s - 1 or (dx == s - 1 and dy >= 1):
					t = 1
				elif dy == 0 and dx <= (s - 1) / 2 and s >= 3:
					t = 3
				elif dy == 1 and dx == 0 and s >= 4:
					t = 3
				out.append([dx, dy, t])
	return out


static func _curl_order(a: Array, b: Array) -> bool:
	for i in [5, 0, 3, 4]:  # by lower edge, column, strand, segment (index 5 holds y + size)
		if a[i] != b[i]:
			return a[i] < b[i]
	return false


# Curly and coily hair as strands of curls (Util/folk_hair.py curls). -> [[x, y, size, strand, seg, y + size]] in drawing order.
static func curls(f: Dictionary, s: Dictionary, D: Dictionary) -> Array:
	var st := String(s.get("style", ""))
	var segl := maxi(2, int(s.get("seg_len", 3 if st == "curly" else 2)))
	var vr := int(s.get("seg_var", 1))
	var segs_spec: Array = s.get("segments", []) if s.get("segments") else []
	var lo: int = f["lo"]
	var ey: int = f["ey"]
	var bot: int = f["bot"]
	var cy := ey - 1
	var L := _length(s)
	var tops := {}
	for k: Vector2i in _sorted(D):
		if not tops.has(k.x):
			tops[k.x] = k.y
	var pitch := maxi(2, segl - 1)
	var out := []
	var xs := tops.keys()
	xs.sort()
	var i := 0
	for x in range(int(xs[0]), int(xs[-1]) + 1, pitch):
		var ps: Dictionary = segs_spec[i % segs_spec.size()] if not segs_spec.is_empty() else {}
		var r2 := Rng.new(fnv("%d:%d:%s" % [int(ps.get("seed", s.get("seed", 0))), i, st]))
		var bias := int(ps.get("bias", 0))
		var th := int(ps.get("thickness", 1)) - 1
		var back := x <= lo + 1
		var stop := cy if not back else (ey + 1 if L == 0 else bot + L)
		if s.has("seg_count") and back and L == 0:
			stop = maxi(stop, int(tops[x]) + int(s["seg_count"]) * (segl - 1))
		var n := 0
		var cx := x - (segl - 1) / 2 + r2.below(2) - (1 if back else 0)
		var ccy: int = int(tops[x]) - (segl - 1) / 2 + (i % 2 if st == "coily" else r2.below(2))
		while true:
			var sz := maxi(2, mini(5, r2.spread(segl, vr if n > 0 else 0) + th))
			out.append([cx, ccy, sz, i, n, ccy + sz])
			n += 1
			ccy += maxi(1, sz - 1)
			if back and L > 0:
				cx += -1 if r2.below(3) == 0 else 0
			cx += bias if n % 2 == 0 else 0
			if ccy + sz - 1 > stop:
				break
		i += 1
	out.sort_custom(_curl_order)
	return out


# Where a pixel of the crown's upper outline lies along it, back (-1024) over the top (0) to front (1024).
static func arc_key(k: Vector2i, cx2: int, cy: int) -> int:
	var dx := 2 * k.x - cx2
	var dy := 2 * cy - 2 * k.y
	var q := (absi(dx) * 1024) / maxi(absi(dx) + absi(dy), 1)
	return q if dx >= 0 else -q


# Wild hair: tapered locks rooted along the crown's upper outline, bent down by their want of stiffness (Util/folk_hair.py spikes).
static func spikes(f: Dictionary, s: Dictionary, rng: Rng, D: Dictionary) -> Dictionary:
	var stiff := pct(s.get("stiffness"), 60)
	var n := maxi(1, int(s.get("spikes", 5)))
	var cx2: int = int(f["lo"]) + int(f["hi"])
	var cy: int = int(f["ey"]) - 1
	var edge := []
	for k: Vector2i in boundary(D):
		if k.y <= cy - 1 and not D.has(k + Vector2i(0, -1)):
			edge.append([arc_key(k, cx2, cy), k.y, k.x])
	edge.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and (a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]))))
	var out := {}
	for i in n:
		var e: Array = edge[(2 * i + 1) * edge.size() / (2 * n)]
		var root := Vector2i(e[2], e[1])
		var t: int = e[0]
		var d := 4 if t < -700 else (5 if t < -250 else (6 if t <= 300 else 7))
		var side := -1 if t < 0 else 1
		var ln := maxi(1, rng.spread(int(s.get("spike_len", 3)), 1))
		var path := [[root, d]]
		var bend := 0
		var c := root
		for j in ln:
			bend += 100 - stiff
			if bend >= 100 and DROOP.has(d):
				bend -= 100
				d = DROOP[d][0 if side < 0 else 1]
			c = c + DIRS[d]
			path.append([c, d])
		for j in path.size():
			var cj: Vector2i = path[j][0]
			var dj: int = path[j][1]
			var w := 3 if j <= 1 else (2 if ln == 1 else 1 + (2 * (ln - j) + ln - 2) / (ln - 1))
			if w == 1 and j > 0 and DIRS[dj].x != 0 and DIRS[dj].y != 0:
				cj = Vector2i((path[j - 1][0] as Vector2i).x, cj.y)
			var offs: Array = [-1, 0, 1] if w >= 3 else (([-1, 0] if side < 0 else [0, 1]) if w == 2 else [0])
			var across := dj == 0 or dj == 4
			for o: int in offs:
				var q := Vector2i(cj.x, cj.y + o) if across else Vector2i(cj.x + o, cj.y)
				var tn := 2
				if j > 0 and w >= 3 and o == offs[0]:
					tn = 3
				elif j > 0 and w >= 2 and o == offs[-1]:
					tn = 1
				if j == path.size() - 1 and j > 0:
					tn = 2 if w > 1 else (3 if side < 0 else 2)
				if j > 0 or not D.has(q):
					out[q] = tn
	return out


# A hair part for this face: {"tones": {Vector2i: 0..3}, "layer": {Vector2i: "core"|"back"|"front"}} in the face's coordinates.
static func hair(face_px: Dictionary, side: Dictionary, spec: Dictionary) -> Dictionary:
	var s := defaults(spec)
	var st := String(s.get("style", "straight"))
	if st == "bald":
		return {"tones": {}, "layer": {}}
	var f := face_of(face_px, side)
	var rng := Rng.new(fnv("%s:%s:%d" % ["hair", st, int(s.get("seed", 0))]))
	var cr := crown(f, s)
	var D: Dictionary = cr[0]
	var cy: int = cr[2]
	var F: Dictionary = f["F"]
	var lo: int = f["lo"]
	var hi: int = f["hi"]
	var ey: int = f["ey"]
	var bot: int = f["bot"]
	var L := _length(s)
	var curly := st == "curly" or st == "coily"
	if st == "buzz":
		return buzz(f, D, cy)
	var H := hang(f, s, rng) if not curly else {}
	var M := D.duplicate()
	M.merge(H, true)
	var layer := {}
	for k: Vector2i in _sorted(M):
		if k.y <= ey or (k.y <= ey + 1 and k.x <= lo + 1):
			layer[k] = "core"
		elif k.x <= lo - 1 and k.y <= bot + 2 and L >= 6:
			layer[k] = "front"
		else:
			layer[k] = "back"
	var T := shade_base(f, s, M, D, layer)
	if curly:
		for c: Array in curls(f, s, D):
			for p: Array in clump(c[2]):
				var k := Vector2i(int(c[0]) + int(p[0]), int(c[1]) + int(p[1]))
				T[k] = p[2]
				if not layer.has(k):
					layer[k] = "core" if k.y <= ey or (k.y <= ey + 1 and k.x <= lo + 1) else "back"
	elif st == "wild":
		var sp := spikes(f, s, rng, D)
		for k: Vector2i in _sorted(sp):
			T[k] = sp[k]
			if not layer.has(k):
				layer[k] = "core"
	var framed := {}
	if int(s.get("frame", 0)) > 0:
		var fm := frame(f, s, rng, curly)
		for k: Vector2i in _sorted(fm):
			if not T.has(k) or String(fm[k][1]) == "front":
				T[k] = fm[k][0]
				layer[k] = fm[k][1]
				framed[k] = true
	if int(s.get("tail", 0)) > 0:
		var tl := tail(f, s, D)
		for k: Vector2i in _sorted(tl):
			if not T.has(k):
				T[k] = tl[k]
				layer[k] = "back"
	var win := {}
	for k: Vector2i in F:
		if k.y <= cy and not D.has(k) and k.x > (lo + hi) / 2 - 1:
			win[k] = true
	var fr := int(s.get("fringe", 1))
	var out := {}
	for k: Vector2i in _sorted(T):
		if win.has(k) and not framed.has(k):
			continue
		if F.has(k) and k.y > cy and k.x > lo + 1 and not framed.has(k):
			if not (fr >= 2 and k.y == cy + 1 and st == "wild" and k.x < hi):
				continue
			layer[k] = "front"
		out[k] = int(T[k]) - (1 if layer.get(k, "") == "back" and int(T[k]) > 0 else 0)
	if fr >= 2 and st == "wild":
		for x in range((lo + hi + 1) / 2 + 1, hi + 1, 2):
			var p := Vector2i(x, cy)
			if out.has(p) and F.has(p) and not out.has(p + Vector2i(0, 1)):
				out.erase(p)
	if fr >= 2:
		for k: Vector2i in out:
			if k.y == cy and lo + 1 < k.x and F.has(k):
				layer[k] = "front"
	out = clean(out, {})
	var ly := {}
	for k: Vector2i in out:
		ly[k] = layer[k] if layer.has(k) else layer.get(k + Vector2i(0, -1), "core")
	return {"tones": out, "layer": ly}


# Locks that frame the face (spec frame 1 or 2, their width): one past the face's front edge, behind it, from the top of the face down
# to the hair's length, one over the near cheek from two rows under the eyes as far; curls on curly hair (Util/folk_hair.py frame).
# -> {Vector2i: [tone, layer]}.
static func frame(f: Dictionary, s: Dictionary, rng: Rng, curly: bool) -> Dictionary:
	var fw := clampi(int(s.get("frame", 1)), 1, 2)
	var L := _length(s)
	var lo: int = f["lo"]
	var hi: int = f["hi"]
	var top: int = f["top"]
	var ey: int = f["ey"]
	var bot: int = f["bot"]
	var end := bot + maxi(1, L)
	var out := {}
	var locks := [[hi + 1, top, "back"], [lo + 2, ey + 2, "front"]]
	if curly:
		var segl := maxi(2, int(s.get("seg_len", 3)))
		for lk: Array in locks:
			var ly := String(lk[2])
			var sz := segl if ly == "back" else mini(segl, 3)
			var y: int = int(lk[1]) - (sz - 1) / 2
			var n := 0
			while y + sz - 1 <= end + 1:
				var cx: int = int(lk[0]) - (sz - 1) / 2 + (n % 2 if ly == "back" else -(n % 2))
				if ly == "front":
					cx = maxi(lo + 1, cx)
				for p: Array in clump(sz):
					if ly == "back" and cx + int(p[0]) <= hi:
						continue
					out[Vector2i(cx + int(p[0]), y + int(p[1]))] = [p[2], ly]
				y += sz - 1
				n += 1
		return out
	for lk: Array in locks:
		var ly := String(lk[2])
		for w in fw:
			var x: int = int(lk[0]) + w
			var e := end - (1 if w == fw - 1 and fw > 1 else 0) - rng.below(2)
			for y in range(int(lk[1]), e + 1):
				var t := 2
				if y == e:
					t = 1
				elif ly == "back" and w == fw - 1:
					t = 1
				elif ly == "front" and w == 0 and y <= ey + 3:
					t = 3
				out[Vector2i(x, y)] = [t, ly]
	return out


# A ponytail tied at the back of the crown, hanging `tail` rows behind the head and neck (Util/folk_hair.py tail). -> {Vector2i: tone}.
static func tail(f: Dictionary, s: Dictionary, D: Dictionary) -> Dictionary:
	var n := clampi(int(s.get("tail", 0)), 1, 10)
	var lo: int = f["lo"]
	var ey: int = f["ey"]
	var back := 1 << 20
	for k: Vector2i in D:
		if k.y == ey - 1:
			back = mini(back, k.x)
	if back == 1 << 20:
		back = lo
	back -= 1
	var out := {}
	var y0 := ey - 1
	out[Vector2i(back, y0)] = 0
	out[Vector2i(back - 1, y0)] = 0
	for i in range(1, n + 1):
		var x := back - i / 4
		var y := y0 + i
		if i == n:
			out[Vector2i(x - 1, y)] = 1
			continue
		out[Vector2i(x - 1, y)] = 2 if i % 3 != 0 else 1
		out[Vector2i(x, y)] = 3 if i <= 2 else 2
	return out


# Very short hair: the dome pressed to the scalp, its outline shaded, the scalp under it stippled, a high hairline (Util/folk_hair.py buzz).
static func buzz(f: Dictionary, D: Dictionary, cy: int) -> Dictionary:
	var F: Dictionary = f["F"]
	var cx := (int(f["lo"]) + int(f["hi"]) + 1) / 2
	var out := {}
	for k: Vector2i in _sorted(D):
		var on_scalp := F.has(k) or F.has(k + Vector2i(0, 1)) or F.has(k + Vector2i(-1, 0)) or F.has(k + Vector2i(1, 0))
		if not on_scalp or k.y > cy:
			continue
		if k.x >= cx and k.y >= cy - 1 and F.has(k):
			continue
		out[k] = 1 if not F.has(k) else (2 if posmod(k.x + k.y, 2) == 0 else 1)
	out = clean(out, {})
	var ly := {}
	for k: Vector2i in out:
		ly[k] = "core"
	return {"tones": out, "layer": ly}


static func shade_base(f: Dictionary, s: Dictionary, M: Dictionary, D: Dictionary, layer: Dictionary) -> Dictionary:
	var T := {}
	var lo: int = f["lo"]
	var hi: int = f["hi"]
	var ey: int = f["ey"]
	var F: Dictionary = f["F"]
	var cx := (lo + hi) / 2
	var tops := {}
	var ks := _sorted(M)
	for k: Vector2i in ks:
		if not tops.has(k.x):
			tops[k.x] = k.y
	var st := String(s.get("style", "straight"))
	var streak := posmod(int(s.get("seed", 0)), 3)
	for k: Vector2i in ks:
		var x := k.x
		var y := k.y
		var t := 2
		var below := M.has(Vector2i(x, y + 1)) or F.has(Vector2i(x, y + 1))
		if not below:
			t = 1 if layer.get(k, "") == "core" else 0
		elif not M.has(Vector2i(x - 1, y)) and not F.has(Vector2i(x - 1, y)) and y > ey:
			t = 1
		if y - int(tops[x]) == 1 and cx - 2 <= x and x <= cx + 1 and D.has(k) and t == 2 and st != "wild":
			t = 3
		if (st == "straight" or st == "long" or st == "wavy") and y > ey + 1 and posmod(x + streak, 3) == 0 and t == 2:
			t = 1
		T[k] = t
	return T


# ---- beards ----
static func beard(face_px: Dictionary, side: Dictionary, spec: Dictionary, tags: Variant = null) -> Dictionary:
	var s: Dictionary = (conf().get("beard", {}) as Dictionary).duplicate()
	s.merge(spec, true)
	var L := beard_length(s, tags)
	var f := face_of(face_px, side)
	var F: Dictionary = f["F"]
	var lo: int = f["lo"]
	var hi: int = f["hi"]
	var ey: int = f["ey"]
	var bot: int = f["bot"]
	var nx: int = f["nx"]
	var my := ey + 2
	var T := {}
	var layer := {}
	if L == "none":
		return {"tones": T, "layer": layer}
	var jaw0 := lo + 1
	for k: Vector2i in _sorted(F):
		var x := k.x
		var y := k.y
		if L == "mustache":
			continue
		if L == "stubble":
			if (y == bot or (y == bot - 1 and x >= nx)) and x > jaw0:
				T[k] = 1
			continue
		if y >= my and x >= jaw0 and k != Vector2i(nx - 1, my) and k != Vector2i(nx, my):
			T[k] = 2
		elif y >= ey + 1 and x == jaw0:
			T[k] = 1
	if L != "stubble":
		T[Vector2i(nx - 2, my)] = T.get(Vector2i(nx - 2, my), 2)
		if F.has(Vector2i(nx + 1, my)):
			T[Vector2i(nx + 1, my)] = 2
		if L == "flowing":
			T[Vector2i(nx, my)] = 1
		if L == "mustache":  # the moustache alone: over the mouth's corners and a row over them, its ends a pixel down
			for x in range(nx - 2, nx + 2):
				if F.has(Vector2i(x, my - 1)):
					T[Vector2i(x, my - 1)] = 2
			for x: int in [nx - 2, nx + 1]:
				if F.has(Vector2i(x, my)):
					T[Vector2i(x, my)] = 2
	var drop: int = {"stubble": 0, "mustache": 0, "short": 1, "medium": 3, "long": 4, "flowing": 7}[L]
	if drop > 0:
		var w0 := nx - 3 + (1 if L == "short" else 0)
		var w1 := hi - (1 if L == "short" or L == "medium" else 0)
		if L == "flowing":
			w0 = nx - 4
		for y in range(bot + 1, bot + drop + 1):
			var dep := y - bot
			var a := w0
			var b := w1
			if L == "medium":
				b -= 1 if dep >= 2 else 0
			if L == "long" or L == "flowing":
				a += (dep * 2) / 3 if L == "long" else dep / 2
				b -= dep / 3
			for x in range(a, b + 1):
				if dep == drop and (x == a or x == b) and b - a >= 2:
					continue
				T[Vector2i(x, y)] = 2
	var out := {}
	var mid := nx - 1
	for k: Vector2i in _sorted(T):
		var x := k.x
		var y := k.y
		var t: int = T[k]
		if t == 2:
			if not T.has(Vector2i(x, y + 1)) and y >= bot:
				t = 1
			elif y > bot and not T.has(Vector2i(x - 1, y)):
				t = 1
			elif y == my and x >= nx + 1:
				t = 3
			elif bot <= y and y <= bot + drop - 2 and x == mid:
				t = 3
			elif L == "flowing" and bot + 3 <= y and y <= bot + drop - 2 and x == mid + 2:
				t = 1
		out[k] = t
		layer[k] = "core" if y <= bot + (1 if L in ["short", "medium", "long", "flowing"] else 0) else "front"
	var keep := {}
	for k: Vector2i in out:
		if F.has(k):
			keep[k] = true
	out = clean(out, keep)
	var ly := {}
	for k: Vector2i in out:
		ly[k] = layer.get(k, "core")
	return {"tones": out, "layer": ly}


# ---- motion: the loose strands sway mostly sideways (the renderer hook) ----
# How far (px, + screen right) the loose strands' tips trail this frame: against a run's lean or a strong sideways jostle, capped by the
# part's own "sway" (default 1, never more than 2). A pose's "sway" sets it (a wind).
static func sway_amount(pose: Dictionary, side: Dictionary) -> int:
	var cap := clampi(int(side.get("sway", 1)), 0, 2)
	if cap == 0:
		return 0
	var a := 0
	var lean := float(pose.get("lean", 0)) if pose.get("lean") != null else 0.0
	if lean >= 6:
		a -= 1
	elif lean <= -6:
		a += 1
	var j: Variant = pose.get("hair")
	if j is Array and (j as Array).size() >= 2:
		if String(j[0]) == "left":
			a -= 1 if int(j[1]) >= 2 else 0
		elif String(j[0]) == "right":
			a += 1 if int(j[1]) >= 2 else 0
	if pose.get("sway") != null:
		a = int(pose["sway"])
	return clampi(a, -cap, cap)


# A beard's (or hair's) pixels with its loose ones (ctx "loose": their set, "root": the row they hang from) trailed sideways: each by
# round(amount x depth / deepest), so the root holds and the tip moves most; a gap left inside a row is closed. Util/folk_hair.py sway.
static func sway(px: Dictionary, pose: Dictionary, ctx: Dictionary) -> Dictionary:
	var loose: Dictionary = ctx.get("loose", {})
	var a := sway_amount(pose, ctx.get("side", {}))
	if a == 0 or loose.is_empty():
		return px
	var root := int(ctx.get("root", 0))
	var ks := []
	for k: Vector2i in px:
		if loose.has(k):
			ks.append(k)
	if ks.is_empty():
		return px
	ks.sort_custom(_yx)
	var far := 1
	for k: Vector2i in ks:
		far = maxi(far, k.y - root)
	var out := {}
	for k: Vector2i in px:
		if not loose.has(k):
			out[k] = px[k]
	for k: Vector2i in ks:
		var dep := maxi(k.y - root, 0)
		var m := (2 * absi(a) * dep + far) / (2 * far)
		out[Vector2i(k.x + (m if a > 0 else -m), k.y)] = px[k]
	var fills := {}
	for k: Vector2i in ks:
		if not out.has(k) and out.has(k + Vector2i(-1, 0)) and out.has(k + Vector2i(1, 0)):
			fills[k] = out[k + Vector2i(1, 0)] if a < 0 else out[k + Vector2i(-1, 0)]
	out.merge(fills, true)
	return out


# A hair's loose strands (one layer's pixels, in the hair's coordinates) swayed sideways curl by curl (Jackson, 2026-12-27: "bouncy,
# long curly hair (3:4 curl segments that sway)"): the strands' rows counted from the first loose row in bands of the curl's height
# (side "seg": seg_len - 1, the rows one curl steps down), and every pixel of a band moved by round(amount x band / last band), so the
# top curl holds, each curl below moves whole and the lowest swings furthest; the amount from sway_amount (a pose's sway, a run's
# lean, a strong jostle) capped by the side's "sway". A gap left inside a row is closed. Live tree only (the baked frames don't sway hair).
static func sway_curls(px: Dictionary, pose: Dictionary, side: Dictionary) -> Dictionary:
	var a := sway_amount(pose, side)
	if a == 0 or px.is_empty():
		return px
	var seg := maxi(1, int(side.get("seg", 2)))
	var top := 1 << 20
	var bottom := -(1 << 20)
	for k: Vector2i in px:
		top = mini(top, k.y)
		bottom = maxi(bottom, k.y)
	var last := maxi(1, (bottom - top) / seg)
	var out := {}
	var ks: Array = px.keys()
	ks.sort_custom(_yx)
	for k: Vector2i in ks:
		var band := (k.y - top) / seg
		var m := (2 * absi(a) * band + last) / (2 * last)
		out[Vector2i(k.x + (m if a > 0 else -m), k.y)] = px[k]
	var fills := {}
	for k: Vector2i in out:
		var r := k + Vector2i(1, 0)
		if not out.has(r) and out.has(r + Vector2i(1, 0)) and px.has(r):
			fills[r] = out[k]
	out.merge(fills, false)
	return out


# The hair along an animation's keys on the live tree (in place, each changed key a new dictionary; subs: each key's sub-frame {a, k},
# its idioms by FolkIdiom.tags_of). Three answers to the body's motion, in order:
# - trail: on a body with no species or weight (a weighted one already answers its idioms' inertia in FolkBuild.responded), a key that
#   leaves the hair still takes its idioms' "trail" (folk.json idioms motion, the last named, times its strength, 0..2): a stop throws it
#   forward, a start leaves it behind, a hit throws it forward past the head;
# - a key moving TRAIL_V or faster (its idioms' velocity: a run) keeps its hair trailing behind it (TRAIL_DEG) where the key throws it
#   up or down: a footfall bounces it, never drops the trail;
# - follow-through: a key still right after a key that threw it FOLLOW_FROM or more keeps that throw FOLLOW_FADE degrees weaker, so the
#   hair settles over a key instead of snapping back (a landing, a hit, a stop). loop: the last key runs into the first; lead: the hair
#   the animation before ended on (FolkTree chains them: a stop into the idle), which runs into the first key instead, and a first key
#   whose own throw is LEAD_OVER degrees or less (an idle's breathing bob) gives way to it, so the hair settles across the seam too.
# Its curls and a robe's hem follow the hair (sway_amount, FolkTreePose.hem_of). The baked frames don't (they match Util/folk.py).
const TRAIL_V := 1.0
const TRAIL_DEG := 1
const FOLLOW_FROM := 2
const FOLLOW_FADE := 1
const LEAD_OVER := 1
static func follow(fig: Dictionary, poses: Array, subs: Array, loop: bool, lead: Variant = null) -> void:
	var n := poses.size()
	var I := FolkIdiom.idioms()
	var trails := FolkBuild.weights_of(fig).is_empty()
	for i in mini(n, subs.size()):
		var p: Dictionary = poses[i]
		var sb: Dictionary = subs[i]
		var an := String(sb.get("a", ""))
		var k := int(sb.get("k", 0))
		var tags: Array = FolkIdiom.tags_of(p, an, k)
		if tags.is_empty():
			continue
		var h: Variant = p.get("hair")
		var still := not (h is Array and (h as Array).size() >= 2 and int(h[1]) > 0)
		if still:
			if not trails:
				continue
			var tr: Variant = null
			for t: Variant in tags:
				var ts := FolkIdiom.tag(t)
				var m: Dictionary = (I.get(ts[0], {}) as Dictionary).get("motion", {})
				if m.get("trail") is Array:
					tr = [String(m["trail"][0]), clampi(UvFolk.rnd(float(m["trail"][1]) * float(ts[1])), 0, 2)]
			if tr != null and int(tr[1]) > 0:
				var q := p.duplicate()
				q["hair"] = tr
				poses[i] = q
			continue
		if String(h[0]) in ["up", "down"]:
			var M := FolkIdiom.motion_of(p, an, k)
			var dx := int((M["dir"] as Array)[0])
			if float(M["velocity"]) >= TRAIL_V and dx != 0:
				var q := p.duplicate()
				q["hair"] = ["left" if dx > 0 else "right", TRAIL_DEG]
				poses[i] = q
	if n == 0:
		return
	var src: Array = poses.map(func(p: Dictionary) -> Variant: return p.get("hair"))
	for i in n:
		if i == 0 and lead != null:
			poses[0] = follow_through(poses[0], lead, LEAD_OVER)
		elif n >= 2 and (i > 0 or loop):
			poses[i] = follow_through(poses[i], src[(i - 1 + n) % n])


# A key pose after a key that threw the hair prev: a throw of FOLLOW_FROM or more carries on FOLLOW_FADE degrees weaker into a key whose
# own throw is over degrees or less (0: a still key); else the pose as it is.
static func follow_through(p: Dictionary, prev: Variant, over := 0) -> Dictionary:
	if not (prev is Array and (prev as Array).size() >= 2 and int(prev[1]) >= FOLLOW_FROM):
		return p
	var own: Variant = p.get("hair")
	var d := int(prev[1]) - FOLLOW_FADE
	if own is Array and (own as Array).size() >= 2 and int(own[1]) > mini(over, d):
		return p
	var q := p.duplicate()
	q["hair"] = [String(prev[0]), d]
	return q


# The back strands (behind the body) thrown forward (FolkFacing.build, a facing turned to a side; "right" is forward on the unmirrored
# side) held at the back: each row of the thrown strands goes no further than BACK_REACH px past where the still strands' row reached
# (the whole row moved back, so it keeps its shape), so a stop's forward swing shows the strand pressed to the back instead of hiding it
# behind the body, the arm and the shield (the curls and a robe's hem carry the rest of the swing). A backward throw trails freely.
const BACK_REACH := 0
static func held_behind(still: Dictionary, thrown: Dictionary, j: Variant) -> Dictionary:
	if not (j is Array) or (j as Array).size() < 2 or String(j[0]) != "right" or int(j[1]) <= 0 or still.is_empty():
		return thrown
	var reach := {}
	for k: Vector2i in still:
		reach[k.y] = maxi(int(reach.get(k.y, k.x)), k.x)
	var far := {}
	for k: Vector2i in thrown:
		far[k.y] = maxi(int(far.get(k.y, k.x)), k.x)
	var out := {}
	for k: Vector2i in thrown:
		var back := maxi(0, int(far[k.y]) - int(reach[k.y]) - BACK_REACH) if reach.has(k.y) else 0
		out[k - Vector2i(back, 0)] = thrown[k]
	return out


# Hair thrown (throw: (pixels, [dir, degree]) -> pixels, a jostle or a dangle) held together: the throw's degree, then less, until the
# thrown hair, with what it hangs from (anchor: the hair's core, same coordinates), has no more pieces (8-connected) than the still
# hair, so a tuft never comes off and floats (a smooth hair's tip at a forward throw, a crown tuft at a bounce). Live tree only
# (FolkFacing.build).
static func held_together(px: Dictionary, j: Variant, throw: Callable, anchor := {}) -> Dictionary:
	if not (j is Array) or (j as Array).size() < 2 or int(j[1]) <= 0 or px.is_empty():
		return throw.call(px, j)
	var n0 := pieces(_with(px, anchor))
	var deg := int(j[1])
	while deg > 0:
		var out: Dictionary = throw.call(px, [j[0], deg])
		if pieces(_with(out, anchor)) <= n0:
			return out
		deg -= 1
	return px


static func _with(px: Dictionary, anchor: Dictionary) -> Dictionary:
	if anchor.is_empty():
		return px
	var u := anchor.duplicate()
	u.merge(px, true)
	return u


# How many 8-connected pieces a set of pixels makes.
static func pieces(px: Dictionary) -> int:
	var seen := {}
	var n := 0
	for k0: Vector2i in px:
		if seen.has(k0):
			continue
		n += 1
		seen[k0] = true
		var st: Array = [k0]
		while not st.is_empty():
			var k: Vector2i = st.pop_back()
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var q := k + Vector2i(dx, dy)
					if px.has(q) and not seen.has(q):
						seen[q] = true
						st.append(q)
	return n


# A hair part's jostle [dir, degree] bent by its stiffness (sidecar "stiff", 0..100): >= 70 a degree less, <= 30 a degree more, 0..2.
static func motion(j: Variant, side: Dictionary) -> Variant:
	if not (j is Array) or (j as Array).size() < 2:
		return j
	var st := int(side.get("stiff", 50))
	var deg := int(j[1]) - (1 if st >= 70 else 0) + (1 if st <= 30 else 0)
	return [j[0], clampi(deg, 0, 2)]


# A generated hair's [core, back, front] by its sidecar's own layers ("loose": {"back": [[x, y], ...], "front": [...]}).
static func parts(hair_px: Dictionary, side: Dictionary) -> Array:
	var lz: Dictionary = side.get("loose", {}) if side.get("loose") else {}
	var back := {}
	var front := {}
	for p: Array in lz.get("back", []):
		back[Vector2i(int(p[0]), int(p[1]))] = true
	for p: Array in lz.get("front", []):
		front[Vector2i(int(p[0]), int(p[1]))] = true
	var core := {}
	var b := {}
	var fr := {}
	for k: Vector2i in hair_px:
		if back.has(k):
			b[k] = hair_px[k]
		elif front.has(k):
			fr[k] = hair_px[k]
		else:
			core[k] = hair_px[k]
	return [core, b, fr]


# ---- a part ----
# A generated hair or beard for this face -> [size, {Vector2i: Color}, sidecar], as Util/folk_hair.py make_part.
static func make_part(face_px: Dictionary, face_side: Dictionary, kind: String, spec: Dictionary, tags: Variant = null) -> Array:
	var res := beard(face_px, face_side, spec, tags) if kind == "beard" else hair(face_px, face_side, spec)
	var tones := ramp(String(spec.get("ramp", "brunette")))
	var T: Dictionary = res["tones"]
	var jx := int(face_side["joint"][0])
	var jy := int(face_side["joint"][1])
	var size := Vector2i(1, 1)
	var px := {}
	var ly := {}
	var sx := 0
	var sy := 0
	if not T.is_empty():
		var b := bbox(T)
		sx = -mini(b.position.x, 0)
		sy = -mini(b.position.y, 0)
		size = Vector2i(b.position.x + b.size.x + sx + 1, b.position.y + b.size.y + sy + 1)
		for k: Vector2i in _sorted(T):
			px[k + Vector2i(sx, sy)] = tones[int(T[k])]
			ly[k + Vector2i(sx, sy)] = res["layer"][k]
	var back := []
	var front := []
	for k: Vector2i in _sorted(ly):
		if ly[k] == "back":
			back.append([k.x, k.y])
		elif ly[k] == "front":
			front.append([k.x, k.y])
	var hexes := []
	for c in tones:
		hexes.append("#" + c.to_html(false))
	var sd := {"ai": true, "slot": kind, "rig": "folk", "kind": kind, "generated": "Util/folk_hair.py", "spec": spec,
		"joint": [jx + sx, jy + sy], "tolerance": 0, "materials": {"hair": hexes}, "loose": {"back": back, "front": front}}
	if kind == "beard":
		sd["sway"] = int(spec.get("sway", conf().get("beard", {}).get("sway", 1)))
		sd["root"] = sy + int(face_of(face_px, face_side)["bot"]) + 1
		var bs: Dictionary = (conf().get("beard", {}) as Dictionary).duplicate()
		bs.merge(spec, true)
		sd["length"] = beard_length(bs, tags)
	else:
		sd["stiff"] = pct(defaults(spec).get("stiffness"), 50)
		if spec.get("sway") != null:  # loose strands that sway with the motion, curl by curl (sway_curls; runtime only)
			sd["sway"] = clampi(int(spec["sway"]), 0, 2)
			var ds := defaults(spec)
			var st := String(ds.get("style", ""))
			sd["seg"] = maxi(1, int(ds.get("seg_len", 3 if st == "curly" else 2)) - 1) if st == "curly" or st == "coily" else 2
	return [size, px, sd]


# A face part's raw pixels and sidecar by its path.
static func face(path: String) -> Array:
	var p := UvFigure.part(path)
	return [PartOps.pixels(p.image()), p.info()]


# A part made on the spot from the figure's "hair_spec" or "beard_spec" for its own face, recoloured by its ramps: [pixels, sidecar].
static func _generated(fig: Dictionary, ctx: Dictionary, key: String, kind: String) -> Array:
	var fc := face(String(fig["head"]))
	var mp := make_part(fc[0], fc[1], kind, fig[key], fig.get("tags", []))
	var sd: Dictionary = mp[2]
	var mats := {"hair": []}
	for h: String in sd["materials"]["hair"]:
		mats["hair"].append(Color(h))
	var mine := {}
	var chosen: Dictionary = ctx.get("chosen", {})
	if chosen.has("hair"):
		mine["hair"] = chosen["hair"]
	return [PartOps.recolor(mp[1], mats, mine, 0), sd]


static func _covers(fig: Dictionary) -> String:
	return String(UvFigure.part(fig["helmet"]).info().get("covers", "none")) if fig.get("helmet") else "none"


# The renderer hook (HOOKS.md): after UvFolk.prepare's split-hair block. A generated hair (a part whose sidecar has "loose", or the
# figure's "hair_spec") layers by its sidecar; a figure's "beard" or "beard_spec" goes into ctx["beard"].
static func prepare(fig: Dictionary, ctx: Dictionary) -> void:
	if (ctx.get("head", {}) as Dictionary).is_empty():
		return
	var hs := {}
	if fig.get("hair") and not (ctx.get("hair", {}) as Dictionary).is_empty():
		hs = UvFigure.part(fig["hair"]).info()
	elif fig.get("hair_spec") and not fig.get("hair") and _covers(fig) == "none":
		var g := _generated(fig, ctx, "hair_spec", "hair")
		ctx["hair"] = g[0]
		hs = g[1]
		ctx["hair_at"] = -Vector2i(int(hs["joint"][0]), int(hs["joint"][1]))
	if hs.get("loose") != null and hs.has("joint"):
		ctx["hair_split"] = true
		ctx["hair_side"] = hs
		ctx["hair_parts"] = parts(ctx["hair"], hs)
	var bs := {}
	var bpx := {}
	if fig.get("beard"):
		bs = UvFigure.part(fig["beard"]).info()
		bpx = UvFigure.dressed(fig["beard"], ctx.get("chosen", {}))
	elif fig.get("beard_spec"):
		var g := _generated(fig, ctx, "beard_spec", "beard")
		bpx = g[0]
		bs = g[1]
	if not bs.is_empty():
		var lz: Dictionary = bs.get("loose", {}) if bs.get("loose") else {}
		var loose := {}
		for p: Array in lz.get("back", []) + lz.get("front", []):
			loose[Vector2i(int(p[0]), int(p[1]))] = true
		var js: Array = bs.get("joint", [0, 0])
		ctx["beard"] = {"px": bpx, "side": bs, "loose": loose, "root": int(bs.get("root", 0)), "at": -Vector2i(int(js[0]), int(js[1]))}


# The beard's layer for UvFolk.frame's head stack: [pixels swayed for this pose, top-left, owner].
static func beard_layer(ctx: Dictionary, pose: Dictionary, neck: Vector2i) -> Array:
	var b: Dictionary = ctx["beard"]
	return [sway(b["px"], pose, b), neck + (b["at"] as Vector2i), FolkMaterials.HAIR]


# ---- hair under a hat (docs/folk/garb.md "Hat and hair"; Jackson, 2026-12-29: "for fire wizard lets experiment with hat + hairstyle") ----
# Hair pixels (cell coordinates) under a hat whose brim cuts at row cut: every pixel on or under the brim's row kept; one over it is cut,
# or, within push rows of the brim and behind the face (left of column back, the eyes' back column less one), folded down under the
# brim (its row mirrored about the brim), where it isn't already hair: the crown's hair the hat presses down shows beneath the brim at
# the back of the head, as wild locks, curls or a full head of hair would; full hair (push 3) bulges a pixel out at the back on the two
# rows under the brim's drooping ends. Nothing ever shows over the brim or on the face.
static func under_hat(px: Dictionary, cut: int, back: int, push: int) -> Dictionary:
	var out := {}
	for k: Vector2i in px:
		if k.y >= cut:
			out[k] = px[k]
	if push <= 0:
		return out
	var keys := px.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y or (a.y == b.y and a.x < b.x))  # nearest the brim first
	for k: Vector2i in keys:
		if k.y >= cut or cut - k.y > push:
			continue
		var t := Vector2i(k.x, 2 * cut - 1 - k.y)
		if out.has(t) or t.x >= back:
			continue  # already hair there, or in front of the eyes' back column: never over the face
		out[t] = px[k]
	if push >= 3:  # full hair (wild, curly) bulges out a pixel at the back under the brim, the rows below its drooping ends
		for y in range(cut + 1, cut + 3):
			var x0 := 1 << 20
			for k: Vector2i in out:
				if k.y == y and k.x < x0:
					x0 = k.x
			if x0 < back and not out.has(Vector2i(x0 - 1, y)):
				out[Vector2i(x0 - 1, y)] = out[Vector2i(x0, y)]
	return out


# How many rows of crown a figure's hair folds under its hat: its hair spec's "under_hat", else by style (wild and curly hair push out
# more), 0 for none.
static func hat_push(fig: Dictionary) -> int:
	var hs: Variant = fig.get("hair_spec")
	if hs is Dictionary and (hs as Dictionary).has("under_hat"):
		return int(hs["under_hat"])
	var st := String((hs as Dictionary).get("style", "")) if hs is Dictionary else ""
	return int({"wild": 3, "curly": 3, "coily": 3, "long": 2, "straight": 2}.get(st, 2))


# A braid (hair_spec "braid": its length in rows, 1 for the default 7), drawn by the live tree on a shoulder: hair_spec "braid_side" "near"
# (the default: the screen-left side, over the body and under the head, a braid down the back would hide behind the body) or "far" (behind
# the head and the body, hanging from behind the far ear beside the neck and over the far shoulder's edge, shown only where it clears them:
# FolkTreePose.cut puts it behind the body). A plait two pixels wide, its strands crossing every row (lit and shadowed columns swapping),
# tied off with a dark band and a tuft. Near: from the hair's back edge (its leftmost column on the eyes' row, a pixel in), stepping a
# column forward on its fourth row (down the chest). Far: from the head's far side (a column past its middle), each row hugging the body's
# far outline (body: the torso's and the neck's cell pixels) so a column of it shows, a column at a time. The facing model carries it: the
# head layers it reads are the facing's, and square on (facing 0) the far braid drapes over the body too. Cell coordinates.
static func braid_side(fig: Dictionary) -> String:
	var hs: Variant = fig.get("hair_spec")
	return "far" if hs is Dictionary and String((hs as Dictionary).get("braid_side", "near")) == "far" else "near"


static func braid_px(fig: Dictionary, ctx: Dictionary, head_layers: Array, neck: Vector2i, body := {}) -> Dictionary:
	var hs: Variant = fig.get("hair_spec")
	if not hs is Dictionary or int((hs as Dictionary).get("braid", 0)) <= 0:
		return {}
	var n := int(hs["braid"])
	n = 7 if n == 1 else clampi(n, 3, 12)
	var hair := {}
	var eye_y := 1 << 20
	for hl: Array in head_layers:
		if String(hl[0]) in ["hair_core", "hair"]:
			for k: Vector2i in hl[1]:
				hair[k + (hl[2] as Vector2i)] = hl[1][k]
		elif String(hl[0]) == "eyes":
			for k: Vector2i in hl[1]:
				eye_y = mini(eye_y, k.y + (hl[2] as Vector2i).y)
	if hair.is_empty():
		return {}
	var cols: Array = []
	for k: Vector2i in hair:
		var c: Color = hair[k]
		if not cols.has(c):
			cols.append(c)
	cols.sort_custom(func(a: Color, b: Color) -> bool:
		var la := a.r8 * 299 + a.g8 * 587 + a.b8 * 114
		var lb := b.r8 * 299 + b.g8 * 587 + b.b8 * 114
		return la < lb or (la == lb and a.to_rgba32() < b.to_rgba32()))
	var dark: Color = cols[0]
	var mid: Color = cols[cols.size() / 2]
	var light: Color = cols[mini(cols.size() - 1, cols.size() / 2 + 1)]
	var row := eye_y if eye_y < (1 << 20) else neck.y - 3
	var x0 := 1 << 20
	for k: Vector2i in hair:
		if k.y == row and k.x < x0:
			x0 = k.x
	if x0 == 1 << 20:
		for k: Vector2i in hair:
			x0 = mini(x0, k.x)
	var out := {}
	var x := x0 + 1
	var far := braid_side(fig) == "far" and not body.is_empty()
	if far:  # behind the far ear: a column past the head's middle
		var hx0 := 1 << 20
		var hx1 := -(1 << 20)
		for k: Vector2i in hair:
			hx0 = mini(hx0, k.x)
			hx1 = maxi(hx1, k.x)
		x = (hx0 + hx1) / 2 + 1
	for i in n:
		var y := row + 1 + i
		if far:
			var edge := -(1 << 20)  # the body's far outline on this row: a column of the plait past it (one step a row)
			for k: Vector2i in body:
				if k.y == y:
					edge = maxi(edge, k.x)
			if edge > -(1 << 20):
				x = clampi(edge, x - 1, x + 1) if i > 0 else mini(x, edge)
		elif i == 3:  # over the shoulder and down the chest
			x += 1
		var lit_left := i % 2 == 0
		out[Vector2i(x, y)] = light if lit_left else mid
		out[Vector2i(x + 1, y)] = dark if lit_left else mid
	var yb := row + 1 + n
	out[Vector2i(x, yb)] = dark  # the tie
	out[Vector2i(x + 1, yb)] = dark
	out[Vector2i(x, yb + 1)] = mid  # the tuft
	return out
