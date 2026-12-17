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

@export var params := {}:  # body parameters over the figure spec's own (BodyParams, section 12): a per-unit override, the last layer
	set(v):
		params = v
		emit_changed()

static var _made := {}  # signature -> SpriteFrames: one composition per (figure, dye, body)
static var composed := 0  # frames composed since start (the cache rule's test reads it)


# The figure spec with this doll's dye over its ramps.
func spec() -> Dictionary:
	var fig := UvFigure.json(UvFigure.res(figure)).duplicate(true)
	var r: Dictionary = fig.get("ramps", {}).duplicate()
	r.merge(dye, true)
	fig["ramps"] = r
	var p: Dictionary = fig.get("params", {}).duplicate()
	for k: String in params:
		p[k] = params[k] if not p.has(k) or not BodyParams.spec_of(k).get("kind", "") in ["delta", "vec"] else _plus(p[k], params[k])
	fig["params"] = p
	return fig


static func _plus(a: Variant, b: Variant) -> Variant:
	return [int(a[0]) + int(b[0]), int(a[1]) + int(b[1])] if a is Array else int(a) + int(b)


func signature() -> String:
	var keys := dye.keys()
	keys.sort()
	return "%s|%s|%s|%s" % [figure, body, JSON.stringify(params, "", true), ",".join(keys.map(func(k: Variant) -> String: return "%s=%s" % [k, dye[k]]))]


# Its outfit is its textures: worn items' parts are a PrefabDoll's (DollLook.worn), so it stays as it is.
func wearing(_more: Array[SpritePart]) -> Paperdoll:
	return self


func compose(_pose: StringName = &"neutral") -> Image:
	return frames().get_frame_texture(&"default", 0).get_image()


const PAD := 8  # columns each side past the 32 px cell: a thrust's or a lunge's blade reaches past it (the texture stays centred)


# The weapon class the figure holds (its weapon's sidecar class; unarmed with none): it picks the combat style and attacks.
func held_class() -> StringName:
	var fig := UvFigure.json(UvFigure.res(figure))
	if not fig.get("weapon"):
		return &"unarmed"
	return StringName(UvFigure.part(fig["weapon"]).info().get("class", "blade"))


func frames() -> SpriteFrames:
	var sig := signature()
	if _made.has(sig):
		return _made[sig]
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
	_made[sig] = f
	return f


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
