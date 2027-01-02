@tool
class_name FolkGrip
extends RefCounted

# Grips for folk weapons (docs/folk/weapons.md; Jackson, 2026-12-25: "would love to see animation sets for two handers / bastard swords,
# twohanded weapons (or using 1.5 handed weapons with two hands) and offhanded trinkets are mutually exclusive"). Util/folk_grip.py is the
# reference, pixel for pixel (Tests/folk_twohand_test.gd).
# A weapon's sidecar says how it may be held (grip: one, two, hand_half) and which weapon set each grip plays (grip_sets); a hand-and-a-half
# weapon is one-handed while an off-hand item is held, two-handed otherwise (or as the figure's "grip" says). offhand_free(): whether the
# off-hand slot can hold anything (not while the grip is two-handed); drawing leaves the item out when it can't, and the Tavern clears what
# a choice rules out (settled) and greys out what doesn't fit (fits). A frame with "two" has both hands on the grip: the far hand where its
# "hold" puts it, the near hand solved onto the weapon's hilt on the figure's own body (gripped). An off-hand item draws in the near hand.

const ONE := "one"
const TWO := "two"
const HALF := "hand_half"
const ARM := {"al": ["u", "hand_l"], "ar": ["U", "hand_r"]}
static var _solved := {}  # body, pose, arm and target (as text) -> [upper, fore]
static var _pix := {}  # "path|turn" -> the weapon's pixel offsets from its grip
const SOLVED_MAX := 4096


static func R() -> Dictionary:
	return UvFolk.R()


static func rules() -> Dictionary:
	return R().get("grips", {})


static func side(path: Variant) -> Dictionary:
	if path == null or String(path) == "":
		return {}
	return UvFigure.part(String(path)).info()


# ---- grips ----
# The grips the figure's weapon allows: its sidecar's grip (hand_half: both), else its class's or its set's, else one.
static func allowed(fig: Dictionary) -> Array:
	var s := side(fig.get("weapon"))
	var g := String(s.get("grip", ""))
	if g == "" and fig.get("weapon"):
		g = String((rules().get("classes", {}) as Dictionary).get(String(s.get("class", "")), ""))
	if g == "" and fig.get("weapon_set"):
		g = String((rules().get("sets", {}) as Dictionary).get(String(fig["weapon_set"]), ""))
	if g == HALF:
		return [ONE, TWO]
	return [g] if g in [ONE, TWO] else [ONE]


# The grip in use: the figure's own if allowed, the only one allowed, else one-handed with an off-hand item and two-handed without.
static func grip_of(fig: Dictionary) -> String:
	var al := allowed(fig)
	var want := String(fig.get("grip", ""))
	if want in al:
		return want
	if al.size() == 1:
		return al[0]
	return ONE if fig.get("offhand") else TWO


# Whether the figure's off-hand slot can hold anything: not while its grip is two-handed.
static func offhand_free(fig: Dictionary) -> bool:
	return grip_of(fig) != TWO


static func offhand_drawn(fig: Dictionary) -> bool:
	return true if fig.get("offhand") and offhand_free(fig) else false


# The weapon set the grip in use plays (its sidecar's grip_sets), or "" (UvFolk.weapon_set goes on as before).
static func weapon_set(fig: Dictionary) -> String:
	var gs: Dictionary = side(fig.get("weapon")).get("grip_sets", {})
	return String(gs.get(grip_of(fig), ""))


# What a choice in `slot` clears from a figure spec (the Tavern): a two-handed grip clears the off-hand item; an off-hand item puts a
# hand-and-a-half weapon in one hand and takes a two-handed-only weapon away. The slots to clear.
static func settled(spec: Dictionary, slot: String) -> Array:
	var out := []
	if slot == "offhand" and spec.get("offhand"):
		if String(spec.get("grip", "")) == TWO and ONE in allowed(spec):
			out.append("grip")
		elif TWO in allowed(spec) and not ONE in allowed(spec):
			out.append("weapon")
	elif slot in ["weapon", "grip"] and spec.get("offhand") and not offhand_free(spec):
		out.append("offhand")
	return out


# Whether a part in `slot` goes with the rest of the spec without clearing anything (the Tavern greys out what doesn't).
static func fits(spec: Dictionary, slot: String, path: String) -> bool:
	var s := spec.duplicate()
	s[slot] = path
	if slot == "offhand":
		return path == "" or ONE in allowed(s)
	if slot == "weapon":
		return not s.get("offhand") or ONE in allowed(s)
	return true


# ---- two hands on the grip ----
static func weapon_px(path: String, g: int) -> Array:
	var key := "%s|%d" % [path, g]
	if not _pix.has(key):
		_pix[key] = (UvFigure.weapon(path, g, {})[0] as Dictionary).keys()
	return _pix[key]


# Where the near hand holds, relative to the grip: the weapon's own pixel behind the grip whose distance is nearest `hilt` (ties: the
# farther, then by x, y); else straight back along the weapon's turn.
static func hilt_at(fig: Dictionary, g: int, hilt: int) -> Vector2i:
	var a := UvFolk.rad((3 + g) * 22.5)
	var tx := UvFolk.cosq(a)  # snapped trig (UvFolk.snap): the same on every machine
	var ty := -UvFolk.sinq(a)
	var best: Array = []
	var at := Vector2i.ZERO
	var found := false
	var h2 := hilt * hilt
	for p: Vector2i in weapon_px(String(fig["weapon"]), g):
		if p.x * tx + p.y * ty >= -0.5:
			continue
		var d2 := p.x * p.x + p.y * p.y
		var k := [absi(d2 - h2), -d2, p.x, p.y]
		if not found or _less(k, best):
			best = k
			at = p
			found = true
	if not found:
		at = Vector2i(UvFolk.rnd(-tx * hilt), UvFolk.rnd(-ty * hilt))
	return at


static func _less(a: Array, b: Array) -> bool:
	for i in a.size():
		if a[i] != b[i]:
			return a[i] < b[i]
	return false


static func _with(pose: Dictionary, k: String, u: int, f: int) -> Dictionary:
	var p := pose.duplicate()
	var lim: Array = [u, f]
	lim.append_array((pose[k] as Array).slice(2))
	p[k] = lim
	return p


# [shoulder (cell), upper length, fore + half the hand] for arm k on the pose.
static func _reach(body: Dictionary, pose: Dictionary, k: String) -> Array:
	var sh: Array = []
	for b: Array in UvFolk.bones(body, pose)[0]:
		if String(b[0]) == ARM[k][0]:
			sh = b[1]
			break
	var lim: Array = pose[k]
	var s1 := float(lim[2]) if lim.size() > 2 else 1.0
	var s2 := float(lim[3]) if lim.size() > 3 else 1.0
	return [sh, float(body["arm"][0]) * s1, float(body["arm"][1]) * s2 + float(body["arm"][2]) / 2.0]


static func _fits(sh: Array, L: float, t: Array) -> bool:
	var O: Array = R()["origin"]
	var vx := float(t[0]) + float(O[0]) + 0.5 - float(sh[0])
	var vy := float(t[1]) + float(O[1]) + 0.5 - float(sh[1])
	return vx * vx + vy * vy <= (L - 0.25) * (L - 0.25)


# Arm k's [upper, fore] (whole degrees) that puts its hand anchor on `target`: the two bones aimed at it (the elbow the lower way, back when as low), then
# the nearest whole-degree pose by its drawn anchor. Util/folk_grip.py solve() alike.
static func solve(body: Dictionary, pose: Dictionary, k: String, target: Array) -> Array:
	var key := JSON.stringify([body, pose, k, target], "", true)
	if _solved.has(key):
		return _solved[key]
	var O: Array = R()["origin"]
	var r := _reach(body, pose, k)
	var sh: Array = r[0]
	var L1: float = r[1]
	var L2: float = r[2]
	var px := float(target[0]) + float(O[0]) + 0.5
	var py := float(target[1]) + float(O[1]) + 0.5
	var vx := px - float(sh[0])
	var vy := py - float(sh[1])
	var D := sqrt(vx * vx + vy * vy)
	D = minf(maxf(D, absf(L1 - L2) + 0.01), L1 + L2 - 0.01)
	var phi := UvFolk.snap(atan2(vx, vy)) * 180.0 / PI  # trig snapped (UvFolk.snap): machine-proof
	var c := minf(maxf((L1 * L1 + D * D - L2 * L2) / (2.0 * L1 * D), -1.0), 1.0)
	var alpha := UvFolk.snap(acos(c)) * 180.0 / PI
	var up := phi + alpha
	var y1 := UvFolk.cosq(UvFolk.rad(up))
	var y2 := UvFolk.cosq(UvFolk.rad(phi - alpha))
	if absf(y1 - y2) * L1 < 0.5:  # as low either way: the elbow back (toward screen left)
		if UvFolk.sinq(UvFolk.rad(phi - alpha)) < UvFolk.sinq(UvFolk.rad(up)):
			up = phi - alpha
	elif y2 > y1:  # the elbow the lower way
		up = phi - alpha
	var ex := float(sh[0]) + L1 * UvFolk.sinq(UvFolk.rad(up))
	var ey := float(sh[1]) + L1 * UvFolk.cosq(UvFolk.rad(up))
	var fore := UvFolk.snap(atan2(px - ex, py - ey)) * 180.0 / PI
	var u0 := UvFolk.rnd(up)
	var f0 := UvFolk.rnd(fore)
	var res := [u0, f0]
	var h: Array = UvFolk.bones(body, _with(pose, k, u0, f0))[1][ARM[k][1]]
	if int(h[0]) != int(target[0]) or int(h[1]) != int(target[1]):  # rounding moved the hand: the nearest pose within 3 degrees
		var best: Array = []
		for du in range(-3, 4):
			for df in range(-3, 4):
				h = UvFolk.bones(body, _with(pose, k, u0 + du, f0 + df))[1][ARM[k][1]]
				var dx := int(h[0]) - int(target[0])
				var dy := int(h[1]) - int(target[1])
				var kk := [dx * dx + dy * dy, absi(du) + absi(df), du, df]
				if best.is_empty() or _less(kk, best):
					best = kk
					res = [u0 + du, f0 + df]
	if _solved.size() >= SOLVED_MAX:
		_solved.clear()
	_solved[key] = res
	return res


# A pose as the grip holds it (UvFolk's hook after FolkBuild.posed): both hands on a two-handed frame's weapon, or the near hand holding
# the off-hand item. Util/folk_grip.py gripped() alike.
# How the figure's weapon rests on the ground (docs/folk/tome.md): its sidecar's "plant", else its class's (grips.plant.classes):
# "point" (a sword point down, a hammer or maul head down) or "butt" (a halberd or staff butt down).
static func plant_kind(fig: Dictionary) -> String:
	var s := side(fig.get("weapon"))
	var P: Dictionary = rules().get("plant", {})
	var k := String(s.get("plant", ""))
	if k == "":
		k = String((P.get("classes", {}) as Dictionary).get(String(s.get("class", "")), "point"))
	return k if (P.get("kinds", {}) as Dictionary).has(k) else "point"


# A frame with "plant" as the weapon resting on the ground (Util/folk_grip.py planted alike): the far hand solved so the weapon's lowest
# pixel lands on the ground row, "x" columns from the shoulders' middle (or the nearest of grips.plant.dx that lands exactly), at the
# kind's first turn that does; {"mid": true}: held in both hands at the kind's mid turn (the two-handed branch solves it).
static func planted(fig: Dictionary, pose: Dictionary) -> Dictionary:
	var P: Dictionary = pose["plant"] if pose.get("plant") is Dictionary else {}
	var PL: Dictionary = rules().get("plant", {})
	var K: Dictionary = (PL.get("kinds", {}) as Dictionary).get(plant_kind(fig), {})
	var q := pose.duplicate()
	q.erase("plant")
	if P.get("mid", false):
		q["w"] = K.get("mid", -22.5)
		q["two"] = true
		q["hold"] = (K.get("mid_hold", [4, 4]) as Array).duplicate()
		q["over"] = bool(K.get("mid_over", true))
		q["back"] = ["ar"]
		return q
	var body := FolkBuild.body_of(fig)
	var O: Array = R()["origin"]
	var rr := _reach(body, q, "ar")
	var shr: Array = rr[0]
	var shl: Array = _reach(body, q, "al")[0]
	var cx := int(floor((float(shl[0]) + float(shr[0])) / 2.0)) - int(O[0])
	var xo := int(P.get("x", K.get("x", 6)))
	var ground := int(PL.get("ground", -1)) - int(P.get("lift", 0))
	var turns: Array = [P["turn"]] if P.has("turn") else (K.get("turns", [-67.5]) as Array)
	var best: Array = []
	for t: Variant in turns:
		var g := posmod(UvFolk.rnd((float(t) - UvFolk.REST_W) / 22.5), 16)
		var low := -999
		for p: Vector2i in weapon_px(String(fig["weapon"]), g):
			low = maxi(low, p.y)
		for dx: Variant in PL.get("dx", [0, 1, -1, 2, -2, 3, -3]):
			var T := [cx + xo + int(dx), ground - low]
			if not _fits(shr, float(rr[1]) + float(rr[2]), T):
				continue
			var ua := solve(body, q, "ar", T)
			var r := _with(q, "ar", int(ua[0]), int(ua[1]))
			var h: Array = UvFolk.bones(body, r)[1]["hand_r"]
			if int(h[0]) == int(T[0]) and int(h[1]) == int(T[1]):
				best = [r, t, true]
				break
			if best.is_empty():
				best = [r, t, false]
		if not best.is_empty() and best[2]:
			break
	if best.is_empty():
		return q
	var out: Dictionary = (best[0] as Dictionary).duplicate()
	out["w"] = best[1]
	out["over"] = bool(P.get("over", K.get("over", false)))
	out["back"] = ["ar"]
	out["planted"] = true
	return out


static func gripped(fig: Dictionary, pose: Dictionary) -> Dictionary:
	if pose.get("plant") and fig.get("weapon"):
		pose = planted(fig, pose)
	if pose.get("two", false) and fig.get("weapon") and pose.get("w") != null:
		var body := FolkBuild.body_of(fig)
		var O: Array = R()["origin"]
		var g := posmod(UvFolk.rnd((float(pose["w"]) - UvFolk.REST_W) / 22.5), 16)
		var hilt := int(pose.get("hilt", side(fig["weapon"]).get("hilt", 2)))
		var at := hilt_at(fig, g, hilt)
		var rr := _reach(body, pose, "ar")
		var rl := _reach(body, pose, "al")
		var shr: Array = rr[0]
		var shl: Array = rl[0]
		var cx := int(floor((float(shl[0]) + float(shr[0])) / 2.0)) - int(O[0])
		var cy := int(floor((float(shl[1]) + float(shr[1])) / 2.0)) - int(O[1])
		var hold: Variant = pose.get("hold")
		var G: Array
		if hold != null:
			G = [cx + int(hold[0]), cy + int(hold[1])]
		else:
			var h0: Array = UvFolk.bones(body, pose)[1]["hand_r"]
			G = [int(h0[0]), int(h0[1])]
		var G0 := G.duplicate()
		var S := float(rules().get("stretch", 1.3))
		for _i in (0 if pose.get("planted", false) else 12):  # a planted weapon stays where it rests
			if _fits(shr, float(rr[1]) + float(rr[2]), G) and _fits(shl, (float(rl[1]) + float(rl[2])) * S, [int(G[0]) + at.x, int(G[1]) + at.y]):
				break
			G = [int(G[0]) + signi(cx - int(G[0])), int(G[1]) + signi(cy - int(G[1]))]
		if hold != null or G != G0:
			var ua := solve(body, pose, "ar", G)
			pose = _with(pose, "ar", int(ua[0]), int(ua[1]))
		var hr: Array = UvFolk.bones(body, pose)[1]["hand_r"]
		var T := [int(hr[0]) + at.x, int(hr[1]) + at.y]
		var vx := float(T[0]) + float(O[0]) + 0.5 - float(shl[0])
		var vy := float(T[1]) + float(O[1]) + 0.5 - float(shl[1])
		var need := sqrt(vx * vx + vy * vy) / (float(rl[1]) + float(rl[2]) - 0.25)
		if need > 1.0:  # stretched (the same both bones) as far as it must, in twentieths
			var kk := minf(S, ceil(need * 20.0) / 20.0)
			var p := pose.duplicate()
			p["al"] = [pose["al"][0], pose["al"][1], kk, kk]
			pose = p
		var ul := solve(body, pose, "al", T)
		return _with(pose, "al", int(ul[0]), int(ul[1]))
	if offhand_drawn(fig) and not pose.get("own_hand", false):  # a frame with "own_hand" poses the near arm itself: the item stays in that hand
		var Hh: Dictionary = rules().get("offhand", {})
		var hold2: Array = (Hh.get("holds", {}) as Dictionary).get(FolkItems.hold_name(fig["offhand"]), Hh.get("hold", [6, 64]))  # its sidecar's hold (hang, grip, cover), else its tags' (FolkItems)
		var st := UvFolk.stand(UvFolk.style_of(fig))
		var sway := (float(pose["al"][0]) - float(st["al"][0])) * float(Hh.get("follow", 0.5))
		return _with(pose, "al", UvFolk.rnd(float(hold2[0]) + sway), UvFolk.rnd(float(hold2[1]) + sway))
	return pose


# ---- the off-hand item ----
# Drawn in the near hand (UvFolk.frame's hook after the weapon held over the body): over the body with the near hand's fingers over it
# (a buckler covers the hand), only where nothing is drawn while the near arm is behind. Nothing while the grip is two-handed.
static func offhand(img: Image, fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, pose: Dictionary, hands: Dictionary) -> void:
	if not offhand_drawn(fig):
		return
	var page := String((side(fig["offhand"]).get("pages", {}) as Dictionary).get(String(pose.get("book", "")), ""))  # an open tome's page (docs/folk/tome.md)
	var key := "offhand:" + page if page != "" else "offhand"
	if not ctx.has(key):
		ctx[key] = UvFigure.weapon(page if page != "" else String(fig["offhand"]), FolkItems.off_turn(fig), ctx["chosen"])[0]
	var px: Dictionary = ctx[key]
	var at := o + Vector2i(int(fr["hand_l"][0]), int(fr["hand_l"][1]))
	if allowed(fig).size() == 2:  # beside a hand-and-a-half weapon: the item's own nudge (Util/folk_grip.py alike)
		at += PartData.v2(side(fig["offhand"]).get("nudge_half", [0, 0]))
	if pose.has("palm_lift_l") or (pose.has("staff_ground") and FolkHold.staff_hand(fig) == "hand_l"):  # the live tree's holds (folk_hold.gd), as it draws them
		var hat := at
		at += Vector2i(0, int(pose.get("palm_lift_l", 0)))
		var moved := FolkTreePose._moved(FolkHold.on_palm(px, pose.has("palm_lift_l")), at)
		if pose.has("staff_ground"):
			moved = FolkHold.grounded(moved, hat, pose["staff_ground"], fr, o)[0]
		px = FolkTreePose._moved(moved, -at)
	var behind := "al" in (pose.get("back", []) as Array)
	for k: Vector2i in px:
		var p := k + at
		if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
			if not (behind and img.get_pixelv(p).a8 != 0):
				img.set_pixelv(p, px[k])
	if behind or FolkItems.hold_name(fig["offhand"]) == "cover":
		return
	for k: Vector2i in hands:  # the near hand's fingers round its handle
		if absi(k.x - at.x) <= 2 and absi(k.y - at.y) <= 2:
			img.set_pixelv(k, hands[k])
