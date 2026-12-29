@tool
class_name UvDoll
extends Paperdoll

# A figure on the UV path (docs/sprite-components.md sections 10 and 13) as a unit's doll: a figure spec (Assets/uv/figures/*.json) worn on a
# body type (derived at run time from the medium bases: UvFigure.derived) and dyed, playing anims.json `uv` animations for the states
# unit_states names and the actions by their own names. A figure on another rig (a canine) plays its rig file's animations (UvRig).
# Pieces dress it without touching the spec: texture pieces (Assets/uv/pieces/<rig>/: armor, boots, a coat, barding) stack in their rig's
# slot order over the spec's textures, and a part for an anchored slot (head, hair, helmet, weapon; a canine's head, tail, horns) takes
# that slot. `pieces` are its own (set in the Inspector, or by the Tavern); what its unit equips (Item.parts) comes over them (wearing()).
# Every unique (figure, pieces, dye, body) composes once into shared ImageTextures (_made): twenty duplicates draw the same textures,
# facing left is the sprite's flip_h, and nothing composes per unit or per frame.

@export_file("*.json") var figure := "":
	set(v):
		figure = v
		emit_changed()
@export var body: StringName = &"medium":
	set(v):
		body = v
		emit_changed()
@export var pieces: Array[SpritePart] = []:  # what it wears over its spec: texture pieces in slot order, a part per anchored slot
	set(v):
		pieces = v
		emit_changed()
@export var colors: Dictionary[String, Color] = {}:  # material -> any colour (a dye, PartOps.dye_ramp): the colour wheel's picks
	set(v):
		colors = v
		emit_changed()
@export var dye := {}:  # material -> a ramp name or "#rrggbb" (a dye from one colour: PartOps.dye_ramp), over the figure's own ramps
	set(v):
		dye = v
		emit_changed()

@export var params := {}:  # body parameters over the figure spec's own (BodyParams, section 12): a per-unit override, the last layer
	set(v):
		params = v
		emit_changed()

@export var style: StringName = &"":  # a folk figure's animation style (Assets/rigs/folk.json styles: steady, nimble, heavy); empty: its spec's
	set(v):
		style = v
		emit_changed()

@export var modifiers: Array[StringName] = []:  # a folk figure's modifiers (folk.json modifiers: dazed, untrained, trained, expert, stealthy, attentive)
	set(v):
		modifiers = v
		emit_changed()

@export var species: StringName = &"":  # a folk figure's species (folk.json species: human, dwarf, elf ...); empty: its spec's (docs/folk/body.md)
	set(v):
		species = v
		emit_changed()

@export var build := {}:  # a folk figure's build over its body's (arm_w, leg_w, torso_w px; arm_len, leg_len, torso_len scales: FolkBuild)
	set(v):
		build = v
		emit_changed()

@export_enum("none", "up", "down", "left", "right") var wind := "none":  # a folk figure's wind: its hair blown that way, strong then still, frame by frame
	set(v):
		wind = v
		emit_changed()

@export var material_tags := {}:  # a folk figure's material tags over its spec's: slot, part, colour material or "*" -> [tag] (docs/folk/materials.md)
	set(v):
		material_tags = v
		emit_changed()

@export var garb := {}:  # a folk figure's garb over its spec's, garment by garment (hat, robe, circlet -> a FolkGarb config; {} takes it off)
	set(v):
		garb = v
		emit_changed()

@export var hair_spec := {}:  # a folk figure's hair made on the spot for its own face (FolkHair: style, ramp, length ...), over its spec's
	set(v):
		hair_spec = v
		emit_changed()

@export var beard_spec := {}:  # a folk figure's beard made on the spot (FolkHair: length, ramp), over its spec's
	set(v):
		beard_spec = v
		emit_changed()

@export var ears := {}:  # a folk figure's ears over its kin's (FolkFacing: type round, small, large, pointy, long, none; length for pointy and long)
	set(v):
		ears = v
		emit_changed()

@export var face := {}:  # a folk figure's face over its spec's (FolkFaceKit: shape, eye distance and height, nose, mouth and ear rows, eye shape, brows, nose and mouth kinds, accessories, jewelry)
	set(v):
		face = v
		emit_changed()

@export var preview: StringName = &"":  # the Inspector's live preview: this animation, playing (empty: the main ones on one sheet); not saved
	set(v):
		preview = v
		emit_changed()

var worn: Array[SpritePart] = []  # what its unit has equipped (wearing()): over its own pieces

static var _made := {}  # signature -> SpriteFrames: one composition per (figure, dye, body), the MADE_MAX most recently used (_keep)
static var composed := 0  # frames composed since start (the cache rule's test reads it)


const HIDDEN := [&"cell", &"armor_set", &"head", &"parts", &"slots", &"rig"]  # the older Paperdoll's fields, unused here (bare: slots its spec fills left empty)
const SHEET := ["idle", "walk", "attacking", "heavy", "agile", "cast", "hurt", "downed", "defeated"]  # the Inspector sheet's rows (those it has)


func _validate_property(property: Dictionary) -> void:
	var n: StringName = property["name"]
	if n in HIDDEN:
		property["usage"] = PROPERTY_USAGE_NO_EDITOR
	elif n == &"body":
		property["hint"] = PROPERTY_HINT_ENUM
		property["hint_string"] = ",".join(bodies())
	elif n == &"style":
		property["hint"] = PROPERTY_HINT_ENUM
		property["hint_string"] = "," + ",".join(UvFolk.styles()) if rig_name() == UvFolk.RIG else ""
	elif n == &"preview":
		property["hint"] = PROPERTY_HINT_ENUM
		property["hint_string"] = "," + ",".join(PackedStringArray(_names())) if figure != "" and Engine.is_editor_hint() else ""
		property["usage"] = PROPERTY_USAGE_EDITOR


# The animations it plays, by name, from the tables alone (nothing composed): the Inspector's preview list.
func _names() -> Array:
	var r := rig_name()
	var out: Array = (UvFolk.tables(spec(), &"unarmed") if r == UvFolk.RIG else UvRig.tables(r) if r != "humanoid" else UvDoll.tables(&"unarmed")).keys()
	out.sort()
	return out


# The rig its figure is drawn on (humanoid for the older figures).
func rig_name() -> String:
	return UvRig.of_fig(UvFigure.json(UvFigure.res(figure))) if figure != "" else "humanoid"


# The body types its rig has.
func bodies() -> PackedStringArray:
	var r := rig_name()
	if r == "humanoid":
		return PartData.bodies()
	return PackedStringArray((UvRig.rig(r).get("bodies", {}) as Dictionary).keys())


# Whether a part dresses this figure: a texture piece of its rig, a part of its rig for an anchored slot (a canine head), or on a humanoid
# a component part for head, hair, helmet or weapon (the prefab format). An older plain part (w49 Paperdoll) never does.
func takes(p: SpritePart) -> bool:
	if not p or not p.texture:
		return false
	var info := p.info()
	if info.is_empty():
		return false
	var r := rig_name()
	if is_piece(info) or info.has("rig"):
		return String(info.get("rig", "humanoid")) == r
	return r in ["humanoid", UvFolk.RIG] and String(info.get("slot", p.slot)) in ["head", "hair", "helmet", "weapon"]


# Whether a sidecar is a texture piece's (a piece, or an older outfit or overlay): it stacks in its slot rather than riding an anchor.
static func is_piece(info: Dictionary) -> bool:
	return String(info.get("kind", "")) in ["piece", "outfit", "overlay"]


# A figure spec dressed in parts: texture pieces stacked over its textures in their rig's slot order (a later part above an earlier in one
# slot), and each anchored part in its slot. Data only: Util/figure.py dress() does the same for the reference strips.
static func dress(fig: Dictionary, on: Array) -> Dictionary:
	var R := UvRig.rig(UvRig.of_fig(fig))
	var order: Array = R.get("layers", [])
	var anchored: Dictionary = R.get("anchored", {})
	var stack: Array = []
	var out := fig.duplicate(true)
	for p: SpritePart in on:
		if not p or not p.texture:
			continue
		var info := p.info()
		var slot := slot_of(p)
		var path := p.texture.resource_path.trim_prefix("res://")
		if path == "" and info.get("staff") is Dictionary:  # a staff built from parts, held in memory: its path is its spec (FolkStaff)
			path = FolkStaff.path_of(info["staff"], String(info.get("pose", "nne")))
		if is_piece(info):
			stack.append([order.find(slot), stack.size(), path])
		elif anchored.has(slot) or (slot in EXTRA_SLOTS and UvFolk.is_folk(fig)):
			out[slot] = path
	stack.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var tex: Array = (out.get("textures", []) as Array).duplicate()
	for s: Array in stack:
		tex.append(s[2])
	out["textures"] = tex
	return out


# The figure spec with this doll's pieces on it (less its bare slots), then what it wears, and its colours and dye over its ramps.
func spec() -> Dictionary:
	var fig := UvFigure.json(UvFigure.res(figure)).duplicate(true)
	if not pieces.is_empty():
		fig = UvDoll.dress(fig, pieces)
	for b: StringName in bare:  # an anchored slot left empty (no helmet, no hair): what the spec or a piece put there goes
		fig.erase(String(b))
		if String(b) in ["hair", "beard"]:
			fig.erase(String(b) + "_spec")  # and the hair or beard the spec would make on the spot
	if not worn.is_empty():  # what it equipped comes over all of that: a helmet it puts on shows
		fig = UvDoll.dress(fig, worn)
	var r: Dictionary = fig.get("ramps", {}).duplicate()
	for m: String in colors:
		r[m] = "#" + colors[m].to_html(false)
	r.merge(dye, true)
	fig["ramps"] = r
	var p: Dictionary = fig.get("params", {}).duplicate()
	for k: String in params:
		p[k] = params[k] if not p.has(k) or not BodyParams.spec_of(k).get("kind", "") in ["delta", "vec"] else _plus(p[k], params[k])
	fig["params"] = p
	if UvFolk.is_folk(fig):
		fig["body"] = String(body)
		if style != &"":
			fig["style"] = String(style)
		if not modifiers.is_empty():
			fig["modifiers"] = Array(modifiers).map(func(m: StringName) -> String: return String(m))
		if wind != "none":
			fig["wind"] = wind
		if species != &"":
			fig["species"] = String(species)
		if not build.is_empty():
			var b: Dictionary = (fig.get("build", {}) as Dictionary).duplicate()
			b.merge(build, true)
			fig["build"] = b
		if not garb.is_empty():  # its own garb over the spec's, garment by garment; a garment set to {} comes off
			var made: Dictionary = fig.get("_garb_made", {})
			if fig.get("helmet") and String(fig["helmet"]) == String(made.get("helmet", "")) and not _picked_helmet():
				fig.erase("helmet")  # the spec's own hat or hood: expand puts back whatever the garb now asks for
			var g: Dictionary = (fig.get("garb", {}) as Dictionary).duplicate(true) if fig.get("garb") is Dictionary else {}
			for k: String in garb:
				if garb[k] is Dictionary and not (garb[k] as Dictionary).is_empty():
					g[k] = (garb[k] as Dictionary).duplicate(true)
				else:
					g.erase(k)
			if g.is_empty():
				fig["garb"] = {"_off": true}  # still expanded once, so the spec's old robe and tags come off (expand ignores unknown keys)
			else:
				fig["garb"] = g
		if not hair_spec.is_empty():
			fig["hair_spec"] = hair_spec.duplicate(true)
			fig.erase("hair")  # a spec'd hair is made for the face only where no hair part is worn
		if not beard_spec.is_empty():
			fig["beard_spec"] = beard_spec.duplicate(true)
			fig.erase("beard")
		if not ears.is_empty():
			fig["ears"] = ears.duplicate(true)
		if not face.is_empty():  # over the spec's own face, key by key
			var fc: Dictionary = (fig.get("face", {}) as Dictionary).duplicate(true) if fig.get("face") is Dictionary else {}
			fc.merge(face.duplicate(true), true)
			fig["face"] = fc
		if not material_tags.is_empty():  # its own tags after the spec's, key by key (a "-x" takes the spec's x away)
			var mt: Dictionary = (fig.get("material_tags", {}) as Dictionary).duplicate(true)
			for k: Variant in material_tags:
				mt[String(k)] = (mt.get(String(k), []) as Array) + Array(material_tags[k])
			fig["material_tags"] = mt
	return fig


# Whether a helmet part is worn as a piece (picked in the Tavern, or equipped): then the spec's garb hat isn't what shows.
func _picked_helmet() -> bool:
	for p: SpritePart in pieces + worn:
		if p and String(p.info().get("slot", p.slot)) == "helmet":
			return true
	return false


static func _plus(a: Variant, b: Variant) -> Variant:
	return [int(a[0]) + int(b[0]), int(a[1]) + int(b[1])] if a is Array else int(a) + int(b)


func signature() -> String:
	var keys := dye.keys()
	keys.sort()
	var sig := "%s|%s|%s+%s~%s|%s|%s" % [figure, body, style, wind, ",".join(PackedStringArray(Array(modifiers).map(func(m: StringName) -> String: return String(m)))), JSON.stringify(params, "", true), ",".join(keys.map(func(k: Variant) -> String: return "%s=%s" % [k, dye[k]]))]
	if species != &"" or not build.is_empty():  # (only then: every other doll's signature stays as it was)
		sig += "|sp=%s|b=%s" % [species, JSON.stringify(build, "", true)]
	var on: Array = pieces.duplicate()
	on.append_array(worn)
	var paths: Array = on.filter(func(p: SpritePart) -> bool: return p != null and p.texture != null).map(func(p: SpritePart) -> String: return UvDoll.part_path(p))
	var ck := colors.keys()
	ck.sort()
	if not garb.is_empty() or not hair_spec.is_empty() or not beard_spec.is_empty():  # (only then: every other doll's signature stays as it was)
		sig += "|g=%s|hs=%s|bs=%s" % [JSON.stringify(garb, "", true), JSON.stringify(hair_spec, "", true), JSON.stringify(beard_spec, "", true)]
	if not ears.is_empty():  # (only then: every other doll's signature stays as it was)
		sig += "|ears=%s" % JSON.stringify(ears, "", true)
	if not face.is_empty():
		sig += "|face=%s" % JSON.stringify(face, "", true)
	if not material_tags.is_empty():
		var mk: Array = material_tags.keys()
		mk.sort()
		sig += "|mt:" + ",".join(mk.map(func(k: Variant) -> String: return "%s=%s" % [k, "+".join(PackedStringArray(Array(material_tags[k]).map(func(t: Variant) -> String: return String(t))))]))
	if not paths.is_empty() or not ck.is_empty() or not bare.is_empty():
		sig += "|" + ",".join(paths) + "|" + ",".join(ck.map(func(k: String) -> String: return "%s=%s" % [k, colors[k].to_html(false)])) + "|" + ",".join(PackedStringArray(Array(bare).map(func(b: StringName) -> String: return String(b))))
	return sig


# This figure wearing what its unit has equipped (a copy; the original is untouched): the parts it takes (takes()) over its own pieces.
func wearing(more: Array[SpritePart]) -> Paperdoll:
	var mine: Array[SpritePart] = []
	for p in more:
		if takes(p):
			mine.append(p)
	if mine.is_empty():
		return self
	var d := copy()
	d.worn = mine
	return d


# A copy with tags added (a unit's live wounds and wetness: Unit.wound, Unit.wet), slot or material -> [tag]; itself if none.
func tagged(more: Dictionary) -> UvDoll:
	if more.is_empty():
		return self
	var d := copy()
	for k: Variant in more:
		d.material_tags[k] = (d.material_tags.get(k, []) as Array) + Array(more[k])
	return d


# A copy of every field of its look (its preview aside): what wearing() and tagged() build on, so a new field is kept by both.
func copy() -> UvDoll:
	var d := UvDoll.new()
	d.figure = figure
	d.body = body
	d.pieces = pieces.duplicate()
	d.colors = colors.duplicate()
	d.dye = dye.duplicate()
	d.params = params.duplicate()
	d.bare = bare.duplicate()
	d.style = style
	d.modifiers = modifiers.duplicate()
	d.wind = wind
	d.species = species
	d.build = build.duplicate()
	d.material_tags = material_tags.duplicate(true)
	d.garb = garb.duplicate(true)
	d.hair_spec = hair_spec.duplicate(true)
	d.beard_spec = beard_spec.duplicate(true)
	d.ears = ears.duplicate(true)
	d.face = face.duplicate(true)
	d.worn = worn.duplicate()
	return d


func compose(_pose: StringName = &"neutral") -> Image:
	return frames().get_frame_texture(&"default", 0).get_image()


const EXTRA_SLOTS := ["beard"]  # a folk figure's parts that ride the head without a rig anchor of their own (FolkHair: a beard on the jaw)
const GARB := ["hat", "robe", "circlet"]  # the garments a doll's garb may set (FolkGarb.expand)
const PAD := 8  # columns each side past the 32 px cell: a thrust's or a lunge's blade reaches past it (the texture stays centred)


# The weapon class the figure holds (its weapon's sidecar class; unarmed with none): it picks the combat style and attacks.
func held_class() -> StringName:
	var fig := spec()
	if (UvRig.is_rig(fig) and not UvFolk.is_folk(fig)) or not fig.get("weapon"):
		return &"unarmed"
	return StringName(UvFigure.part(fig["weapon"]).info().get("class", "blade"))


func frames() -> SpriteFrames:
	return showing([])


# frames(), a folk figure's composed only as far as it shows: `first` (animation names) now, the rest left for later (UvFolk.frames;
# DollLook.watch composes each as it plays). Empty: every frame composed, as frames() gives them. Other figures: frames().
func showing(first: Array) -> SpriteFrames:
	var sig := signature()
	if _made.has(sig):
		var hit: SpriteFrames = _made[sig]
		_made.erase(sig)  # most recently used last: the oldest goes first (_keep)
		_made[sig] = hit
		if first.is_empty():
			UvFolk.finish(hit)
		for n: Variant in first:
			UvFolk.ensure(hit, StringName(n))
		return hit
	if figure == "":
		return SpriteFrames.new()
	var rigged := spec()
	if UvFolk.is_folk(rigged):  # a folk figure: posed and skinned from its style (section 14)
		var ff := UvFolk.frames(rigged, held_class(), PAD, first)
		ff.set_meta(&"held", held_class())
		return _keep(sig, ff)
	if UvRig.is_rig(rigged):
		var rf := UvRig.frames(rigged, body, PAD)
		rf.set_meta(&"held", &"unarmed")
		return _keep(sig, rf)
	var uv: Dictionary = PartData.table("anims").get("uv", {})
	var bases: Dictionary = uv.get("bases", {})
	var fig := spec()
	var ctx := UvFigure.prepare(fig)
	var tex := {}  # a sub-frame (as text) -> its texture: animations repeating one share it
	var f := SpriteFrames.new()
	var all := UvDoll.tables(held_class())
	var P := BodyParams.compose(body, fig.get("tags", []), fig.get("params", {}))
	var idle: Variant = uv.get("animations", {}).get("idle", {}).get("frames", [])
	for n: String in all:
		var a: Dictionary = all[n]
		if n != "default":
			f.add_animation(n)
		f.set_animation_speed(n, float(a.get("fps", 5.0)))
		f.set_animation_loop(n, bool(a.get("loop", true)) and n != "default")
		for raw: Dictionary in a["frames"]:
			var sub := UvDoll.tuned(P, n, raw, a["frames"] == idle)
			var key := JSON.stringify(sub, "", true)
			if not tex.has(key):
				var b := UvFigure.derived(bases.get(sub.get("base", "stand"), fig.get("base", "")), body, fig.get("tags", []), fig.get("params", {}))
				tex[key] = ImageTexture.create_from_image(UvFigure.frame(fig, ctx, b, UvDoll.frame_index(b, sub.get("f", 0)), sub, "", PAD))
				composed += 1
			f.add_frame(n, tex[key])
	f.set_meta(&"held", held_class())
	return _keep(sig, f)


const MADE_MAX := 64  # looks kept composed (_made): past it the least recently used goes (live wounds and wetness make new looks all battle)


static func _keep(sig: String, f: SpriteFrames) -> SpriteFrames:
	_made[sig] = f
	while _made.size() > MADE_MAX:
		_made.erase(_made.keys()[0])
	return f


# One animation's frames composed on their own, nothing cached (the Tavern's live preview: a choice redraws only what is shown). `name`
# is a state or an action as frames() would name it; one the figure lacks plays its fallback (DollLook.resolve's chain, on the tables).
func images_of(name: String) -> Array[Image]:
	var out: Array[Image] = []
	if figure == "":
		return out
	var fig := spec()
	var folk := UvFolk.is_folk(fig)
	var rigged := UvRig.is_rig(fig) and not folk
	var all := UvFolk.tables(fig, held_class()) if folk else UvRig.tables(UvRig.of_fig(fig)) if rigged else UvDoll.tables(held_class())
	var fb: Dictionary = PartData.table("anims").get("fallbacks", {})
	var n := name
	if not all.has(n):
		for x: String in [n.get_slice(".", 0)] + (fb.get(n.get_slice(".", 0), fb.get("*", [])) as Array) + ["waiting", "default"]:
			if all.has(x):
				n = x
				break
	if not all.has(n):
		return out
	var a: Dictionary = all[n]
	if folk:
		var fctx := UvFolk.prepare(fig)
		for sub: Dictionary in a["frames"]:
			out.append(UvFolk.sub_image(fig, fctx, sub, PAD))
		return out
	if rigged:
		var R := UvRig.rig(UvRig.of_fig(fig))
		var rctx := UvRig.prepare(fig)
		for sub: Dictionary in a["frames"]:
			var b := UvRig.derived(String((R.get("bases", {}) as Dictionary).get(sub.get("base", "stand"), fig["base"])), body, fig.get("params", {}))
			out.append(UvRig.frame(fig, rctx, b, UvDoll.frame_index(b, sub.get("f", 0)), sub, PAD))
		return out
	var uv: Dictionary = PartData.table("anims").get("uv", {})
	var bases: Dictionary = uv.get("bases", {})
	var ctx := UvFigure.prepare(fig)
	var P := BodyParams.compose(body, fig.get("tags", []), fig.get("params", {}))
	var idle: Variant = uv.get("animations", {}).get("idle", {}).get("frames", [])
	for raw: Dictionary in a["frames"]:
		var sub := UvDoll.tuned(P, n, raw, a["frames"] == idle)
		var b := UvFigure.derived(bases.get(sub.get("base", "stand"), fig.get("base", "")), body, fig.get("tags", []), fig.get("params", {}))
		out.append(UvFigure.frame(fig, ctx, b, UvDoll.frame_index(b, sub.get("f", 0)), sub, "", PAD))
	return out


# A frame of a folk figure with a live effect laid over its pose (a wince, a lean away from a hit): the animation `anim` (as frames()
# names it) at frame `index`, re-posed by `fx` (UvFolk.pose_plus) and skinned now. Cached per (look, frame, effect). Null for other figures.
var _live := {}
var _live_ctx := {}


func live_texture(anim: StringName, index: int, fx: Dictionary) -> Texture2D:
	var sig := signature()
	if _live_ctx.get("sig", "") != sig:  # its spec read once per look, not once a frame
		_live.clear()
		var f := spec()
		_live_ctx = {"sig": sig, "fig": f, "ctx": UvFolk.prepare(f), "all": UvFolk.tables(f, held_class())} if UvFolk.is_folk(f) else {"sig": sig}
	if not _live_ctx.has("fig"):
		return null
	var fig: Dictionary = _live_ctx["fig"]
	var all: Dictionary = _live_ctx["all"]
	var n := String(anim)
	if not all.has(n):
		n = "idle"
	var subs: Array = all[n]["frames"]
	var sub: Dictionary = subs[clampi(index, 0, subs.size() - 1)]
	var key := "%s|%d|%s" % [n, index, JSON.stringify(fx, "", true)]
	if not _live.has(key):
		if _live.size() > 256:
			_live.clear()
		_live[key] = ImageTexture.create_from_image(UvFolk.sub_image(fig, _live_ctx["ctx"], sub, PAD, fx))
	return _live[key]


# How it looks standing (its default frame), composed on its own: the Tavern's thumbnails.
func still() -> Image:
	var imgs := images_of("default")
	return imgs[0] if not imgs.is_empty() else Image.create_empty(32 + 2 * PAD, 32, false, Image.FORMAT_RGBA8)


# What a save keeps of it (Unit.to_dict: a roster member's look, as the Tavern made it): plain data, paths and #rrggbb colours.
func to_dict() -> Dictionary:
	var cs := {}
	for m: String in colors:
		cs[m] = "#" + colors[m].to_html(false)
	var ps: Array = pieces.map(func(p: SpritePart) -> String: return UvDoll.part_path(p)).filter(func(s: String) -> bool: return s != "")
	var out := {"figure": figure, "body": String(body), "pieces": ps, "colors": cs, "dye": dye.duplicate(true), "params": params.duplicate(true),
		"bare": Array(bare).map(func(b: StringName) -> String: return String(b)), "style": String(style),
		"modifiers": Array(modifiers).map(func(m: StringName) -> String: return String(m)), "wind": wind, "species": String(species),
		"build": build.duplicate(), "material_tags": material_tags.duplicate(true)}
	for k: String in ["garb", "hair_spec", "beard_spec", "ears", "face"]:  # (only when set: an older save reads the same)
		if not (get(k) as Dictionary).is_empty():
			out[k] = (get(k) as Dictionary).duplicate(true)
	return out


# How a save names a part: its .tres, else its image's file (a part made in code over a file), else the garb:// path of a garb part held
# in memory (FolkGarb); "" for one with nothing to name it by.
# The slot a part fills on this doll: its own, or the hand it was put in (meta folk_hand: either hand takes any item, FolkItems.in_hand).
static func slot_of(p: SpritePart) -> String:
	if p and p.has_meta(&"folk_hand"):
		return String(p.get_meta(&"folk_hand"))
	return String(p.info().get("slot", p.slot)) if p else ""


static func part_path(p: SpritePart) -> String:
	if p and p.has_meta(&"folk_hand"):  # held in the other hand: its path and the hand ("...#hand=weapon"), so a save keeps it
		var q := p.duplicate() as SpritePart
		q.remove_meta(&"folk_hand")
		q.resource_path = ""
		var base := p.resource_path if p.resource_path != "" and not p.resource_path.contains("::") else _part_path(q)
		return base + "#hand=" + String(p.get_meta(&"folk_hand")) if base != "" else ""
	return _part_path(p)


static func _part_path(p: SpritePart) -> String:
	if not p or not p.texture:
		return ""
	if p.resource_path != "" and not p.resource_path.contains("::"):
		return p.resource_path
	if p.texture.resource_path != "" and not p.texture.resource_path.contains("::"):
		return p.texture.resource_path
	if p.sidecar.get("staff") is Dictionary:  # a built staff (or a copy of one): its path is its spec (FolkStaff)
		return FolkStaff.path_of(p.sidecar["staff"], String(p.sidecar.get("pose", "nne")))
	for k: String in FolkGarb._mem:
		if FolkGarb._mem[k] == p or (FolkGarb._mem[k] as SpritePart).texture == p.texture:
			return k
	return ""


# A part back from part_path(): a .tres, an image (with its sidecar, as UvFigure.part reads it) or a garb:// part still held. Null if gone.
static func part_at(path: String) -> SpritePart:
	if path.contains("#hand="):  # a part held in the other hand (part_path)
		var base := part_at(path.get_slice("#", 0))
		return FolkItems.in_hand(base, path.get_slice("#hand=", 1)) if base else null
	if path.begins_with(FolkStaff.PREFIX):  # a built staff: its path rebuilds it
		return FolkStaff.part(path)
	if path.begins_with("garb://"):
		return FolkGarb._mem.get(path)
	if not ResourceLoader.exists(path):
		return null
	if path.ends_with(".tres") or path.ends_with(".res"):
		var r: Variant = load(path)
		return r as SpritePart
	var p := UvFigure.part(path)
	if p.texture and String(p.info().get("slot", "")) != "":
		p.slot = StringName(String(p.info()["slot"]))
	return p if p.texture else null


# Whether a doll is a look of a unit's own (made at run time: the Tavern's, from a save) rather than a doll file or a scene's sub-resource,
# which stay their scene's (Unit.to_dict keeps only a look of its own, so a saved roster entry never replaces the scene's doll).
static func own_look(d: UvDoll) -> bool:
	return d != null and d.resource_path == ""


# A doll back from to_dict(); a piece whose file is gone is left out. Null for no figure.
static func from_dict(d: Variant) -> UvDoll:
	if not d is Dictionary or not FileAccess.file_exists(String(d.get("figure", ""))):
		return null
	var doll := UvDoll.new()
	doll.figure = String(d["figure"])
	doll.body = StringName(String(d.get("body", "medium")))
	var ps: Array[SpritePart] = []
	for p: Variant in d.get("pieces", []):
		var r := UvDoll.part_at(String(p)) if p is String else null
		if r:
			ps.append(r)
	doll.pieces = ps
	var cs: Dictionary[String, Color] = {}
	var given: Variant = d.get("colors", {})
	for m: Variant in (given if given is Dictionary else {}):
		cs[String(m)] = Color(String(given[m]))
	doll.colors = cs
	doll.dye = (d.get("dye", {}) as Dictionary).duplicate() if d.get("dye") is Dictionary else {}
	doll.params = (d.get("params", {}) as Dictionary).duplicate() if d.get("params") is Dictionary else {}
	var nb: Array[StringName] = []
	for b: Variant in d.get("bare", []):
		nb.append(StringName(str(b)))
	doll.bare = nb
	doll.style = StringName(String(d.get("style", "")))
	var mods: Array[StringName] = []
	for m: Variant in d.get("modifiers", []):
		mods.append(StringName(str(m)))
	doll.modifiers = mods
	doll.material_tags = (d.get("material_tags", {}) as Dictionary).duplicate(true) if d.get("material_tags") is Dictionary else {}
	doll.wind = String(d.get("wind", "")) if String(d.get("wind", "")) in ["up", "down", "left", "right"] else "none"
	doll.species = StringName(String(d.get("species", ""))) if FolkBuild.species_names().has(String(d.get("species", ""))) else &""
	var nbuild := {}
	if d.get("build") is Dictionary:
		for k: Variant in d["build"]:
			if FolkBuild.BUILD.has(String(k)):
				nbuild[String(k)] = int(d["build"][k]) if FolkBuild.BUILD[String(k)] is int else float(d["build"][k])
	doll.build = nbuild
	for k: String in ["garb", "hair_spec", "beard_spec", "ears", "face"]:
		if d.get(k) is Dictionary:
			doll.set(k, UvDoll._ints(d[k]))
	return doll


# A dictionary back from JSON with its whole numbers whole again (JSON gives floats; a config reads its numbers through int() anyway).
static func _ints(v: Variant) -> Variant:
	if v is Dictionary:
		var o := {}
		for k: Variant in v:
			o[String(k)] = UvDoll._ints(v[k])
		return o
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return UvDoll._ints(x))
	if v is float and float(v) == floorf(v):
		return int(v)
	return v


# An animation's frames as images (the Inspector's preview).
func animation_images(name: String) -> Array[Image]:
	var out: Array[Image] = []
	var f := frames()
	var n := DollLook.resolve(f, StringName(name))
	if n == &"":
		return out
	for i in f.get_frame_count(n):
		out.append(f.get_frame_texture(n, i).get_image())
	return out


# The main animations (SHEET, those it has: what each resolves to) one row each, scaled up over a grass tile.
func sheet(scale := 3) -> Image:
	var rows: Array = []
	for n: String in SHEET:
		var imgs := animation_images(n)
		if not imgs.is_empty():
			rows.append(imgs)
	if rows.is_empty():
		return Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	var w: int = (rows[0][0] as Image).get_width() * scale
	var h: int = (rows[0][0] as Image).get_height() * scale
	var cols := 1
	for r: Array in rows:
		cols = maxi(cols, r.size())
	var out := Image.create_empty(w * cols, h * rows.size(), false, Image.FORMAT_RGBA8)
	out.fill(Color("#5a8f3c"))
	for y in rows.size():
		for x in (rows[y] as Array).size():
			var img: Image = (rows[y][x] as Image).duplicate()
			img.resize(w, h, Image.INTERPOLATE_NEAREST)
			out.blend_rect(img, Rect2i(0, 0, w, h), Vector2i(x * w, y * h))
	return out


# A sub-frame with the figure's animation details (body parameters, section 12): grip.<animation> more weapon turns; idle.bob more head bob
# on an idle frame that bobs; twitchy.amp scales the twitch's jitters by (1 + amp).
static func tuned(P: Dictionary, anim: String, sub: Dictionary, is_idle := false) -> Dictionary:
	var out := sub.duplicate()
	var grip := BodyParams.num(P, "grip." + anim)
	if grip != 0:
		out["grip"] = int(out.get("grip", 0)) + grip
	var bob := BodyParams.num(P, "idle.bob")
	if is_idle and bob != 0 and out.get("head") is Array and int(out["head"][1]) != 0:
		var dy := int(out["head"][1])
		out["head"] = [int(out["head"][0]), dy + signi(dy) * bob]
	var amp := BodyParams.num(P, "twitchy.amp")
	if anim == "twitchy" and amp != 0:
		for k: String in ["dx", "grip"]:
			if out.has(k):
				out[k] = int(out[k]) * (1 + amp)
	return out


# A sub-frame's base frame: an index, or a frame's name in the base's sidecar.
static func frame_index(b: Array, f: Variant) -> int:
	if f is String or f is StringName:
		var fr: Array = b[1]["frames"]
		for i in fr.size():
			if fr[i].get("name", "") == String(f):
				return i
		return 0
	return int(f)


# Every animation a UV figure holding a weapon of class `held` plays, as {name: {fps, loop, frames: [sub-frames]}} (anims.json `uv`):
# the unit states and actions of uv.animations; both combat styles' actions (<style>.<action>); its family's attacks (attacking the light
# one, heavy the heavy, agile the light one in the light style), each with its flourished copy (<name>!); the downed set (downed.<pose>,
# downed.<pose>.idle, defeated.<pose>); twitchy. Data only, so a test can read what a figure would play without composing it.
static func tables(held: StringName) -> Dictionary:
	var uv: Dictionary = PartData.table("anims").get("uv", {})
	var anims: Dictionary = uv.get("animations", {})
	var states := PartData.unit_states()
	var out := {}
	for s: String in states:
		var t: String = states[s].get("animation", "idle")
		if anims.has(t):
			out[s] = anims[t]
	for t: String in anims:
		if not out.has(t) and not t.begins_with("_"):
			out[t] = anims[t]  # actions by their own names (a game plays them by name)
	var dflt: Dictionary = out.get("default", {})
	if not dflt.is_empty():
		out["default"] = {"fps": dflt.get("fps", 5), "loop": false, "frames": [dflt["frames"][int(states["default"].get("frame", 0))]]}
	var styles: Dictionary = uv.get("styles", {})
	for st: String in styles:
		if st.begins_with("_"):
			continue
		for act: String in styles[st]:
			out["%s.%s" % [st, act]] = styles[st][act]
	var wc := PartData.weapon_class(held)
	var style: String = wc.get("style", "medium")
	var fam: Array = wc.get("attacks", [])
	var attacks: Dictionary = uv.get("attacks", {})
	var plays := {"attacking": [style, 0], "heavy": [style, 1], "agile": ["light", 0]}
	for n: String in plays:
		var at: Dictionary = attacks.get(fam[plays[n][1]] if fam.size() > plays[n][1] else "", {})
		var act: Dictionary = styles.get(plays[n][0], {}).get(at.get("action", ""), {})
		if act.is_empty():
			continue
		var a := act.duplicate()
		a["fps"] = float(act.get("fps", 10)) * float(at.get("fps", 1.0))
		a["loop"] = false
		out[n] = _flourished(a, uv.get("flourish", {})) if at.get("flourish", false) else a
	for n: String in out.keys():
		if (n in plays or n.contains(".") or n == "attack") and not out[n].get("loop", false) and not n.ends_with("!"):
			out[n + "!"] = _flourished(out[n], uv.get("flourish", {}))
	var dn: Dictionary = uv.get("downed", {})
	for pose: String in dn.get("poses", {}):
		var fr: Array = dn["poses"][pose]
		var last: Dictionary = fr[-1]
		out["downed." + pose] = {"fps": dn.get("fps", 6), "loop": false, "frames": fr}
		var idle: Dictionary = dn.get("idle", {})
		out["downed.%s.idle" % pose] = {"fps": idle.get("fps", 1.5), "loop": true,
			"frames": (idle.get("frames", [{}]) as Array).map(func(d: Dictionary) -> Dictionary: return _over(last, d))}
		out["defeated." + pose] = {"fps": dn.get("fps", 6), "loop": false,
			"frames": fr + (dn.get("dead", []) as Array).map(func(d: Dictionary) -> Dictionary: return _over(last, d))}
	var tw: Dictionary = uv.get("twitchy", {})
	if not tw.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = int(tw.get("seed", 0))
		var subs: Array = []
		for i in int(tw.get("frames", 8)):
			var sub := {"base": tw.get("base", "stand"), "f": tw.get("f", 0)}
			for k: String in ["dx", "look", "grip"]:
				var pick: Array = tw.get(k, [])
				if not pick.is_empty():
					var v: Variant = pick[rng.randi() % pick.size()]
					if v is String and v == "":
						continue
					sub[k] = int(v) if v is float else v
			subs.append(sub)
		out["twitchy"] = {"fps": tw.get("fps", 9), "loop": true, "frames": subs}
	return out


# An attack flourished: its frames up to the action, the flourish's over the action frame, then the rest (anims.json uv.flourish).
static func _flourished(a: Dictionary, fl: Dictionary) -> Dictionary:
	var fr: Array = a.get("frames", [])
	var at := mini(int(fl.get("at", 1)), fr.size() - 1)
	var mid: Array = (fl.get("frames", []) as Array).map(func(d: Dictionary) -> Dictionary: return _over(fr[at], d))
	var b := a.duplicate()
	b["frames"] = fr.slice(0, at + 1) + mid + fr.slice(at + 1)
	b["loop"] = false
	return b


# A sub-frame with `more` over it: offsets (dx, dy, grip, head) add, anything else replaces.
static func _over(sub: Dictionary, more: Dictionary) -> Dictionary:
	var out := sub.duplicate()
	for k: String in more:
		if k in ["dx", "dy", "grip"]:
			out[k] = int(sub.get(k, 0)) + int(more[k])
		elif k == "head":
			var h: Array = sub.get("head", [0, 0])
			out[k] = [int(h[0]) + int(more[k][0]), int(h[1]) + int(more[k][1])]
		else:
			out[k] = more[k]
	return out
