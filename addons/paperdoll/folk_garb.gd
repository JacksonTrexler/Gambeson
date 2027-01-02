class_name FolkGarb
extends RefCounted

# Folk garb (docs/folk/garb.md): wizard, cleric and warlock hats, hoods, circlets and robes made from a config, seeded, with patterns
# (holy symbols, eldritch eyes and runes too) and inherited component tags.
# Util/folk_garb.py is the reference: the same config gives the same pixels (Tests/folk_garb_test.gd). A hat is a helmet-slot part
# (seated by its brim), a robe an "over" piece with a skirt cloth, a raised hood a helmet-slot part with a joint, fitted to the head.
# Components (trim, pattern, hood, belt) take their garment's tags, then their own ("-x" takes one away).
# expand(fig) dresses a figure from its "garb" in place: the named sample when its sidecar holds the same config, else a garb:// part
# held in memory (UvFigure.part reads it: HOOKS.md).

const HATS := "Assets/uv/parts/folk"
const ROBES := "Assets/uv/pieces/folk"
const TW := 16
const TH := 24
const SKIRT_W := 16
const SKIRT_H := 12
# Assets/rigs/tables/folk.json (FolkTables), shared with Util/folk_garb.py.
static var PATTERNS: Array = FolkTables.strings("garb.patterns")
static var SIN: Array = FolkTables.strings("garb.sin")
static var STAR: Array = FolkTables.strings("garb.glyphs.star")
static var MOON: Array = FolkTables.strings("garb.glyphs.moon")
static var SIGILS: Array = FolkTables.strings("garb.glyphs.sigils")
# The garb overlay (Assets/rigs/folk.d/30-garb.json) adds keys to the tables' hat and robe, the circlet's defaults and its glyphs.
static var _G: Dictionary = (UvFigure.json("res://Assets/rigs/folk.d/30-garb.json").get("garb", {}) as Dictionary)
static var HAT: Dictionary = _merged(FolkTables.at("garb.hat"), "hat")
static var ROBE: Dictionary = _merged(FolkTables.at("garb.robe"), "robe")
static var CIRCLET: Dictionary = _merged({}, "circlet")
static var SYMBOLS: Dictionary = _G["glyphs"]["symbols"]
static var RUNES: Array = _G["glyphs"]["runes"]
static var BIG_SIGILS: Array = _G["glyphs"]["big_sigils"]  # a robe's sigil band: two big marks
static var TIPS: Array = _G["glyphs"]["tips"]  # a wizard hat's tip by flop (cone)

static var _mem := {}  # garb:// path -> SpritePart (an image and its sidecar)


static func _merged(base: Dictionary, kind: String) -> Dictionary:
	var out := base.duplicate(true)
	var add: Dictionary = _G["keys"][kind]
	for k: String in add:
		var v: Variant = add[k]
		out[k] = int(v) if v is float else (v as Array).duplicate() if v is Array else v
	return out


static func h3(a: int, b: int, c: int) -> int:
	var n := (a * 374761393 + b * 668265263 + c * 1442695041) & 0xffffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
	return n ^ (n >> 16)


static func _fdiv(a: int, b: int) -> int:  # Python's a // b
	var q := a / b
	if (a % b != 0) and ((a < 0) != (b < 0)):
		q -= 1
	return q


static func _yx(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y or (a.y == b.y and a.x < b.x)


static func _sorted(keys: Array) -> Array:
	var out := keys.duplicate()
	out.sort_custom(_yx)
	return out


# ---- config ----
static func norm(cfg: Variant, base: Dictionary) -> Dictionary:
	var out := {}
	var keys := base.keys()
	keys.sort()
	for k: String in keys:
		var v: Variant = (cfg as Dictionary).get(k, base[k]) if cfg is Dictionary else base[k]
		if base[k] is int:
			v = int(v)
		elif base[k] is Array:
			var l: Array = []
			for x: Variant in (v if v is Array else []):
				l.append(str(x))
			v = l
		else:
			v = str(v) if v != null else ""
		out[k] = v
	return out


static func canon(cfg: Dictionary) -> String:
	var keys := cfg.keys()
	keys.sort()
	var parts := PackedStringArray()
	for k: String in keys:
		var v: Variant = cfg[k]
		parts.append("%s=%s" % [k, ",".join(PackedStringArray(v)) if v is Array else str(v)])
	return ";".join(parts)


static func sig(cfg: Dictionary) -> String:
	var n := 7
	var s := canon(cfg)
	for i in s.length():
		n = h3(n, s.unicode_at(i), 31)
	return "%08x" % n


static func _name(t: String) -> String:
	return t.split("=")[0]


static func inherit(parent: Array, own: Array) -> Array:
	var out: Array = []
	for t: String in parent + own:
		var keep: Array = []
		if t.begins_with("-"):
			for x: String in out:
				if _name(x) != t.substr(1):
					keep.append(x)
			out = keep
		else:
			for x: String in out:
				if _name(x) != _name(t):
					keep.append(x)
			keep.append(t)
			out = keep
	return out


# ---- colour ----
static func hexc(c: Array) -> String:
	return "#%02x%02x%02x" % [c[0], c[1], c[2]]


static func tones(spec: String, material: String) -> Array:
	var r: Array[Color]
	if spec.begins_with("#"):
		r = PartData.ramp(material, spec)
	else:
		var i := spec.rfind(":")
		r = PartData.ramp(spec.substr(0, i) if i >= 0 and i > 0 else material, spec.substr(i + 1) if i >= 0 else spec)
	var out: Array = []
	for i in 4:
		var c: Color = r[PartOps.tone(i, 4, r.size())]
		out.append([c.r8, c.g8, c.b8])
	return out


static func palette(mats: Array, shift := 0) -> Dictionary:
	var out := {}
	var seen: Array = []
	for m: Array in mats:
		var ts: Array = []
		for c0: Array in tones(m[1], m[2]):
			var c := c0.duplicate()
			if shift != 0:
				c[0] = c[0] + 2 if c[0] <= 253 else c[0] - 2
			while true:
				var near := false
				for s: Array in seen:
					if maxi(maxi(absi(c[0] - s[0]), absi(c[1] - s[1])), absi(c[2] - s[2])) <= 2:
						near = true
						break
				if not near:
					break
				c[2] = c[2] + 3 if c[2] <= 249 else c[2] - 9
			seen.append(c)
			ts.append(c)
		out[m[0]] = ts
	return out


static func _col(c: Array) -> Color:
	return Color8(c[0], c[1], c[2], 255)


static func _place(cands: Array, region: Dictionary, glyph: Callable, seed: int, salt: int, gap: int, count: int) -> Array:
	var keyed: Array = []
	for p: Vector2i in cands:
		keyed.append([h3(seed * 131 + salt, p.x + 64, p.y + 64), p.y, p.x])
	keyed.sort()
	var got: Array = []
	for kk: Array in keyed:
		if got.size() >= count:
			break
		var x: int = kk[2]
		var y: int = kk[1]
		var g: Array = glyph.call(x, y)
		var fits := true
		for j in g.size():
			var row: String = g[j]
			for i in row.length():
				if row[i] != "." and not region.has(Vector2i(x + i, y + j)):
					fits = false
		if not fits:
			continue
		var far := true
		for q: Vector2i in got:
			if maxi(absi(x - q.x), absi(y - q.y)) < gap:
				far = false
		if far:
			got.append(Vector2i(x, y))
	return got


static func _stamp(px: Dictionary, g: Array, x: int, y: int, ts: Array, light := 3) -> void:
	for j in g.size():
		var row: String = g[j]
		for i in row.length():
			if row[i] == "#":
				px[Vector2i(x + i, y + j)] = _col(ts[light])
			elif row[i] == "+":
				px[Vector2i(x + i, y + j)] = _col(ts[2])
			elif row[i] == "o":
				px[Vector2i(x + i, y + j)] = _col(ts[1])
			elif row[i] == "-":
				px[Vector2i(x + i, y + j)] = _col(ts[0])


static func _sigil(seed: int, x: int, y: int) -> Array:
	return SIGILS[h3(seed * 17 + 5, x + 64, y + 64) % SIGILS.size()]


static func _rune(seed: int, x: int, y: int) -> Array:
	return RUNES[h3(seed * 23 + 9, x + 64, y + 64) % RUNES.size()]


static func isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var r := 1
	while (r + 1) * (r + 1) <= n:
		r += 1
	return r


static func _changed(before: Dictionary, px: Dictionary) -> Dictionary:
	var got := {}
	for k: Vector2i in px:
		if not before.has(k) or before[k] != px[k]:
			got[k] = true
	return got


static func pattern_on(px: Dictionary, region: Dictionary, cfg: Dictionary, ts: Array, salt: int) -> Dictionary:
	var kind: String = cfg["pattern"]
	var seed: int = cfg["seed"]
	var n := maxi(0, int(cfg["density"]))
	var before := px.duplicate()
	var cands := _sorted(region.keys())
	if kind == "stars":
		var big := _place(cands, region, func(_x: int, _y: int) -> Array: return STAR, seed, salt, 3, 1 if n >= 2 else 0)
		for p: Vector2i in big:
			_stamp(px, STAR, p.x, p.y, ts)
		var rest: Array = []
		for p: Vector2i in cands:
			var ok := true
			for q: Vector2i in big:
				if maxi(absi(p.x - q.x - 1), absi(p.y - q.y - 1)) < 3:
					ok = false
			if ok:
				rest.append(p)
		for p: Vector2i in _place(rest, region, func(_x: int, _y: int) -> Array: return ["#"], seed, salt + 1, 3, n - big.size()):
			px[p] = _col(ts[3])
	elif kind == "moons":
		for p: Vector2i in _place(cands, region, func(_x: int, _y: int) -> Array: return MOON, seed, salt, 4, maxi(1, n / 2)):
			_stamp(px, MOON, p.x, p.y, ts)
	elif kind == "sigils":
		for p: Vector2i in _place(cands, region, func(x: int, y: int) -> Array: return _sigil(seed, x, y), seed, salt, 4, maxi(1, n / 2 + 1)):
			_stamp(px, _sigil(seed, p.x, p.y), p.x, p.y, ts)
	elif kind == "stripes":
		for p: Vector2i in cands:
			if posmod(p.y + seed, 3) == 0:
				px[p] = _col(ts[2])
	elif SYMBOLS.has(kind):
		var bg: Array = SYMBOLS[kind]["big"]
		var sg: Array = SYMBOLS[kind]["small"]
		var big := _place(cands, region, func(_x: int, _y: int) -> Array: return bg, seed, salt, 5, 1)
		for p: Vector2i in big:
			_stamp(px, bg, p.x, p.y, ts)
		var rest: Array = []
		for p: Vector2i in cands:
			var ok := true
			for q: Vector2i in big:
				if maxi(absi(p.x - (q.x + String(bg[0]).length() / 2 - 1)), absi(p.y - (q.y + bg.size() / 2 - 1))) < 4:
					ok = false
			if ok:
				rest.append(p)
		for p: Vector2i in _place(rest, region, func(_x: int, _y: int) -> Array: return sg, seed, salt + 1, 4, maxi(0, n / 2 - big.size())):
			_stamp(px, sg, p.x, p.y, ts)
	elif kind == "runes":
		for p: Vector2i in _place(cands, region, func(x: int, y: int) -> Array: return _rune(seed, x, y), seed, salt, 4, maxi(1, n / 2 + 1)):
			_stamp(px, _rune(seed, p.x, p.y), p.x, p.y, ts)
	elif kind == "mail":
		for p: Vector2i in cands:
			var m := posmod(p.x + 2 * p.y, 4)
			if m == 0:
				px[p] = _col(ts[3])
			elif m == 2:
				px[p] = _col(ts[1])
	var got := {}
	for k: Vector2i in px:
		if not before.has(k) or before[k] != px[k]:
			got[k] = true
	return got


# ---- hat ----
# The tip a hat draws and its height: [flop 0..7, rows]. A tip taller than the hat's room curls instead of clipping (folk_garb.py tip_of).
static func tip_of(cfg: Dictionary, flop: int) -> Array:
	var T := maxi(2, int(cfg["tip"]))
	var f := maxi(0, flop)
	var room := maxi(4, int(cfg["room"]))
	if T > room:
		f += T - room
		T = room
	return [mini(f, TIPS.size() - 1), T]


# The hat's cone (base row y = -1, middle x = 0): whole rows narrowing to three pixels, then the hand-drawn tip for its flop (folk_garb.py cone).
static func cone(cfg: Dictionary, flop: int) -> Dictionary:
	var B := maxi(3, int(cfg["crown"]))
	var ft := tip_of(cfg, flop)
	var T: int = ft[1]
	var rows: Array = TIPS[ft[0]]
	var by := 0
	for j in rows.size():
		if String(rows[j]).contains("="):
			by = j
			break
	var bx := String(rows[by]).find("=")
	var pts: Array[Vector2i] = []
	var up := 0
	for j in rows.size():
		var r := String(rows[j])
		for i in r.length():
			if r[i] == "#":
				pts.append(Vector2i(i - bx, j - by))
				up = mini(up, j - by)
	var nb := maxi(1, T + up)
	var out := {}
	var x0b := -((B - 1) / 2)
	var top := Vector2i(x0b, -1)
	for j in nb:
		var w := B - (B - 3) * j / (nb - 1) if nb > 1 else 3
		var x0 := x0b + (B - w) / 2
		for x in range(x0, x0 + w):
			out[Vector2i(x, -1 - j)] = true
		top = Vector2i(x0, -1 - j)
	for d in pts:
		out[top + d] = true
	if cfg["flop_dir"] != "back":
		var m := {}
		for p: Vector2i in out:
			m[Vector2i((1 if B % 2 == 0 else 0) - p.x, p.y)] = true
		out = m
	return out


static func hat_px(cfg: Dictionary, pal: Dictionary, flop: Variant = null) -> Array:
	if cfg["kind"] == "mitre":
		return mitre_px(cfg, pal)
	if cfg["kind"] == "cap":
		return cap_px(cfg, pal)
	if cfg["kind"] == "cowboy":
		return cowboy_px(cfg, pal)
	var marks: Variant = null
	if flop != null and int(flop) != int(cfg["flop"]):
		var base := hat_px(cfg, pal)
		marks = {}
		for p: Vector2i in base[1]["pattern"]:
			marks[p] = base[0][p]
	var fl: int = cfg["flop"] if flop == null else int(flop)
	var hat: Array = pal["hat"]
	var trim: Array = pal["hat_trim"]
	var pat: Array = pal["hat_pattern"]
	var W := maxi(int(cfg["crown"]) + 2, int(cfg["brim"]))
	var lo := -((W - 1) / 2)
	var hi := W / 2
	var cn := cone(cfg, fl)
	var px := {}
	var comp := {"hat": {}, "trim": {}, "pattern": {}}
	var rows := maxi(1, int(cfg["trim_rows"]))
	for p: Vector2i in _sorted(cn.keys()):
		var L := cn.has(p + Vector2i(-1, 0))
		var Rt := cn.has(p + Vector2i(1, 0))
		var U := cn.has(p + Vector2i(0, -1))
		var D := cn.has(p + Vector2i(0, 1)) or p.y == -1
		var ts: Array
		var t: int
		if p.y >= -rows:
			ts = trim
			t = 3 if not L else (1 if not Rt else 2)
			comp["trim"][p] = true
		else:
			ts = hat
			t = 2
			if not L or not U:
				t = 3
			if not Rt or not D:
				t = 1
			if not L and not Rt:
				t = 2 if U else 3
			comp["hat"][p] = true
		px[p] = _col(ts[t])
	for x in range(lo + 1, hi):
		if not px.has(Vector2i(x, -1)):
			px[Vector2i(x, -1)] = _col(hat[3 if x == lo + 1 else 2])
			comp["hat"][Vector2i(x, -1)] = true
	for x in range(lo, hi + 1):
		px[Vector2i(x, 0)] = _col(hat[2 if x == lo else 1])
		comp["hat"][Vector2i(x, 0)] = true
	if int(cfg["droop"]) > 0 and W >= int(cfg["crown"]) + 4:
		for x: int in [lo, hi]:
			px[Vector2i(x, 1)] = _col(hat[1 if x == lo else 0])
			comp["hat"][Vector2i(x, 1)] = true
	if cfg["pattern"] != "none":
		var got := {}
		if marks == null:
			var inner := {}
			for p: Vector2i in comp["hat"]:
				if not cn.has(p):
					continue
				var ok := true
				for q: Vector2i in [p + Vector2i(-1, 0), p + Vector2i(1, 0), p + Vector2i(0, -1), p + Vector2i(0, 1)]:
					if not cn.has(q) or q.y >= -rows:
						ok = false
				if ok:
					inner[p] = true
			got = pattern_on(px, inner, cfg, pat, 1)
		else:
			for p: Vector2i in _sorted((marks as Dictionary).keys()):
				if cn.has(p) and p.y < -rows and cn.has(p + Vector2i(-1, 0)) and cn.has(p + Vector2i(1, 0)):
					px[p] = marks[p]
					got[p] = true
		comp["pattern"] = got
		for p: Vector2i in got:
			comp["hat"].erase(p)
	return [px, comp]


static func _rounded(rows_of: Dictionary) -> Dictionary:
	while rows_of.size() > 1:
		var top := 1 << 30
		for y: int in rows_of:
			top = mini(top, y)
		if not rows_of.has(top + 1):
			break
		var a: Array = rows_of[top]
		var b: Array = rows_of[top + 1]
		if int(a[1]) - int(a[0]) < int(b[1]) - int(b[0]):
			break
		rows_of.erase(top)
	return rows_of


# A hat body from its rows {y: [x0, x1]}: [px, comp, body] (Util/folk_garb.py _shell).
static func _shell(rows_of: Dictionary, pal: Dictionary, rows: int) -> Array:
	var hat: Array = pal["hat"]
	var trim: Array = pal["hat_trim"]
	var body := {}
	for y: int in rows_of:
		for x in range(int(rows_of[y][0]), int(rows_of[y][1]) + 1):
			body[Vector2i(x, y)] = true
	var px := {}
	var comp := {"hat": {}, "trim": {}, "pattern": {}}
	for p: Vector2i in _sorted(body.keys()):
		var L := body.has(p + Vector2i(-1, 0))
		var Rt := body.has(p + Vector2i(1, 0))
		var U := body.has(p + Vector2i(0, -1))
		var t: int
		if p.y > -rows:
			t = 3 if not L else (1 if not Rt else 2)
			if p.y == 0:
				t = 2 if not L else 1
			px[p] = _col(trim[t])
			comp["trim"][p] = true
		else:
			t = 2
			if not L or not U:
				t = 3
			if not Rt:
				t = 1
			if not L and not Rt:
				t = 3
			px[p] = _col(hat[t])
			comp["hat"][p] = true
	return [px, comp, body]


static func _symbol_on(px: Dictionary, comp: Dictionary, cfg: Dictionary, pal: Dictionary, inner: Dictionary, cx: int, cy: int) -> void:
	var kind: String = cfg["pattern"]
	if kind == "none":
		return
	var got := {}
	if SYMBOLS.has(kind):
		for size: String in ["big", "small"]:
			var g: Array = SYMBOLS[kind][size]
			var x := cx - String(g[0]).length() / 2
			var y := cy - g.size() / 2
			var fits := true
			for j in g.size():
				var row: String = g[j]
				for i in row.length():
					if row[i] != "." and not inner.has(Vector2i(x + i, y + j)):
						fits = false
			if fits:
				var before := px.duplicate()
				_stamp(px, g, x, y, pal["hat_pattern"])
				got = _changed(before, px)
				break
	else:
		got = pattern_on(px, inner, cfg, pal["hat_pattern"], 1)
	comp["pattern"] = got
	for p: Vector2i in got:
		comp["hat"].erase(p)
		comp["trim"].erase(p)


static func _inner(body: Dictionary, rows: int) -> Dictionary:
	var inner := {}
	for p: Vector2i in body:
		if p.y <= -rows and body.has(p + Vector2i(-1, 0)) and body.has(p + Vector2i(1, 0)) and body.has(p + Vector2i(0, -1)):
			inner[p] = true
	return inner


# A mitre: band, straight sides, an ogive to a point, an orphrey, a holy symbol, lappets (Util/folk_garb.py mitre_px).
static func mitre_px(cfg: Dictionary, pal: Dictionary) -> Array:
	var W := maxi(5, int(cfg["brim"]))
	var H := maxi(4, int(cfg["tip"]))
	var lo := -((W - 1) / 2)
	var hi := W / 2
	var rows := maxi(1, int(cfg["trim_rows"]))
	var C2 := lo + hi
	var HW2 := hi - lo
	var h0 := maxi(rows, H * 2 / 5)
	var D := maxi(1, H - 1 - h0)
	var rows_of := {}
	for h in H:
		var hw2 := HW2 if h <= h0 else HW2 * (D * D - (h - h0) * (h - h0)) / (D * D)
		hw2 = maxi(hw2, C2)
		var x0 := -_fdiv(hw2 - C2, 2)
		var x1 := _fdiv(C2 + hw2, 2)
		if x0 <= x1:
			rows_of[-h] = [x0, x1]
	var sh := _shell(_rounded(rows_of), pal, rows)
	var px: Dictionary = sh[0]
	var comp: Dictionary = sh[1]
	var body: Dictionary = sh[2]
	var cx := C2 / 2
	var top := 0
	for y: int in rows_of:
		top = mini(top, y)
	var tip := (int(rows_of[top][0]) + int(rows_of[top][1])) / 2
	px[Vector2i(tip, top)] = _col(pal["hat"][3])
	if int(cfg["orphrey"]) != 0:
		for y in range(-rows, top - 1, -1):
			var p := Vector2i(cx, y)
			if body.has(p) and body.has(p + Vector2i(0, -1)):
				px[p] = _col(pal["hat_trim"][3 if not body.has(p + Vector2i(0, -1)) else 2])
				comp["hat"].erase(p)
				comp["trim"][p] = true
	var lap := maxi(0, int(cfg["lappets"]))
	for k in range(1, lap + 1):
		for xt: Array in [[lo, 2], [lo + 1, 1]]:
			px[Vector2i(xt[0], k)] = _col(pal["hat_trim"][int(xt[1]) if k < lap else int(xt[1]) - 1])
			comp["trim"][Vector2i(xt[0], k)] = true
	var mid := -rows - _fdiv(H - rows, 2) + 1
	_symbol_on(px, comp, cfg, pal, _inner(body, rows), cx, mid)
	return [px, comp]


# A skullcap: a dome over a band, its top row narrower than the next (Util/folk_garb.py cap_px).
static func cap_px(cfg: Dictionary, pal: Dictionary) -> Array:
	var W := maxi(5, int(cfg["brim"]))
	var H := maxi(2, int(cfg["tip"]))
	var lo := -((W - 1) / 2)
	var hi := W / 2
	var rows := maxi(1, int(cfg["trim_rows"]))
	var C2 := lo + hi
	var HW2 := hi - lo
	var K := H + rows
	var rows_of := {}
	for h in H + rows:
		var hw2 := HW2 if h < rows else isqrt(HW2 * HW2 * (K * K - (h - rows + 1) * (h - rows + 1)) / (K * K))
		if h >= rows and h == H + rows - 1:
			hw2 = mini(hw2, HW2 - 4)
		hw2 = maxi(hw2, C2)
		var x0 := -_fdiv(hw2 - C2, 2)
		var x1 := _fdiv(C2 + hw2, 2)
		if x0 <= x1:
			rows_of[-h] = [x0, x1]
	var sh := _shell(_rounded(rows_of), pal, rows)
	_symbol_on(sh[0], sh[1], cfg, pal, _inner(sh[2], rows), C2 / 2, -rows - H / 2)
	return [sh[0], sh[1]]


# A cowboy hat (Util/folk_garb.py cowboy_px): the brim its widest, lowest row with its ends turned up, a band as wide as the crown,
# the crown narrowing a column each side at its top, pinched down in the middle.
static func cowboy_px(cfg: Dictionary, pal: Dictionary) -> Array:
	var hat: Array = pal["hat"]
	var trim: Array = pal["hat_trim"]
	var pc: Array = pal["hat_pattern"]
	var W := maxi(7, int(cfg["brim"]))
	var CW := maxi(3, mini(int(cfg["crown"]), int(cfg["brim"]) - 2))
	var H := maxi(2, int(cfg["tip"]))
	var rows := maxi(1, int(cfg["trim_rows"]))
	var lo := -((W - 1) / 2)
	var hi := W / 2
	var c0 := -((CW - 1) / 2)
	var c1 := CW / 2
	var px := {}
	var comp := {"hat": {}, "trim": {}, "pattern": {}}
	var put := func(p: Vector2i, c: Array, k: String) -> void:
		px[p] = _col(c)
		(comp[k] as Dictionary)[p] = true
	for x in range(lo, hi + 1):
		var t := 3 if x == lo else (1 if x == hi else (1 if c0 <= x and x <= c1 else 2))
		put.call(Vector2i(x, 0), hat[t], "hat")
	put.call(Vector2i(lo, -1), hat[3], "hat")
	put.call(Vector2i(hi, -1), hat[2], "hat")
	for r in rows:
		var y := -1 - r
		for x in range(c0, c1 + 1):
			var t := 3 if x == c0 else (1 if x == c1 else 2)
			if String(cfg["pattern"]) != "none" and r == rows - 1 and posmod(x - c0, 2) == 1 and c0 < x and x < c1:
				put.call(Vector2i(x, y), pc[3], "pattern")
			else:
				put.call(Vector2i(x, y), trim[t], "trim")
	var top := -rows - H
	var mid := _fdiv(c0 + c1, 2)
	for y in range(-rows - 1, top - 1, -1):
		var a := c0 + 1 if y == top else c0
		var b := c1 - 1 if y == top else c1
		for x in range(a, b + 1):
			if y == top and x == mid and b - a >= 2:
				continue
			var t := 2
			if x == a or y == top:
				t = 3
			if x == b:
				t = 1
			if y == top + 1 and x == mid and b - a >= 2:
				t = 1
			put.call(Vector2i(x, y), hat[t], "hat")
	return [px, comp]


static func crop(px: Dictionary) -> Array:
	var x0 := 1 << 30
	var y0 := 1 << 30
	var x1 := -(1 << 30)
	var y1 := -(1 << 30)
	for p: Vector2i in px:
		x0 = mini(x0, p.x)
		y0 = mini(y0, p.y)
		x1 = maxi(x1, p.x)
		y1 = maxi(y1, p.y)
	var img := Image.create_empty(x1 - x0 + 1, y1 - y0 + 1, false, Image.FORMAT_RGBA8)
	for p: Vector2i in px:
		img.set_pixel(p.x - x0, p.y - y0, px[p])
	return [img, Vector2i(x0, y0)]


static func _mat_hex(pal: Dictionary, names: Array) -> Dictionary:
	var out := {}
	for m: String in names:
		var l: Array = []
		for c: Array in pal[m]:
			l.append(hexc(c))
		out[m] = l
	return out


static func hat_pal(cfg: Dictionary) -> Dictionary:
	return palette([["hat", cfg["color"], "cloth"], ["hat_trim", cfg["trim"], "trim"], ["hat_pattern", cfg["pattern_color"], "trim"]], 1)


# A hat from its config: [Image, sidecar].
static func hat(cfg0: Dictionary, flop: Variant = null) -> Array:
	var cfg := norm(cfg0, HAT)
	var pal := hat_pal(cfg)
	var hp := hat_px(cfg, pal, flop)
	var side := {"title": "wizard hat %s ??" % (cfg["id"] if cfg["id"] != "" else sig(cfg)), "ai": true, "slot": "helmet",
		"kind": "part", "covers": "none", "materials": _mat_hex(pal, ["hat", "hat_trim", "hat_pattern"]),
		"material_tags": (cfg["tags"] as Array).duplicate(),
		"components": {"trim": {"material": "hat_trim", "tags": inherit(cfg["tags"], cfg["trim_tags"]), "own": cfg["trim_tags"]},
			"pattern": {"material": "hat_pattern", "tags": inherit(cfg["tags"], cfg["pattern_tags"]), "own": cfg["pattern_tags"]}},
		"garb": cfg, "garb_sig": sig(cfg)}
	return [crop(hp[0])[0], side]


# ---- robe ----
static func robe_pal(cfg: Dictionary) -> Dictionary:
	var mats: Array = [["robe", cfg["color"], "cloth"], ["robe_trim", cfg["trim"], "trim"], ["robe_pattern", cfg["pattern_color"], "trim"]]
	if cfg["hood"] != "none":
		mats.append(["hood", cfg["hood_color"] if cfg["hood_color"] != "" else cfg["color"], "cloth"])
	if cfg["belt"] != "":
		mats.append(["robe_belt", cfg["belt"], "leather"])
	if cfg["stole"] != "none":
		mats.append(["stole", cfg["stole_color"] if cfg["stole_color"] != "" else cfg["trim"], "cloth"])
	if cfg["symbol"] != "none":
		mats.append(["symbol", cfg["symbol_color"] if cfg["symbol_color"] != "" else cfg["pattern_color"], "trim"])
	if cfg["mantle"] != "none":
		mats.append(["mantle", cfg["mantle_color"] if cfg["mantle_color"] != "" else cfg["color"], "cloth"])
	if cfg["hood"] == "up" and int(cfg["horns"]) > 0:
		mats.append(["horn", cfg["horn_color"], "leather"])
	return palette(mats)


static func _at(rest: Array, u: int, v: int) -> String:
	if v >= 0 and v < rest.size() and u >= 0 and u < String(rest[v]).length():
		return String(rest[v])[u]
	return "."


static func _tatters(seed: int, u: int) -> int:
	return int(tatters(seed)[u])


# Each skirt column's tear depth (0 to 2), seeded: runs of two or three columns, each a row deeper or shallower than the one before
# (turning at 0 and 2): stepped notches, no lone tooth, slot or orphan pixel (folk_garb.py tatters).
static func tatters(seed: int) -> Array:
	var out: Array = []
	var d := h3(seed * 7 + 3, 64, 11) % 3
	var up := d == 0 or (d == 1 and h3(seed * 7 + 3, 65, 11) % 2 == 0)
	var k := 0
	while out.size() < SKIRT_W:
		var n := 2 + h3(seed * 7 + 3, k + 70, 11) % 2
		for i in n:
			out.append(d)
		if d == 2 or (d == 1 and not up and h3(seed * 7 + 3, k + 90, 11) % 3 == 0):
			up = false
		if d == 0 or (d == 1 and up and h3(seed * 7 + 3, k + 90, 11) % 3 == 0):
			up = true
		d += 1 if up else -1
		k += 1
	return out.slice(0, SKIRT_W)


static func _mantled(side: String, u: int, v: int, ch: String) -> bool:
	if side == "near":
		return (ch == "U" and v <= 4) or (ch == "t" and u + (8 - v) >= 14)
	if side == "far":
		return (ch == "u" and v <= 4) or (ch == "t" and u + v <= 9)
	return false


static func _take(px: Dictionary, comp: Dictionary, p: Vector2i, c: Array, k: String) -> void:
	px[p] = _col(c)
	for kk: String in comp:
		comp[kk].erase(p)
	comp[k][p] = true


# The robe on the folk texture and its skirt cloth (Util/folk_garb.py robe_px): cloth detail (a band under the belt, folds, a shadow
# over the hem, a darker last row), vestments (stole or tabard, a holy symbol), a cord belt, a tattered hem, a mantle.
static func robe_px(cfg: Dictionary, pal: Dictionary) -> Array:
	var rb: Array = pal["robe"]
	var tr: Array = pal["robe_trim"]
	var pt: Array = pal["robe_pattern"]
	var hd: Array = pal.get("hood", rb)
	var bt: Variant = pal.get("robe_belt")
	var st: Variant = pal.get("stole")
	var sy: Variant = pal.get("symbol")
	var mn: Variant = pal.get("mantle")
	var rest: Array = UvFolk.R()["rest"]
	var cord: bool = cfg["belt_style"] == "cord"
	var tattered: bool = cfg["hem"] == "tattered"
	var seed := int(cfg["seed"])
	var tex := {}
	var comp := {"robe": {}, "trim": {}, "pattern": {}, "hood": {}, "belt": {}, "stole": {}, "symbol": {}, "mantle": {}}
	var front := 8
	var rows := maxi(1, int(cfg["trim_rows"]))
	var deep: int = {"ankle": 99, "shin": 13, "knee": 11}.get(cfg["length"], 99)
	for v in TH:
		for u in TW:
			var ch := _at(rest, u, v)
			var c: Variant = null
			var k := "robe"
			if ch in ["t", "b", "s"]:
				c = rb[2]
				if u == 5 and v >= 3:
					c = rb[1]
				if ch == "s" and v == 9:
					c = rb[1]
				if u == front:
					c = tr[2]
					k = "trim"
				if ch == "t" and v == 1 and u >= 6 and u <= 9:
					c = tr[3 if u < 8 else 2]
					k = "trim"
				if ch == "b" and bt != null:
					c = bt[2 if u != front else 3]
					k = "belt"
					if cord:
						c = bt[3 if u % 2 == 0 or u == front + 1 else 1]
				if ch == "s" and cord and bt != null and u == front + 1:
					c = bt[2 if v == 9 else 1]
					k = "belt"
			elif ch in ["u", "U"] and cfg["sleeves"] in ["short", "long"]:
				c = rb[2] if ch == "u" else rb[3 if u == 12 else 2]
				if cfg["sleeves"] == "short" and v == 4:
					c = tr[2]
					k = "trim"
			elif ch in ["a", "A"] and cfg["sleeves"] == "long":
				c = rb[2] if not (ch == "A" and u == 12) else rb[3]
				if v >= 9 - rows:
					c = tr[2]
					k = "trim"
			elif ch in ["i", "I", "k", "K"]:
				if v < deep:
					c = rb[1] if ch in ["i", "I"] else rb[0]
			if c != null:
				tex[Vector2i(u, v)] = _col(c)
				comp[k][Vector2i(u, v)] = true
	if cfg["hood"] == "down":
		for u in TW:
			var c1 := _at(rest, u, 1)
			if c1 in ["t", "u", "U"] and (c1 == "t" or cfg["sleeves"] != "none" or u == 3 or u == 12):
				_take(tex, comp, Vector2i(u, 1), hd[3 if u < 8 else 2], "hood")
			if _at(rest, u, 2) == "t" and u <= 6:
				_take(tex, comp, Vector2i(u, 2), hd[1], "hood")
	if st != null and cfg["stole"] == "stole":
		for v in range(2, 11):
			for ut: Array in [[7, 3 if v == 2 else 2], [10, 2 if v == 2 else 1]]:
				var a := _at(rest, ut[0], v)
				if a in ["t", "s"] or (a == "b" and bt == null):
					_take(tex, comp, Vector2i(ut[0], v), st[ut[1]], "stole")
	elif st != null and cfg["stole"] == "tabard":
		for v in range(2, 11):
			for u in range(6, 11):
				var a := _at(rest, u, v)
				if a in ["t", "s"] or (a == "b" and bt == null):
					_take(tex, comp, Vector2i(u, v), st[3 if u == 6 else (1 if u == 10 else 2)], "stole")
	if sy != null and SYMBOLS.has(cfg["symbol"]):
		var g: Array = SYMBOLS[cfg["symbol"]]["small"]
		var x0 := front - String(g[0]).length() / 2
		var y0 := 4 - g.size() / 2
		var tone := {"#": 3, "+": 2, "o": 1, "-": 0}
		for j in g.size():
			var row: String = g[j]
			for i in row.length():
				if row[i] != ".":
					_take(tex, comp, Vector2i(x0 + i, y0 + j), sy[tone[row[i]]], "symbol")
	if mn != null and cfg["mantle"] in ["near", "far"]:
		var cells := {}
		for v in range(1, 9):
			for u in TW:
				if _mantled(cfg["mantle"], u, v, _at(rest, u, v)):
					cells[Vector2i(u, v)] = true
		for p: Vector2i in _sorted(cells.keys()):
			if _at(rest, p.x, p.y) == "t" and not cells.has(p + Vector2i(0, 1)) and (p.x + seed) % 3 == 0 and _at(rest, p.x, p.y + 1) == "t":
				cells[p + Vector2i(0, 1)] = true
		for p: Vector2i in _sorted(cells.keys()):
			var t := 3 if p.y == 1 else 2
			if not cells.has(p + Vector2i(0, 1)):
				t = 0 if (p.x + p.y) % 2 == 0 else 1
			_take(tex, comp, p, mn[t], "mantle")
	var sk := {}
	var scomp := {"robe": {}, "trim": {}, "pattern": {}, "stole": {}, "belt": {}}
	var mid := SKIRT_W / 2
	var hem := SKIRT_H - rows
	var nf := maxi(0, int(cfg["folds"]))
	for v in SKIRT_H:
		for u in SKIRT_W:
			var c: Array = rb[2]
			var k := "robe"
			if (u == mid - 3 and nf >= 1) or (u == mid + 3 and nf >= 2):
				c = rb[1]
			if nf >= 3 and u == mid - 1 and v >= SKIRT_H / 2:
				c = rb[1]
			if nf >= 3 and u == mid - 2 and v >= hem - 3 and v < hem - 1:
				c = rb[3]
			if u == mid + 1:
				c = tr[2]
				k = "trim"
			if u < mid - 4:
				c = rb[1]
			if v == hem - 1 and k == "robe" and nf >= 1:
				c = rb[1]
			if v >= hem:
				c = tr[1 if v == SKIRT_H - 1 else 3]
				k = "trim"
				if tattered:
					c = rb[1]
					k = "robe"
			sk[Vector2i(u, v)] = _col(c)
			scomp[k][Vector2i(u, v)] = true
	if st != null and cfg["stole"] == "stole":
		for u: int in [mid - 1, mid + 2]:
			for v in range(0, hem - 2):
				_take(sk, scomp, Vector2i(u, v), st[3 if v == hem - 3 else (2 if u < mid else 1)], "stole")
	elif st != null and cfg["stole"] == "tabard":
		for u in range(mid - 2, mid + 3):
			for v in range(0, hem - 3):
				var t := 3 if u == mid - 2 else (1 if u == mid + 2 else 2)
				_take(sk, scomp, Vector2i(u, v), st[0 if v == hem - 4 else t], "stole")
	if cord and bt != null:
		for v in range(0, 5):
			_take(sk, scomp, Vector2i(mid + 3, v), bt[3 if v == 4 else 2], "belt")
	var torn := {}
	if tattered:  # torn rows kept in the cloth in its deepest tone, the torn edge in shadow (skirt_cut, HOOKS.md: the skirt leaves them out)
		var ds := tatters(seed)
		for u in SKIRT_W:
			var d: int = ds[u]
			for v in range(SKIRT_H - 1 - d, SKIRT_H):
				_take(sk, scomp, Vector2i(u, v), rb[1 if v == SKIRT_H - 1 - d else 0], "robe")
				torn[Vector2i(u, v)] = true
	if cfg["pattern"] != "none":
		var fixed := torn.duplicate()
		for p: Vector2i in scomp["stole"]:
			fixed[p] = true
		for p: Vector2i in scomp["belt"]:
			fixed[p] = true
		var kind: String = cfg["pattern"]
		var got := {}
		if kind in ["sigils", "runes"] or (SYMBOLS.has(kind) and kind != "eye"):
			var tmp := {}
			if kind == "sigils":  # the same big mark either side of the front opening, six apart, calm (folk_garb.py robe_px)
				var bg: Array = BIG_SIGILS[h3(seed * 17 + 5, 64, 9) % BIG_SIGILS.size()]
				for x: int in [mid - 4, mid + 2]:
					_stamp(tmp, bg, x, hem - 5, pt, 2)
			else:
				for k2 in range(-2, 3):
					var x := mid - 1 + 5 * k2
					var y := hem - 4
					var g: Array
					if kind == "runes":
						g = _rune(seed, x, y)
					else:
						g = SYMBOLS[kind]["small"]
					_stamp(tmp, g, x, y, pt, 2)
			for p: Vector2i in _sorted(tmp.keys()):
				if sk.has(p) and not fixed.has(p):
					sk[p] = tmp[p]
			for p: Vector2i in sk:
				var c: Color = sk[p]
				if p.y < hem and (c == _col(pt[2]) or c == _col(pt[3])):
					got[p] = true
		else:
			var reg := {}
			for p: Vector2i in scomp["robe"]:
				if p.y >= 1 and p.y < hem - 1 and not fixed.has(p):
					reg[p] = true
			var c2 := cfg.duplicate()
			c2["density"] = int(cfg["density"]) * 2
			got = pattern_on(sk, reg, c2, pt, 3)
		for p: Vector2i in got:
			scomp["pattern"][p] = true
			for kk: String in ["robe", "trim", "stole", "belt"]:
				scomp[kk].erase(p)
		var body := {}
		for p: Vector2i in comp["robe"]:
			if _at(rest, p.x, p.y) in ["t", "u", "U", "a", "A"] and p.y >= 2:
				body[p] = true
		var bgot := {}
		if kind in ["stars", "moons", "eyes"]:
			for p: Vector2i in _place(_sorted(body.keys()), body, func(_x: int, _y: int) -> Array: return ["#"], seed, 7, 3, maxi(1, int(cfg["density"]))):
				tex[p] = _col(pt[3])
				bgot[p] = true
		elif kind == "stripes":
			for p: Vector2i in body:
				if posmod(p.x + seed, 3) == 0:
					tex[p] = _col(pt[2])
					bgot[p] = true
		for p: Vector2i in bgot:
			comp["pattern"][p] = true
			comp["robe"].erase(p)
		if kind == "stripes":
			for p: Vector2i in sk.keys():
				if p.y < hem and posmod(p.x + seed, 3) == 0 and not fixed.has(p):
					sk[p] = _col(pt[2])
					scomp["pattern"][p] = true
					scomp["robe"].erase(p)
					scomp["trim"].erase(p)
	worn(cfg, rb, tex, comp, sk, scomp)
	return [tex, comp, sk, scomp]


static func _uv_sorted(d: Dictionary) -> Array:  # places as Python sorts tuples: by column, then row
	var ks := d.keys()
	ks.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	return ks


# Wear and tear (Util/folk_garb.py worn): patches on the skirt cloth, moth holes on the body and skirt, seeded, over plain cloth only.
static func worn(cfg: Dictionary, rb: Array, tex: Dictionary, comp: Dictionary, sk: Dictionary, scomp: Dictionary) -> void:
	var w := clampi(int(cfg.get("wear", 0)), 0, 3)
	if w == 0:
		return
	var seed := int(cfg["seed"])
	var cands := _uv_sorted(scomp["robe"])
	if not cands.is_empty():
		for i in 2 * w:
			var p: Vector2i = cands[h3(seed * 13 + 5, i, 17) % cands.size()]
			var tone: Array = rb[1] if i % 2 == 0 else rb[3]
			var wide := 3 if w >= 3 and i % 3 == 2 else 2
			for dy in 2:
				for dx in wide:
					var q := p + Vector2i(dx, dy)
					if (scomp["robe"] as Dictionary).has(q):
						sk[q] = _col(tone)
			sk[p] = _col(rb[0])
	for pair: Array in [[tex, _uv_sorted(comp["robe"]), 23], [sk, _uv_sorted(scomp["robe"]), 19]]:
		var pool: Array = pair[1]
		if pool.is_empty():
			continue
		for i in 3 * w:
			var p: Vector2i = pool[h3(seed * 13 + 7, i, int(pair[2])) % pool.size()]
			(pair[0] as Dictionary)[p] = _col(rb[0])


# A robe from its config: [texture Image, sidecar, skirt Image].
static func robe(cfg0: Dictionary) -> Array:
	var cfg := norm(cfg0, ROBE)
	var pal := robe_pal(cfg)
	var r := robe_px(cfg, pal)
	var comps := {}
	for pair: Array in [["trim", "robe_trim"], ["pattern", "robe_pattern"], ["hood", "hood"], ["belt", "robe_belt"], ["stole", "stole"],
			["symbol", "symbol"], ["mantle", "mantle"]]:
		if pal.has(pair[1]):
			comps[pair[0]] = {"material": pair[1], "tags": inherit(cfg["tags"], cfg[pair[0] + "_tags"]), "own": cfg[pair[0] + "_tags"]}
	var side := {"title": "robe %s ??" % (cfg["id"] if cfg["id"] != "" else sig(cfg)), "ai": true, "kind": "piece", "rig": "folk",
		"slot": "over", "materials": _mat_hex(pal, pal.keys()), "material_tags": (cfg["tags"] as Array).duplicate(),
		"skirt": "short" if cfg["length"] == "knee" else "long", "skirt_len": cfg["length"], "skirt_w": cfg["width"],
		"components": comps, "garb": cfg, "garb_sig": sig(cfg)}
	return [PartOps.image(r[0], Vector2i(TW, TH)), side, PartOps.image(r[2], Vector2i(SKIRT_W, SKIRT_H))]


# ---- hood (up) ----
# A raised hood round a head drawing (Util/folk_garb.py hood_px): plain, coif (snug mail, a collar), cowl (deep: a lip, the opening's
# top in shadow, a peak at the back, a drape that wraps the neck).
static func hood_px(head: Dictionary, joint: Vector2i, eye_at: Vector2i, ts: Array, cfg: Variant = null) -> Dictionary:
	var style: String = cfg["hood_style"] if cfg is Dictionary else "plain"
	var depth: int = maxi(0, int(cfg["hood_depth"])) if cfg is Dictionary and style == "cowl" else 0
	var peak: int = maxi(0, int(cfg["hood_peak"])) if cfg is Dictionary else 0
	var ex := eye_at.x
	var ey := eye_at.y
	var face := {}
	var bot := -(1 << 30)
	var back := 1 << 30
	var front := -(1 << 30)
	for p: Vector2i in head:
		if p.x >= ex - 1 and p.y >= ey - 1:
			face[p] = true
		bot = maxi(bot, p.y)
		back = mini(back, p.x)
		front = maxi(front, p.x)
	var out_d := 2 if style == "cowl" else 1
	var cover := {}
	for p: Vector2i in head:
		for dx in range(-out_d, 2):
			for dy in range(-out_d, 2):
				var q := p + Vector2i(dx, dy)
				if not face.has(q) and q.y <= bot - 1:
					cover[q] = true
	for q: Vector2i in cover.keys():
		if q.x >= ex - 1 and q.y >= ey - 1 and head.has(q):
			cover.erase(q)
	if style == "coif":
		for x in range(back - 1, front + 1):
			cover[Vector2i(x, bot + 1)] = true
		for x in range(back - 1, front):
			cover[Vector2i(x, bot + 2)] = true
	else:
		for y in range(bot - 2, bot + (3 if style == "cowl" else 2)):
			for x in range(back - out_d, joint.x):
				cover[Vector2i(x, y)] = true
		if style == "cowl":
			for y: int in [bot + 1, bot + 2]:
				for x in range(joint.x, front + (1 if y == bot + 1 else 0)):
					cover[Vector2i(x, y)] = true
	var shade := {}
	for p: Vector2i in face:
		if (depth >= 1 and p.y == ey - 1) or (depth >= 2 and p.x == ex - 1 and p.y >= ey and p.y <= ey + 1):
			shade[p] = true
	if depth > 0:
		var mx := -(1 << 30)
		for q: Vector2i in cover:
			if q.y == ey - 2:
				mx = maxi(mx, q.x)
		if mx > -(1 << 30):
			for k in range(1, depth + 1):
				cover[Vector2i(mx + k, ey - 2)] = true
			if depth >= 2:
				var m3 := -(1 << 30)
				for q: Vector2i in cover:
					if q.y == ey - 3:
						m3 = maxi(m3, q.x)
				if m3 > -(1 << 30):
					cover[Vector2i(m3 + 1, ey - 3)] = true
	if peak > 0:
		var ty := 1 << 30
		for q: Vector2i in cover:
			ty = mini(ty, q.y)
		var x0 := 1 << 30
		for q: Vector2i in cover:
			if q.y == ty:
				x0 = mini(x0, q.x)
		for i in range(1, peak + 1):
			for x in range(x0 - i, x0 - i + (2 * (peak - i) + 2 if i < peak else 2)):
				cover[Vector2i(x, ty - i)] = true
	var out := {}
	for p: Vector2i in _sorted(cover.keys()):
		var L := cover.has(p + Vector2i(-1, 0))
		var Rt := cover.has(p + Vector2i(1, 0))
		var U := cover.has(p + Vector2i(0, -1))
		var t := 2
		if style == "coif":
			var m := posmod(p.x + 2 * p.y, 4)
			t = 3 if m == 0 else (1 if m == 2 else 2)
		if not U or not L:
			t = 3 if style != "coif" or posmod(p.x + p.y, 2) == 0 else 2
		if not Rt:
			t = 1
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if face.has(p + Vector2i(dx, dy)):
					t = 0
		if depth > 0 and p.y == ey - 2 and not cover.has(p + Vector2i(0, 1)) and p.x >= ex - 1:
			t = 1
		out[p] = _col(ts[t])
	for p: Vector2i in _sorted(shade.keys()):
		out[p] = _col(ts[0])
	return out


# Two horns on the top of base (Util/folk_garb.py horns_px): the far one first, a tone darker, the near one over it.
static func horns_px(base: Dictionary, at: Vector2i, length: int, curl: String, ts: Array) -> Dictionary:
	var out := {}
	var L := maxi(1, length)
	for rd: Array in [[at.x - 3, 1], [at.x + 1, 0]]:
		var rx: int = rd[0]
		var dk: int = rd[1]
		var ry := 1 << 30
		while true:
			for q: Vector2i in base:
				if q.x == rx:
					ry = mini(ry, q.y)
			if ry != 1 << 30 or rx >= at.x:
				break
			rx += 1
		if ry == 1 << 30:
			continue
		var pts := {}
		var px0 := rx
		for i in range(1, L + 1):
			var dx := -((i * i) / (L + 1)) if curl == "back" else (i * i) / (2 * L + 2)
			var x := rx + dx
			var y := ry - i
			for xx in range(mini(px0, x), maxi(px0, x) + 1):
				pts[Vector2i(xx, y)] = true
			if i <= (L + 1) / 2:
				pts[Vector2i(x + 1, y)] = true
			px0 = x
		var tip := Vector2i(px0, ry - L)
		for p: Vector2i in _sorted(pts.keys()):
			var l_ := pts.has(p + Vector2i(-1, 0))
			var r_ := pts.has(p + Vector2i(1, 0))
			var u_ := pts.has(p + Vector2i(0, -1))
			var t := 2
			if not l_ or not u_:
				t = 3
			if not r_:
				t = 1
			if p == tip:
				t = 3
			if p.y == ry - 1:
				t = 1 if r_ or not l_ else 2
			out[p] = _col(ts[maxi(1, t - dk) if t > 1 else t])
	return out


static func _fit(head_path: String) -> Array:
	var hp := UvFigure.part(head_path)
	var hs := hp.info()
	return [PartOps.pixels(hp.image()), PartData.v2(hs.get("joint", [4, 8])), PartData.v2(hs.get("eye_at", [3, 4]))]


static func hood(cfg0: Dictionary, head_path: String) -> Array:
	var cfg := norm(cfg0, ROBE)
	var c2 := cfg.duplicate()
	c2["hood"] = "up"
	var pal := robe_pal(c2)
	var f := _fit(head_path)
	var joint: Vector2i = f[1]
	var eye: Vector2i = f[2]
	var px := hood_px(f[0], joint, eye, pal["hood"], cfg)
	var comps := {}
	var mats: Array = ["hood"]
	if int(cfg["horns"]) > 0:
		px.merge(horns_px(px, Vector2i(eye.x, 0), int(cfg["horns"]), cfg["horn_curl"], pal["horn"]), true)
		comps["horn"] = {"material": "horn", "tags": inherit(inherit(cfg["tags"], cfg["hood_tags"]), cfg["horn_tags"]), "own": cfg["horn_tags"]}
		mats.append("horn")
	var cr := crop(px)
	var o: Vector2i = cr[1]
	var side := {"title": "raised hood %s ??" % (cfg["id"] if cfg["id"] != "" else sig(cfg)), "ai": true, "slot": "helmet",
		"kind": "part", "covers": "hair", "joint": [joint.x - o.x, joint.y - o.y], "materials": _mat_hex(pal, mats),
		"material_tags": inherit(cfg["tags"], cfg["hood_tags"]), "garb": cfg, "garb_sig": sig(cfg), "garb_head": head_path}
	if not comps.is_empty():
		side["components"] = comps
	return [cr[0], side]


# ---- circlet (Util/folk_garb.py circlet_px) ----
static func circlet_pal(cfg: Dictionary) -> Dictionary:
	var mats: Array = [["circlet", cfg["color"], "metal"]]
	if cfg["gem"] != "":
		mats.append(["circlet_gem", cfg["gem"], "trim"])
	if int(cfg["horns"]) > 0:
		mats.append(["horn", cfg["horn_color"], "leather"])
	return palette(mats, 1)


static func circlet_px(head: Dictionary, eye_at: Vector2i, cfg: Dictionary, pal: Dictionary) -> Array:
	var cy := eye_at.y - 2
	var xs: Array = []
	for p: Vector2i in head:
		if p.y == cy:
			xs.append(p.x)
	xs.sort()
	var out := {}
	var comp := {"circlet": {}, "gem": {}, "horn": {}}
	if int(cfg["horns"]) > 0:
		var base := head.duplicate()
		if not xs.is_empty():
			for x in range(int(xs[0]) - 1, int(xs[-1]) + 2):
				base[Vector2i(x, cy)] = true
		var hn := horns_px(base, Vector2i(eye_at.x, 0), int(cfg["horns"]), cfg["horn_curl"], pal["horn"])
		out.merge(hn, true)
		for p: Vector2i in hn:
			comp["horn"][p] = true
	if xs.is_empty():
		return [out, comp]
	var x0: int = int(xs[0]) - 1
	var x1: int = int(xs[-1]) + 1
	var ts: Array = pal["circlet"]
	for x in range(x0, x1 + 1):
		var t := 3 if x == x0 else (1 if x == x1 else 2)
		if x == x1 - 2:
			t = 3
		out[Vector2i(x, cy)] = _col(ts[t])
		comp["circlet"][Vector2i(x, cy)] = true
		comp["horn"].erase(Vector2i(x, cy))
	var pk := int(cfg.get("peak", 0))  # a tiara's peak (docs/folk/runtime.md): a raised point over the brow's middle, its gem set in it
	var cx := floori((x0 + x1) / 2.0)
	if pk > 0:
		var pts: Array = [[Vector2i(cx - 1, cy - 1), 2], [Vector2i(cx, cy - 1), 3], [Vector2i(cx + 1, cy - 1), 1]]
		if pk >= 2:
			pts.append([Vector2i(cx, cy - 2), 3])
		if pk >= 3:
			pts.append_array([[Vector2i(cx, cy - 3), 3], [Vector2i(cx - 3, cy - 1), 2], [Vector2i(cx + 3, cy - 1), 1]])
		for pt: Array in pts:
			out[pt[0]] = _col(ts[pt[1]])
			comp["circlet"][pt[0]] = true
			comp["horn"].erase(pt[0])
	if cfg["gem"] != "":
		var g: Array = pal["circlet_gem"]
		var gems: Array = [[Vector2i(cx, cy - 1), 2], [Vector2i(cx, cy), 3]] if pk > 0 else [[Vector2i(x1 - 1, cy), 2], [Vector2i(x1 - 1, cy - 1), 3]]
		for pt: Array in gems:
			out[pt[0]] = _col(g[pt[1]])
			comp["gem"][pt[0]] = true
			comp["circlet"].erase(pt[0])
			comp["horn"].erase(pt[0])
	return [out, comp]


static func circlet(cfg0: Dictionary, head_path: String) -> Array:
	var cfg := norm(cfg0, CIRCLET)
	var pal := circlet_pal(cfg)
	var f := _fit(head_path)
	var joint: Vector2i = f[1]
	var r := circlet_px(f[0], f[2], cfg, pal)
	var cr := crop(r[0])
	var o: Vector2i = cr[1]
	var comps := {}
	for pair: Array in [["gem", "circlet_gem"], ["horn", "horn"]]:
		if pal.has(pair[1]):
			comps[pair[0]] = {"material": pair[1], "tags": inherit(cfg["tags"], cfg[pair[0] + "_tags"]), "own": cfg[pair[0] + "_tags"]}
	var side := {"title": "circlet %s ??" % (cfg["id"] if cfg["id"] != "" else sig(cfg)), "ai": true, "slot": "helmet",
		"kind": "part", "covers": "none", "joint": [joint.x - o.x, joint.y - o.y], "materials": _mat_hex(pal, pal.keys()),
		"material_tags": (cfg["tags"] as Array).duplicate(), "components": comps, "garb": cfg, "garb_sig": sig(cfg), "garb_head": head_path}
	return [cr[0], side]


# ---- expand ----
static func part(path: String) -> SpritePart:
	return _mem.get(path, SpritePart.new())


static func _hold(path: String, img: Image, side: Dictionary) -> void:
	var p := SpritePart.new()
	p.texture = ImageTexture.create_from_image(img)
	p.sidecar = side
	_mem[path] = p


static func _target(kind: String, cfg: Dictionary, folder: String, extra := "") -> Array:
	if cfg["id"] != "":
		var p := "%s/gen-%s-%s-ai.png" % [folder, kind, cfg["id"]]
		var s := UvFigure.json(UvFigure.res(p.get_basename() + ".json"))
		var base: Dictionary = HAT if kind == "hat" else (CIRCLET if kind == "hat-circlet" else ROBE)
		if not s.is_empty() and canon(norm(s.get("garb", {}), base)) == canon(cfg) and String(s.get("garb_head", "")) == extra:
			return [p, true]
	var p2 := "garb://gen-%s-%s%s-ai.png" % [kind, sig(cfg), ("-" + sig({"h": extra})) if extra != "" else ""]
	return [p2, _mem.has(p2)]


static func expand(fig: Dictionary) -> Dictionary:
	var g: Variant = fig.get("garb")
	if not g is Dictionary or (g as Dictionary).is_empty():
		return fig
	var made: Dictionary = fig.get("_garb_made", {})
	var texs: Array = []
	for t: String in fig.get("textures", []):
		if t != made.get("robe", ""):
			texs.append(t)
	var mt := {}
	var fmt: Dictionary = fig.get("material_tags", {}) if fig.get("material_tags") is Dictionary else {}
	for k: String in fmt:
		mt[k] = (fmt[k] as Array).duplicate()
	var old: Dictionary = made.get("tags", {})
	for k: String in old:
		var keep: Array = []
		for t: Variant in mt.get(k, []):
			if not t in old[k]:
				keep.append(t)
		if keep.is_empty():
			mt.erase(k)
		else:
			mt[k] = keep
	var added := {}
	var add_tags := func(mat: String, own: Array) -> void:
		if not own.is_empty():
			var l: Array = mt.get(mat, []).duplicate()
			for t: String in own:
				if not t in l:
					l.append(t)
			mt[mat] = l
			added[mat] = own.duplicate()
	var nw := {"tags": added}
	if (g as Dictionary).get("robe") != null:
		var rc := norm(g["robe"], ROBE)
		var tg := _target("robe", rc, ROBES)
		if not tg[1]:
			var r := robe(rc)
			var sp: String = String(tg[0]).trim_suffix("-ai.png") + "-skirt-ai.png"
			r[1]["skirt_tex"] = sp
			_hold(sp, r[2], {"title": "robe skirt ??", "ai": true, "kind": "part", "materials": r[1]["materials"]})
			_hold(tg[0], r[0], r[1])
		texs.erase(tg[0])
		texs.append(tg[0])
		nw["robe"] = tg[0]
		for pair: Array in [["trim", "robe_trim"], ["pattern", "robe_pattern"], ["belt", "robe_belt"], ["stole", "stole"], ["symbol", "symbol"],
				["mantle", "mantle"]]:
			add_tags.call(pair[1], rc[pair[0] + "_tags"])
		if rc["hood"] == "up" and not g.get("hat") and fig.get("head"):
			var th := _target("hat-hood", rc, HATS, fig["head"])
			if not th[1]:
				var h := hood(rc, fig["head"])
				_hold(th[0], h[0], h[1])
			fig["helmet"] = th[0]
			nw["helmet"] = th[0]
			if int(rc["horns"]) > 0:
				add_tags.call("horn", rc["horn_tags"])
	if g.get("circlet") and not g.get("hat") and not nw.has("helmet") and fig.get("head"):
		var cc := norm(g["circlet"], CIRCLET)
		var tc := _target("hat-circlet", cc, HATS, fig["head"])
		if not tc[1]:
			var ci := circlet(cc, fig["head"])
			_hold(tc[0], ci[0], ci[1])
		fig["helmet"] = tc[0]
		nw["helmet"] = tc[0]
		add_tags.call("circlet_gem", cc["gem_tags"])
		if int(cc["horns"]) > 0:
			add_tags.call("horn", cc["horn_tags"])
	if g.get("hat"):
		var hc := norm(g["hat"], HAT)
		var tg := _target("hat", hc, HATS)
		if not tg[1]:
			var h := hat(hc)
			_hold(tg[0], h[0], h[1])
		fig["helmet"] = tg[0]
		nw["helmet"] = tg[0]
		add_tags.call("hat_trim", hc["trim_tags"])
		add_tags.call("hat_pattern", hc["pattern_tags"])
	fig["textures"] = texs
	if not mt.is_empty():
		fig["material_tags"] = mt
	else:
		fig.erase("material_tags")
	fig["_garb_made"] = nw
	return fig


# ---- the skirt and the sway (HOOKS.md) ----
const STIFF_TAGS := ["metallic", "rigid"]  # a skirt with a material tagged so (component_tags: plates) keeps its hem still


static func skirt_of(ctx: Dictionary, side: Dictionary) -> void:
	var ct: Variant = side.get("component_tags", {})
	ctx["skirt_stiff"] = false
	if ct is Dictionary:
		for m: Variant in ct:
			for t: Variant in (ct[m] if ct[m] is Array else [ct[m]]):
				if String(t) in STIFF_TAGS:
					ctx["skirt_stiff"] = true
	if side.get("skirt_tex"):
		var sp := UvFigure.part(side["skirt_tex"])
		var size := sp.texture.get_size()
		ctx["skirt_img"] = PartOps.image(UvFigure.dressed(side["skirt_tex"], ctx["chosen"]), Vector2i(size))
		ctx["skirt_size"] = Vector2i(size)
	if side.get("skirt_len"):
		ctx["skirt_len"] = side["skirt_len"]
	ctx["skirt_w"] = int(side.get("skirt_w", 0))
	if side.get("skirt_cut") is Array:  # a skirt's own cut (FolkArmor: a fauld stops above the knee, a tabard tail's sides)
		ctx["skirt_cut"] = (side["skirt_cut"] as Array).map(func(c: Variant) -> int: return int(c))
	var g: Variant = side.get("garb")
	if g is Dictionary and String((g as Dictionary).get("hem", "")) == "tattered" and side.get("skirt_tex"):  # a torn hem: each column's
		ctx["skirt_cut"] = tatters(int((g as Dictionary).get("seed", 1)))  # torn rows (HOOKS.md: the skirt leaves them out)


static func sway_of(_fig: Dictionary, pose: Dictionary, sub: Dictionary) -> int:
	var sp: Variant = ((UvFolk.R().get("materials", {}) as Dictionary).get("speed", {}) as Dictionary).get(str(sub.get("a", "")), 0)
	var v := float(pose.get("vel", sp))
	if v >= 1.0:
		return 1
	if v <= -1.0:
		return -1
	return 0


# The live tree's hat tip (FolkFacing.build): sway_of, but a strong sideways hair throw (HAT_TIP_AT or more, as a robe's hem follows it:
# FolkTreePose.hem_of) swings the tip the same way: behind on a run, forward on a stop or a blow, round with a whirl. The baked frames
# keep sway_of (Util/folk.py).
const HAT_TIP_AT := 2
static func tip_sway(fig: Dictionary, pose: Dictionary, sub: Dictionary) -> int:
	var j: Variant = pose.get("hair")
	if j is Array and (j as Array).size() >= 2 and int(j[1]) >= HAT_TIP_AT:
		match String(j[0]):
			"left": return 1
			"right": return -1
	return sway_of(fig, pose, sub)


static func sway_prepare(fig: Dictionary, ctx: Dictionary) -> void:
	if not fig.get("helmet"):
		return
	var p := UvFigure.part(fig["helmet"])
	var side := p.info()
	if side.get("slot", "") != "helmet" or not side.has("garb") or side.has("joint"):
		return
	var cfg := norm(side["garb"], HAT)
	if cfg["kind"] != "wizard":
		return
	var back := 1 if cfg["flop_dir"] == "back" else -1
	var mine := {}
	for m: String in ctx["chosen"]:
		if p.materials().has(m):
			mine[m] = ctx["chosen"][m]
	var pal := {}
	for m: String in side["materials"]:
		var l: Array = []
		for h: String in side["materials"][m]:
			var c := Color(h)
			l.append([c.r8, c.g8, c.b8])
		pal[m] = l
	var base: Dictionary = hat_px(cfg, pal)[0]
	var bo: Vector2i = crop(base)[1]
	var out := {}
	for s: int in [-1, 1]:
		var f: int = int(cfg["flop"]) + s * back
		if f < 0:
			continue
		var cr := crop(hat_px(cfg, pal, f)[0])
		var px := PartOps.recolor(PartOps.pixels(cr[0]), p.materials(), mine, int(side.get("tolerance", PartData.table("spec").get("tolerance", 1))))
		out[s] = [px, (cr[1] as Vector2i) - bo]
	ctx["helm_sway"] = out


# The sample configs by name (Assets/rigs/folk.d/30-garb.json garb "hats" / "robes"), and the choices a builder offers ("patterns",
# "sleeves", "lengths", "hoods", "flop_dirs"): for the Tavern and Bioforge.
static func samples(kind: String) -> Variant:
	return (UvFolk.R().get("garb", {}) as Dictionary).get(kind, {})
