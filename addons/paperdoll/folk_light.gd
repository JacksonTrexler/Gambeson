@tool
class_name FolkLight
extends RefCounted

# Lighting as part tags (docs/folk/demo.md; Jackson, 2026-12-27: "map is dark, emissives should be more brilliant / visible and have
# greater visual impact on sprites. extend lighting unit component tags as necessary"; "use composition / tags heavily").
#
# A figure's part tags (docs/folk/runtime.md: inherited by the parts below, "!" parent_only, "-tag" takes one away) say what a part
# gives off. Data: Assets/rigs/folk.d/78-demo.json "light" (written by Util/folk_demo.py build).
#
# | tag                | the part                                                                       |
# |--------------------|--------------------------------------------------------------------------------|
# | light=#rrggbb      | gives off light of that colour (itself lit as anything else)                   |
# | glow / emissive=#c | shines: drawn full-bright (the night doesn't darken it) and gives off light    |
# | aura=#rrggbb       | wears a halo (a 1 px ring where nothing else is drawn, full-bright), and light  |
# | light_radius=N     | how far its light reaches, px                                                  |
# | light_power=N      | how strong, percent (negative: it drinks the light round it: shadow)           |
# | flicker=N          | 0 steady .. 3 guttering                                                        |
# | the magic tags     | radiant, embers, frost, arcane, lightning, venom, sparking, radiating shine and give off their own colour; shadow darkens round it |
#
# Besides the tree's joints and items, the head's own layers take tags by name ("eyes": glowing eyes; "hair", "helm"): they get the
# head's tags too.
#
# Shading (the same maths on the GPU, Assets/shaders/folk_lit.gdshader, and here for tests and exports: level, shade): each pixel is lit
# by the ambient colour plus every light within its radius: (1 - d / r) stepped up to whole bands (4: pools of light in rings, never a
# smooth ramp), squared (a bright core, a faint rim), times the power, the gain and the colour. A unit's edges facing the moon (a faint
# far light, moon.dir) take its colour, so silhouettes read in the dark. On a unit (rim > 0) light is directional: a pixel whose neighbour toward the light is
# empty (an edge facing it) takes rim % more, one whose neighbour away from it is empty (the far edge) back % less. Glowing pixels take
# none of it: full-bright, times glow_boost. A unit's own lights reach it at self % (a glowing sword doesn't burn out the hand holding
# it), and no lit pixel goes past most % (lit, not blown out: only what shines is brighter).

const HEAD_PARTS := ["eyes", "face", "hair", "hair_back", "hair_front", "helm", "beard"]
const TAG_KEYS := ["light_radius", "light_power", "flicker"]


static func C() -> Dictionary:
	return UvFolk.R().get("light", {})


# Every part's lighting tags after inheritance: {part: {tag: arg}} for the joints, items and the head's named layers.
static func tags_of(fig: Dictionary) -> Dictionary:
	var T := FolkRuntime.part_tags(fig)
	var given: Dictionary = fig.get("part_tags", {}) if fig.get("part_tags") is Dictionary else {}
	for hp: String in HEAD_PARTS:
		if not given.has(hp):
			continue
		var got: Dictionary = (T.get("head", {}) as Dictionary).duplicate()
		for t: Variant in given[hp]:
			var tx := String(t).trim_suffix("!")
			var i := tx.find("=")
			var nm := tx if i < 0 else tx.substr(0, i)
			if nm.begins_with("-"):
				got.erase(nm.substr(1))
			else:
				got[nm] = "" if i < 0 else tx.substr(i + 1)
		T[hp] = got
	return T


# What one part's tags give off: {color, radius, power (percent), flicker, glow, aura} or {} for none. The first lighting tag in
# sorted order sets the kind; light_radius, light_power, flicker override.
static func spec(tags: Dictionary) -> Dictionary:
	var L: Dictionary = C().get("tags", {})
	var out := {}
	var ks: Array = tags.keys()
	ks.sort()
	for nm: String in ks:
		if not L.has(nm):
			continue
		var d: Dictionary = L[nm]
		if out.is_empty():
			out = {"color": String(d.get("color", "#ffffff")), "radius": int(d.get("radius", 24)), "power": int(d.get("power", 60)),
				"flicker": int(d.get("flicker", 0)), "glow": bool(d.get("glow", false)), "aura": bool(d.get("aura", false))}
		else:
			out["glow"] = bool(out["glow"]) or bool(d.get("glow", false))
			out["aura"] = bool(out["aura"]) or bool(d.get("aura", false))
		var arg := String(tags[nm])
		if arg.begins_with("#"):
			out["color"] = arg
	if out.is_empty():
		return out
	if tags.has("light_radius"):
		out["radius"] = clampi(int(tags["light_radius"]), 1, 160)
	if tags.has("light_power"):
		out["power"] = clampi(int(tags["light_power"]), -200, 300)
	if tags.has("flicker"):
		out["flicker"] = clampi(int(tags["flicker"]), 0, 3)
	return out


# {part: spec} for every part that gives off light.
static func specs(fig: Dictionary) -> Dictionary:
	var out := {}
	var T := tags_of(fig)
	var ks: Array = T.keys()
	ks.sort()
	for part: String in ks:
		var s := spec(T[part])
		if not s.is_empty():
			out[part] = s
	return out


# The part a cut layer counts as for lighting: a head layer named in the figure's tags, else its item or joint.
static func _part_of(L: Dictionary, S: Dictionary) -> String:
	var nm := String(L["name"])
	if String(L.get("node", "")) == "head":
		if S.has(nm):
			return nm
		if nm.begins_with("hair") and S.has("hair"):  # "hair" names every layer of it (its core, the strands behind and in front)
			return "hair"
	return FolkRuntime.layer_part(L)


static func _overlay(nm: String) -> bool:
	return nm.ends_with(":shade") or nm == "chin_shadow" or nm.begins_with("materials@") or nm.begins_with("aura@") or nm == "gleam" \
		or nm.begins_with("shine@") or nm.begins_with("energy@")


# FolkTreePose.cut's hook: marks the layers that shine ("glow": true), adds the aura rings (layers "aura@<part>"), and returns the
# cut's lights: [{part, at (Vector2, cell px: the middle of the part's pixels), color, radius, power, flicker}].
static func cut_hook(fig: Dictionary, placed: Array) -> Array:
	var S := specs(fig)
	if S.is_empty() and material_spec(fig).is_empty():
		return []
	var px_of := {}  # part -> {Vector2i: true}
	var node_of := {}
	var occupied := {}
	for L: Dictionary in placed:
		var nm := String(L["name"])
		for k: Vector2i in L["px"]:
			occupied[k] = true
		var part := _part_of(L, S)
		if nm.begins_with("ptags@"):
			for p: String in S:  # a magic tag's specks and tints on the node of a part that shines
				if bool(S[p]["glow"]) and _node(fig, p) == nm.substr(6):
					L["glow"] = true
			continue
		if _overlay(nm) or not S.has(part):
			continue
		if bool(S[part]["glow"]):
			L["glow"] = true
		if not px_of.has(part):
			px_of[part] = {}
			node_of[part] = String(L["node"])
		for k: Vector2i in L["px"]:
			px_of[part][k] = true
	var mspec := material_spec(fig)
	if not mspec.is_empty():  # material tags that all give off light (a starry robe's radiating pattern, an arcane staff head)
		for L: Dictionary in placed:
			var nm := String(L["name"])
			if nm.begins_with("materials@") and not (L["px"] as Dictionary).is_empty():
				L["glow"] = bool(mspec["glow"])
				var part := "materials@" + String(L["node"])
				S[part] = mspec
				px_of[part] = {}
				node_of[part] = String(L["node"])
				for k: Vector2i in L["px"]:
					px_of[part][k] = true
	var lights: Array = []
	var auras: Array = []
	var ring: Array = C().get("aura", [55, 25])
	var parts: Array = px_of.keys()
	parts.sort()
	for part: String in parts:
		var P: Dictionary = px_of[part]
		var sx := 0
		var sy := 0
		for k: Vector2i in P:
			sx += k.x
			sy += k.y
		var s: Dictionary = S[part]
		lights.append({"part": part, "at": Vector2(float(sx) / P.size() + 0.5, float(sy) / P.size() + 0.5), "color": s["color"],
			"radius": s["radius"], "power": s["power"], "flicker": s["flicker"]})
		if bool(s["aura"]):
			var col := Color(String(s["color"]))
			var apx := {}
			var ks: Array = P.keys()
			ks.sort()
			for k: Vector2i in ks:
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
					var q := k + d
					if occupied.has(q):
						continue
					var a := int(ring[0]) if d.x == 0 or d.y == 0 else int(ring[1])
					if not apx.has(q) or (apx[q] as Color).a8 < a * 255 / 100:
						apx[q] = Color8(col.r8, col.g8, col.b8, a * 255 / 100)
			auras.append({"name": "aura@" + part, "node": node_of[part], "px": apx, "rank": null, "glow": true})
	placed.append_array(auras)
	return lights


# The light of a figure's material tags (docs/folk/materials.md) when every key's tags give off light: the spec of all of them
# together ({} when any key carries none: its overlay mixes lit and unlit changes, a fabric's trail with a pattern's glow).
static func material_spec(fig: Dictionary) -> Dictionary:
	var M: Variant = fig.get("material_tags")
	if not (M is Dictionary) or (M as Dictionary).is_empty():
		return {}
	var all := {}
	for k: Variant in M:
		var T := {}
		for t: Variant in M[k]:
			var tx := String(t)
			var i := tx.find("=")
			T[tx if i < 0 else tx.substr(0, i)] = "" if i < 0 else tx.substr(i + 1)
		if spec(T).is_empty():
			return {}
		all.merge(T, false)
	return spec(all)


static func _node(fig: Dictionary, part: String) -> String:
	if part == "main" or part == "off":
		return FolkRuntime.tag_parent(fig, part)
	if part in HEAD_PARTS:
		return "head"
	return part


# A light's flicker at tick t (percent of its power), steady for flicker 0. Lights are told apart by `seed` (their own phase).
static func flicker(level: int, t: int, seed := 0) -> int:
	var F: Array = C().get("flicker", [[100]])
	var row: Array = F[clampi(level, 0, F.size() - 1)]
	return int(row[posmod(t + seed * 3, row.size())])


# ---- the shading maths (the shader's, on the CPU) ----
# The light reaching point p (world px; its pixel's middle is used) from lights [{at: Vector2 world, color, radius, power}] (power
# already flickered), as a colour (ambient included), plus the strongest light's direction (from p toward it) for the rim.
# The night on units outside every light (light.unit_ambient; else the map's ambient): moonlit, still read.
static func unit_ambient() -> Color:
	return Color(String(C().get("unit_ambient", C().get("ambient", "#303452"))))


static func level(lights: Array, p: Vector2, ambient: Color) -> Color:
	var q := p.floor() + Vector2(0.5, 0.5)
	var c := Vector3(ambient.r, ambient.g, ambient.b)
	var bands := float(C().get("bands", 4))
	for l: Dictionary in lights:
		var k := _k(l, q, bands)
		if k == 0.0:
			continue
		c += _rgb(l, k)
	return Color(maxf(c.x, 0.0), maxf(c.y, 0.0), maxf(c.z, 0.0))


static func _k(l: Dictionary, q: Vector2, bands: float) -> float:
	var r := float(l["radius"])
	var d := q.distance_to(l["at"] as Vector2)
	if d >= r:
		return 0.0
	var f := ceilf((1.0 - d / r) * bands - 1e-4) / bands  # - 1e-4 as the shader: a ring's edge pixel doesn't flip on float error
	return f * f * float(l["power"]) / 100.0 * float(C().get("gain", 100)) / 100.0


static func _rgb(l: Dictionary, k: float) -> Vector3:
	if k < 0.0:
		return Vector3(k, k, k)
	var col := Color(String(l["color"]))
	return Vector3(col.r, col.g, col.b) * k


# A unit's drawing shaded as the shader shades it: img (its cell) drawn with its top-left at `at` (world px), glowing pixels
# (glow_px: {Vector2i: true}) full-bright, the rest lit directionally (rim, back: percent); tint: percent of each light's colour added
# (light.unit_tint; the map's material takes light.tint).
static func shade(img: Image, at: Vector2, lights: Array, ambient: Color, glow_px := {}, rim := -1, back := -1, self_id := -2, tint := -1) -> Image:
	var share := float(C().get("self", 35)) / 100.0
	var most := float(C().get("most", 140)) / 100.0
	var R := int(C().get("rim", 70)) if rim < 0 else rim
	var B := int(C().get("back", 30)) if back < 0 else back
	var boost := float(C().get("glow_boost", 125)) / 100.0
	var bands := float(C().get("bands", 4))
	var share_hue := float(C().get("unit_tint", 0) if tint < 0 else tint) / 100.0  # a share of each light's own colour added (the shader's tint; percent)
	var out := img.duplicate() as Image
	var W := img.get_width()
	var H := img.get_height()
	for y in H:
		for x in W:
			var c := img.get_pixel(x, y)
			if c.a8 == 0:
				continue
			if glow_px.has(Vector2i(x, y)):
				out.set_pixel(x, y, Color(minf(c.r * boost, 1.0), minf(c.g * boost, 1.0), minf(c.b * boost, 1.0), c.a))
				continue
			var q := at + Vector2(x + 0.5, y + 0.5)
			var L := Vector3(ambient.r, ambient.g, ambient.b)
			var hue := Vector3.ZERO
			for l: Dictionary in lights:
				var k := _k(l, q, bands)
				if k == 0.0:
					continue
				if int(l.get("owner", -1)) == self_id:
					k *= share
				var dv := (l["at"] as Vector2) - q
				var st := Vector2i(roundi(dv.normalized().x), roundi(dv.normalized().y)) if dv.length() > 0.001 else Vector2i.ZERO
				var toward := Vector2i(x, y) + st
				var away := Vector2i(x, y) - st
				var edge := st != Vector2i.ZERO and _empty(img, toward)
				var far := st != Vector2i.ZERO and not edge and _empty(img, away)
				if edge:
					k *= 1.0 + R / 100.0
				elif far:
					k *= 1.0 - B / 100.0
				L += _rgb(l, k)
				if k > 0.0:
					hue += _rgb(l, k) * share_hue
			var M: Dictionary = C().get("moon", {})
			if not M.is_empty():
				var md: Array = M.get("dir", [-1, -1])
				if _empty(img, Vector2i(x + int(md[0]), y + int(md[1]))):
					var mc := Color(String(M.get("color", "#000000")))
					L += Vector3(mc.r, mc.g, mc.b)
			out.set_pixel(x, y, Color(clampf(c.r * clampf(L.x, 0.0, most) + minf(hue.x, most) * c.a, 0, 1),
					clampf(c.g * clampf(L.y, 0.0, most) + minf(hue.y, most) * c.a, 0, 1), clampf(c.b * clampf(L.z, 0.0, most) + minf(hue.z, most) * c.a, 0, 1), c.a))
	return out


static func _empty(img: Image, p: Vector2i) -> bool:
	return p.x < 0 or p.y < 0 or p.x >= img.get_width() or p.y >= img.get_height() or img.get_pixelv(p).a8 == 0


# Which units each light reaches: units [{name, at: Vector2 (world px of its cell's top-left), lights: [{at (cell px), ...}]}] ->
# {name: [[from name, part, level]]}: every other unit's light (and its own) whose radius covers the unit's middle (cell 16, 20), with
# the share of full it brings there (stepped, as the shading).
static func reach(units: Array) -> Dictionary:
	var out := {}
	var bands := float(C().get("bands", 4))
	for u: Dictionary in units:
		var mid := (u["at"] as Vector2) + Vector2(16, 20)
		var got: Array = []
		for v: Dictionary in units:
			for l: Dictionary in v.get("lights", []):
				var w := l.duplicate()
				w["at"] = (v["at"] as Vector2) + (l["at"] as Vector2)
				var k := _k(w, mid, bands)
				if k != 0.0:
					got.append([String(v["name"]), String(l.get("part", "")), k])
		out[String(u["name"])] = got
	return out


# The glowing pixels of a cut ({Vector2i: true}, cell px), for shade().
static func glow_px(cut: Dictionary) -> Dictionary:
	var out := {}
	for L: Dictionary in cut.get("layers", []):
		if L.get("glow", false):
			for k: Vector2i in L["px"]:
				out[k] = true
	return out
