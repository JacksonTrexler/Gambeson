@tool
class_name FolkTreePose
extends RefCounted

# The live part tree's maths (docs/folk/tree.md), apart from any node: a folk pose cut into separate parts, each a drawing of its own
# pixels hung on a joint, and the in-betweens between key poses at whole-pixel steps. FolkTree (folk_tree.gd) shows a cut as Sprite2D
# nodes; render() composites the same layers on the CPU (the parity check against UvFolk.frame, Tests/folk_tree_test.gd).
#
# A cut: {"layers": [{name, node, z, px: {Vector2i (cell pixel): Color}}] in draw order, "joints": {node: Vector2i (cell pixel)}}.
# Each part is skinned alone, as UvFolk.skin skins it inside the whole body (skin_bone is that loop for one bone), so a part keeps the
# pixels the parts over it hide: a limb that swings out from behind the torso is whole. Parts never rotate smoothly: a lean or a limb
# angle is a new drawing sheared by rows (or columns, for a flat bone) as the baked skin does it; a tilt moves a part and the parts it
# carries by whole pixels.

const PARENT := {"pelvis": "", "hip_l": "pelvis", "knee_l": "hip_l", "ankle_l": "knee_l", "hip_r": "pelvis", "knee_r": "hip_r",
	"ankle_r": "knee_r", "torso": "pelvis", "neck": "torso", "head": "neck", "shoulder_l": "torso", "elbow_l": "shoulder_l",
	"wrist_l": "elbow_l", "shoulder_r": "torso", "elbow_r": "shoulder_r", "wrist_r": "elbow_r"}
# bone letter -> [part name, the joint it hangs on]
const BONE := {"u": ["upper_arm_l", "shoulder_l"], "a": ["forearm_l", "elbow_l"], "h": ["hand_l", "wrist_l"],
	"U": ["upper_arm_r", "shoulder_r"], "A": ["forearm_r", "elbow_r"], "H": ["hand_r", "wrist_r"],
	"i": ["thigh_l", "hip_l"], "k": ["shin_l", "knee_l"], "f": ["foot_l", "ankle_l"],
	"I": ["thigh_r", "hip_r"], "K": ["shin_r", "knee_r"], "F": ["foot_r", "ankle_r"],
	"s": ["hips", "pelvis"], "b": ["belt", "pelvis"], "t": ["torso_back", "torso"], "n": ["neck", "neck"]}


# ---- skinning one bone (UvFolk.skin's loop for a single bone; Tests/folk_tree_test.gd checks the merge equals UvFolk.skin) ----
static func skin_bone(bone: Array, Bd: Dictionary, turn: int, skv := Vector2i.ZERO, skt: Variant = null) -> Dictionary:  # skv: a garb robe's skirt cloth size (pose skirt_tex)
	var rc := UvFolk.rects()
	var ch: String = bone[0]
	var A: Array = bone[1]
	var B: Array = bone[2]
	var w0: float = bone[3]
	var w1: float = bone[4]
	var fl: int = bone[5]
	var r: Rect2i = rc[ch]
	var axis := String(UvFolk.R()["letters"][ch].get("axis", "y"))
	var ax: float = A[0]
	var ay: float = A[1]
	var dx: float = float(B[0]) - ax
	var dy: float = float(B[1]) - ay
	var L := sqrt(dx * dx + dy * dy)
	var dix := dx / L if L > 1e-9 else 0.0
	var diy := dy / L if L > 1e-9 else 1.0
	var nx := diy
	var ny := -dix
	var wm := maxf(w0, w1) / 2.0 + 1
	var x0 := int(floor(minf(ax, B[0]) - wm))
	var x1 := int(ceil(maxf(ax, B[0]) + wm))
	var y0 := int(floor(minf(ay, B[1]) - wm))
	var y1 := int(ceil(maxf(ay, B[1]) + wm))
	var steep := absf(dy) >= absf(dx)
	var cap := 0.5 / L if UvFolk.CAPPED.contains(ch) and L > 1e-9 else 0.0
	var corner := float(Bd.get("shoulder_slope", 0)) if ch == "t" else 0.0
	var sg := (1.0 if nx >= 0 else -1.0) if steep else (1.0 if ny >= 0 else -1.0)
	var mine := {}
	if L <= 1e-9:
		mine[Vector2i(int(floor(ax)), int(floor(ay)))] = UvFolk._texel(r, axis, fl, turn, dix, L, w0, w1, 0.0, 0.0, skv, absf(dy))
	elif steep:
		for y in range(y0, y1 + 1):
			var tt := (y + 0.5 - ay) / dy
			if tt < -cap or tt > 1 + cap:
				continue
			var cx := ax + tt * dx
			var w := w0 + (w1 - w0) * minf(tt, 0.9999)
			var lim := w / 2.0 - (corner if tt * L < 1.0 else 0.0)
			for x in range(x0, x1 + 1):
				var off := x + 0.5 - cx
				if absf(off) <= lim:
					mine[Vector2i(x, y)] = UvFolk._texel(r, axis, fl, turn, dix, L, w0, w1, tt * L, off * sg, skv, absf(dy))
	else:
		for x in range(x0, x1 + 1):
			var tt := (x + 0.5 - ax) / dx
			if tt < -cap or tt > 1 + cap:
				continue
			var cy := ay + tt * dy
			var w := w0 + (w1 - w0) * minf(tt, 0.9999)
			for y in range(y0, y1 + 1):
				var off := y + 0.5 - cy
				if absf(off) <= w / 2.0:
					mine[Vector2i(x, y)] = UvFolk._texel(r, axis, fl, turn, dix, L, w0, w1, tt * L, off * sg, skv, absf(dy))
	var s := 0.0
	while s < L:
		var k := Vector2i(int(floor(ax + dix * s)), int(floor(ay + diy * s)))
		if not mine.has(k):
			mine[k] = UvFolk._texel(r, axis, fl, turn, dix, L, w0, w1, s, 0.0, skv, absf(dy))
		s += 0.5
	var rr := int(Bd.get("shoulder_round", 0)) if ch == "u" or ch == "U" else 0
	if rr > 0:
		for k: Vector2i in mine.keys():
			var t3: Vector3i = mine[k]
			var edge := t3.x - r.position.x if ch == "u" else r.position.x + r.size.x - 1 - t3.x
			if (t3.y == r.position.y and edge < mini(rr, r.size.x - 1)) or (t3.y == r.position.y + 1 and edge < mini(rr - 1, r.size.x - 1)):
				mine.erase(k)
	if axis != "y" and (Bd["foot"] as Array).size() > 2:
		var keep := int(ceil(r.size.x * float(Bd["foot"][2]) / float(Bd["foot"][0])))
		for k: Vector2i in mine.keys():
			var t3: Vector3i = mine[k]
			if t3.y == r.position.y and (t3.x - r.position.x if axis == "x" else r.position.x + r.size.x - 1 - t3.x) >= keep:
				mine.erase(k)
	if (fl & UvFolk.SKIRT) != 0 and skt is Array and (skt as Array).size() > 2:  # a torn hem, as UvFolk.skin leaves it out
		for k: Vector2i in mine.keys():
			var t3: Vector3i = mine[k]
			if t3.y >= int(skt[1]) - int(skt[2 + t3.x]):
				mine.erase(k)
		var ks: Array = mine.keys()
		ks.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
		for k: Vector2i in ks:
			if (mine[k] as Vector3i).y >= int(skt[1]) - 3 and not mine.has(k + Vector2i(0, -1)):
				mine.erase(k)
	var gy := int(UvFolk.R()["origin"][1])  # nothing below the ground row
	for k: Vector2i in mine.keys():
		if k.y >= gy:
			mine.erase(k)
	return mine


# The whole body merged from the parts as UvFolk.skin merges them (the neck under the torso's collar row): for the drift check.
static func merged(body: Variant, pose: Dictionary) -> Dictionary:
	var Bd: Dictionary = body if body is Dictionary else UvFolk.R()["bodies"][body]
	var tv: int = (UvFolk.rects()["t"] as Rect2i).position.y
	var out := {}
	var skt: Variant = pose.get("skirt_tex")
	var skv := Vector2i(int(skt[0]), int(skt[1])) if skt is Array else Vector2i.ZERO
	for bone: Array in UvFolk.bones(Bd, pose)[0]:
		var mine := skin_bone(bone, Bd, int(pose.get("turn", 0)), skv, skt)
		if bone[0] == "n":
			for k: Vector2i in mine.keys():
				if out.has(k):
					var o3: Vector3i = out[k]
					if UvFolk.letter_at(o3.x, o3.y) == "t" and o3.y == tv:
						mine.erase(k)
		out.merge(mine, true)
	return out


static func _fl(p: Array) -> Vector2i:
	return Vector2i(int(floor(float(p[0]))), int(floor(float(p[1]))))


# The pose as the figure draws it (a robe's skirt over the legs, as UvFolk.frame adds it).
static func dressed_pose(ctx: Dictionary, pose: Dictionary) -> Dictionary:
	if String(ctx.get("skirt", "")) != "" and not pose.get("skirt"):
		pose = pose.duplicate()
		pose["skirt"] = ctx["skirt"]
		pose["skirt_len"] = ctx.get("skirt_len", "")  # a garb robe's length, flare and skirt cloth (FolkGarb), as frame() adds them
		pose["skirt_w"] = ctx.get("skirt_w", 0)
		if ctx.has("skirt_size"):
			pose["skirt_tex"] = [ctx["skirt_size"].x, ctx["skirt_size"].y] + (ctx.get("skirt_cut", []) as Array)
	return pose


# Texels -> colours through the figure's texture stack, top piece first (UvFolk.frame's dressing). own: each pixel's owner for the
# material tags (the piece's index and the texel), filled when given.
static func _dress(ctx: Dictionary, texels: Dictionary, own: Variant = null) -> Dictionary:
	var texs: Array = ctx["texs"]
	var out := {}
	for k: Vector2i in texels:
		var t3: Vector3i = texels[k]
		for i in range(texs.size() - 1, -1, -1):
			if (t3.z & UvFolk.SKIRT) != 0 and i != int(ctx.get("skirt_i", -1)):
				continue
			var t: Image = ctx["skirt_img"] if (t3.z & UvFolk.SKIRT) != 0 and ctx.has("skirt_img") else texs[i]  # a garb robe's skirt cloth
			if t3.x < t.get_width() and t3.y < t.get_height() and t.get_pixel(t3.x, t3.y).a8 > 0:
				var c := t.get_pixel(t3.x, t3.y)
				if (t3.z & UvFolk.SHADE) != 0:
					c = UvFolk.shade(ctx, c)
				out[k] = c
				if own != null:
					own[k] = Vector3i(i, t3.x, t3.y)
				break
	return out


static func _layer(name: String, node: String, px: Dictionary, rank: Variant = null, extra := {}) -> Dictionary:
	var L := {"name": name, "node": node, "px": px, "rank": rank}
	L.merge(extra)
	return L


# One pose cut into parts. pose: a full folk pose (UvFolk.pose_of); sub: look, eyes, grip, gleam, weapon (as UvFolk.frame takes).
static func cut(fig: Dictionary, ctx: Dictionary, pose: Dictionary, sub := {}) -> Dictionary:
	var Rg := UvFolk.R()
	var O := Vector2i(int(Rg["origin"][0]), int(Rg["origin"][1]))
	pose = dressed_pose(ctx, pose)
	var Bd := FolkBuild.body_of(fig)
	var ba := UvFolk.bones(Bd, pose)
	var fr: Dictionary = ba[1]
	var turn_i := int(pose.get("turn", 0))
	var layers: Array = []
	var joints := {}
	# the joints, from the bones' float ends (each the pixel it falls in)
	for bone: Array in ba[0]:
		var ch: String = bone[0]
		match ch:
			"s":
				if (bone[5] & UvFolk.SKIRT) == 0:
					joints["pelvis"] = _fl(bone[1])
			"b": joints["torso"] = _fl(bone[1])
			"n": joints["neck"] = _fl(bone[2])
			"u": joints["shoulder_l"] = _fl(bone[1]); joints["elbow_l"] = _fl(bone[2])
			"a": joints["wrist_l"] = _fl(bone[2])
			"U": joints["shoulder_r"] = _fl(bone[1]); joints["elbow_r"] = _fl(bone[2])
			"A": joints["wrist_r"] = _fl(bone[2])
			"i": joints["hip_l"] = _fl(bone[1]); joints["knee_l"] = _fl(bone[2])
			"k": joints["ankle_l"] = _fl(bone[2])
			"I": joints["hip_r"] = _fl(bone[1]); joints["knee_r"] = _fl(bone[2])
			"K": joints["ankle_r"] = _fl(bone[2])
	var over: bool = pose.get("over", false) or sub.get("weapon", "") == "over"
	var grip := int(sub.get("grip", 0))
	var look := String(sub.get("look", "")) if sub.get("look", "") else String(pose.get("look", ""))
	var neck := O + PartData.v2(fr["neck"]) + (UvFigure.look(look) if look != "" else Vector2i.ZERO)
	var tilt: Variant = pose.get("tilt")
	if tilt != null:
		neck += UvFolk._tilt_offset(int(tilt))
	var turn := clampi(turn_i, -2, 2)
	neck.x += signi(turn)
	joints["head"] = neck
	# the hair's strands behind the body
	var hparts: Array = []
	if not (ctx["hair"] as Dictionary).is_empty() and ctx.has("hair_parts"):
		var ha: Vector2i = ctx["hair_at"]
		var hj: Variant = FolkMaterials.hair_of(fig, ctx, pose, FolkMaterials.HAIR)
		if ctx.has("hair_side"):
			hj = FolkHair.motion(hj, ctx["hair_side"])  # its own stiffness
		var eh := (ctx["head_at"] as Vector2i).y + (ctx["eye_at"] as Vector2i).y - ha.y
		var parts: Array = ctx["hair_parts"]
		hparts = [parts[0], UvFolk.jostle(parts[1], null, hj, eh), UvFolk.jostle(parts[2], null, hj, eh), neck + ha]
		if ctx.has("hair_side") and int((ctx["hair_side"] as Dictionary).get("sway", 0)) > 0:  # curls swaying with the motion (FolkHair.sway_curls)
			hparts[1] = FolkHair.sway_curls(hparts[1], pose, ctx["hair_side"])
			hparts[2] = FolkHair.sway_curls(hparts[2], pose, ctx["hair_side"])
		layers.append(_layer("hair_back", "head", _moved(hparts[1], hparts[3]), null, {"src": FolkMaterials.HAIR, "ref": neck}))
	# the weapon, under the body unless held over it
	var wlayer := {}
	if fig.get("weapon"):  # the main hand's item (docs/folk/runtime.md: any item, either hand)
		var cache: Dictionary = ctx["weapon"]
		if not cache.has("hand"):
			cache["hand"] = FolkItems.main_hand(fig)
		var hand: Array = fr[String(cache["hand"])]
		var g := 0 if FolkItems.upright(fig["weapon"]) else posmod(int(hand[2]) + grip, 16)  # a symbol, an orb, a tome held upright
		if not cache.has(g):
			cache[g] = UvFigure.weapon(fig["weapon"], g, ctx["chosen"])[0]
		var side := String(cache["hand"]).substr(5)
		var wpx := slid(fig["weapon"], _moved(cache[g], O + Vector2i(int(hand[0]), int(hand[1]))), g, O + Vector2i(int(hand[0]), int(hand[1])), fig)
		wlayer = _layer("weapon", "wrist_" + side, wpx, null, {"src": FolkMaterials.WEAPON, "ref": Vector2i.ZERO, "item": "main"})
		if not over:
			layers.append(wlayer)
	# the body's parts in the skin's order
	var tv: int = (UvFolk.rects()["t"] as Rect2i).position.y
	var skt: Variant = pose.get("skirt_tex")
	var skv := Vector2i(int(skt[0]), int(skt[1])) if skt is Array else Vector2i.ZERO
	if not ctx.has("_skins"):
		ctx["_skins"] = {}
	var skins: Dictionary = ctx["_skins"]  # a bone's dressed pixels by its exact ends, widths and flags (an emote's lean leaves the legs' own)
	for bone: Array in ba[0]:
		var ch: String = bone[0]
		var nm: String = BONE[ch][0]
		var node: String = BONE[ch][1]
		if (bone[5] & UvFolk.SKIRT) != 0:
			nm = "skirt"
		var sid := [bone, turn_i, skt]
		var sk := sid.hash()
		var dressed: Variant = skins.get(sk)
		if dressed != null and dressed[6] != sid:
			dressed = null  # (another bone's hash: drawn anew, kept in its place)
		if dressed == null:
			var texels := skin_bone(bone, Bd, turn_i, skv, skt)
			var bown := {}
			var px := _dress(ctx, texels, bown)
			var rk: Variant = null
			for k: Vector2i in texels:
				var t3: Vector3i = texels[k]
				rk = UvFolk.rank_of(UvFolk.letter_at(t3.x, t3.y), t3.z)
				break
			var collar := {}
			if ch == "t":
				for k: Vector2i in texels:
					if (texels[k] as Vector3i).y == tv and px.has(k):
						collar[k] = px[k]
			if skins.size() >= int(FolkLive.of(&"skins_max")):
				skins.clear()
			dressed = [px, bown, rk, collar, {}, {}, sid]  # then the tree's texture of each, made once (FolkTree._texture: tex_of); the bone
			skins[sk] = dressed
		layers.append(_layer(nm, node, dressed[0], dressed[2], {"trunk": ch == "t" or ch == "b" or ch == "s", "gloves": (bone[5] & 15) == UvFigure.GLOVES, "own": dressed[1], "tex_of": dressed[4]}))
		if ch == "t":  # the torso sandwich: its collar (top texel row) goes over the neck
			layers.append(_layer("torso_front", "torso", dressed[3], dressed[2], {"trunk": true, "own": dressed[1], "tex_of": dressed[5]}))
	_attach(fig, ctx, joints, layers)  # small parts riding a joint (a wing at each heel of winged boots)
	# move the collar over the neck: it was put right after the torso's back
	for i in layers.size():
		if layers[i]["name"] == "torso_front":
			var c: Dictionary = layers[i]
			layers.remove_at(i)
			for j in layers.size():
				if layers[j]["name"] == "neck":
					layers.insert(j + 1, c)
					break
			break
	# the head's layers
	var head_layers: Array = []  # UvFolk.head_stack's layers, renamed [name, pixels, top-left, owner]
	for hl: Array in UvFolk.head_stack(fig, ctx, pose, sub, neck, turn, hparts):
		head_layers.append([hl[3], hl[0], hl[1], hl[2]])
	FolkFaces.head_layers(fig, ctx, pose, turn, head_layers)  # eyes' bags, dirt, the face's blood; a wrapped circlet (folk_faces.gd)
	var head_start := layers.size()
	for hl: Array in head_layers:
		var lpx: Dictionary = hl[1]
		if ctx.has("helm_cut") and hl[0] != "helm":  # under a seated helmet: the head, hair and eyes stop at its brim
			var cutr: int = neck.y + int(ctx["helm_cut"])
			var kept := {}
			for k: Vector2i in lpx:
				if k.y + (hl[2] as Vector2i).y >= cutr:
					kept[k] = lpx[k]
			lpx = kept
		layers.append(_layer(hl[0], "head", _moved(lpx, hl[2]), 3, {"src": hl[3], "ref": neck}))
	# shading: the torso's edge columns and each part's faint line on the part beneath, as overlays on the part they darken
	var shade := shading(ctx, layers)
	var placed: Array = []
	for i in layers.size():
		if i == head_start:
			if shade.has("chin"):
				placed.append(_layer("chin_shadow", "head", shade["chin"]))
		placed.append(layers[i])
		var nm: String = layers[i]["name"]
		if shade.has(nm) and nm != "chin":
			placed.append(_layer(nm + ":shade", layers[i]["node"], shade[nm]))
	if head_start >= layers.size() and shade.has("chin"):
		placed.append(_layer("chin_shadow", "head", shade["chin"]))
	if not wlayer.is_empty() and over:
		placed.append(wlayer)
		for i in layers.size():  # the hands grip the weapon: their pixels on top (unshaded, as UvFolk.frame puts them back)
			var L: Dictionary = layers[i]
			if L.get("gloves", false):
				var top := {}
				for k: Vector2i in L["px"]:
					if _top_body(layers, k) == i:
						top[k] = L["px"][k]
				placed.append(_layer(String(L["name"]) + ":grip", L["node"], top, null, {"own": L["own"]}))
	_offhand(fig, ctx, fr, O, pose, layers, placed)  # the near hand's item (as FolkGrip.offhand draws it in UvFolk.frame)
	if FolkMaterials.owners(fig, ctx) != null:  # material tags: what they change over the whole, on the part that shows there
		placed.append_array(_materials(fig, ctx, pose, sub, placed))
	if fig.get("part_tags"):  # tags on the tree's parts, inherited by their children (docs/folk/runtime.md)
		placed.append_array(_part_tags(fig, ctx, pose, sub, placed))
	if sub.get("gleam", false) or pose.get("gleam", false):
		placed.append(_layer("gleam", "wrist_r", _gleam(fig, ctx, fr, O, grip)))
	if sub.get("shine") != null:  # a flourish's glint or gleam on the items tagged so (docs/folk/combat.md)
		placed.append_array(FolkCombat.shine(fig, ctx, fr, O, sub, placed))
	if pose.get("energy") or pose.get("fx"):  # a pose's magic energy (FolkCompose.energy over the whole), on the parts nearest it
		placed.append_array(_energy(fig, ctx, fr, O, pose, sub, placed))
	FolkFaces.body_layers(fig, ctx, pose, placed)  # blood running on bare skin (folk_faces.gd)
	var lights: Array = FolkLight.cut_hook(fig, placed) if fig.get("part_tags") or fig.get("material_tags") else []  # lighting tags: glowing layers, auras, lights (folk_light.gd)
	for i in placed.size():
		placed[i]["z"] = i
	return {"layers": placed, "joints": joints, "pose": pose, "lights": lights}


# Attachments (docs/folk/runtime.md): a texture piece's sidecar "attach": [{part, joint, at}] puts the part (its own "joint" pixel)
# at that joint plus at, on that joint, so it moves with it: joint "ankle", "knee", "wrist", "elbow", "hip" or "shoulder" means both
# sides (the near one, _r, over its limb; the far one, _l, behind the far limb), or a side's own joint name (ankle_l) or head/torso/pelvis.
# Only the live tree draws them (the baked frames have no place for a part past the body's texels).
static func _attach(fig: Dictionary, ctx: Dictionary, joints: Dictionary, layers: Array) -> void:
	if not ctx.has("_attach"):
		var list: Array = []
		for t: String in fig.get("textures", []):
			for a: Dictionary in UvFigure.part(t).info().get("attach", []):
				var px := UvFigure.dressed(String(a["part"]), ctx["chosen"])
				var j := PartData.v2(UvFigure.part(String(a["part"])).info().get("joint", [0, 0]))
				var names: Array = [String(a["joint"])]
				if String(a["joint"]) in ["ankle", "knee", "wrist", "elbow", "hip", "shoulder"]:
					names = [String(a["joint"]) + "_l", String(a["joint"]) + "_r"]
				for n: String in names:
					list.append({"name": "attach:%s@%s" % [String(a["part"]).get_file().get_basename(), n], "joint": n, "px": px, "at": PartData.v2(a.get("at", [0, 0])) - j})
		ctx["_attach"] = list
	for a: Dictionary in ctx["_attach"]:
		var n := String(a["joint"])
		if not joints.has(n):
			continue
		var L := _layer(String(a["name"]), n, _moved(a["px"], (joints[n] as Vector2i) + (a["at"] as Vector2i)))
		var limb := {"ankle_l": "foot_l", "knee_l": "shin_l", "hip_l": "thigh_l", "wrist_l": "hand_l", "elbow_l": "forearm_l", "shoulder_l": "upper_arm_l",
			"ankle_r": "foot_r", "knee_r": "shin_r", "hip_r": "thigh_r", "wrist_r": "hand_r", "elbow_r": "forearm_r", "shoulder_r": "upper_arm_r"}
		var at := layers.size()
		var far := n.ends_with("_l")
		for i in layers.size():  # the far side's under its whole limb, the near side's over its limb's last part
			var nm := String(layers[i]["name"])
			if far and nm == String(limb.get(n, "")).replace("foot", "thigh").replace("shin", "thigh").replace("hand", "upper_arm").replace("forearm", "upper_arm"):
				at = i
				break
			if not far and nm == String(limb.get(n, "")):
				at = i + 1
		layers.insert(at, L)


# An item's pixels (placed in the cell) slid toward its far end, a pixel at a time, until none is below the ground row, when its lowest
# went two or more rows under it on a body shorter than the one it was drawn for (its sidecar's "body": a staff on a halfling, the hand
# lower down the shaft); only while the hand still holds the item (one of its pixels within a pixel of the hand). Items without "slide"
# in the catalogue, and any on a body as tall as theirs, as drawn (a medium staff's butt goes into the ground as it always has).
static func slid(path: Variant, px: Dictionary, g: int, hand: Vector2i, fig: Dictionary = {}) -> Dictionary:
	if px.is_empty() or not FolkItems.entry(path).get("slide", false) or fig.is_empty():
		return px
	var drawn: Dictionary = (UvFolk.R()["bodies"] as Dictionary).get(String(FolkGrip.side(FolkItems._rel(path)).get("body", "medium")), {})
	if drawn.is_empty() or _height(FolkBuild.body_of(fig)) >= _height(drawn):
		return px
	var gy := int(UvFolk.R()["origin"][1])
	var low := -999
	for k: Vector2i in px:
		low = maxi(low, k.y)
	if low <= gy + 1:
		return px
	var far := Vector2i.ZERO  # the item's far end above the hand: the direction the hand slides it
	var best := -1
	for k: Vector2i in px:
		var q := k - hand
		if q.y < 0 and q.x * q.x + q.y * q.y > best:
			best = q.x * q.x + q.y * q.y
			far = q
	if best <= 0:
		return px
	var tx := float(far.x) / sqrt(float(best))
	var ty := float(far.y) / sqrt(float(best))
	for n in range(1, 13):
		var d := Vector2i(UvFolk.rnd(tx * n), UvFolk.rnd(ty * n))
		if low + d.y > gy:
			continue
		var held := false
		for k: Vector2i in px:
			var q := k + d - hand
			if absi(q.x) <= 1 and absi(q.y) <= 1:
				held = true
				break
		if not held:
			return px
		return _moved(px, d)
	return px


static func _height(B: Dictionary) -> float:
	return float(B["leg"][0]) + float(B["leg"][1]) + float(B["torso"][0]) + float(B["neck"][0])


# The off hand's item as a layer on the near wrist, drawn as FolkGrip.offhand draws it: at its turn (FolkItems.off_turn), over the body
# with the near hand's fingers round its handle (a shield covers the hand); under everything (only where nothing is drawn) while the near
# arm is behind. layers: the body and head layers (for the fingers); placed: the layers so far, added to.
static func _offhand(fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, pose: Dictionary, layers: Array, placed: Array) -> void:
	if not FolkGrip.offhand_drawn(fig):
		return
	var page := String((FolkGrip.side(fig["offhand"]).get("pages", {}) as Dictionary).get(String(pose.get("book", "")), ""))  # an open tome's page
	var key := "offhand:" + page if page != "" else "offhand"
	if not ctx.has(key):
		ctx[key] = UvFigure.weapon(page if page != "" else String(fig["offhand"]), FolkItems.off_turn(fig), ctx["chosen"])[0]
	var at := o + Vector2i(int(fr["hand_l"][0]), int(fr["hand_l"][1]))
	if FolkGrip.allowed(fig).size() == 2:
		at += PartData.v2(FolkGrip.side(fig["offhand"]).get("nudge_half", [0, 0]))
	var px := slid(fig["offhand"], _moved(ctx[key], at), FolkItems.off_turn(fig), at, fig)
	var L := _layer("offhand", "wrist_l", px, null, {"item": "off", "src": FolkMaterials.WEAPON, "ref": at, "no_own": true})
	if "al" in (pose.get("back", []) as Array):
		placed.insert(0, L)  # only where nothing else is drawn
		return
	placed.append(L)
	if FolkItems.hold_name(fig["offhand"]) == "cover":
		return
	for i in layers.size():  # the near hand's fingers round its handle (the hands' pixels on top, as UvFolk.frame puts them back)
		var H: Dictionary = layers[i]
		if not H.get("gloves", false):
			continue
		var top := {}
		for k: Vector2i in H["px"]:
			if absi(k.x - at.x) <= 2 and absi(k.y - at.y) <= 2 and _top_body(layers, k) == i:
				top[k] = H["px"][k]
		if not top.is_empty():
			placed.append(_layer(String(H["name"]) + ":fingers", H["node"], top, null, {"own": H["own"]}))


# A pose's energy (FolkCompose.energy over the composite: its stamps and the light it throws on what's beside it) as overlay layers, one
# per joint of the part nearest each changed pixel.
static func _energy(fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, pose: Dictionary, sub: Dictionary, placed: Array) -> Array:
	var cell := int(UvFolk.R()["cell"])
	var img := Image.create_empty(cell, cell, false, Image.FORMAT_RGBA8)
	var node_at := {}
	for L: Dictionary in placed:
		UvFigure.put(img, L["px"], Vector2i.ZERO)
		for k: Vector2i in L["px"]:
			if k.x >= 0 and k.y >= 0 and k.x < cell and k.y < cell:
				node_at[k] = L["node"]
	var before := img.duplicate() as Image
	FolkCompose.energy(img, fig, ctx, fr, o, pose, sub)
	var by := {}
	for y in cell:
		for x in cell:
			var c := img.get_pixel(x, y)
			if c.a8 > 0 and c.to_rgba32() != before.get_pixel(x, y).to_rgba32():
				var k2 := Vector2i(x, y)
				var nd := String(node_at[k2]) if node_at.has(k2) else (_nearest(node_at, k2) if not node_at.is_empty() else "pelvis")
				if not by.has(nd):
					by[nd] = {}
				by[nd][Vector2i(x, y)] = c
	var out: Array = []
	var nodes: Array = by.keys()
	nodes.sort()
	for nd: String in nodes:
		out.append(_layer("energy@" + nd, nd, by[nd]))
	return out


# The material tags' changes (FolkMaterials.apply over the composite, with each pixel's owner as UvFolk.frame records it), as overlay
# layers on top, one per joint of the part that shows under each changed pixel. A pixel a tag clears stays (an overlay cannot clear).
static func _materials(fig: Dictionary, ctx: Dictionary, pose: Dictionary, sub: Dictionary, placed: Array) -> Array:
	var cell := int(UvFolk.R()["cell"])
	var img := Image.create_empty(cell, cell, false, Image.FORMAT_RGBA8)
	var own := {}
	var node_at := {}
	for L: Dictionary in placed:
		UvFigure.put(img, L["px"], Vector2i.ZERO)
		var nm := String(L["name"])
		if nm.ends_with(":shade") or nm == "chin_shadow":
			continue
		for k: Vector2i in L["px"]:
			if k.x < 0 or k.y < 0 or k.x >= cell or k.y >= cell:
				continue
			node_at[k] = L["node"]
			if L.has("own"):
				if (L["own"] as Dictionary).has(k):
					own[k] = L["own"][k]
			elif L.has("src") and not L.get("no_own", false):  # (the off-hand item owns nothing here, as in UvFolk.frame; part tags own it)
				var ref: Vector2i = L["ref"]
				own[k] = Vector3i(int(L["src"]), k.x - ref.x, k.y - ref.y)
	var before := img.duplicate() as Image
	FolkMaterials.apply(img, fig, ctx, pose, sub, own)
	var by := {}
	for y in cell:
		for x in cell:
			var c := img.get_pixel(x, y)
			if c.a8 > 0 and c.to_rgba32() != before.get_pixel(x, y).to_rgba32():
				var k2 := Vector2i(x, y)
				var nd := String(node_at[k2]) if node_at.has(k2) else _nearest(node_at, k2)
				if not by.has(nd):
					by[nd] = {}
				by[nd][Vector2i(x, y)] = c
	var out: Array = []
	var nodes: Array = by.keys()
	nodes.sort()
	for nd: String in nodes:
		out.append(_layer("materials@" + nd, nd, by[nd]))
	return out


# The part tags' material and effect tags (FolkRuntime.part_tags, inherited), each group of parts that resolves to the same tags drawn
# by FolkMaterials.apply as if the figure tagged "*" with them, over those parts' pixels alone: overlay layers "ptags@<joint>".
static func _part_tags(fig: Dictionary, ctx: Dictionary, pose: Dictionary, sub: Dictionary, placed: Array) -> Array:
	var T := FolkRuntime.part_tags(fig)
	if T.is_empty():
		return []
	var known := FolkMaterials.names()
	var groups := {}  # tag list (as text) -> [tags, {part: true}]
	for part: String in T:
		var tl: Array = []
		var ks: Array = (T[part] as Dictionary).keys()
		ks.sort()
		for nm: String in ks:
			if known.has(nm):
				tl.append(FolkRuntime.tag_text(nm, String(T[part][nm])))
		if tl.is_empty():
			continue
		var key := ",".join(PackedStringArray(tl))
		if not groups.has(key):
			groups[key] = [tl, {}]
		groups[key][1][part] = true
	if groups.is_empty():
		return []
	var cell := int(UvFolk.R()["cell"])
	var base := Image.create_empty(cell, cell, false, Image.FORMAT_RGBA8)
	var node_at := {}
	var part_at := {}
	var own_all := {}
	for L: Dictionary in placed:
		UvFigure.put(base, L["px"], Vector2i.ZERO)
		var nm := String(L["name"])
		if nm.ends_with(":shade") or nm == "chin_shadow" or nm.begins_with("materials@"):
			continue
		for k: Vector2i in L["px"]:
			if k.x < 0 or k.y < 0 or k.x >= cell or k.y >= cell:
				continue
			node_at[k] = L["node"]
			part_at[k] = FolkRuntime.layer_part(L)
			if L.has("own") and (L["own"] as Dictionary).has(k):
				own_all[k] = L["own"][k]
			elif L.has("src"):
				var ref: Vector2i = L["ref"]
				own_all[k] = Vector3i(int(L["src"]), k.x - ref.x, k.y - ref.y)
			else:
				own_all.erase(k)
	if not ctx.has("_ptags"):
		ctx["_ptags"] = {}
	var out := {}
	var gk: Array = groups.keys()
	gk.sort()
	for key: String in gk:
		var parts: Dictionary = groups[key][1]
		var own := {}
		for k: Vector2i in own_all:
			if parts.has(part_at.get(k, "")):
				own[k] = own_all[k]
		if own.is_empty():
			continue
		if not (ctx["_ptags"] as Dictionary).has(key):  # a figure tagged "*" with these, its own material state
			var f2 := fig.duplicate()
			f2["material_tags"] = {"*": groups[key][0]}
			var c2 := ctx.duplicate()
			c2.erase("_mt")
			ctx["_ptags"][key] = [f2, c2]
		var img := base.duplicate() as Image
		FolkMaterials.apply(img, ctx["_ptags"][key][0], ctx["_ptags"][key][1], pose, sub, own)
		for y in cell:
			for x in cell:
				var c := img.get_pixel(x, y)
				if c.a8 > 0 and c.to_rgba32() != base.get_pixel(x, y).to_rgba32():
					var k2 := Vector2i(x, y)
					var nd := String(node_at[k2]) if node_at.has(k2) else _nearest(node_at, k2)
					if not out.has(nd):
						out[nd] = {}
					out[nd][k2] = c
	var res: Array = []
	var nodes: Array = out.keys()
	nodes.sort()
	for nd: String in nodes:
		res.append(_layer("ptags@" + nd, nd, out[nd]))
	return res


# The joint of the drawn pixel nearest k (a material's drip or a fabric's sway beside the part it came from).
static func _nearest(node_at: Dictionary, k: Vector2i) -> String:
	var best := 1 << 30
	var out := "pelvis"
	var ks: Array = node_at.keys()
	ks.sort_custom(UvFolk._yx)
	for q: Vector2i in ks:
		var d := absi(q.x - k.x) + absi(q.y - k.y)
		if d < best:
			best = d
			out = node_at[q]
	return out


static func _moved(px: Dictionary, at: Vector2i) -> Dictionary:
	var out := {}
	for k: Vector2i in px:
		out[k + at] = px[k]
	return out


# The index of the topmost body part (a layer with a rank under 3) that draws pixel k, or -1.
static func _top_body(layers: Array, k: Vector2i) -> int:
	for i in range(layers.size() - 1, -1, -1):
		var L: Dictionary = layers[i]
		if L.get("rank") != null and float(L["rank"]) < 3 and (L["px"] as Dictionary).has(k):
			return i
	return -1


# UvFolk.shaded over the composite: {layer name: {pixel: Color}} for the pixels each part's overlay darkens, and "chin" for the chin's
# shadow in the gap below it.
static func shading(ctx: Dictionary, layers: Array) -> Dictionary:
	var cell := int(UvFolk.R()["cell"])
	var rank := {}
	var owner := {}
	var cur := {}
	var trunk := {}
	for L: Dictionary in layers:
		if L.get("rank") == null:
			for k: Vector2i in L["px"]:
				cur[k] = L["px"][k]
			continue
		for k: Vector2i in L["px"]:
			if k.x < 0 or k.y < 0 or k.x >= cell or k.y >= cell:
				continue
			rank[k] = float(L["rank"])
			owner[k] = L["name"]
			cur[k] = L["px"][k]
			if L.get("trunk", false):
				trunk[k] = true
			else:
				trunk.erase(k)
	var out := {}  # (each pixel's shade reads only its neighbours' ranks: any order gives the same pixels, so the keys go unsorted)
	for k: Vector2i in trunk:
		if not trunk.has(k - Vector2i(1, 0)) or not trunk.has(k + Vector2i(1, 0)):
			out[k] = UvFolk.shade(ctx, cur[k])
	for k: Vector2i in rank:
		var r := float(rank[k])
		if r < 3 and float(rank.get(k - Vector2i(0, 1), -9)) > r:
			out[k] = UvFolk.dim(out.get(k, cur[k]))
	var chin := {}
	for k: Vector2i in rank:
		var q := k + Vector2i(0, 1)
		if float(rank[k]) == 3 and not rank.has(q) and q.y < cell and (float(rank.get(q - Vector2i(1, 0), 9)) < 3 or float(rank.get(q + Vector2i(1, 0), 9)) < 3):
			out[q] = UvFolk.dim(UvFolk.dim(cur[k]))
			chin[q] = true
	var by := {}
	for k: Vector2i in out:
		var nm: String = "chin" if chin.has(k) else String(owner[k])
		if not by.has(nm):
			by[nm] = {}
		by[nm][k] = out[k]
	return by


static func _gleam(fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, more: int) -> Dictionary:
	var tip := o + Vector2i(int(fr["hand_r"][0]), int(fr["hand_r"][1]))
	if fig.get("weapon"):
		var hand: Array = fr[String(ctx["weapon"]["hand"])]
		var wpx: Dictionary = ctx["weapon"].get(0 if FolkItems.upright(fig["weapon"]) else posmod(int(hand[2]) + more, 16), {})
		var far := Vector2i.ZERO
		var best := -1
		for k: Vector2i in wpx:
			var l2 := k.x * k.x + k.y * k.y
			if l2 > best or (l2 == best and (k.x > far.x or (k.x == far.x and k.y > far.y))):
				best = l2
				far = k
		tip = o + Vector2i(int(hand[0]), int(hand[1])) + far
	return {tip: UvFolk.GLEAM[0], tip + Vector2i.LEFT: UvFolk.GLEAM[1], tip + Vector2i.RIGHT: UvFolk.GLEAM[1],
		tip + Vector2i.UP: UvFolk.GLEAM[1], tip + Vector2i.DOWN: UvFolk.GLEAM[1]}


# A cut's layers put down in order into one cell image, each moved by its joint's nudge and its parents' (whole pixels).
static func render(c: Dictionary, nudges := {}) -> Image:
	var cell := int(UvFolk.R()["cell"])
	var img := Image.create_empty(cell, cell, false, Image.FORMAT_RGBA8)
	for L: Dictionary in c["layers"]:
		UvFigure.put(img, L["px"], nudge_of(String(L["node"]), nudges))
	return img


# A joint's whole-pixel nudge with every nudge of the joints that carry it.
static func nudge_of(node: String, nudges: Dictionary) -> Vector2i:
	var d := Vector2i.ZERO
	while node != "":
		d += nudges.get(node, Vector2i.ZERO) as Vector2i
		node = String(PARENT.get(node, ""))
	return d


# ---- in-betweens ----
# The key poses of a figure's animation, each as UvFolk.pose_of gives it (species, build response, wind, modifiers).
static func keys(fig: Dictionary, anim: String) -> Dictionary:
	var style := UvFolk.style_of(fig)
	var A := UvFolk.played(style, UvFolk.weapon_set(fig, StringName(String(fig.get("held", "")))))
	var a: Dictionary = A.get(anim, A.get("idle", {}))
	var out: Array = []
	for k in (a.get("frames", [{}]) as Array).size():
		out.append(UvFolk.pose_of(fig, {"a": anim, "k": k}))
	return {"fps": float(a.get("fps", 8)), "loop": bool(a.get("loop", false)), "poses": out}


static func _lerp(a: float, b: float, t: float) -> float:
	return a + (b - a) * t


# The pose t of the way (0 < t < 1) from key pose a to b, at whole-pixel steps: each elbow, wrist, knee and ankle moves along the
# whole-pixel path from where it is in a to where it is in b (relative to the joint above it), and the bone points at that pixel, so a
# limb steps a pixel at a time and never wobbles back; held keys (look, eyes, the head's turn and tilt, hair) keep a's drawing until b.
# memo: a look's own dictionary (FolkTree's, shared by its trees) keeping each key pose's limb joints and head pixel between calls (the
# in-betweens of one span, and the spans either side of a key, solve from the same two keys).
static func inbetween(fig: Dictionary, a: Dictionary, b: Dictionary, t: float, memo := {}) -> Dictionary:
	if t <= 0.0:
		return a
	if t >= 1.0:
		return b
	var out := a.duplicate(true)  # a key only b has (a turn, a tilt, the hair's bounce) waits for b as the rest of a's held keys do
	for k: String in ["lean", "w"]:  # (review-11: taken from b at once, a head turned and tilted for one frame, then went back)
		if a.has(k) and b.has(k) and a[k] != null and b[k] != null:
			out[k] = _lerp(float(a[k]), float(b[k]), t)
	if a.has("hunch") or b.has("hunch"):
		out["hunch"] = _lerp(float(a.get("hunch", 0)), float(b.get("hunch", 0)), t)
	for k: String in ["x", "air"]:  # to the sub-pixel: the body's whole-pixel step falls where its own path crosses it, with the lean's turn
		out[k] = _lerp(float(a.get(k, 0)), float(b.get(k, 0)), t)  # of the hips (rounded first, a hip stepped back for a frame); air: _settle
	for k: String in UvFolk.LIMBS:
		var va: Array = a.get(k, [0, 0])
		var vb: Array = b.get(k, [0, 0])
		var v: Array = []
		for i in maxi(va.size(), vb.size()):
			var x0 := float(va[i]) if i < va.size() else (1.0 if i >= 2 else 0.0)
			var x1 := float(vb[i]) if i < vb.size() else (1.0 if i >= 2 else 0.0)
			if i < 2:
				x1 = _near(x0, x1)
			v.append(_lerp(x0, x1, t))
		out[k] = v
	# the joints at whole-pixel steps
	var Bd := FolkBuild.body_of(fig)
	var KA := _key_joints(Bd, a, memo)
	var KB := _key_joints(Bd, b, memo)
	var JA: Dictionary = KA[0]
	var JB: Dictionary = KB[0]
	_settle(Bd, out, JA, JB, t)
	var cur := [null]  # the limbs' joints as out has them now (_chain_joints of out), kept while out stays as it is
	for k: String in ["ll", "lr", "al", "ar"]:
		_step_joint(Bd, out, a, b, JA, JB, k, 0, t, cur)
		var kept: Array = out[k]
		if _step_joint(Bd, out, a, b, JA, JB, k, 1, t, cur):
			continue
		if cur[0] == null:
			cur[0] = _chain_joints(Bd, out)
		var C: Array = cur[0][k]  # the far joint can't reach its pixel from here: the upper bone turned, within the middle
		var knee: Vector2i = _fl(C[1])  # joint's own pixel, the nearest degree from which it can (a foot lifted a pixel); a bone is its
		var L1 := Vector2(float(C[1][0]) - float(C[0][0]), float(C[1][1]) - float(C[0][1])).length()  # root plus its direction times its
		var L2 := Vector2(float(C[2][0]) - float(C[1][0]), float(C[2][1]) - float(C[1][1])).length()  # length (UvFolk._leg, _arm)
		var pa: Vector2i = _fl(JA[k][2])
		var pb: Vector2i = _fl(JB[k][2])
		var tgt := Vector2i(UvFolk.rnd(_lerp(pa.x, pb.x, t)), UvFolk.rnd(_lerp(pa.y, pb.y, t)))
		var l0 := float(kept[1])
		var done := false
		for i in range(1, 25):
			var u := float(kept[0]) + float((i + 1) / 2) * (1.0 if i % 2 == 1 else -1.0)
			var kn := UvFolk.add(C[0], UvFolk.dv(u), L1)
			if _fl(kn) != knee:
				continue
			for j in 41:
				var l := l0 + float((j + 1) / 2) * (1.0 if j % 2 == 1 else -1.0)
				if _fl(UvFolk.add(kn, UvFolk.dv(l), L2)) != tgt:
					continue
				var v: Array = kept.duplicate()
				v[0] = u
				v[1] = l
				var trial := out.duplicate()
				trial[k] = v
				var JF := _chain_joints(Bd, trial)
				var JT: Array = JF[k]
				if _fl(JT[1]) == knee and _fl(JT[2]) == tgt:
					out[k] = v
					cur[0] = JF
					done = true
				break
			if done:
				break
	var JO: Dictionary = cur[0] if cur[0] != null else _chain_joints(Bd, out)
	var pinned := float(JO["ll"][0][1])  # the pin kept as an offset from the ground's height, so a live effect over
	out.erase("body_y")  # the in-between (an emote's air, a knee bend: pose_plus) moves it as it moves a key (review-11)
	var bo := UvFolk.bones(Bd, out)
	out["body_dy"] = pinned - float(_chain_of(bo[0])["ll"][0][1])
	var ha: Vector2i = KA[1]  # the head on the pixel t of the way: it keeps a's look and tilt till b, but rides the body as it moves
	var hb: Vector2i = KB[1]  # (review-11: a's look offset on a body halfway to b's put the head a pixel past both, then back)
	var hw := Vector2i(UvFolk.rnd(_lerp(ha.x, hb.x, t)), UvFolk.rnd(_lerp(ha.y, hb.y, t)))
	var off := hw - _head_px(Bd, out)  # (with body_dy: its bones again)
	if off != Vector2i.ZERO:
		var hd: Array = out.get("head", [0, 0])
		out["head"] = [int(hd[0]) + off.x, int(hd[1]) + off.y]
	if hw == ha and _px_same(JO, JA) and float(out.get("lean", 0)) == float(a.get("lean", 0)) and out.get("w") == a.get("w"):
		return a  # every joint where a has it: a's own pose, so the tree reuses a's cut (the sub-pixel floats made each step a new cut)
	return out


# Whether two poses' limbs (_chain_joints) have every joint on the same pixel.
static func _px_same(A: Dictionary, B: Dictionary) -> bool:
	for k: String in A:
		for j in 3:
			if _fl(A[k][j]) != _fl(B[k][j]):
				return false
	return true


# Where cut puts a pose's head (the neck anchor with its look, tilt and turn), cell px.
static func _head_px(Bd: Dictionary, pose: Dictionary) -> Vector2i:
	return _head_at(UvFolk.bones(Bd, pose)[1], pose)


# _head_px from the pose's bones already made (UvFolk.bones' frame).
static func _head_at(fr: Dictionary, pose: Dictionary) -> Vector2i:
	var n: Array = fr["neck"]
	var h := Vector2i(int(n[0]), int(n[1]))
	var look := String(pose.get("look", "")) if pose.get("look") else ""
	if look != "":
		h += UvFigure.look(look)
	if pose.get("tilt") != null:
		h += UvFolk._tilt_offset(int(pose["tilt"]))
	h.x += signi(clampi(int(pose.get("turn", 0)), -2, 2))
	return h


# Angle b (degrees) as the same direction nearest a: limbs turn the short way round between keys (review-11: 168 to -68 swept 236
# degrees through the other side, the elbow and hand swinging out and back for a frame).
static func _near(a: float, b: float) -> float:
	return a + wrapf(b - a, -180.0, 180.0)


# One joint of an in-between (inbetween) on the whole pixel it reaches t of the way from key a to key b.
# cur: [the limbs' joints as out has them, or null]: read when set, set to out's after the joint moves.
static func _step_joint(Bd: Dictionary, out: Dictionary, a: Dictionary, b: Dictionary, JA: Dictionary, JB: Dictionary, k: String, step: int, t: float, cur := [null]) -> bool:
	if cur[0] == null:
		cur[0] = _chain_joints(Bd, out)
	var JI: Dictionary = cur[0]
	var root: Array = JI[k][step]
	var pa: Vector2i = _fl(JA[k][step + 1])  # where the joint is in each key (cell px): the in-between steps from one to the other
	var pb: Vector2i = _fl(JB[k][step + 1])  # (from the joint above, its rounding and an early step added to the bone's: went back)
	var want := Vector2i(UvFolk.rnd(_lerp(pa.x, pb.x, t)), UvFolk.rnd(_lerp(pa.y, pb.y, t))) - _fl(root)
	if _fl(JI[k][step + 1]) - _fl(root) == want:
		return true  # the eased angle already lands on the pixel wanted: kept (aiming at the pixel's middle instead fell short of it)
	var target := Vector2(_fl(root) + want) + Vector2(0.5, 0.5)
	var d := target - Vector2(float(root[0]), float(root[1]))
	if d.length() < 0.75:
		return true  # too near the joint to aim at: keep the eased angle
	var a0 := float(a[k][step])
	var b0 := _near(a0, float(b[k][step]))
	var lo := minf(a0, b0) - 25.0
	var hi := maxf(a0, b0) + 25.0
	var ang := rad_to_deg(UvFolk.snap(atan2(d.x, d.y)))  # degrees from straight down, positive toward screen right (UvFolk.dv)
	while ang < lo - 180.0:
		ang += 360.0
	while ang > hi + 180.0:
		ang -= 360.0
	var box := Rect2i(Vector2i(mini(pa.x, pb.x), mini(pa.y, pb.y)) - _fl(root), (pa - pb).abs())
	var res := _aim(Bd, out, JI[k], k, step, want, clampf(ang, lo, hi), lo, hi, box)
	out[k] = res[0]
	cur[0] = res[2]
	return res[1]


# The body t of the way from its height in key a to key b, to the sub-pixel, pinned (body_y): from the ground the legs' new angles put
# it a fraction higher or lower than either key, and its floor rose a pixel and fell back (review-11). The hips stand for it.
static func _settle(Bd: Dictionary, out: Dictionary, JA: Dictionary, JB: Dictionary, t: float) -> void:
	out["body_y"] = 0.0
	var J := _chain_joints(Bd, out)
	out["body_y"] = _lerp(float(JA["ll"][0][1]), float(JB["ll"][0][1]), t) - float(J["ll"][0][1])


# A limb's angle at step (0 the upper bone, 1 the lower) that puts its joint on the pixel want (from the joint above it), and whether
# it does ([angles, landed]; J: the limb's joints as the pose has them): the aimed
# angle when it lands there, else the nearest whole degree to the eased one that does (a bone aimed at a pixel's middle can fall short
# of it and land a pixel back: the in-between then went back the way it came, review-11), else the nearest it comes, never past
# either key's pixel when it can help it (box: the pixels between them).
static func _aim(Bd: Dictionary, pose: Dictionary, J: Array, k: String, step: int, want: Vector2i, aimed: float, lo: float, hi: float, box: Rect2i) -> Array:
	var v: Array = (pose[k] as Array).duplicate()
	var root: Array = J[step]
	var L := Vector2(float(J[step + 1][0]) - float(root[0]), float(J[step + 1][1]) - float(root[1])).length()
	var ang := _aim_by(root, L, float(v[step]), want, aimed, lo, hi, box, func(a: float) -> Vector2i: return _fl(UvFolk.add(root, UvFolk.dv(a), L)))
	v[step] = ang
	var trial := pose.duplicate()
	trial[k] = v
	var JF := _chain_joints(Bd, trial)
	var JR: Array = JF[k]
	var mv := _fl(UvFolk.add(root, UvFolk.dv(ang), L)) - _fl(root)
	if _fl(JR[step + 1]) - _fl(JR[step]) == mv:
		return [v, mv == want, JF]  # the bone as its root plus direction times length (cheap) drew where the rig draws it
	v[step] = _aim_by(root, L, float(pose[k][step]), want, aimed, lo, hi, box, func(a: float) -> Vector2i:  # it didn't (a pixel's edge
		var q: Array = (pose[k] as Array).duplicate()  # between the two ways of reckoning): every trial through the rig
		q[step] = a
		var tp := pose.duplicate()
		tp[k] = q
		var JT: Array = _chain_joints(Bd, tp)[k]
		return _fl(JT[step + 1]) - _fl(JT[step]) + _fl(root))
	var tr2 := pose.duplicate()
	tr2[k] = v
	var JF2 := _chain_joints(Bd, tr2)
	var J2: Array = JF2[k]
	return [v, _fl(J2[step + 1]) - _fl(J2[step]) == want, JF2]


# The angle _aim takes: the aimed one when it lands on want, else the nearest whole degree to the eased one that does, else the nearest
# miss (outside the box between the keys' pixels the worse). at(angle): where the joint lands, cell px.
static func _aim_by(root: Array, L: float, eased: float, want: Vector2i, aimed: float, lo: float, hi: float, box: Rect2i, at: Callable) -> float:
	var best := aimed
	var best_d := 1 << 20
	var r0 := _fl(root)
	for i in 41:
		var ang := aimed if i == 0 else eased + float((i + 1) / 2) * (1.0 if i % 2 == 1 else -1.0)
		if ang < lo or ang > hi:
			continue
		var rel: Vector2i = (at.call(ang) as Vector2i) - r0
		var off: Vector2i = rel - want
		if off == Vector2i.ZERO:
			return ang
		var outside := maxi(maxi(box.position.x - rel.x, rel.x - box.end.x), 0) + maxi(maxi(box.position.y - rel.y, rel.y - box.end.y), 0)
		var dd := outside * 64 + maxi(absi(off.x), absi(off.y))  # past either key's pixel is the worse miss (it goes back after)
		if dd < best_d:
			best_d = dd
			best = ang
	return best


# Each limb's joints [root, middle, end] in cell pixels (floats) for a pose: arms shoulder, elbow, wrist; legs hip, knee, ankle.
static func _chain_joints(Bd: Dictionary, pose: Dictionary) -> Dictionary:
	return _chain_of(UvFolk.bones(Bd, pose)[0])


# A key pose's limb joints and head pixel ([_chain_joints, _head_px]), kept in memo (by the pose's content).
static func _key_joints(Bd: Dictionary, pose: Dictionary, memo: Dictionary) -> Array:
	var h := pose.hash()
	var m: Variant = memo.get(h)
	if m != null and (is_same(m[0], pose) or m[0] == pose):
		return [m[1], m[2]]
	var ba := UvFolk.bones(Bd, pose)
	var J := _chain_of(ba[0])
	var hp := _head_at(ba[1], pose)
	if memo.size() >= int(FolkLive.of(&"key_memo_max")):
		memo.clear()
	memo[h] = [pose, J, hp]
	return [J, hp]


# _chain_joints from bones already made (UvFolk.bones' first).
static func _chain_of(bones: Array) -> Dictionary:
	var out := {}
	for bone: Array in bones:
		match String(bone[0]):
			"u": out["al"] = [bone[1], bone[2], null]
			"a": out["al"][2] = bone[2]
			"U": out["ar"] = [bone[1], bone[2], null]
			"A": out["ar"][2] = bone[2]
			"i": out["ll"] = [bone[1], bone[2], null]
			"k": out["ll"][2] = bone[2]
			"I": out["lr"] = [bone[1], bone[2], null]
			"K": out["lr"][2] = bone[2]
	return out


# The key poses of any animation a unit plays (UvFolk.tables: a unit state such as "attacking", a flourished "attack!", an action
# "staff.cast", or a style's own animation), each [pose, sub] with its sub-frame (look, eyes, grip, gleam ...). An unknown name falls
# back as DollLook.resolve does (its stem, then idle).
static func table_keys(fig: Dictionary, name: String, tables := {}) -> Dictionary:
	var T: Dictionary = tables if not tables.is_empty() else UvFolk.tables(fig, StringName(String(fig.get("held", ""))))
	var n := name
	var chain: Array = [n]
	if n.ends_with("!"):
		chain.append(n.trim_suffix("!"))
	while n.contains("."):
		n = n.substr(0, n.rfind("."))
		chain.append(n)
	chain += ["waiting", "idle", "default"]
	var a: Dictionary = {}
	for x: String in chain:
		if T.has(x):
			a = T[x]
			break
	var subs: Array = a.get("frames", [{"a": "idle", "k": 0}])
	var out: Array = []
	for sub: Dictionary in subs:
		out.append([UvFolk.pose_of(fig, sub), sub])
	return {"fps": float(a.get("fps", 8)), "loop": bool(a.get("loop", false)), "keys": out}


# A table animation (table_keys) as n frames [pose, sub]: every key pose on a frame of its own (slots), in-betweens at whole-pixel steps
# (inbetween) between neighbouring keys, each with the earlier key's sub-frame. Two identical neighbours (a held frame) stay as they are.
static func table_timeline(fig: Dictionary, K: Dictionary, n: int) -> Array:
	var P: Array = K["keys"]
	var N := P.size()
	if N <= 1:
		return P.duplicate()
	var out: Array = []
	for s: Array in slots(N, n, K["loop"]):
		var a: Array = P[s[0]]
		var b: Array = P[s[1]]
		out.append([inbetween(fig, a[0], b[0], s[2]), a[1]] if s[2] > 0.0 and a[0] != b[0] else a)
	return out


# Which key each of n frames shows: [key, next key, t] (t 0: the key itself). Key k falls on frame round(k x n / keys) (the last of a
# one-shot on the last frame), so every key is drawn exactly when there are frames enough (review-11: frames spread evenly in key time
# put nearly every frame of an 8-key attack at 9 frames between two keys, so the keys themselves never showed), and the frames between
# two keys step evenly from one to the next. Fewer frames than keys: a frame shows the latest key that falls on it.
static func slots(N: int, n: int, loop: bool) -> Array:
	n = maxi(n, 2)
	var span := N if loop else N - 1
	var den := n if loop else n - 1
	var start: Array = []
	for k in span + 1:
		start.append(UvFolk.rnd(float(k * den) / float(span)) if k < span else den)
	var out: Array = []
	var k := 0
	for i in n:
		if not loop and i == den:
			out.append([N - 1, N - 1, 0.0])  # a one-shot ends on its last key
			continue
		while k + 1 < span and int(start[k + 1]) <= i:
			k += 1
		var kb := (k + 1) % N if loop else mini(k + 1, N - 1)
		var len := int(start[k + 1]) - int(start[k])
		out.append([k, kb, float(i - int(start[k])) / float(len) if len > 0 else 0.0])
	return out


# How many frames a table animation takes at a frame rate (frames_at for table_keys).
static func table_frames_at(K: Dictionary, fps: float) -> int:
	var N: int = (K["keys"] as Array).size()
	var span := N if K["loop"] else N - 1
	return maxi(2 if N > 1 else 1, UvFolk.rnd(span * fps / maxf(float(K["fps"]), 0.01)) + (0 if K["loop"] else 1))


# An animation as n poses: its key poses with in-betweens, n per loop (or from first to last key for one that does not loop). When n
# is a multiple of the key count (or the keys a multiple of n) every key pose is drawn as it is.
static func timeline(fig: Dictionary, anim: String, n: int) -> Array:
	var K := keys(fig, anim)
	var P: Array = K["poses"]
	if P.size() <= 1:
		return P.duplicate()
	var out: Array = []
	for s: Array in slots(P.size(), n, K["loop"]):
		out.append(inbetween(fig, P[s[0]], P[s[1]], s[2]) if s[2] > 0.0 else P[s[0]])
	return out


# How many frames an animation takes at a frame rate: the key poses' own length of time (keys / their fps), never fewer than 2.
static func frames_at(fig: Dictionary, anim: String, fps: float) -> int:
	var K := keys(fig, anim)
	var N: int = (K["poses"] as Array).size()
	var span := N if K["loop"] else N - 1
	return maxi(2, UvFolk.rnd(span * fps / float(K["fps"])) + (0 if K["loop"] else 1))
