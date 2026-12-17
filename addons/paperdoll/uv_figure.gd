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
	var p := SpritePart.new()
	p.texture = load(res(path))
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
		if ResourceLoader.exists(res(path).replace("-%s-" % rest, "-%s-" % o)):
			bases.append(o)
	var src: Array = PartOps.orient_source(bases, want)
	var px := dressed(path if src[0] == rest else path.replace("-%s-" % rest, "-%s-" % src[0]), chosen)
	return [PartOps.move(PartOps.turns(px, src[1], PartData.grip()), -PartData.grip()), "hand_" + str(wc.get("hand", "r"))]


# `look` (n, ne, ... nw) turns every frame's head 1 px that way; empty keeps the figure's own.
static func compose(fig: Dictionary, look_to := "") -> Array[Image]:
	var ctx := prepare(fig)
	var b := derived(fig["base"], &"")
	var out: Array[Image] = []
	for f in (b[1]["frames"] as Array).size():
		out.append(frame(fig, ctx, b, f, {}, look_to))
	return out


# What every frame of a figure shares, dressed once: the chosen ramps, the outfit textures, the head, eyes, hair and helmet pixels, and its
# weapon per grip turn (filled as frames ask). A UvDoll prepares a figure once for all its animations.
static func prepare(fig: Dictionary) -> Dictionary:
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


# ---- body types at run time (section 10: Util/uv.py derive, the same rows) ----
static var _bases := {}  # "<base>|<body>" -> [Image, sidecar]: each derived once


# A base on a body type: [Image, sidecar], the medium base's rows repeated or cut at each frame's seams (PartOps.seam, as parts.seam_px), and
# its anchors above a seam moved with them; a wider torso (torso_w > 0) repeats the middle columns of the upper body. Empty body or medium:
# the base as drawn. Cached: duplicates and every animation share one derivation.
static func derived(base_path: String, body: StringName) -> Array:
	var key := base_path + "|" + String(body)
	if _bases.has(key):
		return _bases[key]
	var img: Image = (load(res(base_path)) as Texture2D).get_image()
	img.convert(Image.FORMAT_RGBA8)
	var side := json(res(base_path).get_basename() + ".json")
	var d: Dictionary = PartData.table("bodies").get("bodies", {}).get(String(body), {}).get("delta", {})
	if body == &"" or body == &"medium" or d.is_empty():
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
		var r := derive_frame(px, side["frames"][f], d)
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


# Util/uv.py derive_frame: pixels relative to O, and the frame's anchors, on a body's delta.
static func derive_frame(px: Dictionary, fr: Dictionary, d: Dictionary) -> Array:
	var leg := int(fr["seams"]["leg"])
	var torso := int(fr["seams"]["torso"])
	var lh := int(d.get("leg_h", 0))
	var th := int(d.get("torso_h", 0))
	var tw := maxi(0, int(d.get("torso_w", 0)))
	var wl := floori(tw / 2.0)
	px = PartOps.seam(px, "y", leg, lh, -1)
	px = PartOps.seam(px, "y", torso - lh, th, -1)
	var hips := leg - lh - 1 if lh >= 0 else leg  # the upper body's lowest row now (cut rows take the old seam row with them)
	if tw > 0:  # the upper body (above the legs) wider: middle columns repeated, wl to the left and the rest to the right
		var up := {}
		var low := {}
		for k: Vector2i in px:
			(up if k.y <= hips else low)[k] = px[k]
		up = PartOps.seam(PartOps.seam(up, "x", -1, wl, -1), "x", 0, tw - wl, 1)
		low.merge(up, true)
		px = low
	var nf := {}
	for k: String in fr:
		var v: Variant = fr[k]
		if k == "name" or k == "seams" or not v is Array:
			nf[k] = v
			continue
		var a: Array = (v as Array).duplicate()
		if int(a[1]) <= leg:
			a[1] = int(a[1]) - lh
		if int(a[1]) <= torso - lh:
			a[1] = int(a[1]) - th
		if tw > 0 and int(a[1]) <= hips and k.begins_with("hand"):
			a[0] = int(a[0]) - wl if int(a[0]) < 0 else int(a[0]) + tw - wl
		nf[k] = a
	nf["seams"] = {"leg": leg, "torso": torso - lh}
	return [px, nf]


# The frames side by side (Util/uv.py compose writes the same strip).
static func strip(fig: Dictionary, look_to := "") -> Image:
	var frames := compose(fig, look_to)
	var s := Image.create_empty(frames[0].get_width() * frames.size(), frames[0].get_height(), false, Image.FORMAT_RGBA8)
	for i in frames.size():
		s.blit_rect(frames[i], Rect2i(Vector2i.ZERO, frames[i].get_size()), Vector2i(i * frames[i].get_width(), 0))
	return s
