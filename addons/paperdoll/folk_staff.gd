@tool
class_name FolkStaff
extends RefCounted

# Staffs built from parts (docs/folk/weapons.md "Staff builder"; Jackson, 2026-12-29: "how about a wooden gnarled staff with a crescent at
# the end, and a ball of fire / casting element for current spell in the center of the crescent? / staff should be mostly straight up and
# down to the ground in resting / implement / expand such that it can be created by a player in forge").
#
# A staff spec {shaft, head, foot, wood, metal, gem, core} is built from the pixel maps in Assets/rigs/folk.d/88-staffs.json (written by
# Util/folk_staff.py, which draws the same pixels: Tests/folk_staff_test.gd) into three drawings on the weapons' canvas: n (straight up),
# nne (the rest) and ne; every other turn is a flip of one (weapons.json drawn).
# - A built staff is a part at a path that says what it is: garb://staff/<shaft>.<head>.<foot>.<wood>.<metal>.<gem>.<core>-nne-ai.png
#   (UvFigure.part builds it on first use and FolkGarb holds it), so a save, a figure file or a SoulOps word names it and it comes back
#   the same. The named staffs (PRESETS) are also files: Assets/parts/weapon/staff-<name>-nne-ai.png, their sidecar's "staff" the spec.
# - Its socket (the crescent's centre, the cradle's orb, the ring's eye) is where the core sits: "spell" draws the current spell's element
#   there live (core_px: a ball of fire for embers, a crackling spark for lightning ...; a faint ember between casts), "gem" a fixed gem.

const PREFIX := "garb://staff/"
const ORIENTS := ["n", "nne", "ne"]

static var _T: Dictionary = {}


static func T() -> Dictionary:
	if _T.is_empty():
		_T = (UvFigure.json("res://Assets/rigs/folk.d/88-staffs.json").get("staffs", {}) as Dictionary)
	return _T


static func keys() -> Array:
	return T().get("keys", [])


# The choices for one key (shaft: straight, gnarled ...), in the table's order.
static func choices(key: String) -> Array:
	match key:
		"shaft": return (T()["shafts"] as Dictionary).keys()
		"head": return (T()["heads"] as Dictionary).keys()
		"foot": return (T()["feet"] as Dictionary).keys()
		"wood": return (T()["woods"] as Dictionary).keys()
		"metal": return (T()["metals"] as Dictionary).keys()
		"gem": return (T()["gems"] as Dictionary).keys()
		"core": return ["spell", "gem", "none"]
	return []


static func norm(spec: Variant) -> Dictionary:
	var D: Dictionary = T()["default"]
	var out := {}
	for k: String in keys():
		var v := String((spec as Dictionary).get(k, D[k])) if spec is Dictionary else String(D[k])
		out[k] = v if choices(k).has(v) else String(D[k])
	return out


static func path_of(spec: Variant, orient := "nne") -> String:
	var s := norm(spec)
	var bits: Array = []
	for k: String in keys():
		bits.append(s[k])
	return "%s%s-%s-ai.png" % [PREFIX, ".".join(PackedStringArray(bits)), orient]


static func is_built(path: Variant) -> bool:
	return String(path).begins_with(PREFIX)


# The spec a staff part was built from: a garb://staff/ path's own words, a staff file's sidecar "staff"; {} for anything else.
static func spec_of(path: Variant) -> Dictionary:
	var p := String(path).get_slice("#", 0)
	if p == "":
		return {}
	if is_built(p):
		var words := p.trim_prefix(PREFIX).get_slice("-", 0).split(".")
		var s := {}
		var ks := keys()
		for i in mini(words.size(), ks.size()):
			s[ks[i]] = words[i]
		return norm(s)
	var side := FolkGrip.side(p)
	return norm(side["staff"]) if side.get("staff") is Dictionary else {}


static func orient_of(path: String) -> String:
	for o: String in ORIENTS:
		if path.ends_with("-%s-ai.png" % o):
			return o
	return "nne"


static func _fdiv(a: int, b: int) -> int:
	var q := a / b
	if (a % b != 0) and ((a < 0) != (b < 0)):
		q -= 1
	return q


static func line_x(orient: String, y: int) -> int:
	if orient == "n":
		return 12
	if orient == "nne":
		return 12 + _fdiv(12 - y, 3)
	return 12 + (12 - y)


static func _rep(s: String, i: int) -> String:
	return s[i % s.length()]


static var _built := {}  # canon spec text -> [{orient: {Vector2i: Color}}, {orient: Vector2i}]


# The three drawings' pixels and sockets: [{orient: {Vector2i: Color}}, {orient: Vector2i}] (Util/folk_staff.py build, the same pixels).
static func build(spec: Variant) -> Array:
	var s := norm(spec)
	var key := JSON.stringify(s, "", true)
	if _built.has(key):
		return _built[key]
	var Tb := T()
	var wood: Array = Tb["woods"][s["wood"]]
	var metal: Array = Tb["metals"][s["metal"]]
	var gem: Array = Tb["gems"][s["gem"]]
	var tone := func(c: String) -> Variant:
		var i := "1234".find(c)
		if i >= 0:
			return Color(String(wood[i]))
		i = "abcd".find(c)
		if i >= 0:
			return Color(String(metal[i]))
		i = "DMLH".find(c)
		if i >= 0:
			return Color(String(gem[i]))
		return null
	var out := {}
	var socks := {}
	for o: String in ORIENTS:
		var px := {}
		var head: Array = Tb["heads"][s["head"]][o]
		var hh := head.size() - 1
		var ax := String(head[hh]).find("^")
		var L: Dictionary = Tb["lines"][o]
		var top := int(L["top"]) + hh
		var foot := int(L["foot"])
		var n := foot - top + 1
		var sh: Dictionary = Tb["shafts"][s["shaft"]]
		var ft: Dictionary = Tb["feet"][s["foot"]]
		var ftone := String(ft["tone"])
		var twin := sh.has("twin")
		var xs: Array = []
		var prev: Variant = null
		for i in n:
			var y := top + i
			var wc := _rep(String(sh["wob"]), i)
			var w := -1 if wc == "-" else (1 if wc == "+" else 0)
			var xx := line_x(o, y) + w
			if prev != null and absi(xx - int(prev)) > 1:
				xx = int(prev) + (1 if xx > int(prev) else -1)
			xs.append(xx)
			prev = xx
		for i in n:
			var y := top + i
			var xx: int = xs[i]
			var j := n - 1 - i
			var t: String
			var lf: String
			var rt: String
			if j < ftone.length():
				t = ftone[j]
				lf = String(ft["left"])[j]
				rt = String(ft["right"])[j]
			else:
				t = _rep(String(sh["tone"]), i)
				lf = _rep(String(sh["left"]), i)
				rt = _rep(String(sh["right"]), i)
			px[Vector2i(xx, y)] = tone.call(t)
			if twin and j >= ftone.length():
				px[Vector2i(xx + 1, y)] = tone.call(_rep(String(sh["twin"]), i))
			if lf != ".":
				px[Vector2i(xx - 1, y)] = tone.call(lf)
			if rt != ".":
				px[Vector2i(xx + 1 + (1 if twin else 0), y)] = tone.call(rt)
		var ox: int = int(xs[0]) - ax
		var oy := top - hh
		var sock: Variant = null
		for r in hh:
			var row := String(head[r])
			for c in row.length():
				var ch := row[c]
				if ch == "o":
					sock = Vector2i(ox + c, oy + r)
				elif ch != ".":
					px[Vector2i(ox + c, oy + r)] = tone.call(ch)
		if sock != null and s["core"] == "gem":
			for g: Array in Tb["gem_core"]:
				var k := (sock as Vector2i) + Vector2i(int(g[0]), int(g[1]))
				if not px.has(k):
					px[k] = tone.call(String(g[2]))
		if sock == null:
			sock = Vector2i(ox + ax, oy)
		var kept := {}
		for k: Vector2i in px:
			if px[k] != null and k.x >= 0 and k.y >= 0 and k.x < int(Tb["canvas"][0]) and k.y < int(Tb["canvas"][1]):
				kept[k] = px[k]
		out[o] = kept
		socks[o] = sock
	_built[key] = [out, socks]
	return _built[key]


static func materials(spec: Variant) -> Dictionary:
	var s := norm(spec)
	return {"leather": T()["woods"][s["wood"]], "trim": T()["metals"][s["metal"]], "accessory": T()["gems"][s["gem"]]}


static func title(spec: Variant) -> String:
	var s := norm(spec)
	return "%s %s staff ??" % [T()["titles"]["shaft"][s["shaft"]], T()["titles"]["head"][s["head"]]]


static func image(px: Dictionary) -> Image:
	var img := Image.create_empty(int(T()["canvas"][0]), int(T()["canvas"][1]), false, Image.FORMAT_RGBA8)
	for k: Vector2i in px:
		img.set_pixelv(k, px[k])
	return img


# The part at a garb://staff/ path (any of its drawings), built once and held (FolkGarb's store: UvDoll.part_path finds it by it).
static func part(path: String) -> SpritePart:
	if FolkGarb._mem.has(path):
		return FolkGarb._mem[path]
	var s := spec_of(path)
	var o := orient_of(path)
	var b := build(s)
	var side := {"title": title(s), "ai": true, "slot": "weapon", "body": "medium", "materials": materials(s), "class": "staff",
		"slide": true, "staff": s, "socket": [(b[1][o] as Vector2i).x, (b[1][o] as Vector2i).y]}
	if o != "nne":
		side["pose"] = o
	var p := SpritePart.new()
	p.texture = ImageTexture.create_from_image(image(b[0][o]))
	p.sidecar = side
	p.slot = &"weapon"
	p.title = String(side["title"]).trim_suffix(" ??")
	p.ai = true
	FolkGarb._mem[path] = p
	return p


# Whether a drawing of a staff part exists (UvFigure.weapon's drawn orientations): every drawing of a built staff does.
static func has_drawing(path: String) -> bool:
	return is_built(path) and ORIENTS.has(orient_of(path))


# ---- the socket and its core ----
# The socket's offset from the grip with the staff at turn g (as UvFigure.weapon turns it); null for a staff without one or not a staff.
static func socket(path: Variant, g: int) -> Variant:
	var p := String(path).get_slice("#", 0)
	var s := spec_of(p)
	if s.is_empty():
		return null
	var wc := PartData.weapon_class(&"staff")
	var rest: String = wc.get("rest", "nne")
	var want: String = PartOps.NAMES[(PartOps.NAMES.find(rest) + g) % 16]
	var bases: Array = [rest]
	for o: String in wc.get("drawn", []):
		if has_drawing(p.replace("-%s-" % rest, "-%s-" % o)) or ResourceLoader.exists(UvFigure.res(p).replace("-%s-" % rest, "-%s-" % o)):
			bases.append(o)
	var src: Array = PartOps.orient_source(bases, want)
	var b := build(s)
	var sk: Vector2i = b[1][String(src[0])]
	var one := PartOps.turns({sk: Color.WHITE}, src[1], PartData.grip())
	return (one.keys()[0] as Vector2i) - PartData.grip()


# The core to draw for a figure's staff: [core name, element ramp name] by the pose's energy's tint, else the figure's element; or [].
static func core_of(fig: Dictionary, pose: Dictionary) -> Array:
	var el := ""
	for e: Variant in FolkCompose._energies(pose.get("energy")):
		if e is Dictionary and (e as Dictionary).get("tint"):
			el = String(e["tint"])
			break
	if el == "":
		el = String(fig.get("element", "")) if fig.get("element") else String(FolkCompose.rules().get("element", "arcane"))
	var E: Dictionary = T().get("elements", {})
	return E.get(el, E.get("arcane", [])) as Array


# Whether the core burns full (a spell held: the pose has energy, or the animation casts) or rests as a faint ember.
static func lit(pose: Dictionary, sub: Dictionary) -> bool:
	if not FolkCompose._energies(pose.get("energy")).is_empty():
		return true
	var a := String(sub.get("a", pose.get("anim", "")))
	for pre: String in ["cast", "invoke_", "staff_chant", "staff_imbue", "staff_barrier", "tome_cast", "cleric_bless", "cleric_heal", "cleric_curse", "cleric_ward"]:
		if a == pre or a.begins_with(pre):
			return true
	return false


# The core's pixels in the cell, centred on c (the socket placed in the cell): the element's frame for tick, in its tones; a pixel
# of the staff's own (drawn) is left alone unless it is the core's own centre.
static func core_px(fig: Dictionary, pose: Dictionary, sub: Dictionary, c: Vector2i, staff_px: Dictionary) -> Dictionary:
	var co := core_of(fig, pose)
	if co.is_empty():
		return {}
	var C: Dictionary = (T().get("cores", {}) as Dictionary).get(String(co[0]), {})
	var frames: Array = C.get("lit" if lit(pose, sub) else "rest", [])
	if frames.is_empty():
		return {}
	var tick := FolkCompose.beat_of(pose, sub)
	var fr: Array = frames[posmod(tick, frames.size())]
	var hexes: Array = (FolkCompose.rules().get("elements", {}) as Dictionary).get(String(co[1]), ["#ffffff", "#d0e0ff", "#8090ff", "#4040a0"])
	var out := {}
	for r in fr.size():
		var row := String(fr[r])
		for x in row.length():
			var ch := row[x]
			if ch == ".":
				continue
			var k := c + Vector2i(x - 2, r - 2)
			if staff_px.has(k) and k != c:
				continue
			out[k] = Color(String(hexes[clampi(int(ch) - 1, 0, hexes.size() - 1)]))
	return out


# The staff's spell core as a layer for the live tree (FolkTreePose.cut): the main item's socket at its turn, moved as the item was.
static func core_layer(fig: Dictionary, pose: Dictionary, sub: Dictionary, path: Variant, g: int, hat: Vector2i, moved: Vector2i, staff_px: Dictionary) -> Dictionary:
	var s := spec_of(path)
	if s.is_empty() or s["core"] != "spell" or not (T()["head_core"] as Dictionary).has(s["head"]):
		return {}
	var sk: Variant = socket(path, g)
	if sk == null:
		return {}
	return core_px(fig, pose, sub, hat + moved + (sk as Vector2i), staff_px)


# ---- the builder's words (SoulOps `staff`, the Tavern's picks): "gnarled crescent oak brass spell" -> a spec, each word placed by
# the key whose choices hold it (core words: spell, gem, none; "plain" goes to the head unless a head was named, then the foot). ----
static func from_words(words: Variant, base := {}) -> Dictionary:
	var s := norm(base) if not (base as Dictionary).is_empty() else norm({})
	var list: Array = words if words is Array else String(words).replace(",", " ").split(" ", false)
	var named_head := false
	for w0: Variant in list:
		var w := String(w0).to_lower().strip_edges()
		if w == "" or w == "staff":
			continue
		if w.contains("="):
			var k := w.get_slice("=", 0)
			var v := w.get_slice("=", 1)
			if choices(k).has(v):
				s[k] = v
				if k == "head":
					named_head = true
			continue
		var alias := {"metal-shod": "shod", "iron-shod": "shod", "orb": "cradle", "forked": "fork", "branch": "fork", "moon": "crescent",
			"gnarl": "gnarled", "fixed": "gem", "element": "spell"}
		w = String(alias.get(w, w))
		if w == "plain":
			if named_head:
				s["foot"] = "plain"
			else:
				s["head"] = "plain"
				named_head = true
			continue
		for k: String in ["shaft", "head", "foot", "wood", "metal", "core", "gem"]:
			if choices(k).has(w):
				s[k] = w
				if k == "head":
					named_head = true
				if k == "gem" and not list.has("spell") and not list.has("none"):
					s["core"] = "gem"  # naming a gem sets it in the head
				break
	return norm(s)


# Every named staff (the files) and every built one held this session: the item catalogue's staffs (FolkItems.options).
static func made_paths() -> Array:
	var out: Array = []
	for name: String in (T().get("presets", {}) as Dictionary):
		out.append("res://Assets/parts/weapon/staff-%s-nne-ai.png" % name)
	for k: String in FolkGarb._mem:
		if is_built(k) and k.ends_with("-nne-ai.png"):
			out.append(k)
	return out


# Whether a staff's socket takes the spell (its energy gathers there, its core burns): a built or named staff whose core is "spell".
static func core_is_spell(path: Variant) -> bool:
	var s := spec_of(path)
	return not s.is_empty() and s["core"] == "spell" and (T()["head_core"] as Dictionary).has(s["head"])


static func is_staff(path: Variant) -> bool:
	return not spec_of(path).is_empty()


# A staff's pixels (in the cell) slid up along its shaft through the hand so its foot stays on or over the ground row (a raised staff is
# longer under the hand than the old one): as placed when it already does, or when sliding would leave the hand.
static func above_ground(px: Dictionary, hand: Vector2i, O: Vector2i) -> Dictionary:
	if px.is_empty():
		return px
	var gy := O.y + FolkHold.ground_row()
	var f := FolkHold.foot_of(px)
	if f.y <= gy:
		return px
	var offs: Array = []
	for q: Vector2i in px:
		offs.append(q - hand)
	var d := FolkHold.slide_to(offs, gy - hand.y)
	if FolkHold.holds(px, d, hand):
		return FolkTreePose._moved(px, d)
	return px
