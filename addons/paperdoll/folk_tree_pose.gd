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
	if ctx.get("skirt_stiff", false) and pose.get("hem") == null:  # plates don't swing with the hair (FolkGarb.skirt_of: STIFF_TAGS)
		pose = pose.duplicate()
		pose["hem"] = 0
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
	fig = FolkItems.tagged(fig, ctx)  # the hand items' own part tags (a light orb's light: folk_light_orb.gd) under the figure's
	var Bd := FolkBuild.body_of(fig)
	var ba := bones(Bd, pose)  # an in-between's walked joints in place (inbetween)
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
	var neck := O + PartData.v2(fr["neck"]) + head_shift(pose, sub)  # a look, a tilt (and, the old head, a turn): soft-clamped on the neck
	var turn := clampi(turn_i, -2, 2)
	joints["head"] = neck
	var faced := {}  # the head as its facing shows it (folk_facing.gd): its hair behind the body and its layers
	if FolkFacing.enabled:
		faced = FolkFacing.build(fig, ctx, pose, sub, neck)
		if not (faced["back"] as Dictionary).is_empty():
			layers.append(_layer("hair_back", "head", faced["back"], null, {"src": FolkMaterials.HAIR, "ref": neck}))
	# the hair's strands behind the body
	var hparts: Array = []
	if faced.is_empty() and not (ctx["hair"] as Dictionary).is_empty() and ctx.has("hair_parts"):
		var ha: Vector2i = ctx["hair_at"]
		var hj: Variant = FolkMaterials.hair_of(fig, ctx, pose, FolkMaterials.HAIR)
		if ctx.has("hair_side"):
			hj = FolkHair.motion(hj, ctx["hair_side"])  # its own stiffness
		var eh := (ctx["head_at"] as Vector2i).y + (ctx["eye_at"] as Vector2i).y - ha.y
		var parts: Array = ctx["hair_parts"]
		hparts = [parts[0], UvFolk.jostle_lag(parts[1], null, hj, pose.get("hair_lag"), eh), UvFolk.jostle_lag(parts[2], null, hj, pose.get("hair_lag"), eh), neck + ha]  # the middle lags (hair_lag)
		if ctx.has("hair_side") and int((ctx["hair_side"] as Dictionary).get("sway", 0)) > 0:  # curls swaying with the motion (FolkHair.sway_curls)
			hparts[1] = FolkHair.sway_curls(hparts[1], pose, ctx["hair_side"])
			hparts[2] = FolkHair.sway_curls(hparts[2], pose, ctx["hair_side"])
		layers.append(_layer("hair_back", "head", _moved(hparts[1], hparts[3]), null, {"src": FolkMaterials.HAIR, "ref": neck}))
	# the weapon, under the body unless held over it
	var wlayer := {}
	var clayer := {}  # a built staff's spell core in its socket (folk_staff.gd), drawn with the staff
	var item_d := {}  # hand -> how far its item was moved from the hand (slid, stood on the ground, lifted onto a palm): its tip's energy too
	if fig.get("weapon") and not pose.get("thrown", false):  # the main hand's item (docs/folk/runtime.md: any item, either hand); thrown: let go (the throw move)
		var cache: Dictionary = ctx["weapon"]
		if not cache.has("hand"):
			cache["hand"] = FolkItems.main_hand(fig)
		var hand: Array = fr[String(cache["hand"])]
		var g := 0 if FolkItems.upright(fig["weapon"]) else posmod(int(hand[2]) + grip, 16)  # a symbol, an orb, a tome held upright
		if not cache.has(g):
			cache[g] = UvFigure.weapon(fig["weapon"], g, ctx["chosen"])[0]
		var side := String(cache["hand"]).substr(5)
		var hat := O + Vector2i(int(hand[0]), int(hand[1]))
		var at0 := hat + Vector2i(0, int(pose.get("palm_lift_" + side, 0)))  # an orb resting on the open palm (folk_hold.gd)
		var wpx := slid(fig["weapon"], _moved(FolkHold.on_palm(cache[g], pose.has("palm_lift_" + side)), at0), g, at0, fig)
		if pose.has("staff_ground") and FolkHold.staff_hand(fig) == String(cache["hand"]):  # the staff's foot on the ground row (folk_hold.gd)
			wpx = FolkHold.grounded(wpx, hat, pose["staff_ground"], fr, O)[0]
		elif FolkStaff.is_staff(fig["weapon"]):  # a built staff held up: never through the ground (slid up its shaft through the hand)
			wpx = FolkStaff.above_ground(wpx, hat, O)
		if not cache.has(g + 100):
			cache[g + 100] = FolkHold.head_of(cache[g])
		item_d[String(cache["hand"])] = FolkHold.head_of(wpx) - (cache[g + 100] as Vector2i) - hat
		wlayer = _layer("weapon", "wrist_" + side, wpx, null, {"src": FolkMaterials.WEAPON, "ref": Vector2i.ZERO, "item": "main"})
		if FolkStaff.core_is_spell(fig["weapon"]):  # the current spell's element in the staff's socket (a ball of fire in the crescent)
			var cpx := FolkStaff.core_layer(fig, pose, sub, fig["weapon"], g, hat, item_d[String(cache["hand"])], wpx)
			if not cpx.is_empty():
				clayer = _layer("staff_core", "wrist_" + side, cpx)
		if not over:
			layers.append(wlayer)
			if not clayer.is_empty():
				layers.append(clayer)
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
	if pose.get("palm_l", false) or pose.get("palm_r", false):  # a hand open palm-up under what it holds (folk_hold.gd)
		FolkHold.palms(fig, Bd, fr, O, pose, layers)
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
	if not faced.is_empty():
		head_layers = faced["layers"]
	else:
		for hl: Array in UvFolk.head_stack(fig, ctx, pose, sub, neck, turn, hparts):
			head_layers.append([hl[3], hl[0], hl[1], hl[2]])
		FolkFaces.head_layers(fig, ctx, pose, turn, head_layers)  # eyes' bags, dirt, the face's blood; a wrapped circlet (folk_faces.gd)
	if faced.get("kit", false):  # a necklace (folk_jewelry.gd): on the collar, under the near arm and the head
		var nk := FolkJewelry.necklace(fig, ctx, pose, FolkFaceKit.spec(fig), O + PartData.v2(fr["neck"]), _px_of(layers, "torso_front"))
		if not nk.is_empty():
			var at_i := layers.size()
			for i in layers.size():
				if layers[i]["name"] == "torso_front":
					at_i = i + 1
					break
			layers.insert(at_i, _layer("necklace", "torso", nk, null, {"src": FolkMaterials.HEAD, "ref": O + PartData.v2(fr["neck"])}))
	var far_braid := FolkHair.braid_side(fig) == "far" and FolkFacing.of(pose) != 0  # (square on, a far braid drapes over the body too)
	var bbody := {}
	if far_braid:
		for nm2: String in ["torso_back", "torso_front", "neck"]:
			bbody.merge(_px_of(layers, nm2))
	var braid := FolkHair.braid_px(fig, ctx, head_layers, neck, bbody)  # a braid on a shoulder (hair_spec braid, braid_side): folk_hair.gd
	if not braid.is_empty():
		var BL := _layer("braid", "head", braid, null, {"src": FolkMaterials.HAIR, "ref": neck})
		if far_braid:  # behind the body (under the hips, torso, neck and robe), over the back hair, the item and the arm behind the body: it
			var bi := layers.size()  # shows beside the neck and past the far shoulder
			for i in layers.size():
				if String(layers[i]["name"]) in ["hips", "skirt", "belt", "torso_back"]:
					bi = i
					break
			layers.insert(bi, BL)
		else:
			layers.append(BL)
	var head_start := layers.size()
	var face_abs := 1 << 20  # the eyes' back column: hair pushed out under a hat's brim stays behind it, off the face (FolkHair.under_hat)
	var pushed := ctx.has("helm_cut") and FolkFacing.enabled  # (the live tree's own head; the old head stays the baked frames' pixels)
	if pushed:
		for hl: Array in head_layers:
			if String(hl[0]) == "eyes":
				for k: Vector2i in hl[1]:
					face_abs = mini(face_abs, k.x + (hl[2] as Vector2i).x - 1)
		for i in layers.size():  # the hair behind the body stops at the brim too (it never shows over the hat)
			if String(layers[i]["name"]) == "hair_back":
				layers[i]["px"] = FolkHair.under_hat(layers[i]["px"], neck.y + int(ctx["helm_cut"]), face_abs, FolkHair.hat_push(fig))
				layers[i].erase("tex_of")
	for hl: Array in head_layers:
		var lpx: Dictionary = hl[1]
		if ctx.has("helm_cut") and hl[0] != "helm":  # under a seated helmet: the head, hair and eyes stop at its brim
			var cutr: int = neck.y + int(ctx["helm_cut"])
			if pushed and String(hl[0]) in ["hair", "hair_core"]:  # hair pushed out from under the brim at the back (FolkHair.under_hat)
				lpx = _moved(FolkHair.under_hat(_moved(lpx, hl[2]), cutr, face_abs, FolkHair.hat_push(fig)), -(hl[2] as Vector2i))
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
		if not clayer.is_empty():
			placed.append(clayer)
		for i in layers.size():  # the hands grip the weapon: their pixels on top (unshaded, as UvFolk.frame puts them back)
			var L: Dictionary = layers[i]
			if L.get("gloves", false):
				var top := {}
				for k: Vector2i in L["px"]:
					if _top_body(layers, k) == i:
						top[k] = L["px"][k]
				placed.append(_layer(String(L["name"]) + ":grip", L["node"], top, null, {"own": L["own"]}))
	_offhand(fig, ctx, fr, O, pose, layers, placed, item_d)  # the near hand's item (as FolkGrip.offhand draws it in UvFolk.frame)
	FolkLightOrb.cut_hook(fig, pose, sub, placed, item_d)  # a light orb drawn by frame, floating over the palm, its glint (folk_light_orb.gd)
	if FolkDepth.on():  # draw order by depth: the near arm over the far one, an arm in front over the beard, hair and face (folk_depth.gd)
		FolkDepth.order(placed, pose, ba, {"l": "offhand" if small_item(fig, "hand_l") else "", "r": "weapon" if small_item(fig, "hand_r") else ""})
	if not item_d.is_empty():
		pose = pose.duplicate()
		for h: String in item_d:
			var d: Vector2i = item_d[h]
			pose["item_d_" + h.substr(5)] = [d.x, d.y]  # the item's tip moved with it (FolkCompose.anchor)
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
	if int(pose.get("roll", 0)) != 0 and FolkFacing.enabled:  # the head tipped (a reel: FolkCombat.reeled), every layer on it turned as one (the old head, parity: not)
		rolled(placed, int(pose["roll"]))
	if int(pose.get("veil", 0)) > 0 and FolkFacing.enabled:  # the face bowed under its hair (a jump attack's kneel: docs/folk/combat.md)
		veiled(placed, int(pose["veil"]))
	if FolkFacing.enabled and pose.get("hair") is Array and int(pose["hair"][1]) > 0:  # hair thrown about (a jump, a flip, a twirl): no lone speck of it
		_lone_hair(placed)
	if pose.get("mirror", false) or posmod(int(pose.get("spin", 0)), 4) != 0:  # a spin's back half, a flip's or a roll's quarter turns (docs/folk/moves.md)
		turned(placed, joints, lights, pose)
	for i in placed.size():
		placed[i]["z"] = i
	return {"layers": placed, "joints": joints, "pose": pose, "lights": lights}


# The whole drawing turned as one, by exact pixel moves (no resampling, so nothing jags; docs/folk/moves.md): pose "mirror" flips it left
# for right about the pelvis's column (a spin's back half: the facing model has no back view, so a turn goes 3/4, profile, the other
# profile, 3/4 the other way, front), pose "spin" turns it n quarter turns counterclockwise on screen about the pelvis (a backflip 1, 2, 3;
# a forward roll 3, 2, 1), then sets it back on the lowest row it had (a roll stays on the ground, a flip at its height). Layers, their
# stamps, the joints and the lights all move together, so the parts stay attached.
static func turned(placed: Array, joints: Dictionary, lights: Array, pose: Dictionary) -> void:
	var mir := bool(pose.get("mirror", false))
	var q := posmod(int(pose.get("spin", 0)), 4)
	var piv: Vector2i = joints.get("pelvis", joints.get("torso", Vector2i.ZERO))
	var low0 := _lowest(placed)
	var f := func(k: Vector2i) -> Vector2i:
		var d := k - piv
		if mir:
			d.x = -d.x
		for _i in q:
			d = Vector2i(d.y, -d.x)
		return piv + d
	for L: Dictionary in placed:
		L.erase("tex_of")  # (its texture is another cut's, unturned)
		for key: String in ["px", "stamp"]:
			if L.get(key) is Dictionary:
				var out := {}
				for k: Variant in L[key]:
					if k is Vector2i:
						out[f.call(k)] = L[key][k]
				L[key] = out
	for n: String in joints:
		joints[n] = f.call(joints[n])
	for l: Dictionary in lights:
		if l.get("at") is Vector2:
			l["at"] = Vector2(f.call(Vector2i(roundi((l["at"] as Vector2).x), roundi((l["at"] as Vector2).y))))
	if q == 0:
		return
	var dy := low0 - _lowest(placed)
	if dy == 0:
		return
	for L: Dictionary in placed:
		for key: String in ["px", "stamp"]:
			if L.get(key) is Dictionary:
				var out := {}
				for k: Variant in L[key]:
					if k is Vector2i:
						out[(k as Vector2i) + Vector2i(0, dy)] = L[key][k]
				L[key] = out
	for n: String in joints:
		joints[n] = (joints[n] as Vector2i) + Vector2i(0, dy)
	for l: Dictionary in lights:
		if l.get("at") is Vector2:
			l["at"] = (l["at"] as Vector2) + Vector2(0, dy)


# A hair pixel touching nothing else drawn (no 8-neighbour in any layer) is dropped: thrown hair (pose "hair", the jostle) can leave a lone
# speck past the hair's edge, which reads as dirt and comes apart from the figure (docs/folk/moves.md).
static func _lone_hair(placed: Array) -> void:
	var on := {}
	for L: Dictionary in placed:
		for k: Variant in L.get("px", {}):
			on[k] = true
	for L: Dictionary in placed:
		if not String(L["name"]).begins_with("hair"):
			continue
		var px: Dictionary = L["px"]
		var lone: Array = []
		for k: Vector2i in px:
			var near := false
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if (dx != 0 or dy != 0) and on.has(k + Vector2i(dx, dy)):
						near = true
			if not near:
				lone.append(k)
		if not lone.is_empty():
			var out := px.duplicate()
			for k: Vector2i in lone:
				out.erase(k)
			L["px"] = out
			L.erase("tex_of")
	_hair_islands(placed)


# A small island of hair (HAIR_ISLAND pixels at most, nothing but hair, touching nothing else drawn) is dropped too: the back hair thrown
# down past a bowed head came away from it as a clump floating behind the neck.
const HAIR_ISLAND := 8


static func _hair_islands(placed: Array) -> void:
	var own := {}  # px -> [layer index, is hair]
	for i in placed.size():
		var hair := String(placed[i]["name"]).begins_with("hair") and String(placed[i]["name"]) != "hair_core"  # (the core: the skull's own shape, kept)
		for k: Variant in placed[i].get("px", {}):
			if not own.has(k) or not hair:
				own[k] = [i, hair]
	var seen := {}
	var drop: Array = []
	for k: Variant in own:
		if seen.has(k) or not own[k][1]:
			continue
		var comp: Array = [k]
		seen[k] = true
		var st: Array = [k]
		var only_hair := true
		while not st.is_empty() and comp.size() <= HAIR_ISLAND:
			var q: Vector2i = st.pop_back()
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var r := q + Vector2i(dx, dy)
					if own.has(r) and not seen.has(r):
						seen[r] = true
						if not own[r][1]:
							only_hair = false
						st.append(r)
						comp.append(r)
		if only_hair and st.is_empty() and comp.size() <= HAIR_ISLAND:
			drop += comp
	if drop.is_empty():
		return
	for L: Dictionary in placed:
		if not String(L["name"]).begins_with("hair") or String(L["name"]) == "hair_core":
			continue
		var px: Dictionary = L["px"]
		var hit := false
		for k: Variant in drop:
			if px.has(k):
				hit = true
				break
		if hit:
			var out := px.duplicate()
			for k: Variant in drop:
				out.erase(k)
			L["px"] = out
			L.erase("tex_of")


static func _lowest(placed: Array) -> int:
	var lo := -1048576
	for L: Dictionary in placed:
		for k: Variant in L.get("px", {}):
			if k is Vector2i:
				lo = maxi(lo, (k as Vector2i).y)
	return lo


# The head tipped by deg degrees (pose "roll": + back, the face up and the crown back; - forward, the chin down), every layer on the head
# turned together about the chin's root (the face's bottom row, its middle) by three whole-pixel shears (rows, columns, rows: Paeth's
# rotation), so no pixel is lost or doubled, the layers stay in register and the head stays on its neck: at this size a few rows and
# columns step a pixel, as a pixel artist redraws a tipped head (Jackson, 2026-12-28: "head needs to tilt, not just move backwards and
# upwards").
static func rolled(placed: Array, deg: int) -> void:
	var face := {}
	for L: Dictionary in placed:
		if String(L["node"]) == "head" and String(L["name"]) == "face":
			face = L["px"]
	if face.is_empty():
		for L: Dictionary in placed:
			if String(L["node"]) == "head" and not String(L["name"]).begins_with("hair"):
				face.merge(L["px"])
	if face.is_empty():
		return
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for k: Vector2i in face:
		lo = lo.min(k)
		hi = hi.max(k)
	var piv := Vector2i((lo.x + hi.x) / 2, hi.y)
	var th := deg_to_rad(float(deg))
	var al := tan(th / 2.0)
	var be := -sin(th)
	var was := {}  # the head's whole silhouette, before and after
	var now := {}
	var moved := []
	for L: Dictionary in placed:
		if String(L["node"]) != "head":
			continue
		var out := {}
		var ks: Array = (L["px"] as Dictionary).keys()
		ks.sort()
		var rigid := false
		for r: String in ROLL_RIGID:
			rigid = rigid or String(L["name"]).begins_with(r)
		if rigid and not ks.is_empty():  # a feature keeps its drawing and rides its anchor (its middle) round the turn
			var a := Vector2i(0, 0)
			for k: Vector2i in ks:
				a += k
			a = Vector2i(floori(float(a.x) / ks.size()), floori(float(a.y) / ks.size()))
			var dv := roll_px(a, piv, al, be) - a
			for k: Vector2i in ks:
				out[k + dv] = L["px"][k]
			moved.append([L, out, true])
			continue
		for k: Vector2i in ks:
			var q := roll_px(k, piv, al, be)
			out[q] = L["px"][k]
			was[k] = true
			now[q] = k
		moved.append([L, out, false])
	# a pixel the shears left sticking out (fewer sides touching the head than it had, one at most: a spike on the outline) is dropped
	var drop := {}
	for q: Vector2i in now:
		var n_now := 0
		var n_was := 0
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			n_now += 1 if now.has(q + d) else 0
			n_was += 1 if was.has(now[q] + d) else 0
		if n_now <= 1 and n_now < n_was:
			drop[q] = true
	# a bit the shears cut loose (a piece of ROLL_LOOSE pixels or fewer touching nothing else, not even at a corner, where it touched the
	# head before: a hat's thin tip, a curl's end) is nudged back onto the head (ROLL_NUDGES), so the tip bends with it, never floats
	var ride := {}
	var seen := {}
	for q0: Vector2i in now:
		if seen.has(q0) or drop.has(q0):
			continue
		var piece: Array = [q0]
		seen[q0] = true
		var j := 0
		while j < piece.size():
			for d: Vector2i in EIGHT:
				var q2: Vector2i = piece[j] + d
				if now.has(q2) and not drop.has(q2) and not seen.has(q2):
					seen[q2] = true
					piece.append(q2)
			j += 1
		if piece.size() > ROLL_LOOSE:
			continue
		var mine := {}
		for q: Vector2i in piece:
			mine[now[q]] = true
		var hung := false  # it touched the rest of the head before the roll
		for q: Vector2i in piece:
			for d: Vector2i in EIGHT:
				hung = hung or (was.has(now[q] + d) and not mine.has(now[q] + d))
		if not hung:
			continue
		for sh: Vector2i in ROLL_NUDGES:  # the smallest whole-pixel nudge that has it touching the head again, on no pixel of it
			var fits := true
			var touches := false
			for q: Vector2i in piece:
				var t := q + sh
				fits = fits and (piece.has(t) or not now.has(t) or drop.has(t))
				for d: Vector2i in EIGHT:
					touches = touches or (now.has(t + d) and not piece.has(t + d) and not drop.has(t + d))
			if fits and touches:
				for q: Vector2i in piece:
					ride[q] = q + sh
				break
	for m: Array in moved:
		var out: Dictionary = m[1]
		if not m[2]:
			for q: Vector2i in drop:
				out.erase(q)
			var rode := {}
			for q: Vector2i in ride:
				if out.has(q):
					rode[ride[q]] = out[q]
					out.erase(q)
			out.merge(rode, true)
		(m[0] as Dictionary)["px"] = out


const ROLL_LOOSE := 3  # px: a piece this small cut loose by a head's roll is nudged back onto the head (rolled)
const ROLL_NUDGES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1),
	Vector2i(1, -1), Vector2i(-1, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]  # nearest first
const EIGHT: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]




# The fringe let fall over a bowed face (pose "veil": n rows): every column of the face whose hair ends on the face grows its hair down
# over it, n rows (every other column a row shorter, so it hangs in strands), at least past an eye in that column, only over the face's own
# pixels: the strand's colour, its tip the hair's darkest tone, a layer of its own over the eyes (under a helmet, which keeps its brim).
# Nothing for a head with no hair on its face (a hood, a bald head: the bow alone shows).
static func veiled(placed: Array, n: int) -> void:
	var face := {}
	var hair := {}
	var eyes := {}
	var dark := Color(1, 1, 1, 1)
	var after := -1
	for i in placed.size():
		var L: Dictionary = placed[i]
		if String(L["node"]) != "head":
			continue
		var nm := String(L["name"])
		if nm.begins_with("hair"):
			if not nm.begins_with("hair_back"):  # the hair over the face (the back hair is behind it)
				hair.merge(L["px"], true)
			for k: Vector2i in L["px"]:
				var c: Color = L["px"][k]
				if c.a8 > 0 and FolkMaterials.luma(c) < FolkMaterials.luma(dark):
					dark = c
			after = i
		elif nm == "face" or nm == "face_shade" or nm.begins_with("eyes"):
			face.merge(L["px"], true)
			if nm.begins_with("eyes"):
				eyes.merge(L["px"], true)
				after = maxi(after, i)
	for k: Vector2i in hair:  # the face as it shows: what the hair covers isn't the face's top
		face.erase(k)
	if face.is_empty() or hair.is_empty() or after < 0:
		return
	var cols := {}
	for k: Vector2i in face:
		cols[k.x] = true
	var xs: Array = cols.keys()
	xs.sort()
	var out := {}
	for x: int in xs:
		var top := 1 << 20  # the face's top in this column
		var eye_lo := -(1 << 20)
		for k: Vector2i in face:
			if k.x == x:
				top = mini(top, k.y)
				if eyes.has(k):
					eye_lo = maxi(eye_lo, k.y)
		var y := top - 1  # the hair resting on the face's top in this column
		if not hair.has(Vector2i(x, y)):
			continue
		var len := n - (1 if posmod(x, 2) == 1 else 0)
		if eye_lo > -(1 << 20):
			len = maxi(len, eye_lo - y)
		var src: Color = hair[Vector2i(x, y)]
		for d in range(1, len + 1):
			var q := Vector2i(x, y + d)
			if not face.has(q):
				break
			out[q] = dark if d == len else src
	if out.is_empty():
		return
	var V: Dictionary = (placed[after] as Dictionary).duplicate()
	V["name"] = "hair_veil"
	V["px"] = out
	placed.insert(after + 1, V)


const ROLL_RIGID := ["eyes", "face_shade", "brows", "nose", "mouth", "bags", "dirt", "blood", "earring"]  # moved whole on a roll, not sheared


# One pixel through the three shears about piv (x += round(al y); y += round(be x); x += round(al y)), screen y down: deg > 0 turns
# counterclockwise as seen (the front, screen right, rises).
static func roll_px(k: Vector2i, piv: Vector2i, al: float, be: float) -> Vector2i:
	var x := k.x - piv.x
	var y := k.y - piv.y
	x += floori(al * y + 0.5)
	y += floori(be * x + 0.5)
	x += floori(al * y + 0.5)
	return piv + Vector2i(x, y)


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


# Whether a hand's item rides with the hand in the depth order (FolkDepth.order: lifted over the head's layers with it): a small held
# thing (an orb, a symbol, a wand, a dagger), not a staff, a polearm, a two-hander or a shield.
static func small_item(fig: Dictionary, hand: String) -> bool:
	var it := FolkHold.item_in(fig, hand)
	if it == "":
		return false
	if hand == "hand_l" and not FolkGrip.offhand_drawn(fig) and not (fig.get("weapon") and FolkItems.main_hand(fig) == "hand_l"):
		return false
	for t: String in ["reach", "staff", "two_hand", "hand_half", "shield", "bow", "heavy"]:
		if FolkItems.has(it, t):
			return false
	return not FolkStaff.is_staff(it)


static func _height(B: Dictionary) -> float:
	return float(B["leg"][0]) + float(B["leg"][1]) + float(B["torso"][0]) + float(B["neck"][0])


# A shield's drawing (offsets from the grip -> colour) seen another way (Jackson, 2026-12-31: "shields should tilt / even show side profile
# or back for guard breaks"), made from its own face so any shield has them: "side" edge-on (each row's outermost colour, a rim two
# pixels wide on the grip's column), "back" turned round (mirrored, the face's inside in its darkest tone darkened, a strap across the
# grip's row), anything else as it is.
static func shield_view(px: Dictionary, view: String) -> Dictionary:
	if px.is_empty() or not view in ["side", "back"]:
		return px
	var rows := {}
	for k: Vector2i in px:
		if not rows.has(k.y):
			rows[k.y] = []
		(rows[k.y] as Array).append(k.x)
	var out := {}
	if view == "side":
		for y: int in rows:
			var xs: Array = rows[y]
			xs.sort()
			out[Vector2i(-1, y)] = px[Vector2i(int(xs[0]), y)]
			out[Vector2i(0, y)] = (px[Vector2i(int(xs[-1]), y)] as Color).darkened(0.25)
		return out
	var dark: Color = Color(1, 1, 1)
	for c: Color in px.values():
		if c.get_luminance() < dark.get_luminance():
			dark = c
	for k: Vector2i in px:
		var m := Vector2i(-k.x, k.y)
		var edge := false
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			edge = edge or not px.has(k + d)
		out[m] = px[k] if edge else (Color(0.23, 0.17, 0.11) if absi(k.y) <= 0 else dark.darkened(0.15))
	return out


# The off hand's item as a layer on the near wrist, drawn as FolkGrip.offhand draws it: at its turn (FolkItems.off_turn), over the body
# with the near hand's fingers round its handle (a shield covers the hand); under everything (only where nothing is drawn) while the near
# arm is behind. layers: the body and head layers (for the fingers); placed: the layers so far, added to.
static func _offhand(fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, pose: Dictionary, layers: Array, placed: Array, item_d := {}) -> void:
	if not FolkGrip.offhand_drawn(fig):
		return
	var page := String((FolkGrip.side(fig["offhand"]).get("pages", {}) as Dictionary).get(String(pose.get("book", "")), ""))  # an open tome's page
	var key := "offhand:" + page if page != "" else "offhand"
	var vt := int(pose.get("off_turn", 0))  # a shield knocked about (a guard break) or let hang (a relaxed hold): turned, edge-on or its back
	var vw := String(pose.get("off_view", "")) if FolkItems.has(String(fig["offhand"]), "shield") else ""
	if vt != 0 or vw != "":
		key += "@%d%s" % [vt, vw]
	if not ctx.has(key):
		ctx[key] = shield_view(UvFigure.weapon(page if page != "" else String(fig["offhand"]), posmod(FolkItems.off_turn(fig) + vt, 16), ctx["chosen"])[0], vw)
	var at := o + Vector2i(int(fr["hand_l"][0]), int(fr["hand_l"][1]))
	if FolkGrip.allowed(fig).size() == 2:
		at += PartData.v2(FolkGrip.side(fig["offhand"]).get("nudge_half", [0, 0]))
	var hat := at
	at += Vector2i(0, int(pose.get("palm_lift_l", 0)))  # an orb resting on the open palm (folk_hold.gd)
	var px := slid(fig["offhand"], _moved(FolkHold.on_palm(ctx[key], pose.has("palm_lift_l")), at), FolkItems.off_turn(fig), at, fig)
	if pose.has("staff_ground") and FolkHold.staff_hand(fig) == "hand_l" and not (fig.get("weapon") and FolkItems.main_hand(fig) == "hand_l"):
		px = FolkHold.grounded(px, hat, pose["staff_ground"], fr, o)[0]
	if not px.is_empty():
		item_d["hand_l"] = FolkHold.head_of(px) - FolkHold.head_of(ctx[key]) - hat
	var L := _layer("offhand", "wrist_l", px, null, {"item": "off", "src": FolkMaterials.WEAPON, "ref": at, "no_own": true})
	if "al" in (pose.get("back", []) as Array):
		placed.insert(0, L)  # only where nothing else is drawn
		return
	placed.append(L)
	if FolkItems.hold_name(fig["offhand"]) == "cover":
		return
	if pose.get("palm_l", false):  # resting in the open palm: the palm's cup over the item's lowest row (folk_hold.gd)
		for H: Dictionary in layers:
			if String(H["name"]) == "hand_l":
				var cup := {}
				for k: Vector2i in H["px"]:
					if px.has(k):
						cup[k] = H["px"][k]
				if not cup.is_empty():
					placed.append(_layer("hand_l:fingers", H["node"], cup, null, {"own": H["own"]}))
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
	var stamped := {}
	var avoid := {}  # the face and the eyes: energy kept off them (FolkCompose.clear_of; docs/folk/tree.md "Draw order by depth")
	if FolkDepth.on() and FolkHold.clear_face:
		for L: Dictionary in placed:
			if String(L["node"]) == "head" and String(L["name"]) in ["face", "eyes"]:
				avoid.merge(L["px"])
	FolkCompose.energy(img, fig, ctx, fr, o, pose, sub, stamped, avoid, FolkDepth.forward(pose))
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
		var st := {}  # the stamp's own pixels (the rest is its light on what's beside it): the audit's energy (folk_audit.gd)
		for k: Vector2i in by[nd]:
			if stamped.has(k):
				st[k] = true
		out.append(_layer("energy@" + nd, nd, by[nd], null, {"stamp": st}))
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
	FolkDepth.settle(fig, out, bool(a.get("loop", false)))  # each arm's depth along the keys, with hysteresis (folk_depth.gd)
	FolkHair.follow(fig, out, range(out.size()).map(func(k: int) -> Dictionary: return {"a": anim, "k": k}), bool(a.get("loop", false)))  # the hair along the keys (folk_hair.gd)
	hair_follow(out, bool(a.get("loop", false)))  # (as table_keys: then no hair snap)
	return {"fps": float(a.get("fps", 8)), "loop": bool(a.get("loop", false)), "poses": out}


static func _lerp(a: float, b: float, t: float) -> float:
	return a + (b - a) * t


# The pose t of the way (0 < t < 1) from key pose a to b, at whole-pixel steps (Jackson, 2026-12-27: "animations are somewhat jittery /
# moving briefly in directions they probably aren't meant to?"). The numbers ease (limb angles, lean, hunch, the weapon's angle, x, air),
# which gives each joint its natural path (a swing's arc); then every joint is put on the whole pixel its path has reached, walked
# (walk): the path as pixels, a pixel at a time, with the 1 px excursions a float path makes as it grazes a pixel's edge taken out (the
# A -> B -> A blips: a hip at rest that dips a pixel and comes back because its legs' angles eased), the drawing at the step along it
# that t has reached. The bones are drawn between those pixels (bones(): the pose's "at"), so a part is where its joint is and nothing
# rounds on its own. The head walks too, its look, tilt and turn offsets with it (their drawings still change at the next key). sa, sb:
# the keys' sub-frames (their look). Choices (look, eyes, turn, tilt, gaze, hair, which arm is behind) hold a's drawing until b.
static func inbetween(fig: Dictionary, a: Dictionary, b: Dictionary, t: float, sa := {}, sb := {}) -> Dictionary:
	if t <= 0.0:
		return a
	if t >= 1.0:
		return b
	if bool(a.get("mirror", false)) != bool(b.get("mirror", false)) or posmod(int(a.get("spin", 0)), 4) != posmod(int(b.get("spin", 0)), 4):
		return a if t < 0.5 else b  # a turn of the whole drawing (turned) has no way between: held, then the next (docs/folk/moves.md)
	var out := eased(a, b, t)
	var W := walk(fig, a, b, sa, sb)
	var Bd := FolkBuild.body_of(fig)
	var S := _points(Bd, out, sa, 0.0, a, b)  # the eased pose's own points: each joint kept as near them as its walked pixel allows
	var at := {}
	for n: String in W:
		if n == "head":
			continue
		var px := _walked(W[n], t)
		var f: Array = S[n]
		at[n] = [clampf(float(f[0]), px.x, px.x + 1.0 - 1e-6), clampf(float(f[1]), px.y, px.y + 1.0 - 1e-6)]
	out["at"] = at
	if W.has("head"):
		var O := Vector2i(int(UvFolk.R()["origin"][0]), int(UvFolk.R()["origin"][1]))
		var hp := _walked(W["head"], t) - O - head_shift(out, sa)
		out["at_neck"] = [hp.x, hp.y]
	return out


# The numbers of a pose t of the way from a to b, eased (no pixels yet): limb angles (the short way round) and lengths, lean, hunch, the
# weapon's angle, x and air.
# Everything else is a's (a choice holds until the next key; a key only b has waits for b).
static func eased(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := a.duplicate(true)
	out.erase("at")
	out.erase("at_neck")
	for k: String in ["lean", "w", "hunch"]:
		if a.has(k) and b.has(k) and a[k] != null and b[k] != null:
			out[k] = _turn(float(a[k]), float(b[k]), t) if k == "w" else _lerp(float(a[k]), float(b[k]), t)
		elif k == "hunch" and (a.has(k) or b.has(k)):
			out[k] = _lerp(float(a.get(k, 0)), float(b.get(k, 0)), t)
	for k: String in ["x", "air"]:
		if a.has(k) or b.has(k):
			out[k] = _lerp(float(a.get(k, 0)), float(b.get(k, 0)), t)
	for k: String in UvFolk.LIMBS:
		var va: Array = a.get(k, [0, 0])
		var vb: Array = b.get(k, [0, 0])
		var v: Array = []
		for i in maxi(va.size(), vb.size()):
			var x0 := float(va[i]) if i < va.size() else (1.0 if i >= 2 else 0.0)
			var x1 := float(vb[i]) if i < vb.size() else (1.0 if i >= 2 else 0.0)
			v.append(_turn(x0, x1, t) if i < 2 else _lerp(x0, x1, t))
		out[k] = v
	return out


# Along an animation's keys, the hair follows the push each key asks for by at most HAIR_STEP pixels a key (Jackson, 2026-12-31: "hair is
# sometimes resetting to far corner position from other extreme, animation / physics bug?"): a key thrown right 2 followed by one thrown
# left 2 had the hair jump from one far side to the other in a drawing; now it swings back through hanging still over the next keys, as
# hair with some weight does. A loop starts from where its last key leaves the hair, so it swings on across the seam too.
const HAIR_STEP := 1.0


static func hair_follow(ps: Array, loop: bool) -> void:
	if ps.size() < 2:
		return
	var vec := func(p: Dictionary) -> Vector2:
		var h: Variant = p.get("hair")
		if h is Array and (h as Array).size() >= 2 and UvFolk.JOSTLE.has(String(h[0])):
			return Vector2(UvFolk.JOSTLE[String(h[0])]).normalized() * float(h[1])
		return Vector2.ZERO
	var want: Array = []
	for p: Dictionary in ps:
		want.append(vec.call(p))
	var at: Vector2 = want[-1] if loop else want[0]
	var got: Array = []
	for _pass in (2 if loop else 1):
		got = []
		for i in ps.size():
			var turned := i > 0 and (bool(ps[i].get("mirror", false)) != bool(ps[i - 1].get("mirror", false)) or int(ps[i].get("spin", 0)) != int(ps[i - 1].get("spin", 0)) or int(ps[i - 1].get("spin", 0)) != 0)
			at = at.move_toward(want[i], HAIR_STEP) if (i > 0 or loop) and not turned else want[i]  # (a whole-drawing turn, a roll's or a flip's: as the key has it)
			got.append(at)
	for i in ps.size():
		var v: Vector2 = got[i]
		var j := i - 1 if i > 0 else (ps.size() - 1 if loop else -1)
		var lv: Vector2 = got[j] if j >= 0 else v
		if lv.distance_to(v) > 0.01 and lv.length() > 0.5:  # the push a key ago, for the hair's middle (UvFolk.jostle_lag)
			var q: Dictionary = (ps[i] as Dictionary).duplicate()
			q["hair_lag"] = _hair_of(lv)
			ps[i] = q
		if v.distance_to(want[i]) < 0.01:
			continue
		var p: Dictionary = (ps[i] as Dictionary).duplicate()
		var h := hair_between([], [], 0.0)
		var n := roundi(v.length())
		if n > 0:
			h = hair_between(["right", 0], _hair_of(v), 1.0)
		if h.is_empty():
			p.erase("hair")
		else:
			p["hair"] = h
		ps[i] = p


static func _hair_of(v: Vector2) -> Array:
	var best := "right"
	var bd := -2.0
	for w: String in UvFolk.JOSTLE:
		var u := Vector2(UvFolk.JOSTLE[w])
		if u != Vector2.ZERO and u.normalized().dot(v.normalized()) > bd:
			bd = u.normalized().dot(v.normalized())
			best = w
	return [best, roundi(v.length())]


# The hair's push t of the way from one key's (pose "hair": [way, pixels]) to the next's, as a vector: a push one way easing through
# hanging still to a push the other way, never jumping from one far side to the other (Jackson, 2026-12-31: "hair is sometimes resetting
# to far corner position from other extreme"). [] when it hangs still.
static func hair_between(ha: Variant, hb: Variant, t: float) -> Array:
	var J: Dictionary = UvFolk.JOSTLE
	var va := Vector2.ZERO
	var vb := Vector2.ZERO
	if ha is Array and (ha as Array).size() >= 2 and J.has(String(ha[0])):
		va = Vector2(J[String(ha[0])]).normalized() * float(ha[1])
	if hb is Array and (hb as Array).size() >= 2 and J.has(String(hb[0])):
		vb = Vector2(J[String(hb[0])]).normalized() * float(hb[1])
	var v := va.lerp(vb, t)
	var n := roundi(v.length())
	if n <= 0:
		return []
	var best := ""
	var bd := -2.0
	for w: String in J:
		var u := Vector2(J[w])
		if u == Vector2.ZERO:
			continue
		var dd := u.normalized().dot(v.normalized())
		if dd > bd:
			bd = dd
			best = w
	return [best, n]


# An angle t of the way from a to b the short way round (a forearm from -157 to 155 degrees turns 48 degrees, not 312 through the
# other side: the long way round was a limb flung briefly the wrong way between two keys).
static func _turn(a: float, b: float, t: float) -> float:
	return a + wrapf(b - a, -180.0, 180.0) * t


# The head's whole-pixel shift from its anchor (the neck plus the pose's "head") for a look and a tilt, as cut() places the head. With the
# facing model (FolkFacing.enabled; Jackson, 2026-12-27: "head on neck: less translation: curve final movement / force equal less
# translation towards boundaries") the head's whole offset on the neck (its "head", look and tilt together) is soft-clamped per axis
# (FolkFacing.soft: a bigger push moves it less, easing to its limit) and a turn moves the face round the head instead of the head; the old
# head (parity) adds them as they come and moves a turned head a pixel.
static func head_shift(pose: Dictionary, sub: Dictionary) -> Vector2i:
	var look := String(sub.get("look", "")) if sub.get("look", "") else String(pose.get("look", "") if pose.get("look", "") else "")
	var d := UvFigure.look(look) if look != "" else Vector2i.ZERO
	var tilt: Variant = pose.get("tilt")
	if tilt != null:
		d += UvFolk._tilt_offset(int(tilt))
	if FolkFacing.enabled:
		var hd: Array = pose.get("head", [0, 0]) if pose.get("head") is Array else [0, 0]
		var raw := Vector2i(int(hd[0]), int(hd[1]))
		return FolkFacing.soft2(raw + d) - raw
	d.x += signi(clampi(int(pose.get("turn", 0)), -2, 2))
	return d


const WALK_SAMPLES := 48  # samples of a move's path (a multiple of every in-between count a unit draws: 2, 3, 4, 6, 8, 12)
const POINTS := {"P": ["s", 1], "belt": ["b", 1], "T": ["t", 1], "N": ["n", 1], "sh_l": ["u", 1], "el_l": ["u", 2], "wr_l": ["a", 2],
	"sh_r": ["U", 1], "el_r": ["U", 2], "wr_r": ["A", 2], "hip_l": ["i", 1], "knee_l": ["i", 2], "ankle_l": ["k", 2],
	"hip_r": ["I", 1], "knee_r": ["I", 2], "ankle_r": ["K", 2]}
static var _walks := {}


# Every walk dropped (the rig changed: FolkTree.forget).
static func forget() -> void:
	_walks.clear()


# A pose's points in cell pixels (floats): POINTS, each hand's middle (mid_l, mid_r: where it holds), and "head" (the head's top-left
# pixel as cut() places it, with its offsets eased from a's to b's t of the way when a and b are given).
static func _points(Bd: Dictionary, pose: Dictionary, sub: Dictionary, t := 0.0, a := {}, b := {}, sb := {}) -> Dictionary:
	var ba := bones(Bd, pose)  # a drawing already walked (an in-between, walked again toward an effect's next step) at its own pixels
	var bs: Array = ba[0]
	var out := {}
	var by := {}
	for bone: Array in bs:
		if String(bone[0]) == "s" and (int(bone[5]) & UvFolk.SKIRT) != 0:
			continue
		by[String(bone[0])] = bone
	for n: String in POINTS:
		var e: Array = POINTS[n]
		if by.has(e[0]):
			out[n] = by[e[0]][e[1]]
	for s: String in ["l", "r"]:
		var h: String = "h" if s == "l" else "H"
		if by.has(h):
			out["mid_" + s] = [(float(by[h][1][0]) + float(by[h][2][0])) / 2.0, (float(by[h][1][1]) + float(by[h][2][1])) / 2.0]
	if pose.get("at_neck") is Array:
		var O := Vector2i(int(UvFolk.R()["origin"][0]), int(UvFolk.R()["origin"][1]))
		var hp := O + Vector2i(int(pose["at_neck"][0]), int(pose["at_neck"][1])) + head_shift(pose, sb if t >= 1.0 else sub)
		out["head"] = [float(hp.x) + 0.5, float(hp.y) + 0.5]
	elif out.has("N"):
		var tuck := int(Bd["neck"][2]) if (Bd["neck"] as Array).size() > 2 else 0
		var ha: Array = (a if not a.is_empty() else pose).get("head", [0, 0])
		var hb: Array = (b if not b.is_empty() else pose).get("head", [0, 0])
		var ca := head_shift(a if not a.is_empty() else pose, sub)
		var cb := head_shift(b, sb) if not b.is_empty() else ca
		out["head"] = [float(out["N"][0]) + 0.5 + _lerp(int(ha[0]) + ca.x, int(hb[0]) + cb.x, t),
			float(out["N"][1]) + 0.5 + tuck + _lerp(int(ha[1]) + ca.y, int(hb[1]) + cb.y, t)]
	return out


# The whole-pixel path each point takes from key a to key b: {point: [x path, y path]} (_deblip's), from the eased pose sampled
# WALK_SAMPLES times, the blips taken out.
static func walk(fig: Dictionary, a: Dictionary, b: Dictionary, sa := {}, sb := {}) -> Dictionary:
	var Bd := FolkBuild.body_of(fig)
	var key := [Bd, a, b, sa.get("look"), sb.get("look")].hash()
	if _walks.has(key):
		return _walks[key]
	var samples: Array = []
	for i in WALK_SAMPLES + 1:
		var t := float(i) / float(WALK_SAMPLES)
		var p: Dictionary = a if i == 0 else (b if i == WALK_SAMPLES else eased(a, b, t))
		samples.append(_points(Bd, p, sa, t, a, b, sb))
	var out := {}
	for n: String in samples[0]:
		var ok := true
		for s: Dictionary in samples:
			ok = ok and s.has(n)
		if not ok:
			continue
		var axes: Array = []
		for ax in 2:
			var vals: Array = []
			for s: Dictionary in samples:
				vals.append(float(s[n][ax]))
			axes.append(_deblip(vals))
		out[n] = axes
	if _walks.size() >= 4096:
		_walks.clear()
	_walks[key] = out
	return out


# One axis's path over the samples (floats) as pixels, each blip taken out: a pixel left and come back to while the float never got as
# much as BLIP past that pixel's edge (a hip at rest grazing the row above as its legs' angles ease) stays the pixel it was; an arc
# that truly rises and falls keeps its peak. [[pixel, the sample it starts at], ...] in order.
const BLIP := 0.5
const EDGE := 1e-6  # between the keys, a float this close under a pixel's edge is on it (sums of cosines land a hair short: 27.999999 is row 28); the keys floor as cut() does
static func _deblip(vals: Array) -> Array:
	var L: Array = [[int(floor(float(vals[0]))), 0]]  # [pixel, the sample it starts at]
	var last := vals.size() - 1
	for i in range(1, vals.size()):
		var f := float(vals[i])
		var v := int(floor(f + (EDGE if i < last else 0.0)))
		if v == int(L[-1][0]):
			continue
		var j := L.size() - 2
		while j >= 0 and int(L[j][0]) != v:
			j -= 1
		if j >= 0:
			var over := 0.0  # how far past pixel v's edges the float went since it left v
			for m in range(int(L[j + 1][1]), i):
				var g := float(vals[m])
				over = maxf(over, maxf(float(v) - g, g - float(v + 1)))
			if over < BLIP:
				L.resize(j + 1)
				continue
		L.append([v, i])
	return L


# The pixel of a walk t of the way along the move: on each axis the pixel the path holds at that time (so a joint keeps time with the
# joint it hangs on, as the limb moves whole).
static func _walked(path: Array, t: float) -> Vector2i:
	var k := t * float(WALK_SAMPLES) + 1e-6
	var out := Vector2i.ZERO
	for ax in 2:
		var L: Array = path[ax]
		var v: int = L[0][0]
		for e: Array in L:
			if float(e[1]) <= k:
				v = e[0]
		out[ax] = v
	return out


# UvFolk.bones of a pose, with an in-between's walked points (pose "at", "at_neck": inbetween) in place of the eased ones: each bone drawn
# between its joints' pixels, the hips and skirt with the pelvis, the feet with the ankles, the hands from the wrists through their
# walked middles; the anchors (neck, hands, feet) to match.
static func bones(Bd: Dictionary, pose: Dictionary) -> Array:
	var ba := _hemmed(UvFolk.bones(Bd, pose), pose)
	var at: Variant = pose.get("at")
	if not at is Dictionary:
		return ba
	var A: Dictionary = at
	var S := {}
	var by := {}
	for bone: Array in ba[0]:
		if not (String(bone[0]) == "s" and (int(bone[5]) & UvFolk.SKIRT) != 0):
			by[String(bone[0])] = bone
	for n: String in POINTS:
		if by.has(POINTS[n][0]):
			S[n] = by[POINTS[n][0]][POINTS[n][1]]
	var P := func(n: String) -> Array: return A[n] if A.has(n) else S.get(n, [0.0, 0.0])
	var dlt := func(n: String) -> Array: return [float(P.call(n)[0]) - float(S[n][0]), float(P.call(n)[1]) - float(S[n][1])] if S.has(n) else [0.0, 0.0]
	var tip := {}
	for s: String in ["l", "r"]:
		var h: String = "h" if s == "l" else "H"
		if by.has(h):
			var wr: Array = P.call("wr_" + s)
			if A.has("mid_" + s):
				var m: Array = A["mid_" + s]
				tip[s] = [2.0 * float(m[0]) - float(wr[0]), 2.0 * float(m[1]) - float(wr[1])]
			else:
				var d: Array = dlt.call("wr_" + s)
				tip[s] = UvFolk.add(by[h][2], d)
	var out: Array = []
	for bone: Array in ba[0]:
		var g: Array = bone.duplicate()
		match String(bone[0]):
			"s":
				g[1] = P.call("P")
				g[2] = UvFolk.add(bone[2], dlt.call("P"))
			"b": g[1] = P.call("belt"); g[2] = P.call("P")
			"t": g[1] = P.call("T"); g[2] = P.call("belt")
			"n": g[1] = P.call("N"); g[2] = P.call("T")
			"u": g[1] = P.call("sh_l"); g[2] = P.call("el_l")
			"a": g[1] = P.call("el_l"); g[2] = P.call("wr_l")
			"h": g[1] = P.call("wr_l"); g[2] = tip["l"]
			"U": g[1] = P.call("sh_r"); g[2] = P.call("el_r")
			"A": g[1] = P.call("el_r"); g[2] = P.call("wr_r")
			"H": g[1] = P.call("wr_r"); g[2] = tip["r"]
			"i": g[1] = P.call("hip_l"); g[2] = P.call("knee_l")
			"k": g[1] = P.call("knee_l"); g[2] = P.call("ankle_l")
			"I": g[1] = P.call("hip_r"); g[2] = P.call("knee_r")
			"K": g[1] = P.call("knee_r"); g[2] = P.call("ankle_r")
			"f":
				g[1] = UvFolk.add(bone[1], dlt.call("ankle_l"))
				g[2] = UvFolk.add(bone[2], dlt.call("ankle_l"))
			"F":
				g[1] = UvFolk.add(bone[1], dlt.call("ankle_r"))
				g[2] = UvFolk.add(bone[2], dlt.call("ankle_r"))
		out.append(g)
	var an: Dictionary = (ba[1] as Dictionary).duplicate(true)
	var Ox := int(UvFolk.R()["origin"][0])
	var Oy := int(UvFolk.R()["origin"][1])
	if pose.get("at_neck") is Array:
		an["neck"] = [int(pose["at_neck"][0]), int(pose["at_neck"][1])]
	for s: String in ["l", "r"]:
		if A.has("mid_" + s) and an.has("hand_" + s):
			var m: Array = A["mid_" + s]
			an["hand_" + s] = [int(floor(float(m[0]))) - Ox, int(floor(float(m[1]))) - Oy, an["hand_" + s][2]]
		if an.has("foot_" + s) and S.has("ankle_" + s):
			var d := _fl(P.call("ankle_" + s)) - _fl(S["ankle_" + s])
			an["foot_" + s] = [int(an["foot_" + s][0]) + d.x, int(an["foot_" + s][1]) + d.y]
	return [out, an]


# A robe's hem swung (pose "hem": whole px, + the way the unit faces; an attack's settle, FolkCombat.phased): the skirt's lower end moved,
# so the cloth hangs that way from the hips. A pose without its own hem: the cloth follows the hair's sideways throw (HEM_TRAIL px at a
# throw of HEM_TRAIL_AT or more: a stop, a hit, a whirl swing the robe with the hair; not a stiff skirt, dressed_pose, nor a body turned
# a quarter, whose drawing turned() sets back on its lowest row). Live tree only (no figure the baked renderers draw has it).
const HEM_TRAIL := 1
const HEM_TRAIL_AT := 2
static func _hemmed(ba: Array, pose: Dictionary) -> Array:
	var h := int(pose["hem"]) if pose.get("hem") != null else (hem_of(pose) if posmod(int(pose.get("spin", 0)), 4) == 0 else 0)  # not while turned
	if h == 0:
		return ba
	var out: Array = []
	for bone: Array in ba[0]:
		if String(bone[0]) == "s" and (int(bone[5]) & UvFolk.SKIRT) != 0:
			var g: Array = bone.duplicate()
			g[2] = [float(bone[2][0]) + h, float(bone[2][1])]
			out.append(g)
		else:
			out.append(bone)
	return [out, ba[1]]


# The hem a pose's hair throw carries (no hem of its own): HEM_TRAIL px the way a sideways throw of HEM_TRAIL_AT or more goes.
static func hem_of(pose: Dictionary) -> int:
	var j: Variant = pose.get("hair")
	if not (j is Array) or (j as Array).size() < 2 or int(j[1]) < HEM_TRAIL_AT:
		return 0
	match String(j[0]):
		"right": return HEM_TRAIL
		"left": return -HEM_TRAIL
	return 0


# Each limb's joints [root, middle, end] in cell pixels (floats) for a pose: arms shoulder, elbow, wrist; legs hip, knee, ankle.
static func _chain_joints(Bd: Dictionary, pose: Dictionary) -> Dictionary:
	var out := {}
	for bone: Array in bones(Bd, pose)[0]:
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
# back as DollLook.resolve does (its stem, then idle). lead: the hair the animation before ended on (FolkHair.follow).
static func table_keys(fig: Dictionary, name: String, tables := {}, lead: Variant = null) -> Dictionary:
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
	if FolkImpact.is_name(name):  # the guard impact, tuned by its numbers (folk_impact.gd)
		a = FolkImpact.table(fig, T, name)
	for x: String in chain:
		if a.is_empty() and T.has(x):
			a = T[x]
			break
	var subs: Array = a.get("frames", [{"a": "idle", "k": 0}])
	var out: Array = []
	var ps: Array = []
	for sub: Dictionary in subs:
		ps.append(UvFolk.pose_of(fig, sub))
	FolkDepth.settle(fig, ps, bool(a.get("loop", false)))  # each arm's depth along the keys, with hysteresis (folk_depth.gd)
	FolkHair.follow(fig, ps, subs, bool(a.get("loop", false)), lead)  # the hair along the keys: trailing the motion, settling after a throw (folk_hair.gd)
	hair_follow(ps, bool(a.get("loop", false)))  # then at most a pixel's push a key from where it was: no snap from one far side to the other
	for i in subs.size():
		out.append([ps[i], subs[i]])
	var TT := FolkRate.timed(fig, name, {"fps": a.get("fps", 8), "loop": a.get("loop", false), "frames": subs})  # the tempo, an attack's density (docs/folk/runtime.md "Tempo")
	return {"fps": float(TT["fps"]), "loop": bool(a.get("loop", false)), "keys": out, "durs": TT["durs"], "most": TT["most"], "tempo": TT["tempo"]}


# A table animation (table_keys) as n frames [pose, sub]: key frames exactly, in-betweens at whole-pixel steps (inbetween) between
# neighbouring keys, each with the earlier key's sub-frame. Two identical neighbours (a held frame) stay as they are.
static func table_timeline(fig: Dictionary, K: Dictionary, n: int) -> Array:
	var P: Array = K["keys"]
	var N := P.size()
	if N <= 1:
		return P.duplicate()
	n = maxi(n, 2)
	var loop: bool = K["loop"]
	var span := N if loop else N - 1
	var den := n if loop else n - 1
	var out: Array = []
	for i in n:
		var num := i * span
		var ka := num / den
		var rem := num % den
		var kb := (ka + 1) % N if loop else mini(ka + 1, N - 1)
		var a: Array = P[ka % N]
		out.append([inbetween(fig, a[0], P[kb][0], float(rem) / float(den), a[1], P[kb][1]), a[1]] if rem != 0 and a[0] != P[kb][0] else a)
	return out


# How many frames a table animation takes at a frame rate (frames_at for table_keys).
static func table_frames_at(K: Dictionary, fps: float) -> int:
	var N: int = (K["keys"] as Array).size()
	var span := N if K["loop"] else N - 1
	return maxi(2 if N > 1 else 1, UvFolk.rnd(span * fps / maxf(float(K["fps"]), 0.01)) + (0 if K["loop"] else 1))


# A table animation (table_keys) drawn at a draw rate with key priority (FolkRate.steps, docs/folk/runtime.md "Draw rate"): every key at
# its own time, the in-betweens between two keys splitting its time evenly, the animation as long as its keys whatever the rate (a
# one-shot's last key held a key's length). [{pose, sub, dur (seconds), key, step, steps}] in order. rate 0: keys only.
static func table_schedule(fig: Dictionary, K: Dictionary, rate: float) -> Array:
	var P: Array = K["keys"]
	var N := P.size()
	var kd := 1.0 / maxf(float(K["fps"]), 0.01)
	var loop: bool = K["loop"]
	var D := key_durs(K)
	var S := FolkRate.steps(D, loop, rate, key_mins(K), float(K.get("most", 0.0)), FolkRate.spared((K["keys"] as Array).map(func(k: Array) -> Dictionary: return k[1])))
	var out: Array = []
	for i in N:
		var a: Array = P[i]
		var n: int = S[i]
		var b: Array = P[(i + 1) % N] if loop or i + 1 < N else a
		for s in n:
			var p: Dictionary = a[0] if s == 0 or a[0] == b[0] else inbetween(fig, a[0], b[0], ease_t(a[1], float(s) / float(n)), a[1], b[1])
			out.append({"pose": p, "sub": a[1], "dur": float(D[i]) / float(n), "key": i, "step": s, "steps": n})
	return out


# Each key's length of time in seconds (a key's sub-frame "dur": its length in keys at the table's fps, 1 when unset: the attack phases,
# docs/folk/combat.md "Attack phases").
static func key_durs(K: Dictionary) -> Array:
	var kd := 1.0 / maxf(float(K["fps"]), 0.01)
	var out: Array = []
	var D: Array = K.get("durs", [])  # (table_keys: FolkRate.timed's, an attack's slow phases drawn out for its density)
	var i := 0
	for a: Array in K["keys"]:
		out.append(kd * (float(D[i]) if i < D.size() else float((a[1] as Dictionary).get("dur", 1.0))))
		i += 1
	return out


# The fewest drawings each key gets (sub "draw": a slow phase's eased in-betweens, drawn whatever the rate; 1 when unset).
static func key_mins(K: Dictionary) -> Array:
	var out: Array = []
	for a: Array in K["keys"]:
		out.append(int((a[1] as Dictionary).get("draw", 1)))
	return out


# How far toward the next key an in-between t of the way in time has come, by the key's ease (sub "ease": "in" starts slow, t squared; "out"
# ends slow; "inout" both; none: as the time goes). The attack phases (FolkCombat.phased) ease their wind-up in and their follow-through out.
static func ease_t(sub: Dictionary, t: float) -> float:
	match String(sub.get("ease", "")):
		"in":
			return t * t
		"out":
			return 1.0 - (1.0 - t) * (1.0 - t)
		"inout":
			return t * t * (3.0 - 2.0 * t)
	return t


# An animation as n poses: its key poses with in-betweens, n per loop (or from first to last key for one that does not loop). When n
# is a multiple of the key count (or the keys a multiple of n) every key pose is drawn as it is.
static func timeline(fig: Dictionary, anim: String, n: int) -> Array:
	var K := keys(fig, anim)
	var P: Array = K["poses"]
	var N := P.size()
	var out: Array = []
	if N <= 1:
		return P.duplicate()
	n = maxi(n, 2)
	var loop: bool = K["loop"]
	var span := N if loop else N - 1
	var den := n if loop else n - 1
	for i in n:
		var num := i * span
		var ka := num / den
		var rem := num % den
		var kb := (ka + 1) % N if loop else mini(ka + 1, N - 1)
		out.append(inbetween(fig, P[ka], P[kb], float(rem) / float(den)) if rem != 0 else P[ka % N])
	return out


# How many frames an animation takes at a frame rate: the key poses' own length of time (keys / their fps), never fewer than 2.
static func frames_at(fig: Dictionary, anim: String, fps: float) -> int:
	var K := keys(fig, anim)
	var N: int = (K["poses"] as Array).size()
	var span := N if K["loop"] else N - 1
	return maxi(2, UvFolk.rnd(span * fps / float(K["fps"])) + (0 if K["loop"] else 1))


static func _px_of(layers: Array, nm: String) -> Dictionary:
	for L: Dictionary in layers:
		if String(L["name"]) == nm:
			return L["px"]
	return {}
