class_name FolkGarb
extends RefCounted

# Folk garb (docs/folk/garb.md): wizard hats and robes made from a config, seeded, with patterns and inherited component tags.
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
const PATTERNS := ["none", "stars", "sigils", "stripes", "moons"]
const SIN := [0, 25, 50, 74, 98, 121, 142, 162, 181, 198, 213, 226, 237, 245, 251, 255, 256]
const STAR := [".+.", "+#+", ".+."]
const MOON := [".##", "#..", ".##"]
const SIGILS := [[".#.", "#.#", ".#."], ["#.#", ".#.", "#.#"], ["##.", ".#.", ".##"], [".#.", ".##", "##."], [".#.", "#.#", "#.#"],
	["#.#", "###", ".#."]]
const HAT := {"id": "", "brim": 11, "droop": 1, "crown": 7, "tip": 8, "flop": 2, "flop_dir": "back", "color": "#33509e",
	"trim": "#e8b83a", "trim_rows": 1, "pattern": "stars", "pattern_color": "#f4d24a", "density": 3, "seed": 1,
	"tags": [], "trim_tags": [], "pattern_tags": []}
const ROBE := {"id": "", "color": "#33509e", "trim": "#e8b83a", "trim_rows": 1, "pattern": "stars", "pattern_color": "#f4d24a",
	"density": 3, "seed": 1, "sleeves": "long", "length": "ankle", "width": 1, "hood": "none", "hood_color": "", "belt": "",
	"tags": ["fabric"], "trim_tags": [], "pattern_tags": [], "hood_tags": [], "belt_tags": []}

static var _mem := {}  # garb:// path -> SpritePart (an image and its sidecar)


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


static func _sigil(seed: int, x: int, y: int) -> Array:
	return SIGILS[h3(seed * 17 + 5, x + 64, y + 64) % SIGILS.size()]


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
	var got := {}
	for k: Vector2i in px:
		if not before.has(k) or before[k] != px[k]:
			got[k] = true
	return got


# ---- hat ----
static func cone(cfg: Dictionary, flop: int) -> Dictionary:
	var B := maxi(3, int(cfg["crown"]))
	var T := maxi(2, int(cfg["tip"]))
	var side := -1 if cfg["flop_dir"] == "back" else 1
	var bend := clampi(flop, 0, 7) * 4
	var x := 128 + (128 if B % 2 == 0 else 0)
	var y := -256 + 128
	var steps := 2 * T
	var s0 := steps * 2 / 5
	var out := {}
	for i in steps + 1:
		var r := 176 + (B * 128 - 176) * (steps - i) * (2 * steps + i) / (2 * steps * steps)
		for py in range(_fdiv(y - r, 256) - 1, _fdiv(y + r, 256) + 2):
			for qx in range(_fdiv(x - r, 256) - 1, _fdiv(x + r, 256) + 2):
				var dx := qx * 256 + 128 - x
				var dy := py * 256 + 128 - y
				if dx * dx + dy * dy <= r * r and py <= -1:
					out[Vector2i(qx, py)] = true
		var a := 0 if i < s0 else bend * (i - s0) / maxi(1, steps - s0)
		var sa: int = SIN[a] if a <= 16 else SIN[32 - a]
		var ca: int = SIN[16 - a] if a <= 16 else -SIN[a - 16]
		x += side * (sa / 2)
		y -= ca / 2
	return out


static func hat_px(cfg: Dictionary, pal: Dictionary, flop: Variant = null) -> Array:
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
	return palette(mats)


static func _at(rest: Array, u: int, v: int) -> String:
	if v >= 0 and v < rest.size() and u >= 0 and u < String(rest[v]).length():
		return String(rest[v])[u]
	return "."


static func robe_px(cfg: Dictionary, pal: Dictionary) -> Array:
	var rb: Array = pal["robe"]
	var tr: Array = pal["robe_trim"]
	var pt: Array = pal["robe_pattern"]
	var hd: Array = pal.get("hood", rb)
	var bt: Variant = pal.get("robe_belt")
	var rest: Array = UvFolk.R()["rest"]
	var tex := {}
	var comp := {"robe": {}, "trim": {}, "pattern": {}, "hood": {}, "belt": {}}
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
				if u == front:
					c = tr[2]
					k = "trim"
				if ch == "t" and v == 1 and u >= 6 and u <= 9:
					c = tr[3 if u < 8 else 2]
					k = "trim"
				if ch == "b" and bt != null:
					c = bt[2 if u != front else 3]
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
				tex[Vector2i(u, 1)] = _col(hd[3 if u < 8 else 2])
				comp["hood"][Vector2i(u, 1)] = true
				for k: String in ["robe", "trim", "belt"]:
					comp[k].erase(Vector2i(u, 1))
			if _at(rest, u, 2) == "t" and u <= 6:
				tex[Vector2i(u, 2)] = _col(hd[1])
				comp["hood"][Vector2i(u, 2)] = true
				for k: String in ["robe", "trim", "belt"]:
					comp[k].erase(Vector2i(u, 2))
	var sk := {}
	var scomp := {"robe": {}, "trim": {}, "pattern": {}}
	var mid := SKIRT_W / 2
	for v in SKIRT_H:
		for u in SKIRT_W:
			var c: Array = rb[2]
			var k := "robe"
			if u == mid - 3 or u == mid + 3:
				c = rb[1]
			if u == mid + 1:
				c = tr[2]
				k = "trim"
			if u < mid - 4:
				c = rb[1]
			if v >= SKIRT_H - rows:
				c = tr[2 if v == SKIRT_H - 1 else 3]
				k = "trim"
			sk[Vector2i(u, v)] = _col(c)
			scomp[k][Vector2i(u, v)] = true
	if cfg["pattern"] != "none":
		var hem := SKIRT_H - rows
		var got := {}
		if cfg["pattern"] == "sigils":
			for k2 in range(-2, 3):
				var x := mid - 1 + 5 * k2
				var y := hem - 4
				_stamp(sk, _sigil(int(cfg["seed"]), x, y), x, y, pt, 2)
			for p: Vector2i in sk.keys():
				if p.x < 0 or p.x >= SKIRT_W:
					sk.erase(p)
			for p: Vector2i in sk:
				var c: Color = sk[p]
				if p.y < hem and (c == _col(pt[2]) or c == _col(pt[3])):
					got[p] = true
		else:
			var reg := {}
			for p: Vector2i in scomp["robe"]:
				if p.y >= 1 and p.y < hem - 1:
					reg[p] = true
			var c2 := cfg.duplicate()
			c2["density"] = int(cfg["density"]) * 2
			got = pattern_on(sk, reg, c2, pt, 3)
		for p: Vector2i in got:
			scomp["pattern"][p] = true
			scomp["robe"].erase(p)
			scomp["trim"].erase(p)
		var body := {}
		for p: Vector2i in comp["robe"]:
			if _at(rest, p.x, p.y) in ["t", "u", "U", "a", "A"] and p.y >= 2:
				body[p] = true
		var bgot := {}
		if cfg["pattern"] in ["stars", "moons"]:
			for p: Vector2i in _place(_sorted(body.keys()), body, func(_x: int, _y: int) -> Array: return ["#"], int(cfg["seed"]), 7, 3, maxi(1, int(cfg["density"]))):
				tex[p] = _col(pt[3])
				bgot[p] = true
		elif cfg["pattern"] == "stripes":
			for p: Vector2i in body:
				if posmod(p.x + int(cfg["seed"]), 3) == 0:
					tex[p] = _col(pt[2])
					bgot[p] = true
		for p: Vector2i in bgot:
			comp["pattern"][p] = true
			comp["robe"].erase(p)
		if cfg["pattern"] == "stripes":
			for p: Vector2i in sk.keys():
				if p.y < hem and posmod(p.x + int(cfg["seed"]), 3) == 0:
					sk[p] = _col(pt[2])
					scomp["pattern"][p] = true
					scomp["robe"].erase(p)
	return [tex, comp, sk, scomp]


# A robe from its config: [texture Image, sidecar, skirt Image].
static func robe(cfg0: Dictionary) -> Array:
	var cfg := norm(cfg0, ROBE)
	var pal := robe_pal(cfg)
	var r := robe_px(cfg, pal)
	var comps := {}
	for pair: Array in [["trim", "robe_trim"], ["pattern", "robe_pattern"], ["hood", "hood"], ["belt", "robe_belt"]]:
		if pal.has(pair[1]):
			comps[pair[0]] = {"material": pair[1], "tags": inherit(cfg["tags"], cfg[pair[0] + "_tags"]), "own": cfg[pair[0] + "_tags"]}
	var side := {"title": "robe %s ??" % (cfg["id"] if cfg["id"] != "" else sig(cfg)), "ai": true, "kind": "piece", "rig": "folk",
		"slot": "over", "materials": _mat_hex(pal, pal.keys()), "material_tags": (cfg["tags"] as Array).duplicate(),
		"skirt": "short" if cfg["length"] == "knee" else "long", "skirt_len": cfg["length"], "skirt_w": cfg["width"],
		"components": comps, "garb": cfg, "garb_sig": sig(cfg)}
	return [PartOps.image(r[0], Vector2i(TW, TH)), side, PartOps.image(r[2], Vector2i(SKIRT_W, SKIRT_H))]


# ---- hood (up) ----
static func hood_px(head: Dictionary, joint: Vector2i, eye_at: Vector2i, ts: Array) -> Dictionary:
	var ex := eye_at.x
	var ey := eye_at.y
	var face := {}
	var bot := -(1 << 30)
	var back := 1 << 30
	for p: Vector2i in head:
		if p.x >= ex - 1 and p.y >= ey - 1:
			face[p] = true
		bot = maxi(bot, p.y)
		back = mini(back, p.x)
	var cover := {}
	for p: Vector2i in head:
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var q := p + Vector2i(dx, dy)
				if not face.has(q) and q.y <= bot - 1:
					cover[q] = true
	for q: Vector2i in cover.keys():
		if q.x >= ex - 1 and q.y >= ey - 1 and head.has(q):
			cover.erase(q)
	for y in range(bot - 2, bot + 2):
		for x in range(back - 1, joint.x):
			cover[Vector2i(x, y)] = true
	var out := {}
	for p: Vector2i in _sorted(cover.keys()):
		var L := cover.has(p + Vector2i(-1, 0))
		var Rt := cover.has(p + Vector2i(1, 0))
		var U := cover.has(p + Vector2i(0, -1))
		var t := 2
		if not U or not L:
			t = 3
		if not Rt:
			t = 1
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if face.has(p + Vector2i(dx, dy)):
					t = 0
		out[p] = _col(ts[t])
	return out


static func hood(cfg0: Dictionary, head_path: String) -> Array:
	var cfg := norm(cfg0, ROBE)
	var c2 := cfg.duplicate()
	c2["hood"] = "up"
	var pal := robe_pal(c2)
	var hp := UvFigure.part(head_path)
	var hs := hp.info()
	var joint := PartData.v2(hs.get("joint", [4, 8]))
	var eye := PartData.v2(hs.get("eye_at", [3, 4]))
	var px := hood_px(PartOps.pixels(hp.image()), joint, eye, pal["hood"])
	var cr := crop(px)
	var o: Vector2i = cr[1]
	var side := {"title": "raised hood %s ??" % (cfg["id"] if cfg["id"] != "" else sig(cfg)), "ai": true, "slot": "helmet",
		"kind": "part", "covers": "hair", "joint": [joint.x - o.x, joint.y - o.y], "materials": _mat_hex(pal, ["hood"]),
		"material_tags": inherit(cfg["tags"], cfg["hood_tags"]), "garb": cfg, "garb_sig": sig(cfg), "garb_head": head_path}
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
		if not s.is_empty() and canon(norm(s.get("garb", {}), HAT if kind == "hat" else ROBE)) == canon(cfg) and String(s.get("garb_head", "")) == extra:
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
		for pair: Array in [["trim", "robe_trim"], ["pattern", "robe_pattern"], ["belt", "robe_belt"]]:
			add_tags.call(pair[1], rc[pair[0] + "_tags"])
		if rc["hood"] == "up" and not g.get("hat") and fig.get("head"):
			var th := _target("hat-hood", rc, HATS, fig["head"])
			if not th[1]:
				var h := hood(rc, fig["head"])
				_hold(th[0], h[0], h[1])
			fig["helmet"] = th[0]
			nw["helmet"] = th[0]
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
static func skirt_of(ctx: Dictionary, side: Dictionary) -> void:
	if side.get("skirt_tex"):
		var sp := UvFigure.part(side["skirt_tex"])
		var size := sp.texture.get_size()
		ctx["skirt_img"] = PartOps.image(UvFigure.dressed(side["skirt_tex"], ctx["chosen"]), Vector2i(size))
		ctx["skirt_size"] = Vector2i(size)
	if side.get("skirt_len"):
		ctx["skirt_len"] = side["skirt_len"]
	ctx["skirt_w"] = int(side.get("skirt_w", 0))


static func sway_of(_fig: Dictionary, pose: Dictionary, sub: Dictionary) -> int:
	var sp: Variant = ((UvFolk.R().get("materials", {}) as Dictionary).get("speed", {}) as Dictionary).get(str(sub.get("a", "")), 0)
	var v := float(pose.get("vel", sp))
	if v >= 1.0:
		return 1
	if v <= -1.0:
		return -1
	return 0


static func sway_prepare(fig: Dictionary, ctx: Dictionary) -> void:
	if not fig.get("helmet"):
		return
	var p := UvFigure.part(fig["helmet"])
	var side := p.info()
	if side.get("slot", "") != "helmet" or not side.has("garb") or side.has("joint"):
		return
	var cfg := norm(side["garb"], HAT)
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
