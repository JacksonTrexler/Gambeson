@tool
class_name UvDoll
extends Paperdoll

# A figure on the UV path (docs/sprite-components.md section 10) as a unit's doll: a figure spec (Assets/uv/figures/*.json) worn on a body
# type (derived at run time from the medium bases: UvFigure.derived) and dyed, playing anims.json `uv` animations for the states unit_states
# names and the actions by their own names. Every unique (figure, dye, body) composes once into shared ImageTextures (_made): twenty
# duplicates draw the same textures, facing left is the sprite's flip_h, and nothing composes per unit or per frame.

@export_file("*.json") var figure := "":
	set(v):
		figure = v
		emit_changed()
@export var body: StringName = &"medium":
	set(v):
		body = v
		emit_changed()
@export var dye := {}:  # material -> a ramp name or "#rrggbb" (a dye from one colour: PartOps.dye_ramp), over the figure's own ramps
	set(v):
		dye = v
		emit_changed()

static var _made := {}  # signature -> SpriteFrames: one composition per (figure, dye, body)
static var composed := 0  # frames composed since start (the cache rule's test reads it)


# The figure spec with this doll's dye over its ramps.
func spec() -> Dictionary:
	var fig := UvFigure.json(UvFigure.res(figure)).duplicate(true)
	var r: Dictionary = fig.get("ramps", {}).duplicate()
	r.merge(dye, true)
	fig["ramps"] = r
	return fig


func signature() -> String:
	var keys := dye.keys()
	keys.sort()
	return "%s|%s|%s" % [figure, body, ",".join(keys.map(func(k: Variant) -> String: return "%s=%s" % [k, dye[k]]))]


# Its outfit is its textures: worn items' parts are a PrefabDoll's (DollLook.worn), so it stays as it is.
func wearing(_more: Array[SpritePart]) -> Paperdoll:
	return self


func compose(_pose: StringName = &"neutral") -> Image:
	return frames().get_frame_texture(&"default", 0).get_image()


func frames() -> SpriteFrames:
	var sig := signature()
	if _made.has(sig):
		return _made[sig]
	var uv: Dictionary = PartData.table("anims").get("uv", {})
	var anims: Dictionary = uv.get("animations", {})
	var bases: Dictionary = uv.get("bases", {})
	var fig := spec()
	var ctx := UvFigure.prepare(fig)
	var tex := {}  # a sub-frame (as text) -> its texture: animations repeating one share it
	var states := PartData.unit_states()
	var names := {}  # animation name -> uv table
	for s: String in states:
		var t: String = states[s].get("animation", "idle")
		if anims.has(t):
			names[s] = t
	for t: String in anims:
		if not names.has(t) and not t.begins_with("_"):
			names[t] = t  # actions by their own names (a game plays them by name)
	var f := SpriteFrames.new()
	for n: String in names:
		var a: Dictionary = anims[names[n]]
		var subs: Array = a.get("frames", [])
		if n == "default":
			subs = [subs[int(states["default"].get("frame", 0))]]
		else:
			f.add_animation(n)
		f.set_animation_speed(n, float(a.get("fps", 5.0)))
		f.set_animation_loop(n, bool(a.get("loop", true)) and n != "default")
		for sub: Dictionary in subs:
			var key := JSON.stringify(sub, "", true)
			if not tex.has(key):
				var b := UvFigure.derived(bases.get(sub.get("base", "stand"), fig.get("base", "")), body)
				tex[key] = ImageTexture.create_from_image(UvFigure.frame(fig, ctx, b, int(sub.get("f", 0)), sub))
				composed += 1
			f.add_frame(n, tex[key])
	_made[sig] = f
	return f
