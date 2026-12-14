@tool
class_name PrefabDoll
extends Paperdoll

# A figure dressed from component parts (docs/sprite-components.md), for a prefab unit: pick its body type, head, hair or helmet, torso (armor
# body), arms, legs, boots, gloves, back, weapon and offhand and its material ramps (skin, cloth, metal...) in the Inspector, and a preview of its
# animations shows beside them. Parts are placed on the body type's attach points, posed frame by frame from the tables in PartData, and
# recolored by swapping ramps tone for tone. It is a Paperdoll, so a unit takes it as `doll` and what it equips (Item.parts) dresses it:
# a part whose slot it has replaces its own (a weapon part brings the weapon's class, and so its attack animation).

const HELD := [&"weapon", &"offhand"]
const SLOT_ORDER: Array[StringName] = [&"head", &"hair", &"helmet", &"torso", &"arm_l", &"arm_r", &"leg_l", &"leg_r", &"back", &"boots", &"gloves", &"weapon", &"offhand"]
const HIDDEN := [&"cell", &"armor_set", &"parts", &"bare", &"slots", &"rig"]  # the older Paperdoll's fields, which this figure doesn't use
static var _made := {}  # signature -> SpriteFrames, so ten units dressed alike compose once (not in the editor, where art changes under it)

@export var body: StringName = &"medium":
	set(v):
		body = v
		emit_changed()
@export var hair: SpritePart:
	set(v):
		hair = v
		emit_changed()
@export var helmet: SpritePart:  # covers: none (a circlet), hair (the hair isn't drawn) or full (neither head nor hair)
	set(v):
		helmet = v
		emit_changed()
@export var torso: SpritePart:
	set(v):
		torso = v
		emit_changed()
@export var arm_l: SpritePart:
	set(v):
		arm_l = v
		emit_changed()
@export var arm_r: SpritePart:
	set(v):
		arm_r = v
		emit_changed()
@export var leg_l: SpritePart:
	set(v):
		leg_l = v
		emit_changed()
@export var leg_r: SpritePart:
	set(v):
		leg_r = v
		emit_changed()
@export var back: SpritePart:  # a cape, quiver or wings: drawn first
	set(v):
		back = v
		emit_changed()
@export var boots: SpritePart:  # one boot, over the left leg's foot and mirrored over the right's
	set(v):
		boots = v
		emit_changed()
@export var gloves: SpritePart:  # one glove, over the hand and mirrored over the left
	set(v):
		gloves = v
		emit_changed()
@export var weapon: SpritePart:  # its class (sidecar) says which hand holds it and which attack plays
	set(v):
		weapon = v
		emit_changed()
@export var offhand: SpritePart:  # a shield, bow or tome, in the other hand
	set(v):
		offhand = v
		emit_changed()
@export var anim_set: StringName = &"":  # the attack animation set; empty: the weapon's class's (no weapon: unarmed)
	set(v):
		anim_set = v
		emit_changed()

@export var preview: StringName = &"":  # the Inspector's live preview: this animation, playing (empty: every animation on one sheet); not saved
	set(v):
		preview = v
		emit_changed()

var ramps := {}  # material -> ramp name (ramps.json); a material not here keeps the colours its parts were drawn in. Shown as ramp_<material> in the Inspector


func _validate_property(property: Dictionary) -> void:
	var n: StringName = property["name"]
	if n in HIDDEN:
		property["usage"] = PROPERTY_USAGE_NO_EDITOR
	elif n == &"body":
		property["hint"] = PROPERTY_HINT_ENUM
		property["hint_string"] = ",".join(PartData.bodies())
	elif n == &"preview":
		property["hint"] = PROPERTY_HINT_ENUM
		property["hint_string"] = "," + ",".join(shown_animations())
		property["usage"] = PROPERTY_USAGE_EDITOR
	elif n == &"anim_set":
		var sets := [""]
		for a: String in PartData.animations():
			if a.begins_with("attack."):
				sets.append(a.trim_prefix("attack."))
		property["hint"] = PROPERTY_HINT_ENUM
		property["hint_string"] = ",".join(sets)


func _get_property_list() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"name": "Ramps", "type": TYPE_NIL, "usage": PROPERTY_USAGE_GROUP, "hint_string": "ramp_"}]
	for m in PartData.materials():
		out.append({"name": "ramp_" + m, "type": TYPE_STRING, "usage": PROPERTY_USAGE_DEFAULT, "hint": PROPERTY_HINT_ENUM, "hint_string": "," + ",".join(PartData.ramp_names(m))})
	return out


func _get(property: StringName) -> Variant:
	if String(property).begins_with("ramp_"):
		return ramps.get(String(property).trim_prefix("ramp_"), "")
	return null


func _set(property: StringName, value: Variant) -> bool:
	if String(property).begins_with("ramp_"):
		var m := String(property).trim_prefix("ramp_")
		if String(value).is_empty():
			ramps.erase(m)
		else:
			ramps[m] = String(value)
		emit_changed()
		return true
	return false


# slot -> the part it wears (the ones it has).
func figure() -> Dictionary:
	var out := {}
	for s in SLOT_ORDER:
		var p: SpritePart = get(s)
		if p:
			out[s] = p
	return out


# This figure wearing more parts (a copy): a part of a slot it has replaces its own. A part with no sidecar is of the older kind and is left out.
func wearing(more: Array[SpritePart]) -> Paperdoll:
	var d := PrefabDoll.new()
	d.body = body
	d.anim_set = anim_set
	d.ramps = ramps.duplicate()
	for s in SLOT_ORDER:
		d.set(s, get(s))
	for p in more:
		if p and not p.info().is_empty() and p.slot in SLOT_ORDER:
			d.set(p.slot, p)
	return d


func _chosen() -> Dictionary:
	var out := {}
	for m: String in ramps:
		var r := PartData.ramp(m, ramps[m])
		if not r.is_empty():
			out[m] = r
	return out


# A part's pixels, recolored, and (for the slots a body type reshapes) refit to this figure's body by seams.
func _px(part: SpritePart, cache: Dictionary, slot: StringName = &"") -> Dictionary:
	var k := part.get_instance_id()
	if not cache.has(k):
		var px := PartOps.recolor(PartOps.pixels(part.image()), part.materials(), _chosen(), int(part.info().get("tolerance", PartData.table("spec").get("tolerance", 1))))
		cache[k] = PartOps.fit(px, slot, PartData.delta(body), _seams(part, slot))
	return cache[k]


# The seams a slot's part is cut at: the body table's, with a leg's own knee from its sidecar.
func _seams(part: SpritePart, slot: StringName) -> Dictionary:
	var s := PartData.seams(slot).duplicate()
	if part and part.info().get("seams", {}).has("knee"):
		s["h"] = int(part.info()["seams"]["knee"])
	return s


# A pose drawing's pixels (SpritePart.poses), recolored like the part's own; empty when it has none by that name.
func _pose_px(part: SpritePart, pose: String, cache: Dictionary) -> Dictionary:
	var k := str(part.get_instance_id()) + "/" + pose
	if not cache.has(k):
		var tex: Texture2D = part.poses.get(StringName(pose))
		cache[k] = PartOps.recolor(PartOps.pixels(tex.get_image()), part.materials(), _chosen(), int(part.info().get("tolerance", PartData.table("spec").get("tolerance", 1)))) if tex else {}
	return cache[k]


# A head, hair or helmet in a frame's head pose and face (PartOps.pose_key): its drawing of them, else its rest drawing moved by the
# pose's offset. [pixels, extra offset].
func _head_px(part: SpritePart, hf: Dictionary, cache: Dictionary) -> Array:
	var pose := String(hf.get("pose", ""))
	var pick := PartOps.pose_key(part.poses.keys().map(func(k: StringName) -> String: return String(k)), pose, String(hf.get("face", "")))
	var px := _px(part, cache) if pick[0] == "" else _pose_px(part, pick[0], cache)
	return [px, PartData.head_pose_d(pose) if pick[1] else Vector2i.ZERO]


# A held part's pixels at an orientation: flips of its rest drawing or of another drawn orientation (its poses named for a direction:
# a blade's "ne"), whichever reaches it (PartOps.orient_source).
func _held_px(part: SpritePart, rest: String, orient: String, cache: Dictionary) -> Dictionary:
	var bases: Array = [rest]
	for k: StringName in part.poses:
		if String(k) in PartOps.NAMES and String(k) != rest:
			bases.append(String(k))
	var src := PartOps.orient_source(bases, orient)
	var px := _px(part, cache) if src[0] == rest else _pose_px(part, src[0], cache)
	return PartOps.turns(px, src[1], PartData.grip())


func _tl(slot: StringName, rig: Dictionary, right_foot := false) -> Vector2i:
	var s := PartData.slot(slot)
	var at: String = s["attach_r"] if right_foot and s["attach_r"] != "" else s["attach"]
	return rig.get(at, Vector2i.ZERO) + (s["offset"] as Vector2i)


# The attack animation set this figure plays (anim_set, else its weapon's class's).
func attack_set() -> String:
	if anim_set != &"":
		return String(anim_set)
	var w: SpritePart = weapon
	return PartData.weapon_class(w.info().get("class", "")).get("attack", "unarmed") if w else "unarmed"


# A frame of a table as an image on the body's cell, the origin O (ground under the centre line) at (w/2, h-2).
# `stats` (optional) gets "spill": the pixels that fell outside the cell (a frame should have none).
func frame_image(f: Dictionary, cache := {}, stats := {}) -> Image:
	var rig := PartData.rig(body)
	var fig := figure()
	var td := PartData.v2(f.get("torso"))
	var hf: Variant = f.get("head")  # [dx, dy], or {pose, face, d}
	var hd := td + PartData.v2(hf.get("d") if hf is Dictionary else hf)
	var grip := PartData.grip()
	var order: Array = []  # [pixels relative to O, offset]
	var held := {}  # hand side -> [px, z]
	var hands := {}
	var arms := {}
	var wf: Dictionary = f.get("weapon", {})
	# arms first: the hands say where the held things ride
	for side in ["l", "r"]:
		var slot := StringName("arm_" + side)
		var af: Dictionary = f.get(slot, {})
		var base := _tl(slot, rig)
		var part: SpritePart = fig.get(slot)
		var d := td + PartData.v2(af.get("d"))
		if part:
			var sm := _seams(part, slot)
			var dl := PartData.delta(body)
			var r := PartOps.arm_pose(_px(part, cache, slot), PartOps.fit_point(part.hand(), slot, dl, sm), String(af.get("pose", "down")), side, PartOps.fit_point(PartData.slot(slot)["pivot"], slot, dl, sm))
			arms[side] = [PartOps.move(r["px"], base), d, String(af.get("z", "over"))]
			hands[side] = [base + (r["hand"] as Vector2i), d]
		else:
			hands[side] = [base + Vector2i(2, 5), d]
	for s in HELD:
		var part: SpritePart = fig.get(s)
		if not part:
			continue
		var cls := PartData.weapon_class(part.info().get("class", "blade"))
		var wh: String = PartData.weapon_class(fig[&"weapon"].info().get("class", "blade")).get("hand", "r") if fig.has(&"weapon") else "r"
		var side: String = wh if s == &"weapon" else ("l" if wh == "r" else "r")  # the offhand takes the other hand
		var of: Dictionary = wf if s == &"weapon" else f.get("offhand", {})
		var rest: String = cls.get("rest", "nne")
		var orient := String(of.get("orient", rest))
		var px := _held_px(part, rest, orient, cache)
		var h: Array = hands[side]
		held[s] = [PartOps.move(px, (h[0] as Vector2i) - grip), h[1], String(of.get("z", "over")), side]
	var legs := {}
	for side in ["l", "r"]:
		var slot := StringName("leg_" + side)
		var lf: Dictionary = f.get(slot, {})
		var d := PartData.v2(lf.get("d"))
		var n := int(lf.get("lift", 0))
		var part: SpritePart = fig.get(slot)
		if part:
			legs[side] = [PartOps.move(PartOps.lift(_px(part, cache, slot), n, PartOps.fit_knee(int(part.info().get("seams", {}).get("knee", 3)), PartData.delta(body))), _tl(slot, rig)), d]
		var bp: SpritePart = fig.get(&"boots")
		if bp:
			var bpx := _px(bp, cache)
			if side == "r":
				bpx = PartOps.mirror(bpx, int(PartData.slot(&"boots")["size"].x))
			legs[side + "b"] = [PartOps.move(bpx, _tl(&"boots", rig, side == "r")), d - Vector2i(0, n)]
	# layers, bottom to top
	if fig.has(&"back"):
		order.append([PartOps.move(_px(fig[&"back"], cache), _tl(&"back", rig)), td])
	for s in HELD:
		if held.has(s) and held[s][2] == "under":
			order.append([held[s][0], held[s][1]])
	for side in ["l", "r"]:
		if arms.has(side) and arms[side][2] == "under":
			order.append([arms[side][0], arms[side][1]])
	for side in ["l", "r"]:
		for k in [side, side + "b"]:
			if legs.has(k):
				order.append(legs[k])
	if fig.has(&"torso"):
		order.append([PartOps.move(_px(fig[&"torso"], cache, &"torso"), _tl(&"torso", rig)), td])
	var covers := String(fig[&"helmet"].info().get("covers", "hair")) if fig.has(&"helmet") else ""
	for s in [&"head", &"hair", &"helmet"]:
		if not fig.has(s) or (s == &"head" and covers == "full") or (s == &"hair" and covers in ["hair", "full"]):
			continue
		var hp := _head_px(fig[s], hf if hf is Dictionary else {}, cache)
		order.append([PartOps.move(hp[0], _tl(s, rig)), hd + (hp[1] as Vector2i)])
	for side in ["l", "r"]:
		for s in HELD:
			if held.has(s) and held[s][3] == side and held[s][2] != "under":
				order.append([held[s][0], held[s][1]])
		if arms.has(side) and arms[side][2] != "under":
			order.append([arms[side][0], arms[side][1]])
		if fig.has(&"gloves") and hands.has(side) and arms.has(side):
			var gpx := _px(fig[&"gloves"], cache)
			if side == "l":
				gpx = PartOps.mirror(gpx, int(PartData.slot(&"gloves")["size"].x))
			order.append([PartOps.move(gpx, (hands[side][0] as Vector2i) + (PartData.slot(&"gloves")["offset"] as Vector2i)), hands[side][1]])
	var size := PartData.cell(body)
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var o := Vector2i(size / 2, size - 2)
	for layer: Array in order:
		var px: Dictionary = layer[0]
		var d: Vector2i = layer[1]
		for k: Vector2i in px:
			var at: Vector2i = k + d + o
			if at.x >= 0 and at.y >= 0 and at.x < size and at.y < size:
				img.set_pixelv(at, px[k])
			else:
				stats["spill"] = int(stats.get("spill", 0)) + 1
	return img


# One table's frames as images.
func animation_images(table: String, cache := {}) -> Array[Image]:
	var out: Array[Image] = []
	for f: Dictionary in PartData.animation(table).get("frames", []):
		out.append(frame_image(f, cache))
	return out


# The table a unit state plays (attacking: attack.<set>).
func table_for(state: StringName) -> String:
	var a: String = PartData.unit_states().get(String(state), {}).get("animation", "idle")
	return "attack." + attack_set() if a == "attack" else a


func compose(_pose: StringName = &"neutral") -> Image:
	return animation_images("idle")[0]


func signature() -> String:
	var parts := [String(body), attack_set(), str(ramps)]
	var fig := figure()
	for s in SLOT_ORDER:
		parts.append(String(s) + "=" + (fig[s].resource_path if fig.has(s) and not fig[s].resource_path.is_empty() else str(fig[s].get_instance_id()) if fig.has(s) else ""))
	return "|".join(parts)


func frames() -> SpriteFrames:
	var sig := signature()
	if not Engine.is_editor_hint() and _made.has(sig):
		return _made[sig]
	var cache := {}
	var made := {}
	var f := SpriteFrames.new()
	var states := PartData.unit_states()
	for state: String in states:
		var table := table_for(StringName(state))
		var a := PartData.animation(table)
		if not made.has(table):
			var tex: Array[Texture2D] = []
			for img in animation_images(table, cache):
				tex.append(ImageTexture.create_from_image(img))
			made[table] = tex
		if state != "default":
			f.add_animation(state)
		f.set_animation_speed(state, float(a.get("fps", 5.0)))
		f.set_animation_loop(state, bool(a.get("loop", true)) and state != "default")
		var tex: Array = made[table]
		if state == "default":
			f.add_frame(state, tex[int(states[state].get("frame", 0))])
		else:
			for t: Texture2D in tex:
				f.add_frame(state, t)
	for table: String in shown_animations():  # the actions and emotes too, each by its own name (roar), for a game to play by name
		if table.begins_with("attack.") or f.has_animation(table):
			continue
		var a := PartData.animation(table)
		f.add_animation(table)
		f.set_animation_speed(table, float(a.get("fps", 5.0)))
		f.set_animation_loop(table, bool(a.get("loop", true)))
		if not made.has(table):
			var tex: Array[Texture2D] = []
			for img in animation_images(table, cache):
				tex.append(ImageTexture.create_from_image(img))
			made[table] = tex
		for t: Texture2D in made[table]:
			f.add_frame(table, t)
	if not Engine.is_editor_hint():
		_made[sig] = f
	return f


# The animations this figure shows: every table but the attack sets of other weapon classes (its own attack.<set> kept).
func shown_animations() -> Array:
	var out := []
	for a: String in PartData.animations():
		if not a.begins_with("attack.") or a == "attack." + attack_set():
			out.append(a)
	return out


# Every animation of the figure on one sheet, scaled up over a grass tile: one row each (the attack set it plays, not the others).
func sheet(scale := 4, names: Array = []) -> Image:
	if names.is_empty():
		names = shown_animations()
	var cache := {}
	var rows: Array = []
	for n: String in names:
		rows.append(animation_images(n, cache))
	var cell := PartData.cell(body) * scale
	var cols := 1
	for r: Array in rows:
		cols = maxi(cols, r.size())
	var out := Image.create_empty(cell * cols, cell * rows.size(), false, Image.FORMAT_RGBA8)
	out.fill(Color("#5a8f3c"))
	for y in rows.size():
		for x in rows[y].size():
			var img: Image = rows[y][x]
			img.resize(cell, cell, Image.INTERPOLATE_NEAREST)
			out.blend_rect(img, Rect2i(0, 0, cell, cell), Vector2i(x * cell, y * cell))
	return out
