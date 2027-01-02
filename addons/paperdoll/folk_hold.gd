@tool
class_name FolkHold
extends RefCounted

# Holds (docs/folk/magic.md "Palm-up holds", docs/folk/weapons.md "Grounded staffs"; Jackson, 2026-12-28: "if a wizard holds lightning,
# flame etc, arm should face open palm upwards as if managing it / holding an orb / staff users should allow staff to rest on ground /
# bottom of staff anchored to ground for many animations, they may rest weight on it"). Rules: Assets/rigs/folk.d/82-holds.json (holds).
#
# Composition, not sets: held() lays a hold over a pose after everything else (UvFolk.pose_of's last step), keyed by the frame's stage,
# its energies' kinds and anchors, the hand items' tags and the animation's name; the live tree draws what the pose asks (FolkTreePose.cut):
# - palm_l / palm_r: that hand drawn as an open palm, flat and cupped (palm_px), the energy just above it; palm_lift_l / _r: a palm item
#   (the orb) lifted to rest on it.
# - staff_ground {x | ankle+dx, lift}: the staff's foot stood on the ground row (grounded): at x (cell columns from the origin), or a
#   foot's column plus dx (walking: as planted as that foot), or, with neither, slid along its shaft through the hand; lift rows up.
# Only the live tree draws them (as attachments): the baked strips (UvFolk.compose, Util/folk.py) don't take the hook.

static var _busy := false  # working out a figure's own keys (rest, walk plan): the holds stay off while they are read
static var _plans := {}  # [figure hash, anim] -> walk plan / rest; cleared with the rig
static var _plans_rig: Variant = null
static var clear_face := true  # palm-up holds kept clear of the face (clear_of_face); off: the samples' before
static var staff_beside := true  # a staff stood through the body during a cast moved beside it (beside_body); off: the samples' before


static func rules() -> Dictionary:
	return UvFolk.R().get("holds", {})


static func _plan_cache() -> Dictionary:
	if not is_same(_plans_rig, UvFolk.R()):
		_plans.clear()
		_plans_rig = UvFolk.R()
	return _plans


# Whether an animation is in a list: by name, or a variant of one (invoke_raise_held of invoke_raise).
static func listed(list: Array, anim: String, variants := true) -> bool:
	if list.has(anim):
		return true
	if variants:
		for n: Variant in list:
			if anim.begins_with(String(n) + "_"):
				return true
	return false


static func held(fig: Dictionary, pose: Dictionary, anim: String, k: int) -> Dictionary:
	if _busy or rules().is_empty():
		return pose
	pose = palm(fig, pose, anim)
	pose = clear_of_face(fig, pose, held_up(fig, pose))  # a symbol presented before the body, kept off the face too
	return staff(fig, pose, anim, k)


# The hands holding an item up before the body that isn't on a palm (the off hand's small item presented or gripped: a holy symbol, a
# wand; a main item carried held up), not behind the body: {hand: true} (clear_of_face keeps them off the face as it does the palms).
static func held_up(fig: Dictionary, pose: Dictionary) -> Dictionary:
	var out := {}
	var back: Array = pose.get("back", [])
	if fig.get("offhand") and FolkGrip.offhand_drawn(fig) and not pose.get("palm_l", false) and not "al" in back:
		if FolkItems.hold_name(FolkItems.off_of(fig)) in ["present", "grip"] and FolkTreePose.small_item(fig, "hand_l"):
			out["hand_l"] = true  # (a symbol, an orb, a wand: not a shield, a lantern on its chain or a weapon on guard)
	if fig.get("weapon") and FolkItems.has(FolkItems.main_of(fig), "held_up"):
		var h := FolkItems.main_hand(fig)
		if not pose.get("palm_" + h.substr(5), false) and not ("al" if h == "hand_l" else "ar") in back and not pose.get("two", false):
			out[h] = true
	return out


# ---- palm-up ----
# Where an energy between the hands is held on a palm: over the forward (far) hand, unless it holds something (then the near one).
static func between_hand(fig: Dictionary, at: String) -> String:
	if at != "between":
		return at
	return "hand_r" if item_in(fig, "hand_r") == "" or palm_item(item_in(fig, "hand_r")) else "hand_l"



# The item a hand holds ("" none): the main item in the main hand, the off item in the near hand.
static func item_in(fig: Dictionary, hand: String) -> String:
	if fig.get("weapon") and FolkItems.main_hand(fig) == hand:
		return FolkItems.main_of(fig)
	if hand == "hand_l" and fig.get("offhand"):
		return FolkItems.off_of(fig)
	return ""


static func palm_item(path: String) -> bool:
	return path != "" and (((rules().get("palm", {}) as Dictionary).get("items", []) as Array).has(String(FolkItems.entry(path).get("id", "")))
		or bool(FolkItems.entry(path).get("palm", false)))  # (a catalogue entry's own "palm": the light orbs)


# The turn an item in a hand is drawn at (as the cut draws it): the main item upright or by the hand's weapon angle, the off item at its turn.
static func item_turn(fig: Dictionary, hand: String, fr: Dictionary) -> int:
	var p := item_in(fig, hand)
	if hand == "hand_l" and p == FolkItems.off_of(fig) and not (fig.get("weapon") and FolkItems.main_hand(fig) == "hand_l"):
		return FolkItems.off_turn(fig)
	return 0 if FolkItems.upright(p) else posmod(int(fr[hand][2]), 16)


# The palm's size on a body: [length along the hand, rows from the hand's anchor to its top]: a hand's length plus its width less one.
static func palm_size(Bd: Dictionary) -> Vector2i:
	var aw := int(Bd["arm"][3])
	var ah := int(Bd["arm"][2])
	return Vector2i(ah + maxi(1, aw - 1), aw / 2)


static func palm(fig: Dictionary, pose: Dictionary, anim: String) -> Dictionary:
	var P: Dictionary = rules().get("palm", {})
	if P.is_empty() or listed(P.get("skip", []), anim) or pose.get("two", false):
		return pose
	var hands := {}  # hand -> true
	for h: String in ["hand_l", "hand_r"]:
		if h == "hand_l" and pose.get("palm_off", false):  # a key that swings the near arm itself, its item gripped (the jump attack's balance: docs/folk/combat.md)
			continue
		if palm_item(item_in(fig, h)) and not ("al" if h == "hand_l" else "ar") in (pose.get("back", []) as Array):
			hands[h] = true  # the orb rests on the open palm whenever it's held
	var es := FolkCompose._energies(pose.get("energy"))
	var stage := String(pose.get("stage", ""))
	if (P.get("stages", []) as Array).has(stage):
		for e: Variant in es:
			if not (e is Dictionary) or not (P.get("kinds", []) as Array).has(String((e as Dictionary).get("kind", "orb"))):
				continue
			var at := between_hand(fig, String((e as Dictionary).get("at", "hand_l")))
			if at in ["hand_l", "hand_r"] and (item_in(fig, at) == "" or palm_item(item_in(fig, at))):
				hands[at] = true
	if hands.is_empty():
		return pose
	var out := pose.duplicate(true)
	var F: Array = P.get("fore", [95, 115])
	var U: Array = P.get("upper", [-50, 60])
	for h: String in hands:
		var key := "al" if h == "hand_l" else "ar"
		var limb: Array = out[key]
		var fore := float(limb[1])
		var ie: Dictionary = FolkItems.entry(item_in(fig, h)) if item_in(fig, h) != "" else {}
		var Fh: Array = ie.get("palm_fore", F)  # a palm item's own arm (a light orb held out before the face, not under it)
		var Uh: Array = ie.get("palm_upper", U)
		if absf(fore) < float(P.get("raised", 140)):  # level or slightly raised: the forearm brought up under the energy
			var nl := limb.duplicate()
			nl[0] = clampf(float(limb[0]), float(Uh[0]), float(Uh[1]))
			nl[1] = clampf(fore if fore > 0.0 else float(Fh[0]), float(Fh[0]), float(Fh[1]))
			out[key] = nl
		out["palm_" + h.substr(5)] = true
	# the energy just above the palm (or at the palm item's glass, lifted with it)
	var Bd := FolkBuild.body_of(fig)
	var fr: Dictionary = UvFolk.bones(Bd, out)[1]
	var ps := palm_size(Bd)
	for h: String in hands:
		var it := item_in(fig, h)
		if it != "":
			var low := -999
			for q: Vector2i in FolkGrip.weapon_px(it, item_turn(fig, h, fr)):
				if q.y < 0:  # its handle (at and below the grip) is left out on the palm
					low = maxi(low, q.y)
			out["palm_lift_" + h.substr(5)] = -ps.y - low  # its lowest row in the palm's cup (the palm drawn over it)
	if es.is_empty():
		return clear_of_face(fig, out, hands)
	var el0 := String(fig.get("element", "")) if fig.get("element") else String(FolkCompose.rules().get("element", "arcane"))
	var outs: Array = []
	for e: Variant in es:
		var d: Dictionary = (e as Dictionary).duplicate() if e is Dictionary else {}
		var at := between_hand(fig, String(d.get("at", "hand_l")))
		if d.is_empty() or not (P.get("kinds", []) as Array).has(String(d.get("kind", "orb"))) or not (stage in P.get("stages", [])):
			outs.append(e)
			continue
		var on: Array = [at]
		if not hands.has(at):
			outs.append(e)
			continue
		d["at"] = at
		var el := String(d.get("tint", "")) if d.get("tint") else el0
		var level := true  # a level palm (not raised overhead): the energy no bigger than max_size, so it stays clear of the face
		for h: String in on:
			if absf(float(pose[("al" if h == "hand_l" else "ar")][1])) >= float(P.get("raised", 140)):
				level = false
		var ms: Variant = (P.get("max_size", {}) as Dictionary).get(at)
		if level and ms != null and int(d.get("size", 1)) > int(ms):
			d["size"] = int(ms)
		var gap := int((P.get("gap", {}) as Dictionary).get(el, 0))
		var kind := String(d.get("kind", "orb"))  # sparks closing in (mote) gather on where the orb will sit: placed as the orb is
		var s := FolkCompose.stamp("orb" if kind == "mote" else kind, int(d.get("size", 1)), null if kind == "mote" else d.get("phase"))
		var hgt := s.size()
		var it2 := item_in(fig, at)
		if it2 != "":  # the energy at the item's own tip (FolkCompose.anchor adds it, moved with the item: the cut's item_d)
			d["dx"] = 0
			d["dy"] = -gap
		else:
			d["dx"] = (ps.x - 1) / 2 - 1
			d["dy"] = -ps.y - gap - (hgt - hgt / 2)  # its bottom row on the row above the palm
		outs.append(d)
	out["energy"] = outs if pose.get("energy") is Array else outs[0]
	return clear_of_face(fig, out, hands)


# An item's pixels (offsets from its grip) as it rests on a palm: its handle (the rows at and below the grip) left out.
static func on_palm(px: Dictionary, palm: bool) -> Dictionary:
	if not palm:
		return px
	var out := {}
	for q: Vector2i in px:
		if q.y < 0:
			out[q] = px[q]
	return out


# The palm drawing over a hand's own pixels (the cut's hand layer): its lightest tone on the palm's top row, its darkest on the row
# under it (the back of the hand in shadow, a pixel shorter), its middle tone on the fingertips curled up at the front: [pixels, owners].
static func palm_px(hand: Dictionary, own: Dictionary, a: Vector2i, Bd: Dictionary) -> Array:
	if hand.is_empty():
		return [hand, own]
	var cols: Array = []
	var by := {}
	var keys := hand.keys()
	keys.sort()
	for k: Vector2i in keys:
		var c: Color = hand[k]
		var rgb := c.to_rgba32()
		if not by.has(rgb):
			by[rgb] = k
			cols.append(c)
	cols.sort_custom(func(x: Color, y: Color) -> bool:
		var lx := x.r8 * 299 + x.g8 * 587 + x.b8 * 114
		var ly := y.r8 * 299 + y.g8 * 587 + y.b8 * 114
		return lx > ly or (lx == ly and x.to_rgba32() > y.to_rgba32()))
	var light: Color = cols[0]
	var dark: Color = cols[cols.size() - 1]
	var mid: Color = cols[cols.size() / 2] if cols.size() > 2 else light
	var ps := palm_size(Bd)
	var top := a.y - ps.y
	var x0 := a.x - 1
	var px := {}
	var ow := {}
	var put := func(k: Vector2i, c: Color) -> void:
		px[k] = c
		var src: Vector2i = by[c.to_rgba32()]
		if own.has(src):
			ow[k] = own[src]
	for i in ps.x:
		put.call(Vector2i(x0 + i, top), light)
	for i in ps.x - 1:
		put.call(Vector2i(x0 + i, top + 1), dark)
	put.call(Vector2i(x0 + ps.x - 1, top - 1), mid)
	return [px, ow]


# The cut's hand layers drawn as palms where the pose asks (palm_l, palm_r).
static func palms(fig: Dictionary, Bd: Dictionary, fr: Dictionary, O: Vector2i, pose: Dictionary, layers: Array) -> void:
	for s: String in ["l", "r"]:
		if not pose.get("palm_" + s, false):
			continue
		for L: Dictionary in layers:
			if String(L["name"]) == "hand_" + s:
				var a := O + Vector2i(int(fr["hand_" + s][0]), int(fr["hand_" + s][1]))
				var r := palm_px(L["px"], L.get("own", {}) if L.get("own") is Dictionary else {}, a, Bd)
				L["px"] = r[0]
				L["own"] = r[1]
				L.erase("tex_of")  # a drawing of its own (the bone's cached texture is the hand's)
				break


# ---- grounded staffs ----
# The hand holding a staff ("" none) and its arm: the main item's hand, else the near hand's off item.
static func staff_hand(fig: Dictionary) -> String:
	if fig.get("weapon") and (FolkItems.has(FolkItems.main_of(fig), "staff") or FolkItems.has(FolkItems.main_of(fig), "ground")):
		return FolkItems.main_hand(fig)
	if FolkItems.off_of(fig) != "" and (FolkItems.has(FolkItems.off_of(fig), "staff") or FolkItems.has(FolkItems.off_of(fig), "ground")):
		return "hand_l"
	return ""


# How much weight a unit puts on its ground item, 0..3 (holds.staff.support): the figure's own "support", else the first of its tags the
# rules name (frail, elder ...), else its item's (a cane), else 0.
static func support_of(fig: Dictionary) -> int:
	var SP: Dictionary = (rules().get("staff", {}) as Dictionary).get("support", {})
	if fig.get("params") is Dictionary and (fig["params"] as Dictionary).get("support") != null:  # a per-unit override (the Tavern's picker)
		return clampi(int(fig["params"]["support"]), 0, 3)
	if fig.get("support") != null:
		return clampi(int(fig["support"]), 0, 3)
	var TG: Dictionary = SP.get("tags", {})
	for t: Variant in fig.get("tags", []):
		if TG.has(String(t)):
			return clampi(int(TG[String(t)]), 0, 3)
	var hand := staff_hand(fig)
	if hand != "":
		var path := item_in(fig, hand)
		var IT: Dictionary = SP.get("items", {})
		for t: String in IT:
			if FolkItems.has(path, t):
				return clampi(int(IT[t]), 0, 3)
	return 0


# The support level's value in a list of four (holds.staff.support[key]), or dflt.
static func _sup(key: String, s: int, dflt: Variant) -> Variant:
	var SP: Dictionary = (rules().get("staff", {}) as Dictionary).get("support", {})
	var L: Variant = SP.get(key)
	if L is Array and (L as Array).size() > s:
		return L[s]
	return dflt


# The body bearing weight on the item (support s): the lean toward it, the trunk's hunch, the head forward and down.
static func _bear(out: Dictionary, s: int, toward: float) -> void:
	if s <= 0:
		return
	out["lean"] = float(out.get("lean", 0)) + float(_sup("lean", s, 0)) * toward
	out["hunch"] = float(out.get("hunch", 0)) + float(_sup("hunch", s, 0)) * toward
	var hd: Array = _sup("head", s, [0, 0])
	if int(hd[0]) != 0 or int(hd[1]) != 0:
		var h0: Array = out.get("head", [0, 0]) if out.get("head") is Array else [0, 0]
		out["head"] = [float(h0[0]) + float(hd[0]) * toward, float(h0[1]) + float(hd[1])]


static func ground_row() -> int:
	return int((FolkGrip.rules().get("plant", {}) as Dictionary).get("ground", -1))


# The item's lowest pixel (its foot) among offsets or cell pixels: the lowest row, then the leftmost.
static func foot_of(px: Variant) -> Vector2i:
	var f := Vector2i(0, -999)
	var first := true
	for q: Vector2i in px:
		if first or q.y > f.y or (q.y == f.y and q.x < f.x):
			f = q
			first = false
	return f


# The item's top pixel (the topmost row, then the leftmost): what moving it is measured by (a palm leaves its handle out, not its top).
static func head_of(px: Variant) -> Vector2i:
	var f := Vector2i(0, 999)
	var first := true
	for q: Vector2i in px:
		if first or q.y < f.y or (q.y == f.y and q.x < f.x):
			f = q
			first = false
	return f


# The shaft's way up from the hand: toward the item's farthest pixel above the grip (as slid finds it), as [tx, ty]; [0, -1] for none.
static func shaft_dir(offs: Variant) -> Array:
	var far := Vector2i.ZERO
	var best := -1
	for q: Vector2i in offs:
		if q.y < 0 and q.x * q.x + q.y * q.y > best:
			best = q.x * q.x + q.y * q.y
			far = q
	if best <= 0:
		return [0.0, -1.0]
	return [float(far.x) / sqrt(float(best)), float(far.y) / sqrt(float(best))]


# How the item at offsets offs, held at hand h (anchor coords), slides along its shaft to stand its foot on row gy: the move [dx, dy].
static func slide_to(offs: Array, gy: int) -> Vector2i:
	var f := foot_of(offs)
	var t := shaft_dir(offs)
	var r := gy - f.y
	return Vector2i(UvFolk.rnd(float(t[0]) / float(t[1]) * float(r)) if absf(float(t[1])) > 1e-6 else 0, r)


# Whether the item's pixels moved by d still pass within a pixel of the hand (it's held).
static func holds(px: Variant, d: Vector2i, hand: Vector2i) -> bool:
	for q: Vector2i in px:
		var e: Vector2i = q + d - hand
		if absi(e.x) <= 1 and absi(e.y) <= 1:
			return true
	return false


# The staff's pixels (placed in the cell) with its foot stood on the ground row as the pose's staff_ground says (FolkTreePose.cut):
# at its column (x, or a foot's column plus dx) while the hand still holds it, else slid along its shaft through the hand; [pixels, move].
static func grounded(px: Dictionary, hand: Vector2i, spec: Dictionary, fr: Dictionary, O: Vector2i) -> Array:
	if px.is_empty():
		return [px, Vector2i.ZERO]
	var gy := O.y + ground_row() - int(spec.get("lift", 0))
	var f := foot_of(px)
	var X: Variant = null
	if spec.has("x"):
		X = O.x + int(spec["x"])
	elif spec.has("ankle"):
		X = O.x + int(fr["foot_" + String(spec["ankle"])][0]) + int(spec.get("dx", 0))
	if X != null:
		var d := Vector2i(int(X) - f.x, gy - f.y)
		if holds(px, d, hand):
			return [FolkTreePose._moved(px, d), d]
	var offs: Array = []
	for q: Vector2i in px:
		offs.append(q - hand)
	var d2 := slide_to(offs, gy - hand.y)
	if holds(px, d2, hand):
		return [FolkTreePose._moved(px, d2), d2]
	return [px, Vector2i.ZERO]


# A figure's own pose of a key, the holds off (what the rest and the walk plan are worked out from).
static func _own(fig: Dictionary, anim: String, k: int) -> Dictionary:
	_busy = true
	var p := UvFolk.pose_of(fig, {"a": anim, "k": k})
	_busy = false
	return p


# Where the staff rests: idle's first key, its foot slid to the ground through the hand: {x, w, p (the grip's offset from the foot), ok}.
static func rest(fig: Dictionary, hand: String) -> Dictionary:
	var C := _plan_cache()
	var key := [fig.hash(), "rest", hand]
	if C.has(key):
		return C[key]
	var p := _own(fig, "idle", 0)
	var Bd := FolkBuild.body_of(fig)
	var U := upright_of(fig, hand, "idle")
	if not U.is_empty():  # an upright staff rests where idle stands it: straight up, beside the body (upright_at)
		var ua := upright_at(fig, p, hand, U, 0)
		var outu := {"x": int(ua[0]), "w": U.get("w", 90), "g": int(ua[1]), "ok": true}
		C[key] = outu
		return outu
	var fr: Dictionary = UvFolk.bones(Bd, p)[1]
	var g := item_turn(fig, hand, fr)
	var offs: Array = FolkGrip.weapon_px(item_in(fig, hand), g)
	var h := Vector2i(int(fr[hand][0]), int(fr[hand][1]))
	var d := slide_to(offs, ground_row() - h.y)
	var f := foot_of(offs)
	var out := {"x": h.x + f.x + d.x, "w": p.get("w"), "g": g, "ok": absi(d.y) <= int((rules().get("staff", {}) as Dictionary).get("max_slide", 6))}
	C[key] = out
	return out


# The walk's plan: each key's foot column (planted: the far foot's plus foot_dx; lifted: on its way forward, rows up) and the grip's
# pixel on the shaft (kept all the walk: the hand doesn't slide along it).
static func walk_plan(fig: Dictionary, anim: String, hand: String) -> Dictionary:
	var C := _plan_cache()
	var key := [fig.hash(), anim, hand]
	if C.has(key):
		return C[key]
	var Wk: Dictionary = (rules().get("staff", {}) as Dictionary).get("walk", {})
	var U := upright_of(fig, hand, anim)
	var fdx := int(Wk.get("foot_dx", 0)) if U.is_empty() else int(U.get("walk_dx", 3))  # an upright staff planted a step further out
	var sup := support_of(fig)
	fdx += int(_sup("foot_dx", sup, 0))  # leaning on it: planted further ahead
	var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig, StringName(String(fig.get("held", "")))))
	var n := ((A.get(anim, {}) as Dictionary).get("frames", []) as Array).size()
	var Bd := FolkBuild.body_of(fig)
	var side := "r" if hand == "hand_r" else "l"
	var feet: Array = []
	var p0 := {}
	for k in n:
		var p := _own(fig, anim, k)
		if k == 0:
			p0 = p
		feet.append(int(UvFolk.bones(Bd, p)[1]["foot_" + side][0]) + fdx)
	var planted: Array = Wk.get("planted", [])
	var lift: Dictionary = Wk.get("lift", {})
	var cols: Array = []
	for k in n:
		if planted.has(k) or planted.has(float(k)):
			cols.append([feet[k], 0, true])
			continue
		var a := k  # the last planted key before it and the first after (round the loop)
		while a > -n and not (planted.has(posmod(a, n)) or planted.has(float(posmod(a, n)))):
			a -= 1
		var b := k
		while b < 2 * n and not (planted.has(posmod(b, n)) or planted.has(float(posmod(b, n)))):
			b += 1
		var fa := int(feet[posmod(a, n)])
		var fb := int(feet[posmod(b, n)])
		var x := fa + UvFolk.rnd(float(fb - fa) * float(k - a) / float(maxi(1, b - a)))
		cols.append([x, int(lift.get(str(k), 0)), false])
	if not U.is_empty():
		p0 = p0.duplicate()
		p0["w"] = U.get("w", 90)  # straight up the whole walk
	var fr0: Dictionary = UvFolk.bones(Bd, p0)[1]
	var g := item_turn(fig, hand, fr0)
	var offs: Array = FolkGrip.weapon_px(item_in(fig, hand), g)
	var f := foot_of(offs)
	var h0 := Vector2i(int(fr0[hand][0]), int(fr0[hand][1]))
	var grip := _grip_on(offs, f, Vector2i(int(cols[0][0]) if n > 0 else 0, ground_row()), h0.y - int(_sup("raise", sup, 0)))  # leaning on it: the hand higher on the shaft
	var out := {"cols": cols, "g": g, "grip": grip, "w": p0.get("w"), "dx": fdx}
	C[key] = out
	return out


# The shaft's pixel (as an offset from the item's foot) a hand at row y grips, the foot at F: the one whose row is nearest y (then the
# lower).
static func _grip_on(offs: Array, f: Vector2i, F: Vector2i, y: int) -> Vector2i:
	var best := Vector2i.ZERO
	var bd := 1 << 30
	for q: Vector2i in offs:
		var row := F.y + q.y - f.y
		var dd := absi(row - y)
		if dd < bd or (dd == bd and q.y - f.y > best.y):
			bd = dd
			best = q - f
	return best


# The arm solved so its hand lands on target T (anchor coords), if it can reach (within a pixel): the pose, else null.
static func _reach_to(fig: Dictionary, pose: Dictionary, key: String, T: Vector2i) -> Variant:
	var Bd := FolkBuild.body_of(fig)
	var ua := FolkGrip.solve(Bd, pose, key, [T.x, T.y])
	var out := FolkGrip._with(pose, key, int(ua[0]), int(ua[1]))
	var h: Array = UvFolk.bones(Bd, out)[1]["hand_" + ("l" if key == "al" else "r")]
	if absi(int(h[0]) - T.x) > 1 or absi(int(h[1]) - T.y) > 1:  # out of reach (the nearest pose a pixel or more away)
		return null
	return out


# The arm solved onto the shaft of an item standing with its foot at F: the shaft pixel at row y if the hand reaches it, else the
# nearest row it reaches (the hand a pixel or two along the shaft); null if none within four rows.
static func _reach_on(fig: Dictionary, pose: Dictionary, key: String, F: Vector2i, offs: Array, y: int) -> Variant:
	var f := foot_of(offs)
	for dy: int in [0, -1, 1, -2, 2, -3, 3, -4, 4]:
		var g := _grip_on(offs, f, F, y + dy)
		if F.y + g.y != y + dy:
			continue
		var r: Variant = _reach_to(fig, pose, key, F + g)
		if r != null:
			return r
	return null


static func staff(fig: Dictionary, pose: Dictionary, anim: String, k: int) -> Dictionary:
	var S: Dictionary = rules().get("staff", {})
	var hand := staff_hand(fig)
	if S.is_empty() or hand == "" or not listed(S.get("anims", []), anim, bool(S.get("variants", true))):
		return pose
	var SP: Dictionary = S.get("support", {})
	var ground_item := FolkItems.has(item_in(fig, hand), "ground") and not FolkItems.has(item_in(fig, hand), "staff")
	if ground_item and pose.get("two", false) and listed(SP.get("sentry", []), anim):
		pose = pose.duplicate()  # a sentry's stance: the spear stood on the ground in one hand (the near hand free, hanging at the side)
		pose["two"] = false
		if hand == "hand_r" and not FolkGrip.offhand_drawn(fig):
			var hang: Array = ((FolkGrip.rules().get("offhand", {}) as Dictionary).get("holds", {}) as Dictionary).get("hang", [-14, 30])
			pose = FolkGrip._with(pose, "al", int(hang[0]), int(hang[1]))
	if pose.get("two", false) or pose.get("plant") or pose.get("planted", false) or pose.get("staff_free", false) or FolkCombat.floats(fig):  # (a stride's bounce still plants; staff_free: a reaction keeps the staff as its key holds it, FolkImpact)
		return pose
	var key := "al" if hand == "hand_l" else "ar"
	if hand == "hand_l" and pose.get("own_hand", false):
		return pose
	var Bd := FolkBuild.body_of(fig)
	var path := item_in(fig, hand)
	var out := pose.duplicate()
	var toward := 1.0 if hand == "hand_r" else -1.0  # the staff's side: the far hand's is ahead
	var raise := 0
	var W: Dictionary = S.get("weight", {})
	var T2: Dictionary = S.get("tired", {})
	var tired := false
	for m: Variant in fig.get("modifiers", []):
		if (T2.get("modifiers", []) as Array).has(String(m)):
			tired = true
	var sup := support_of(fig)
	var bearing := sup > 0 and (listed(SP.get("anims", []), anim) or listed(W.get("anims", []), anim) or listed(T2.get("anims", []), anim))
	if bearing:  # leaning on it (holds.staff.support): the body over the item, the hand up its shaft
		_bear(out, sup, toward)
		raise = int(_sup("raise", sup, 0))
		if tired:
			out["lean"] = float(out.get("lean", 0)) + 2.0 * toward
			raise += 1
	elif tired and (listed(T2.get("anims", []), anim) or listed(W.get("anims", []), anim)):
		out["lean"] = float(out.get("lean", 0)) + float(T2.get("lean", 6)) * toward
		raise = int(T2.get("raise", 3))
	elif listed(W.get("anims", []), anim):
		out["lean"] = float(out.get("lean", 0)) + float(W.get("lean", 4)) * toward
		raise = int(W.get("raise", 2))
	var gy := ground_row()
	var Wk: Dictionary = S.get("walk", {})
	if listed(Wk.get("anims", []), anim, false):
		var plan := walk_plan(fig, anim, hand)
		var cols: Array = plan["cols"]
		if k >= cols.size():
			return pose
		if plan.get("w") != null:
			out["w"] = plan["w"]
		var c: Array = cols[k]
		var F := Vector2i(int(c[0]), gy - int(c[1]))
		var r: Variant = _reach_on(fig, out, key, F, FolkGrip.weapon_px(path, int(plan["g"])), F.y + (plan["grip"] as Vector2i).y)
		if r == null:
			return pose
		out = r
		var side := "r" if hand == "hand_r" else "l"
		out["staff_ground"] = {"ankle": side, "dx": int(plan.get("dx", Wk.get("foot_dx", 0)))} if c[2] else {"x": int(c[0]), "lift": int(c[1])}
		return out
	var fr: Dictionary = UvFolk.bones(Bd, out)[1]
	var h := Vector2i(int(fr[hand][0]), int(fr[hand][1]))
	var max_slide := int(S.get("max_slide", 6))
	if listed(S.get("fixed", []), anim):  # leaning on it where it rests: the foot kept, the hand on the shaft
		var R0 := rest(fig, hand)
		if not R0.get("ok", false):
			return pose
		if R0.get("w") != null:
			out["w"] = R0["w"]
		var offs0: Array = FolkGrip.weapon_px(path, int(R0["g"]))
		var f0 := foot_of(offs0)
		var F := Vector2i(int(R0["x"]), gy)
		var r2: Variant = _reach_on(fig, out, key, F, offs0, h.y - raise)
		if r2 != null:
			out = r2
		out["staff_ground"] = {"x": int(R0["x"])}
		return out
	var U := upright_of(fig, hand, anim)
	if not U.is_empty():  # straight up and down beside the body, the hand on the shaft (raise rows up it when leaning)
		var ua := upright_at(fig, out, hand, U, raise)
		if ua[2] != null:
			out = ua[2]
			out["staff_ground"] = {"x": int(ua[0])}
			return out
	var offs: Array = FolkGrip.weapon_px(path, item_turn(fig, hand, fr))
	var d := slide_to(offs, gy - h.y)
	if absi(d.y) > max_slide or absf(float(shaft_dir(offs)[1])) < float(S.get("steep", 0.7)):
		var up := out.duplicate()  # raised before the chest (a cast's hands together): stood straight up beside the body if the hand reaches
		up["w"] = int((S.get("beside", {}) as Dictionary).get("w", 90))
		var fu: Dictionary = UvFolk.bones(Bd, up)[1]
		var ou: Array = FolkGrip.weapon_px(path, item_turn(fig, hand, fu))
		if raise == 0 and absf(float(shaft_dir(ou)[1])) >= float(S.get("steep", 0.7)):
			var bu: Variant = beside_body(fig, up, hand, key, ou, Vector2i(int(fu[hand][0]), gy), int(fu[hand][1]) - raise)
			if bu != null:
				out = bu[1]
				out["staff_ground"] = {"x": int(bu[0])}
				return out
		return pose  # raised: left as it is
	var F2 := Vector2i(h.x + foot_of(offs).x + d.x, gy)
	var bs: Variant = beside_body(fig, out, hand, key, offs, F2, h.y) if raise == 0 else null  # (leaning on it: where it rests)
	if bs != null:  # stood through the body (a cast's hands before the chest): beside it, the hand on its shaft
		out = bs[1]
		out["staff_ground"] = {"x": int(bs[0])}
		return out
	if raise > 0:  # the hand higher on the shaft, the foot where it stood
		var r3: Variant = _reach_on(fig, out, key, F2, offs, h.y - raise)
		if r3 != null:
			out = r3
		out["staff_ground"] = {"x": F2.x}
		return out
	out["staff_ground"] = {}
	return out


# ---- a staff beside the body ----
# Jackson's casts showed only the crescent: a staff stood on the ground through a hand held before the chest stands behind the body, its
# shaft hidden. When the shaft's columns (its foot's and the hand's) fall inside the torso's (holds.staff.beside.margin either side), the
# staff is stood beside the body on its hand's side instead, the nearest column out (up to beside.out more) the hand reaches on the shaft
# (its row, or a few along it): [foot column, the pose with the arm solved onto the shaft], or null (not through the body, or out of reach:
# left as it was). The live tree's facing model only.
static func beside_body(fig: Dictionary, pose: Dictionary, hand: String, key: String, offs: Array, F: Vector2i, y: int) -> Variant:
	if not staff_beside or not FolkFacing.enabled:
		return null
	var B: Dictionary = (rules().get("staff", {}) as Dictionary).get("beside", {"margin": 2, "out": 4})
	var Bd := FolkBuild.body_of(fig)
	var ba := UvFolk.bones(Bd, pose)
	var Ox := int(UvFolk.R()["origin"][0])
	var lo := 1 << 20
	var hi := -(1 << 20)
	for bone: Array in ba[0]:
		if String(bone[0]) == "t":  # the torso: its middle line, each end as wide as the bone there
			for e: Array in [[bone[1], bone[3]], [bone[2], bone[4]]]:
				var cx := float(e[0][0]) - Ox
				var hw := float(e[1]) / 2.0
				lo = mini(lo, floori(cx - hw))
				hi = maxi(hi, floori(cx + hw - 0.001))
	if lo > hi:
		return null
	var m := int(B.get("margin", 2))
	var hx := int(ba[1][hand][0])
	var inside := func(x: int) -> bool: return x >= lo - m and x <= hi + m
	if not (inside.call(F.x) and inside.call(hx)):
		return null
	var toward := 1 if hand == "hand_r" else -1
	var x0 := (hi + m + 1) if toward > 0 else (lo - m - 1)
	for i in int(B.get("out", 4)) + 1:
		var X := x0 + toward * i
		var r: Variant = _reach_on(fig, pose, key, Vector2i(X, F.y), offs, y)
		if r != null:
			return [X, r]
	return null


# ---- clear of the face ----
# Jackson, 2026-12-29 (the fireball held in the palm covered part of the face; the small orc's orb sat at its face). The face's pixels
# (the face and the eyes) as offsets from the head's anchor (the cut's joints.head), from the figure's rest drawing (idle's first key),
# once a figure: [] when nothing of the face shows (a closed helm).
static func face_rel(fig: Dictionary) -> Array:
	var C := _plan_cache()
	var key := [fig.hash(), "face"]
	if C.has(key):
		return C[key]
	var was := _busy
	_busy = true
	var ctx := UvFolk.prepare(fig)
	var c := FolkTreePose.cut(fig, ctx, UvFolk.pose_of(fig, {"a": "idle", "k": 0}), {})
	_busy = was
	var hd: Vector2i = (c["joints"] as Dictionary).get("head", Vector2i.ZERO)
	var out: Array = []
	for L: Dictionary in c["layers"]:
		if String(L["name"]) in ["face", "eyes"] and String(L["node"]) == "head":
			for k: Vector2i in L["px"]:
				if not out.has(k - hd):
					out.append(k - hd)
	C[key] = out
	return out


# What a palm-up hand holds on a pose, as cell pixels: the palm (the hand's middle and the pixels about it), its palm item (the orb, its
# handle left out, lifted onto the palm) and the energy over it (each stamp where FolkCompose.energy puts it).
static func held_px(fig: Dictionary, pose: Dictionary, h: String, fr: Dictionary, O: Vector2i) -> Dictionary:
	var out := {}
	var s := h.substr(5)
	var hm := O + Vector2i(int(fr[h][0]), int(fr[h][1]))
	for dy in [-1, 0]:
		for dx in [-1, 0, 1]:
			out[hm + Vector2i(dx, dy)] = true
	var it := item_in(fig, h)
	var lift := int(pose.get("palm_lift_" + s, 0))
	if it != "" and palm_item(it) and pose.get("palm_" + s, false):
		var rise := 0  # a light orb rides above the palm (its float and bob, FolkLightOrb): the face kept clear of where it floats too
		if FolkLightOrb.element_of(it) != "":
			var B: Array = FolkLightOrb.R().get("bob", [0])
			rise = int(FolkLightOrb.R().get("float", 1)) + (int(B.max()) if not B.is_empty() else 0)
		for q: Vector2i in on_palm(_offs_px(it, item_turn(fig, h, fr)), true):
			for up in rise + 1:
				out[hm + q + Vector2i(0, lift - up)] = true
	elif it != "" and not pose.get("palm_" + s, false):  # held up in the hand (a symbol): the whole item at its grip
		for q: Vector2i in _offs_px(it, item_turn(fig, h, fr)):
			out[hm + q] = true
	for e: Variant in FolkCompose._energies(pose.get("energy")):
		if not e is Dictionary or between_hand(fig, String((e as Dictionary).get("at", "hand_l"))) != h:
			continue
		var d: Dictionary = e
		var st := FolkCompose.stamp(String(d.get("kind", "orb")), int(d.get("size", 1)), d.get("phase"))
		if st.is_empty():
			continue
		var tp: Variant = FolkItems.tip_of_hand(fig, h)
		var a := hm + (tp as Vector2i if tp != null else Vector2i.ZERO) + (Vector2i(0, lift) if tp != null else Vector2i.ZERO)
		var hh := st.size()
		var ww := String(st[0]).length()
		var x0 := a.x + int(d.get("dx", 0)) - ww / 2
		var y0 := a.y + int(d.get("dy", 0)) - hh / 2
		for yy in hh:
			for xx in ww:
				if String(st[yy])[xx] != ".":
					out[Vector2i(x0 + xx, y0 + yy)] = true
	return out


static func _offs_px(path: String, g: int) -> Dictionary:
	var out := {}
	for q: Vector2i in FolkGrip.weapon_px(path, g):
		out[q] = true
	return out


# A palm-up pose with each palm and what it holds moved clear of the face (the live tree's facing model only): when the palm, its item or
# its energy covers the face's pixels, the arm is brought forward (the upper arm up to 30 degrees forward) and the forearm lowered (up to
# 30 degrees) by the least that clears it, the energy staying just above the palm; on every body (a small orc's orb rests beside its chin,
# not on it). holds.palm.clear: {upper (the steps forward), fore (the steps down)}.
static func clear_of_face(fig: Dictionary, pose: Dictionary, hands: Dictionary) -> Dictionary:
	if not clear_face or not FolkFacing.enabled or hands.is_empty():
		return pose
	var F := face_rel(fig)
	if F.is_empty():
		return pose
	var C := _plan_cache()
	var ck := [fig.hash(), "clear", pose.hash(), hands.keys()]  # (a key's pose is asked for again and again: the tables, the rates, a unit)
	if C.has(ck):
		return C[ck]
	var CL: Dictionary = (rules().get("palm", {}) as Dictionary).get("clear", {})
	var Bd := FolkBuild.body_of(fig)
	var O := Vector2i(int(UvFolk.R()["origin"][0]), int(UvFolk.R()["origin"][1]))
	var out := pose
	for h: String in ["hand_l", "hand_r"]:
		if not hands.has(h):
			continue
		var key := "al" if h == "hand_l" else "ar"
		var base: Array = out[key]
		var hit := _face_hits(fig, out, h, Bd, O, F, base, 0, 0)
		if hit == 0:
			continue
		var best: Variant = null
		var best_v := hit
		for c: Array in _clear_steps(CL):  # the least total turn first: the first that clears is the one
			var n := _face_hits(fig, out, h, Bd, O, F, base, int(c[0]), int(c[1]))
			if n < best_v:
				best_v = n
				best = c
				if n == 0:
					break
		if best != null:
			var nl := base.duplicate()
			nl[0] = float(base[0]) + int(best[0])
			nl[1] = float(base[1]) + int(best[1])
			out = out.duplicate()
			out[key] = nl
			out["clear_" + h.substr(5)] = true
	if C.size() > 4096:
		C.clear()
	C[ck] = out
	return out


# The arm turns clear_of_face tries, [upper, fore] (degrees), the least first (a degree lowered costs two of the upper arm's turn; then
# the upper arm's least, forward before back).
static func _clear_steps(CL: Dictionary) -> Array:
	var ups: Array = CL.get("upper", [0, 10, -10, 20, -20, 30, -30, -40, -50, -60])
	var downs: Array = CL.get("fore", [0, -10, -20, -30, -40, -50, -60])
	var out: Array = []
	for du: Variant in ups:
		for df: Variant in downs:
			if int(du) != 0 or int(df) != 0:
				out.append([int(du), int(df)])
	out.sort_custom(func(x: Array, y: Array) -> bool:  # lowering costs twice a turn of the upper arm: a hold raised by state stays raised, beside the face
		var cx := absi(x[0]) + 2 * absi(x[1])
		var cy := absi(y[0]) + 2 * absi(y[1])
		if cx != cy:
			return cx < cy
		if absi(x[0]) != absi(y[0]):
			return absi(x[0]) < absi(y[0])
		return x[0] > y[0])
	return out


# How much of the face a palm-up hand covers with its arm turned (du, df): 10 a face pixel, 1 a pixel of the margin round it (the face
# moves a pixel between keys and in-betweens).
static func _face_hits(fig: Dictionary, pose: Dictionary, h: String, Bd: Dictionary, O: Vector2i, F: Array, base: Array, du: int, df: int) -> int:
	var q := pose
	if du != 0 or df != 0:
		q = pose.duplicate()
		var nl := base.duplicate()
		nl[0] = float(base[0]) + du
		nl[1] = float(base[1]) + df
		q["al" if h == "hand_l" else "ar"] = nl
	var fr: Dictionary = UvFolk.bones(Bd, q)[1]
	var hd := O + PartData.v2(fr["neck"]) + FolkTreePose.head_shift(q, {})
	var H := held_px(fig, q, h, fr, O)
	var S := _face_set(F)
	var n := 0
	for k: Vector2i in H:
		if S.has(k - hd):
			n += 10
	if n > 0:
		return n
	for k: Vector2i in H:  # the margin: a held pixel beside the face
		var d := k - hd
		var near := false
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if S.has(d + Vector2i(dx, dy)):
					near = true
		if near:
			n += 1
	return n


static var _fsets := {}


static func _face_set(F: Array) -> Dictionary:
	var k := F.hash()
	if not _fsets.has(k):
		if _fsets.size() > 64:
			_fsets.clear()
		var d := {}
		for r: Vector2i in F:
			d[r] = true
		_fsets[k] = d
	return _fsets[k]


# ---- upright staffs (a staff with a straight-up drawing: FolkStaff's built and named staffs) ----
# The upright rule for a figure's staff in an animation (holds.staff.upright), or {} (the staff is laid as before).
static func upright_of(fig: Dictionary, hand: String, anim: String) -> Dictionary:
	var U: Dictionary = (rules().get("staff", {}) as Dictionary).get("upright", {})
	if U.is_empty() or hand == "" or not listed(U.get("anims", []), anim):
		return {}
	var path := item_in(fig, hand)
	var built := not FolkStaff.spec_of(path).is_empty()
	var ground := FolkItems.has(path, "ground")
	if not built and not ground:
		return {}
	var SP: Dictionary = (rules().get("staff", {}) as Dictionary).get("support", {})
	if not built and not listed(SP.get("sentry", []), anim) and support_of(fig) == 0:
		return {}  # a spear, cane or broom stands upright in a sentry's stance, or wherever its unit leans on it
	var s := support_of(fig)
	if s == 0:
		return U
	var Uo := U.duplicate()  # leaning on it: planted further out, its top tilted back toward the body
	Uo["w"] = float(U.get("w", 90)) + float(_sup("tilt", s, 0)) * (1.0 if hand == "hand_r" else -1.0)
	Uo["out"] = int(U.get("out", 4)) + int(_sup("foot_dx", s, 0))
	Uo["walk_dx"] = int(U.get("walk_dx", 3)) + int(_sup("foot_dx", s, 0))
	return Uo


# Where an upright staff stands for a pose: [foot column, its turn, the pose with the arm solved onto the shaft (null if out of reach)].
# Its column: out columns from the neck on the staff hand's side, brought in a column at a time until the hand reaches it (at its own row
# less raise).
static func upright_at(fig: Dictionary, pose: Dictionary, hand: String, U: Dictionary, raise: int) -> Array:
	var p := pose.duplicate()
	p["w"] = U.get("w", 90)
	var Bd := FolkBuild.body_of(fig)
	var fr: Dictionary = UvFolk.bones(Bd, p)[1]
	var g := item_turn(fig, hand, fr)
	var offs: Array = FolkGrip.weapon_px(item_in(fig, hand), g)
	var key := "al" if hand == "hand_l" else "ar"
	var toward := 1 if hand == "hand_r" else -1
	var nx := int(fr["neck"][0])
	var hy := int(fr[hand][1]) - raise
	var gy := ground_row()
	var f := foot_of(offs)
	var bx := nx + toward * int(U.get("out", 4))
	for step in range(0, int(U.get("out", 4)) + 3):
		for X: int in [bx - toward * step, bx + toward * step] if step > 0 else [bx]:
			var r: Variant = _reach_on(fig, p, key, Vector2i(X, gy), offs, hy)
			if r != null:
				return [X, g, r]
	return [bx, g, null]
