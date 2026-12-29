class_name UvFigure
extends RefCounted

# A figure dressed on a UV-mapped base (docs/sprite-components.md section 10): the base's frames are texture coordinates (PartOps.uv_lookup),
# the outfit textures give the colours, the chosen ramps recolor every layer (skin colour is a ramp), and the head, eyes, hair or helmet and
# weapon ride the base's per-frame anchors. `fig` is a figure spec (Assets/uv/figures/*.json): base, textures, ramps, head, eyes, hair,
# helmet, weapon (paths under res://), tags (sprite tags: a monster gets the monster eyes unless it names its own), look (one of LOOK, or a
# list per frame). A ramp named "#rrggbb" is a dye (PartOps.dye_ramp). Util/uv.py compose is the reference; Tests/uv_walk_test.gd holds
# the two pixel-equal.

const UV := "res://Assets/uv/"
const GLOVES := 5  # the hand region: closes over a grip the frame holds "over"
# A head looks 1 px any of 8 ways (section 11: movement, jumps, the targeting cursor): the head, eyes, hair and helmet shift so on the neck.
const LOOK := {"n": Vector2i(0, -1), "ne": Vector2i(1, -1), "e": Vector2i(1, 0), "se": Vector2i(1, 1), "s": Vector2i(0, 1),
	"sw": Vector2i(-1, 1), "w": Vector2i(-1, 0), "nw": Vector2i(-1, -1)}


# The head's offset for a look (n, ne, ... nw; anything else: none). Battle can point a head at the cursor or along a move with it.
static func look(dir: String) -> Vector2i:
	return LOOK.get(dir, Vector2i.ZERO)


# The look on frame f: the caller's, else the figure's (one, or a list per frame), else the frame's own (Util/uv.py look_at).
static func look_at(fig: Dictionary, fr: Dictionary, f: int, want: String) -> Vector2i:
	if want != "":
		return look(want)
	var l: Variant = fig.get("look", "")
	if l is Array and not l.is_empty():
		l = l[f % l.size()]
	if l == null or str(l) == "":
		l = fr.get("look", "")
	return look(str(l))


static func json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return parsed if parsed is Dictionary else {}


static func res(p: String) -> String:
	return p if p.contains("://") or p.begins_with("/") else "res://" + p


static func part(path: String) -> SpritePart:
	if path.begins_with(FolkStaff.PREFIX):  # a staff built from parts, its path its spec (FolkStaff: built on first use, then held)
		return FolkStaff.part(path)
	if path.begins_with("garb://"):  # a hat, robe or hood made from a figure's garb, held in memory (FolkGarb)
		return FolkGarb.part(path)
	var r: Resource = load(res(path)) if ResourceLoader.exists(res(path)) else null
	if r is SpritePart:  # a part saved as its own resource (.tres, as UvDoll.part_path names a dressed doll's parts)
		return r
	var p := SpritePart.new()
	p.texture = r as Texture2D
	return p


# A part's pixels with the figure's ramps swapped in (its own sidecar names its tones).
static func dressed(path: String, chosen: Dictionary) -> Dictionary:
	var p := part(path)
	var mine := {}
	for m: String in chosen:
		if p.materials().has(m):
			mine[m] = chosen[m]
	return PartOps.recolor(PartOps.pixels(p.image()), p.materials(), mine, int(p.info().get("tolerance", PartData.table("spec").get("tolerance", 1))))


static func put(img: Image, px: Dictionary, at: Vector2i) -> void:
	for k: Vector2i in px:
		var p: Vector2i = k + at
		if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
			img.set_pixelv(p, px[k])


# The weapon's pixels relative to its grip, at its class's rest turned by the anchor's grip index (22.5 degree steps), and the hand it uses.
static func weapon(path: String, grip: int, chosen: Dictionary) -> Array:
	var wc := PartData.weapon_class(StringName(part(path).info().get("class", "blade")))
	var rest: String = wc.get("rest", "nne")
	var want: String = PartOps.NAMES[(PartOps.NAMES.find(rest) + grip) % 16]
	var bases: Array = [rest]
	for o: String in wc.get("drawn", []):
		if ResourceLoader.exists(res(path).replace("-%s-" % rest, "-%s-" % o)) or FolkStaff.has_drawing(path.replace("-%s-" % rest, "-%s-" % o)):
			bases.append(o)
	var src: Array = PartOps.orient_source(bases, want)
	var px := dressed(path if src[0] == rest else path.replace("-%s-" % rest, "-%s-" % src[0]), chosen)
	return [PartOps.move(PartOps.turns(px, src[1], PartData.grip()), -PartData.grip()), "hand_" + str(wc.get("hand", "r"))]


# `look` (n, ne, ... nw) turns every frame's head 1 px that way; empty keeps the figure's own.
static func compose(fig: Dictionary, look_to := "") -> Array[Image]:
	if UvRig.is_rig(fig):  # another body plan (a canine): its rig file says how (section 13)
		return UvRig.compose(fig)
	var ctx := prepare(fig)
	var b := derived(fig["base"], StringName(fig.get("body", "medium")), fig.get("tags", []), fig.get("params", {}))
	var out: Array[Image] = []
	for f in (b[1]["frames"] as Array).size():
		out.append(frame(fig, ctx, b, f, {}, look_to))
	return out


# What every frame of a figure shares, dressed once: the chosen ramps, the outfit textures, the head, eyes, hair and helmet pixels, and its
# weapon per grip turn (filled as frames ask). A UvDoll prepares a figure once for all its animations.
static func prepare(fig: Dictionary) -> Dictionary:
	if UvRig.is_rig(fig):
		return UvRig.prepare(fig)
	var chosen := {}
	for m: String in fig.get("ramps", {}):
		chosen[m] = PartData.ramp(m, fig["ramps"][m])
	var texs: Array = []
	for t: String in fig.get("textures", []):
		texs.append(PartOps.image(dressed(t, chosen), (load(res(t)) as Texture2D).get_size()))
	var covers: String = part(fig["helmet"]).info().get("covers", "none") if fig.get("helmet") else "none"
	var head := dressed(fig["head"], chosen) if fig.get("head") and covers != "full" else {}
	var eye: Variant = fig.get("eyes") if fig.get("eyes") else PartData.tag_default(fig.get("tags", []), "eyes")
	return {"chosen": chosen, "texs": texs, "head": head,
		"eyes": dressed(UV + "eyes/eyes-%s-ai.png" % eye, chosen) if not head.is_empty() and eye else {},
		"hair": dressed(fig["hair"], chosen) if fig.get("hair") and covers == "none" else {},
		"helm": dressed(fig["helmet"], chosen) if fig.get("helmet") else {},
		"eye_at": PartData.v2(PartData.table("bodies")["bodies"]["medium"]["eyes"]["at"][0]), "weapon": {}}


# One frame f of a base ([Image, sidecar], derived()), dressed. `sub` moves it (anims.json `uv`, a sub-frame of the base's own): dx, dy the
# whole figure; head [dx, dy] the head layers on the neck (a bob); look one of LOOK; grip more 22.5 degree turns of the held weapon;
# weapon "over" draws the weapon over the body for this frame.
# eyes (open, half, closed) swaps the eye layer for this frame (downed, dying); gleam marks the held weapon's tip (or the hand) with a glint
# (the flourish). `pad` widens the image by that many columns each side (a thrust's blade past the cell), the figure where it was.
static func frame(fig: Dictionary, ctx: Dictionary, b: Array, f: int, sub := {}, look_to := "", pad := 0) -> Image:
	if ctx.has("rig"):
		return UvRig.frame(fig, ctx, b, f, sub, pad)
	var side: Dictionary = b[1]
	var cell := int(side["cell"])
	var o := PartData.v2(side["origin"]) + Vector2i(int(sub.get("dx", 0)) + pad, int(sub.get("dy", 0)))
	var fr: Dictionary = side["frames"][f]
	var img := Image.create_empty(cell + 2 * pad, cell, false, Image.FORMAT_RGBA8)
	var over: bool = sub.get("weapon", fr.get("weapon", "")) == "over"
	var grip := int(sub.get("grip", 0))
	if fig.get("weapon") and not over:  # under the body: the arm and fist cover the blade's root and grip
		_held(img, fig, ctx, fr, o, grip)
	var body := PartOps.uv_lookup(b[0], Rect2i(f * cell, 0, cell, cell), ctx["texs"])
	var at := o - PartData.v2(side["origin"])
	put(img, body["px"], at)
	var eyes: Dictionary = ctx["eyes"]
	if sub.get("eyes", "") and not ctx["head"].is_empty():
		var lids: Dictionary = ctx.get_or_add("lids", {})
		if not lids.has(sub["eyes"]):
			lids[sub["eyes"]] = dressed(UV + "eyes/eyes-%s-ai.png" % sub["eyes"], ctx["chosen"])
		eyes = lids[sub["eyes"]]
	var neck := o + PartData.v2(fr["neck"]) + (look(str(sub["look"])) if sub.has("look") else look_at(fig, fr, f, look_to)) + PartData.v2(sub.get("head", []))
	put(img, ctx["head"], neck + Vector2i(-4, -8))
	put(img, eyes, neck + Vector2i(-4, -8) + ctx["eye_at"])
	put(img, ctx["hair"], neck + Vector2i(-6, -10))
	put(img, ctx["helm"], neck + Vector2i(-6, -10))
	if fig.get("weapon") and over:
		_held(img, fig, ctx, fr, o, grip)
		for k: Vector2i in body["region"]:
			if body["region"][k] == GLOVES:
				put(img, {k: body["px"][k]}, at)
	if sub.get("gleam", false):
		_gleam(img, fig, ctx, fr, o, grip)
	return img


const GLEAM := [Color("#f4f6f7"), Color("#cfe0ff")]  # a glint's heart and its four arms


# A glint on the tip of the held weapon (its pixel farthest from the grip), or on the hand with none: the flourish's gleam frame.
static func _gleam(img: Image, fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, more: int) -> void:
	var tip := o + PartData.v2(fr.get("hand_r", [0, 0]))
	if fig.get("weapon"):
		var hand: Array = fr[ctx["weapon"]["hand"]]
		var px: Dictionary = ctx["weapon"][posmod(int(hand[2]) + more, 16)][0]
		var far := Vector2i.ZERO
		for k: Vector2i in px:
			if k.length_squared() > far.length_squared():
				far = k
		tip = o + Vector2i(int(hand[0]), int(hand[1])) + far
	put(img, {tip: GLEAM[0]}, Vector2i.ZERO)
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		put(img, {tip + d: GLEAM[1]}, Vector2i.ZERO)


static func _held(img: Image, fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, more := 0) -> void:
	var cache: Dictionary = ctx["weapon"]
	if not cache.has("hand"):
		cache["hand"] = weapon(fig["weapon"], 0, ctx["chosen"])[1]  # the hand it takes
	var hand: Array = fr[cache["hand"]]
	var g := posmod(int(hand[2]) + more, 16)
	if not cache.has(g):
		cache[g] = weapon(fig["weapon"], g, ctx["chosen"])
	put(img, cache[g][0], o + Vector2i(int(hand[0]), int(hand[1])))


# ---- body types at run time (section 12: Util/uv.py derive_frame, the same pixels) ----
static var _bases := {}  # "<base>|<the parameters it reads>" -> [Image, sidecar]: each derived once
const GROUP := {"n": "neck", "t": "chest", "b": "waist", "s": "hips", "L": "arm_l", "h": "arm_l", "R": "arm_r", "H": "arm_r",
		"l": "leg_l", "k": "leg_l", "f": "leg_l", "r": "leg_r", "K": "leg_r", "F": "leg_r"}
const MERGE := ["leg_l", "leg_r", "neck", "hips", "waist", "chest", "arm_l", "arm_r"]  # later groups draw over earlier ones


# A base on a figure's body parameters (BodyParams.compose of body, tags, override): [Image, sidecar]. As drawn when nothing the derivation
# reads differs from medium. Cached by the parameters it reads: duplicates and every animation share one derivation.
static func derived(base_path: String, body: StringName, tags: Array = [], override := {}) -> Array:
	var side := json(res(base_path).get_basename() + ".json")
	if String(side.get("rig", "humanoid")) != "humanoid":
		return UvRig.derived(base_path, body, override)
	var R := BodyParams.relevant(BodyParams.compose(body, tags, override), String(side.get("anim", "")))
	var key := base_path + "|" + JSON.stringify(R, "", true)
	if _bases.has(key):
		return _bases[key]
	var img: Image = (load(res(base_path)) as Texture2D).get_image()
	img.convert(Image.FORMAT_RGBA8)
	if R.is_empty():
		_bases[key] = [img, side]
		return _bases[key]
	var cell := int(side["cell"])
	var o := PartData.v2(side["origin"])
	var out := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	var frames: Array = []
	for f in (side["frames"] as Array).size():
		var px := {}
		for y in cell:
			for x in cell:
				var c := img.get_pixel(f * cell + x, y)
				if c.a8 != 0:
					px[Vector2i(x, y) - o] = c
		var r := derive_frame(px, side["frames"][f], R, side.get("rest", []), String(side.get("anim", "")))
		for k: Vector2i in r[0]:
			var p: Vector2i = k + o
			if p.x >= 0 and p.y >= 0 and p.x < cell and p.y < cell:
				out.set_pixel(f * cell + p.x, p.y, r[0][k])
		frames.append(r[1])
	var s := side.duplicate()
	s["frames"] = frames
	s["body"] = String(body)
	_bases[key] = [out, s]
	return _bases[key]


static func _letter(rest: Array, c: Color) -> String:
	var u := c.r8
	var v := c.g8
	return (rest[v] as String)[u] if v < rest.size() and u < (rest[v] as String).length() else "."


static func _widen(D: Dictionary, n: int) -> Array:
	if n == 0 or D.is_empty():
		return [D, 0, 0]
	var lo := 999
	var hi := -999
	for k: Vector2i in D:
		lo = mini(lo, k.x)
		hi = maxi(hi, k.x)
	var c := floori((lo + hi) / 2.0)
	var wl := floori(n / 2.0)
	D = PartOps.seam(D, "x", c, wl, -1)
	return [PartOps.seam(D, "x", c + 1, n - wl, 1), wl, n - wl]


static func _moved(D: Dictionary, d: Vector2i) -> Dictionary:
	if d == Vector2i.ZERO:
		return D
	var out := {}
	for k: Vector2i in D:
		out[k + d] = D[k]
	return out


# Each row's outer pixel (side -1 leftmost, 1 rightmost) repeated outward n times, or cut (a row keeps one); feet: -1 every pixel, 0 not
# the feet's, 1 only the feet's.
static func _thicken(D: Dictionary, n: int, side: int, rest: Array, feet: int) -> Dictionary:
	if n == 0:
		return D
	var pick := {}
	var out := {}
	for k: Vector2i in D:
		var is_foot := _letter(rest, D[k]) in ["f", "F"]
		if feet < 0 or (feet == 1) == is_foot:
			pick[k] = D[k]
		else:
			out[k] = D[k]
	var rows := {}
	for k: Vector2i in pick:
		if not rows.has(k.y):
			rows[k.y] = []
		rows[k.y].append(k.x)
	var ys := rows.keys()
	ys.sort()
	for y: int in ys:
		var xs: Array = rows[y]
		xs.sort()
		if side > 0:
			xs.reverse()
		var row := {}
		for x: int in xs:
			row[Vector2i(x, y)] = pick[Vector2i(x, y)]
		if n > 0:
			for i in range(1, n + 1):
				row[Vector2i(int(xs[0]) + side * i, y)] = pick[Vector2i(int(xs[0]), y)]
		else:
			for j in mini(-n, xs.size() - 1):
				row.erase(Vector2i(int(xs[j]), y))
		out.merge(row, true)
	return out


static func _outer(D: Dictionary, y: int, side: int) -> Variant:
	var best: Variant = null
	for k: Vector2i in D:
		if k.y == y and (best == null or (k.x > int(best) if side > 0 else k.x < int(best))):
			best = k.x
	return best


# A limb sheared: each row moved n * sign at its bottom row, 0 at its top (Util/uv.py shear). [pixels, top, span] (for _sheared_at).
static func _shear(D: Dictionary, n: int, sign: int) -> Array:
	if n == 0 or sign == 0 or D.is_empty():
		return [D, 0, 1]
	var top := 999
	var bot := -999
	for k: Vector2i in D:
		top = mini(top, k.y)
		bot = maxi(bot, k.y)
	var span := maxi(1, bot - top)
	var out := {}
	for k: Vector2i in D:
		out[k + Vector2i(_sheared_at(k.y, n, sign, top, span), 0)] = D[k]
	return [out, top, span]


static func _sheared_at(y: int, n: int, sign: int, top: int, span: int) -> int:
	if n == 0 or sign == 0:
		return 0
	var q := floori((absi(n) * maxi(0, y - top) * 2 + span) / float(2 * span))
	return sign * (q if n > 0 else -q)


# Util/uv.py derive_frame: pixels relative to O and the frame's anchors on composed parameters P (only what BodyParams.relevant keeps).
static func derive_frame(px: Dictionary, fr: Dictionary, P: Dictionary, rest: Array, anim := "") -> Array:
	var g := func(k: String) -> int: return BodyParams.num(P, k)
	var an := {}
	for k: String in fr:
		if k != "name" and k != "seams" and fr[k] is Array:
			an[k] = [int(fr[k][0]), int(fr[k][1])] + (fr[k] as Array).slice(2)
	var leg := int(fr["seams"]["leg"])
	var torso := int(fr["seams"]["torso"])
	var ll: int = g.call("leg_lower_h")
	var lu: int = g.call("leg_upper_h")
	var shift := 0
	for sn: Array in [[leg + 2, ll], [leg, lu], [torso, g.call("chest_h")], [int(fr["neck"][1]), g.call("neck_h")]]:
		var at: int = sn[0] - shift
		var n: int = sn[1]
		if n != 0:
			px = PartOps.seam(px, "y", at, n, -1)
			for a: Array in an.values():
				if int(a[1]) <= at:
					a[1] = int(a[1]) - n
		shift += n
	var G := {}
	for m: String in MERGE:
		G[m] = {}
	for k: Vector2i in px:
		G[GROUP.get(_letter(rest, px[k]), "chest")][k] = px[k]
	var bp := PartData.table("body_params")
	for side: String in ["l", "r"]:
		var A: Dictionary = G["arm_" + side]
		var hand: Variant = an.get("hand_" + side)
		if not A.is_empty():
			var top := 999
			for k: Vector2i in A:
				top = mini(top, k.y)
			for sn: Array in [[top + 4, g.call("arm_lower_h")], [top + 1, g.call("arm_upper_h")]]:
				if sn[1] != 0:
					A = PartOps.seam(A, "y", sn[0], sn[1], 1)
					if hand != null and int(hand[1]) > int(sn[0]):
						hand[1] = int(hand[1]) + int(sn[1])
		G["arm_" + side] = A
	var w: Array = _widen(G["chest"], g.call("chest_w"))
	G["chest"] = w[0]
	G["waist"] = _widen(G["waist"], g.call("waist_w"))[0]
	var h: Array = _widen(G["hips"], g.call("hips_w"))
	G["hips"] = h[0]
	var sw: int = g.call("shoulder_w")
	var drop: int = g.call("shoulder_drop")
	for e: Array in [["l", -(int(w[1]) + floori(sw / 2.0)), -int(h[1])], ["r", int(w[2]) + sw - floori(sw / 2.0), int(h[2])]]:
		G["arm_" + e[0]] = _moved(G["arm_" + e[0]], Vector2i(e[1], drop))
		G["leg_" + e[0]] = _moved(G["leg_" + e[0]], Vector2i(e[2], 0))
		if an.has("hand_" + e[0]):
			an["hand_" + e[0]][0] = int(an["hand_" + e[0]][0]) + int(e[1])
			an["hand_" + e[0]][1] = int(an["hand_" + e[0]][1]) + drop
		if an.has("foot_" + e[0]):
			an["foot_" + e[0]][0] = int(an["foot_" + e[0]][0]) + int(e[2])
	var cut: int = g.call("shoulder_slope")
	if cut > 0 and not (G["chest"] as Dictionary).is_empty():
		var y0 := 999
		for k: Vector2i in G["chest"]:
			y0 = mini(y0, k.y)
		var xs := []
		for k: Vector2i in G["chest"]:
			if k.y == y0:
				xs.append(k.x)
		xs.sort()
		cut = mini(cut, maxi(0, floori((xs.size() - 2) / 2.0)))
		for i in cut:
			(G["chest"] as Dictionary).erase(Vector2i(int(xs[i]), y0))
			(G["chest"] as Dictionary).erase(Vector2i(int(xs[xs.size() - 1 - i]), y0))
	for e: Array in [["l", -1], ["r", 1]]:
		var sd: String = e[0]
		var s: int = e[1]
		var hand: Variant = an.get("hand_" + sd)
		var foot: Variant = an.get("foot_" + sd)
		var A: Dictionary = G["arm_" + sd]
		var before: Variant = _outer(A, int(hand[1]), s) if hand != null else null
		A = _thicken(A, g.call("limb_w"), s, rest, -1)
		if before != null:
			hand[0] = int(hand[0]) + int(_outer(A, int(hand[1]), s)) - int(before)
		var L := _thicken(G["leg_" + sd], g.call("limb_w"), s, rest, 0)
		L = _thicken(L, g.call("feet_w"), s, rest, 1)
		if hand != null:
			var sg := signi(int(fr["hand_" + sd][0]) - int(bp["rest_hands"]["hand_" + sd]))
			var r := _shear(A, g.call(anim + ".arm_turn"), sg)
			A = r[0]
			hand[0] = int(hand[0]) + _sheared_at(int(hand[1]), g.call(anim + ".arm_turn"), sg, r[1], r[2])
		if foot != null:
			var sg := signi(int(fr["foot_" + sd][0]) - int(bp["rest_feet"]["foot_" + sd]))
			var r := _shear(L, g.call(anim + ".stride"), sg)
			L = r[0]
			foot[0] = int(foot[0]) + _sheared_at(int(foot[1]), g.call(anim + ".stride"), sg, r[1], r[2])
		G["arm_" + sd] = A
		G["leg_" + sd] = L
	var out := {}
	for m: String in MERGE:
		out.merge(G[m], true)
	for k: String in an:
		var off := PartData.v2(P.get("anchor." + k, [0, 0]))
		an[k][0] = int(an[k][0]) + off.x
		an[k][1] = int(an[k][1]) + off.y
	var nf := fr.duplicate()
	for k: String in an:
		nf[k] = an[k]
	nf["seams"] = {"leg": leg - ll, "torso": torso - ll - lu}
	return [out, nf]


# The frames side by side (Util/uv.py compose writes the same strip).
static func strip(fig: Dictionary, look_to := "") -> Image:
	var frames := compose(fig, look_to)
	var s := Image.create_empty(frames[0].get_width() * frames.size(), frames[0].get_height(), false, Image.FORMAT_RGBA8)
	for i in frames.size():
		s.blit_rect(frames[i], Rect2i(Vector2i.ZERO, frames[i].get_size()), Vector2i(i * frames[i].get_width(), 0))
	return s
