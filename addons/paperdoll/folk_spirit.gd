@tool
class_name FolkSpirit
extends RefCounted

# Spirits and the siphon's look (docs/folk/spirits.md; Jackson, 2026-12-27: "i dont dislike the starmen you composed, keep the template and
# rename them as 'Spirit of' 'Lightning' / love to see a sample of other spirit types / use starman sprite as base before ripping it apart
# and creating a composed version"; "starmen should have a subtle yellow fiery glow / magical glow. intensity should be based on their
# power / there is a subtle tether from them to nearby siphoned units: small glowing yellow glitter / twinkling particles float away from
# siphoned unit towards siphoning starmen. / siphoned units become pale the more health and energy they lose, they move slower too").
#
# Data: Assets/rigs/folk.d/78-demo.json "spirits" (written by Util/folk_demo.py build): the base, the types, the Starman's glow, tether
# and pallor numbers. Everything here is whole pixels and integer steps; time comes in ticks (a tick: 1 / fps of its effect).
#
# - figure(kind): a "Spirit of <X>" figure: the base (the composed starman: small, floating, a shining wild crown with a halo, glowing
#   eyes, a short robe whose pattern gives off light) merged with its type's fragment (dicts merge, anything else replaces), as
#   folk_demo.py writes the presets u-spirit-<kind>-ai.json.
# - line_px / line_image(cut): the Starman sprite's version (Units/Starman.png: a hollow ring head, limbs one bright pixel thick) drawn on
#   the folk skeleton of any pose: the ring over the neck, the spine, arms from the chest, legs from the pelvis, in one colour.
# - level(power, most): the glow's level 0..4 by power; halo(on, level, tick, seed, inner, outer): its pixels round a drawing (a 1 px ring
#   flickering pixel by pixel, a faint second ring from level 3, sparks rising off the top).
# - motes(src, dst, tick, seed): a siphon tether's glitter, drifting from the siphoned unit (src) to the siphoning one (dst), twinkling.
# - pallor(hp, max_hp, energy, max_energy): 0..4 steps by what it has lost; pale(c, steps) the colour (the shader's pallor uniform is the
#   same maths); speed(steps) the playback factor.
# - links(battle): who siphons whom now (the game's Starsap: Battle._sap's reach and sides).


static func D() -> Dictionary:
	return UvFolk.R().get("spirits", {})


static func starman() -> Dictionary:
	return D().get("starman", {})


static func kinds() -> Array:
	return D().get("order", [])


# ---- the template ----
static func figure(kind: String) -> Dictionary:
	var T: Dictionary = D().get("types", {})
	if not T.has(kind):
		return {}
	return _merge(D().get("base", {}), T[kind])


static func _merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate(true)
	for k: Variant in b:
		if out.get(k) is Dictionary and b[k] is Dictionary:
			out[k] = _merge(out[k], b[k])
		else:
			out[k] = b[k].duplicate(true) if (b[k] is Dictionary or b[k] is Array) else b[k]
	return out


# The colours of a figure's spirit line ({color, glow}), the Starman's own by default.
static func line_colors(fig: Dictionary) -> Dictionary:
	var sp: Dictionary = fig.get("spirit", {}) if fig.get("spirit") is Dictionary else {}
	var L: Dictionary = sp.get("line", {})
	return {"color": String(L.get("color", starman().get("color", "#e1f0ff"))),
		"glow": String(L.get("glow", (starman().get("glow", {}) as Dictionary).get("inner", "#ffd84a")))}


# ---- the Starman sprite on the folk skeleton ----
const RING := [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(-2, 1), Vector2i(2, 1), Vector2i(-2, 2), Vector2i(2, 2),
	Vector2i(-2, 3), Vector2i(2, 3), Vector2i(-1, 4), Vector2i(0, 4), Vector2i(1, 4)]  # the hollow ring, 5 x 5 with its corners off


# The line figure's pixels ({Vector2i: true}, cell px) from a cut's joints: the ring centred over the head's column, its bottom row three
# above the head joint (the folk head's own place), joined to the neck; the spine neck to pelvis; each arm from the spine two rows under
# the shoulders to its elbow and wrist (straight to the wrist when the elbow is within a pixel of that line); each leg pelvis, knee, ankle. Whole-pixel lines (Bresenham), one pixel thick.
static func line_px(joints: Dictionary) -> Dictionary:
	var out := {}
	if not (joints.has("neck") and joints.has("pelvis")):
		return out
	var neck: Vector2i = joints["neck"]
	var pelvis: Vector2i = joints["pelvis"]
	var head: Vector2i = joints.get("head", neck + Vector2i(0, 2))
	var top := Vector2i(head.x, head.y - 7)
	for d: Vector2i in RING:
		out[top + d] = true
	_line(out, Vector2i(head.x, top.y + 5), neck)
	_line(out, neck, pelvis)
	for s: String in ["l", "r"]:
		if joints.has("elbow_" + s) and joints.has("wrist_" + s):
			var sy: int = (joints.get("shoulder_" + s, neck) as Vector2i).y + 2
			var span := maxi(pelvis.y - neck.y, 1)
			var t := clampi(sy - neck.y, 0, span)
			var chest := Vector2i(neck.x + (pelvis.x - neck.x) * t / span, neck.y + t)
			var el: Vector2i = joints["elbow_" + s]
			var wr: Vector2i = joints["wrist_" + s]
			var dv := wr - chest
			var off := el - chest
			if absi(dv.x * off.y - dv.y * off.x) * absi(dv.x * off.y - dv.y * off.x) <= dv.length_squared():  # the elbow within a pixel of
				_line(out, chest, wr)  # the line: the arm drawn straight, as the Starman's are
			else:
				_line(out, chest, el)
				_line(out, el, wr)
		if joints.has("knee_" + s) and joints.has("ankle_" + s):
			_line(out, pelvis, joints["knee_" + s])
			_line(out, joints["knee_" + s], joints["ankle_" + s])
	return out


static func _line(out: Dictionary, a: Vector2i, b: Vector2i) -> void:
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var e := dx + dy
	var p := a
	while true:
		out[p] = true
		if p == b:
			break
		var e2 := 2 * e
		if e2 >= dy:
			e += dy
			p.x += sx
		if e2 <= dx:
			e += dx
			p.y += sy


# The line figure drawn: a w x h image (the cell) in one colour.
static func line_image(cut: Dictionary, col: Color, w := 32, h := 32) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var P := line_px(cut.get("joints", {}))
	var ks: Array = P.keys()
	ks.sort()
	for k: Vector2i in ks:
		if k.x >= 0 and k.y >= 0 and k.x < w and k.y < h:
			img.set_pixelv(k, col)
	return img


# ---- the glow by power ----
static func level(power: int, most: int) -> int:
	if power <= 0 or most <= 0:
		return 0
	return clampi((power * 4 + most - 1) / most, 1, 4)


# A body light by level ({} at 0): the glow's inner colour, its radius and power stepped by level.
static func light(lv: int, col := "") -> Dictionary:
	var G: Dictionary = starman().get("glow", {})
	if lv <= 0:
		return {}
	return {"color": col if col != "" else String(G.get("inner", "#ffd84a")), "radius": int((G.get("light_radius", [0, 26, 32, 38, 44]) as Array)[lv]),
		"power": int((G.get("light_power", [0, 35, 50, 65, 80]) as Array)[lv]), "flicker": 2}


# A whole-number hash (the same on every run): flicker and sparks pick pixels by it.
static func hash3(a: int, b: int, c: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16)) & 0x7fffffff


# The halo round a drawing (on: {Vector2i: true}, its opaque pixels) at a level and tick: {Vector2i: Color}. A 1 px ring where nothing is
# drawn (side neighbours at the level's alpha, corners two thirds and only from level 3), its alpha breathing by the flicker row, a few of its pixels dropping
# out each tick (drop percent: fewer the stronger it burns); from level 3 a faint outer ring, each pixel on two ticks of three; and level
# sparks a loop rising from the top of the drawing, a pixel a tick for 6 ticks, fading inner to outer.
static func halo(on: Dictionary, lv: int, tick: int, seed := 0, inner := "", outer := "") -> Dictionary:
	var out := {}
	if lv <= 0 or on.is_empty():
		return out
	var G: Dictionary = starman().get("glow", {})
	var ci := Color(inner if inner != "" else String(G.get("inner", "#ffd84a")))
	var co := Color(outer if outer != "" else String(G.get("outer", "#ff9a30")))
	var fl: Array = G.get("flicker", [100])
	var a1 := int((G.get("ring", [0, 48, 72, 96, 120]) as Array)[lv]) * int(fl[posmod(tick, fl.size())]) / 100
	var a2 := int((G.get("outer_ring", [0, 0, 0, 32, 48]) as Array)[lv])
	var drop := int((G.get("drop", [0, 22, 16, 12, 8]) as Array)[lv])
	var ks: Array = on.keys()
	ks.sort()
	var ring := {}
	for k: Vector2i in ks:
		for d: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			var q: Vector2i = k + d
			if on.has(q):
				continue
			var side := d.x == 0 or d.y == 0
			if not side and lv < 3:
				continue  # (a weak glow hugs the drawing: its corners from level 3)
			ring[q] = maxi(int(ring.get(q, 0)), 3 if side else 2)
	var rk: Array = ring.keys()
	rk.sort()
	for q: Vector2i in rk:
		if hash3(q.x + 101, q.y + 211, tick + seed * 977) % 100 < drop:
			continue
		out[q] = Color8(ci.r8, ci.g8, ci.b8, clampi(a1 * int(ring[q]) / 3, 0, 255))
	if a2 > 0:
		for q: Vector2i in rk:
			for d: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				var r: Vector2i = q + d
				if on.has(r) or ring.has(r) or out.has(r):
					continue
				if hash3(r.x + 7, r.y + 13, tick + seed * 31) % 3 == 0:
					continue
				out[r] = Color8(co.r8, co.g8, co.b8, a2)
	var n := int((G.get("embers", [0, 1, 2, 3, 4]) as Array)[lv])
	if n > 0:
		var tops := {}  # column -> its top row
		for k: Vector2i in ks:
			if not tops.has(k.x) or k.y < int(tops[k.x]):
				tops[k.x] = k.y
		var cols: Array = tops.keys()
		cols.sort()
		for j in n:
			var cyc := (tick + j * 5) / 6
			var ph := (tick + j * 5) % 6
			var x: int = cols[hash3(j, cyc, seed) % cols.size()]
			var p := Vector2i(x + (1 if hash3(j, cyc, seed + 1) % 2 == 0 else -1) * (ph / 3), int(tops[x]) - 2 - ph)
			if on.has(p):
				continue
			var c := ci.lerp(co, float(ph) / 5.0)
			out[p] = Color8(c.r8, c.g8, c.b8, clampi(220 - ph * 34, 0, 255))
	return out


# The opaque pixels of an image ({Vector2i: true}).
static func opaque(img: Image) -> Dictionary:
	var out := {}
	if img == null:
		return out
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a8 > 0:
				out[Vector2i(x, y)] = true
	return out


# ---- the siphon tether ----
# The glitter of one tether at a tick: [[Vector2i (world px), Color]]: motes motes, each drifting src to dst over its life (life seconds at
# fps), starting spread round src (up to 2 px each way) and gathering into the line, wobbling up to wobble px off it (none at the ends),
# easing in (slow off the siphoned unit, quicker toward the siphoning one); fading in over fade_in percent of its life and out over
# fade_out; now and then (one tick in seven) a twinkle: the twinkle colour, full, with a faint cross round it.
static func motes(src: Vector2, dst: Vector2, tick: int, seed := 0) -> Array:
	var K: Dictionary = starman().get("tether", {})
	var n := int(K.get("motes", 5))
	var life := maxi(roundi(float(K.get("life", 2.4)) * float(K.get("fps", 12))), 4)
	var wob := float(K.get("wobble", 2))
	var col := Color(String(K.get("color", "#ffe680")))
	var tw := Color(String(K.get("twinkle", "#fff8d8")))
	var fin := float(K.get("fade_in", 15)) / 100.0
	var fout := float(K.get("fade_out", 30)) / 100.0
	var axis := dst - src
	var nrm := axis.orthogonal().normalized() if axis.length() > 0.01 else Vector2.ZERO
	var out: Array = []
	for i in n:
		var off := i * life / n + hash3(seed, i, 7) % 5
		var ph := (tick + off) % life
		var cyc := (tick + off) / life
		var f := float(ph) / float(life - 1)
		var g := 0.6 * f + 0.4 * f * f
		var h := hash3(seed, i, cyc)
		var spread := Vector2(float(h % 5 - 2), float((h / 5) % 5 - 2)) * (1.0 - f)
		var lane := float((h / 25) % 7)
		var w := sin(f * PI * (1.0 + float((h / 175) % 2)) + lane) * wob * sin(f * PI)
		var p := src.lerp(dst, g) + nrm * w + spread
		var at := Vector2i(floori(p.x), floori(p.y))
		var a := minf(minf(f / fin, (1.0 - f) / fout), 1.0)
		if a <= 0.0:
			continue
		var twinkle := f > fin and f < 1.0 - fout and hash3(seed + 3, i, tick) % 7 == 0
		if twinkle:
			out.append([at, Color8(tw.r8, tw.g8, tw.b8, 255)])
			for d: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				out.append([at + d, Color8(col.r8, col.g8, col.b8, 70)])
		else:
			out.append([at, Color8(col.r8, col.g8, col.b8, clampi(int(a * 210.0), 0, 255))])
	return out


# Where mote i of a tether is along its way at a tick (0 at src .. 1 at dst), for tests: the eased share before any wobble.
static func mote_share(i: int, tick: int, seed := 0) -> float:
	var K: Dictionary = starman().get("tether", {})
	var n := int(K.get("motes", 5))
	var life := maxi(roundi(float(K.get("life", 2.4)) * float(K.get("fps", 12))), 4)
	var ph := (tick + i * life / n + hash3(seed, i, 7) % 5) % life
	var f := float(ph) / float(life - 1)
	return 0.6 * f + 0.4 * f * f


# ---- pallor and slowing ----
# Steps 0..steps by the share of HP and Energy lost (half each; one with no Energy pool counts its HP alone), rounded.
static func pallor(hp: int, max_hp: int, energy: int, max_energy: int) -> int:
	var P: Dictionary = starman().get("pallor", {})
	var steps := int(P.get("steps", 4))
	var lost := 0
	if max_energy > 0:
		lost = (max_hp - clampi(hp, 0, max_hp)) * 50 / maxi(max_hp, 1) + (max_energy - clampi(energy, 0, max_energy)) * 50 / max_energy
	else:
		lost = (max_hp - clampi(hp, 0, max_hp)) * 100 / maxi(max_hp, 1)
	return clampi((lost * steps + 50) / 100, 0, steps)


# How far toward pale (0..1) the shader moves a colour at a step.
static func pallor_amount(steps: int) -> float:
	return float(clampi(steps, 0, 8) * int(starman().get("pallor", {}).get("pale", 18))) / 100.0


# A colour at a pallor step, as the shader's pallor uniform draws it: toward its own grey, lifted and cooled.
static func pale(c: Color, steps: int) -> Color:
	var k := pallor_amount(steps)
	if k <= 0.0:
		return c
	var g := c.r * 0.30 + c.g * 0.59 + c.b * 0.11
	var t := Vector3(minf((g * 0.75 + 0.30) * 0.95, 1.0), minf((g * 0.75 + 0.30) * 0.97, 1.0), minf(g * 0.75 + 0.30, 1.0))
	return Color(lerpf(c.r, t.x, k), lerpf(c.g, t.y, k), lerpf(c.b, t.z, k), c.a)


# The playback speed at a step (1 untouched; each step takes slow percent off).
static func speed(steps: int) -> float:
	return maxf(1.0 - float(steps * int(starman().get("pallor", {}).get("slow", 12))) / 100.0, 0.2)


# A unit's pallor step now (Unit: hp, max_hp, energy, max_energy).
static func pallor_of(u: Object) -> int:
	return pallor(int(u.get("hp")), int(u.get("max_hp")), int(u.get("energy")), int(u.get("max_energy")))


# ---- the game's siphon ----
# Who siphons whom now: [[holder, target]] for every live unit with Starsap (stat sap > 0) and each live unit of another side within its
# sap reach, as Battle._sap picks them as its side's turn ends (Battle.sap_reach, Faction.friends).
static func links(battle: Object) -> Array:
	var out: Array = []
	if battle == null or not ("units" in battle):
		return out
	for u: Variant in (battle.get("units") as Dictionary).values():
		if not (u is Object) or not u.is_alive() or float(u.stat(&"sap")) <= 0.0:
			continue
		var near: Array = battle.units_in(u.cell, func(o: Object) -> float: return battle.sap_reach(u, o),
			func(o: Object) -> bool: return not Faction.friends(o.faction, u.faction) and o.is_alive(), true)
		for o: Variant in near:
			if o != u:
				out.append([u, o])
	return out
