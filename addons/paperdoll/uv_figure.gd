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
	return p if p.begins_with("res://") else "res://" + p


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
	var side := json(res(fig["base"]).get_basename() + ".json")
	var base: Image = (load(res(fig["base"])) as Texture2D).get_image()
	var cell := int(side["cell"])
	var o := PartData.v2(side["origin"])
	var chosen := {}
	for m: String in fig.get("ramps", {}):
		chosen[m] = PartData.ramp(m, fig["ramps"][m])
	var texs: Array = []
	for t: String in fig.get("textures", []):
		texs.append(PartOps.image(dressed(t, chosen), (load(res(t)) as Texture2D).get_size()))
	var eye_at := PartData.v2(PartData.table("bodies")["bodies"]["medium"]["eyes"]["at"][0])
	var covers: String = part(fig["helmet"]).info().get("covers", "none") if fig.get("helmet") else "none"
	var head := dressed(fig["head"], chosen) if fig.get("head") and covers != "full" else {}
	var eye: Variant = fig.get("eyes") if fig.get("eyes") else PartData.tag_default(fig.get("tags", []), "eyes")
	var eyes := dressed(UV + "eyes/eyes-%s-ai.png" % eye, chosen) if not head.is_empty() and eye else {}
	var hair := dressed(fig["hair"], chosen) if fig.get("hair") and covers == "none" else {}
	var helm := dressed(fig["helmet"], chosen) if fig.get("helmet") else {}
	var out: Array[Image] = []
	for f in side["frames"].size():
		var fr: Dictionary = side["frames"][f]
		var img := Image.create_empty(cell, cell, false, Image.FORMAT_RGBA8)
		var over: bool = fr.get("weapon", "") == "over"
		if fig.get("weapon") and not over:  # under the body: the arm and fist cover the blade's root and grip
			_held(img, fig, fr, o, chosen)
		var body := PartOps.uv_lookup(base, Rect2i(f * cell, 0, cell, cell), texs)
		put(img, body["px"], Vector2i.ZERO)
		var neck := o + PartData.v2(fr["neck"]) + look_at(fig, fr, f, look_to)
		put(img, head, neck + Vector2i(-4, -8))
		put(img, eyes, neck + Vector2i(-4, -8) + eye_at)
		put(img, hair, neck + Vector2i(-6, -10))
		put(img, helm, neck + Vector2i(-6, -10))
		if fig.get("weapon") and over:
			_held(img, fig, fr, o, chosen)
			for k: Vector2i in body["region"]:
				if body["region"][k] == GLOVES:
					img.set_pixelv(k, body["px"][k])
		out.append(img)
	return out


static func _held(img: Image, fig: Dictionary, fr: Dictionary, o: Vector2i, chosen: Dictionary) -> void:
	var hand: Array = fr[weapon(fig["weapon"], 0, chosen)[1]]
	var w := weapon(fig["weapon"], int(hand[2]), chosen)
	put(img, w[0], o + Vector2i(int(hand[0]), int(hand[1])))


# The frames side by side (Util/uv.py compose writes the same strip).
static func strip(fig: Dictionary, look_to := "") -> Image:
	var frames := compose(fig, look_to)
	var s := Image.create_empty(frames[0].get_width() * frames.size(), frames[0].get_height(), false, Image.FORMAT_RGBA8)
	for i in frames.size():
		s.blit_rect(frames[i], Rect2i(Vector2i.ZERO, frames[i].get_size()), Vector2i(i * frames[i].get_width(), 0))
	return s
