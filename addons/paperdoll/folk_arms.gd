@tool
class_name FolkArms
extends RefCounted

# Arms by purpose and by ability (docs/folk/magic.md "Arms"; rules Assets/rigs/folk.d/86-ability.json `arms` and `ability`). Jackson,
# 2026-12-28: "caster animation arms (particularly off-hand) are a little floppy, units should move their arms to facilitate movement when
# possible. / if the arm has a like tag 'injured' or 'paralyzed', or the unit is incredibly weak (use reference table) that *should* impact
# how much the unit can move their arms of their own volition: it'd be at the mercy of gravity and inertia like it is for the wizard / a
# fully able wizard should still look dramatic / striking when he struts in and casts a spell".
#
# Two passes in UvFolk.pose_of (the live tree's poses; the baked strips and the Python reference don't take them):
# - purposeful(): before the grip solve. A cast's support arm (the one its energy isn't at) braces, guards, counter-sweeps or drives its
#   staff where the cast left it slack; the casting arm rears back on the peak, straightens on the release and carries through; a caster's
#   free hand rests at the hip in its idle; walking arms are driven (the elbow bent with the swing), running arms pump; the motion
#   response's drag on an able arm is cut to a small settle.
# - limp(): last. Each arm segment's control (ability table: its part tags, the unit's states) blends its keys toward a hang that swings
#   after the body; at 0 the arm is the old floppy arm, at mercy of gravity and inertia.

static var _cache := {}  # [style, set, anim, main hand, items] -> the cast's roles
static var _cache_rig: Dictionary = {}


static func R() -> Dictionary:
	return UvFolk.R()


static func arms() -> Dictionary:
	return R().get("arms", {})


static func ability() -> Dictionary:
	return R().get("ability", {})


static func _rig() -> void:
	if not is_same(_cache_rig, R()):
		_cache.clear()
		_cache_rig = R()


static func _ang(v: Variant, i: int) -> float:
	return float((v as Array)[i]) if v is Array and (v as Array).size() > i else 0.0


static func _turn(a: float, b: float, t: float) -> float:
	return a + wrapf(b - a, -180.0, 180.0) * t


# An arm value with its two angles replaced (its lengths kept).
static func _limb(v: Variant, u: float, f: float) -> Array:
	var out: Array = (v as Array).duplicate() if v is Array else [0, 0]
	while out.size() < 2:
		out.append(0)
	out[0] = roundi(u)
	out[1] = roundi(f)
	return out


static func _energies(e: Variant) -> Array:
	if e is Array:
		return e
	return [e] if e is Dictionary else []


# ---- control (the ability table) ----
# Each arm's control, [upper, fore] for "al" and "ar": its shoulder's and elbow's part tags (inherited: a tag on the arm reaches the elbow,
# the hand and what it holds) times the figure's states (modifiers), 0..1.
static func control(fig: Dictionary) -> Dictionary:
	var A := ability()
	var out := {"al": [1.0, 1.0], "ar": [1.0, 1.0]}
	if A.is_empty():
		return out
	var unit := 1.0
	var S: Dictionary = A.get("states", {})
	for m: Variant in fig.get("modifiers", []) if fig.get("modifiers") is Array else []:
		if S.has(String(m)):
			unit *= float(S[String(m)])
	var T: Dictionary = A.get("tags", {})
	var tags := FolkRuntime.part_tags(fig) if fig.get("part_tags") is Dictionary and not (fig["part_tags"] as Dictionary).is_empty() else {}
	for side: String in ["l", "r"]:
		var c := [unit, unit]
		for i in 2:
			var part := ("shoulder_" if i == 0 else "elbow_") + side
			for t: Variant in tags.get(part, []):
				var nm := String(t).get_slice("=", 0)
				if T.has(nm):
					c[i] = float(c[i]) * float(T[nm])
		var snap := float(A.get("snap", 0.05))
		for i in 2:
			var v := clampf(float(c[i]), 0.0, 1.0)
			c[i] = 1.0 if v >= 1.0 - snap else (0.0 if v <= snap else v)
		out["a" + side] = c
	return out


# Whether either arm has less than full control.
static func impaired(fig: Dictionary) -> bool:
	var C := control(fig)
	return float(C["al"][0]) < 1.0 or float(C["al"][1]) < 1.0 or float(C["ar"][0]) < 1.0 or float(C["ar"][1]) < 1.0


# ---- the cast's roles ----
static func _phase(stage: String) -> String:
	return String((arms().get("phases", {}) as Dictionary).get(stage, ""))


# The arm a hand is ("al" the near/left, "ar" the far/right).
static func _arm_of(hand: String) -> String:
	return "al" if hand == "hand_l" else "ar"


# An animation's roles: {"cast": [arms its energies sit at], "support": arm or "", "kind": empty/staff/item, "release": the casting arm's
# release angles, "peak": its peak angles, "overhead": a release above the head}. {} when it isn't a cast (no energy at a hand or tip, or
# no stage the phases know).
static func roles(fig: Dictionary, A: Dictionary, n: String) -> Dictionary:
	_rig()
	var main_hand := FolkItems.main_hand(fig)
	var key := [UvFolk.style_of(fig), UvFolk.weapon_set(fig, StringName(String(fig.get("held", "")))), n, main_hand, FolkItems.main_of(fig), FolkItems.off_of(fig)]
	if _cache.has(key):
		return _cache[key]
	var out := {}
	var fr: Array = (A.get(n, {}) as Dictionary).get("frames", [])
	var at := {}
	var staged := false
	var rel := -1
	var peak := -1
	for i in fr.size():
		var f: Dictionary = fr[i]
		var ph := _phase(String(f.get("stage", "")))
		if ph != "":
			staged = true
		if ph == "out" and rel < 0:
			rel = i
		if ph == "peak":
			peak = i
		for e: Variant in _energies(f.get("energy")):
			var a := String((e as Dictionary).get("at", ""))
			if a in ["hand_l", "hand_r"]:
				at[_arm_of(a)] = true
			elif a in ["tip", "between_tip"]:
				at[_arm_of(main_hand)] = true
			elif a == "between":
				at["al"] = true
				at["ar"] = true
	if staged and not at.is_empty():
		var cast: Array = at.keys()
		cast.sort()
		out["cast"] = cast
		out["support"] = "" if cast.size() > 1 else ("ar" if cast[0] == "al" else "al")
		var sh := "hand_l" if out["support"] == "al" else "hand_r"
		var held := FolkHold.item_in(fig, sh) if out["support"] != "" else ""
		out["kind"] = "empty" if held == "" else ("staff" if FolkItems.has(held, "staff") else "item")
		if rel >= 0 and cast.size() == 1:
			var st := UvFolk.stand(UvFolk.style_of(fig))
			var fa := UvFolk.full(UvFolk.style_of(fig), fr[rel])
			out["release"] = fa.get(cast[0], st.get(cast[0], [0, 0]))
			out["overhead"] = _ang(out["release"], 1) >= float(arms().get("overhead", 120)) or _ang(out["release"], 1) <= -150.0
			if peak >= 0:
				out["peak"] = UvFolk.full(UvFolk.style_of(fig), fr[peak]).get(cast[0], [0, 0])
	_cache[key] = out
	return out


# ---- purposeful (before the grip solve) ----
static func purposeful(fig: Dictionary, pose: Dictionary, A: Dictionary, n: String, k: int) -> Dictionary:
	var M := arms()
	if M.is_empty():
		return pose
	var out := pose
	var fr: Array = (A.get(n, {}) as Dictionary).get("frames", [])
	var f: Dictionary = fr[clampi(k, 0, fr.size() - 1)] if not fr.is_empty() else {}
	var ph := _phase(String(f.get("stage", "")))
	var Ro := roles(fig, A, n) if ph != "" else {}
	if not Ro.is_empty():
		out = _cast(fig, out, Ro, ph, M)
	elif (M.get("idle", {}).get("anims", []) as Array).has(n):
		out = _idle(fig, out, A, n, k, M)
	if (M.get("stride", {}).get("anims", []) as Array).has(n):
		out = _stride(fig, out, A, n, M)
	return _undrag(fig, out, n, k, M)


static func _slack(v: Variant, M: Dictionary) -> bool:
	var s: Array = M.get("slack", [-70, 34])
	var u := _ang(v, 0)
	var f := _ang(v, 1)
	return u >= float(s[0]) and u <= float(s[1]) and absf(wrapf(f - u, -180.0, 180.0)) <= float(M.get("slack_bend", 32)) and f <= float(s[1]) + float(M.get("slack_bend", 32))


static func _cast(fig: Dictionary, pose: Dictionary, Ro: Dictionary, ph: String, M: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	var sup := String(Ro.get("support", ""))
	if sup != "" and out.has(sup):
		var row: Dictionary = (M.get("support", {}).get(String(Ro["kind"]), {}) as Dictionary).get(ph, {})
		var v: Variant = out[sup]
		if row.has("add"):
			out[sup] = _limb(v, _ang(v, 0) + float(row["add"][0]), _ang(v, 1) + float(row["add"][1]))
		elif row.has("set") and _slack(v, M):
			var tg: Array = row["over"] if row.has("over") and bool(Ro.get("overhead", false)) else row["set"]
			var b := float(M.get("blend", 1.0))
			out[sup] = _limb(v, _turn(_ang(v, 0), float(tg[0]), b), _turn(_ang(v, 1), float(tg[1]), b))
	var Ac: Dictionary = M.get("accent", {})
	var cast: Array = Ro.get("cast", [])
	if cast.size() == 1 and Ro.has("release") and out.has(cast[0]):
		var c := String(cast[0])
		var v: Variant = out[c]
		var rel: Variant = Ro["release"]
		var pk: Variant = Ro.get("peak", v)
		var du := wrapf(_ang(rel, 0) - _ang(pk, 0), -180.0, 180.0)
		var df := wrapf(_ang(rel, 1) - _ang(pk, 1), -180.0, 180.0)
		if ph == "peak":
			var m := float(Ac.get("peak_max", 14))
			out[c] = _limb(v, _ang(v, 0) - clampf(du * float(Ac.get("peak", 0.14)), -m, m), _ang(v, 1) - clampf(df * float(Ac.get("peak", 0.14)), -m, m))
		elif ph == "out" and not bool(Ro.get("overhead", false)):
			var bend := wrapf(_ang(v, 1) - _ang(v, 0), -180.0, 180.0)
			out[c] = _limb(v, _ang(v, 0), _ang(v, 0) + bend * (1.0 - float(Ac.get("straighten", 0.45))))
		elif ph == "follow":
			var m2 := float(Ac.get("follow_max", 8))
			out[c] = _limb(v, _ang(v, 0) + clampf(du * float(Ac.get("follow", 0.08)), -m2, m2), _ang(v, 1) + clampf(df * float(Ac.get("follow", 0.08)), -m2, m2))
		var L: Dictionary = Ac.get("lean", {})
		if L.has(ph):
			out["lean"] = float(out.get("lean", 0)) + float(L[ph])
	return out


# A caster's free hand in its idle held still: its own swing kept at breath of itself about the idle's first key (which every animation
# that starts or ends on the idle meets, so nothing joins differently), not a pendulum.
static func _idle(fig: Dictionary, pose: Dictionary, A: Dictionary, n: String, k: int, M: Dictionary) -> Dictionary:
	if not FolkCompose.casts(fig, UvFolk._weapon_set(fig, StringName(String(fig.get("held", ""))))):
		return pose
	var fr: Array = (A.get(n, {}) as Dictionary).get("frames", [])
	if fr.is_empty():
		return pose
	var b := float((M.get("idle", {}) as Dictionary).get("breath", 0.3))
	var st := UvFolk.stand(UvFolk.style_of(fig))
	var f0 := UvFolk.full(UvFolk.style_of(fig), fr[0])
	var out := pose
	for arm: String in ["al", "ar"]:
		var hand := "hand_l" if arm == "al" else "hand_r"
		if FolkHold.item_in(fig, hand) != "" or not pose.has(arm) or not _slack(pose[arm], M):
			continue
		var v: Variant = pose[arm]
		var v0: Variant = f0.get(arm, st.get(arm, [0, 0]))
		if out == pose:
			out = pose.duplicate()
		out[arm] = _limb(v, _ang(v0, 0) + wrapf(_ang(v, 0) - _ang(v0, 0), -180.0, 180.0) * b, _ang(v0, 1) + wrapf(_ang(v, 1) - _ang(v0, 1), -180.0, 180.0) * b)
	return out


# Walking and running arms driven, not swung: an empty hand's elbow bent with the swing (more on the forward swing), the swing a little
# wider; the run's fixed arms pump with the legs.
static func _stride(fig: Dictionary, pose: Dictionary, A: Dictionary, n: String, M: Dictionary) -> Dictionary:
	var S: Dictionary = M.get("stride", {})
	var out := pose.duplicate()
	var P: Dictionary = S.get("pump", {})
	var pump := (P.get("anims", []) as Array).has(n)
	var s := 0.0
	if pump:
		s = clampf(wrapf(_ang(pose.get("lr"), 0) - _ang(pose.get("ll"), 0), -180.0, 180.0) / float(P.get("span", 40)), -1.0, 1.0)
	for arm: String in ["al", "ar"]:
		var hand := "hand_l" if arm == "al" else "hand_r"
		if FolkHold.item_in(fig, hand) != "" or not pose.has(arm):
			continue
		var v: Variant = pose[arm]
		var u := _ang(v, 0)
		var f := _ang(v, 1)
		if pump and _fixed(fig, A, n, arm):
			var d: Array = P.get("deg", [22, 26])
			var sg := s if arm == "al" else -s
			out[arm] = _limb(v, u + sg * float(d[0]), f + sg * float(d[1]))
		elif _slack(v, M):
			var u2 := u * float(S.get("swing", 1.15))
			out[arm] = _limb(v, u2, u2 + float(S.get("bend", 10)) + maxf(0.0, u2) * float(S.get("lead", 0.45)))
	return out


# Whether an arm keeps one place all through an animation (a run with its arms held: they pump instead).
static func _fixed(fig: Dictionary, A: Dictionary, n: String, arm: String) -> bool:
	var fr: Array = (A.get(n, {}) as Dictionary).get("frames", [])
	var st := UvFolk.stand(UvFolk.style_of(fig))
	var v0: Variant = null
	for f: Dictionary in fr:
		var v: Variant = UvFolk.full(UvFolk.style_of(fig), f).get(arm, st.get(arm, [0, 0]))
		if v0 == null:
			v0 = v
		elif absf(_ang(v, 0) - _ang(v0, 0)) > 6.0 or absf(_ang(v, 1) - _ang(v0, 1)) > 6.0:
			return false
	return true


# The motion response's swing on an able arm (FolkBuild.responded: 6 and 10 degrees a unit of sideways push x the arms' weight) cut to
# drag.keep of it: a small settle, not a dangle.
static func _undrag(fig: Dictionary, pose: Dictionary, n: String, k: int, M: Dictionary) -> Dictionary:
	var W := FolkBuild.weights_of(fig)
	if W.is_empty():
		return pose
	var ix := float(FolkIdiom.motion_of(pose, n, k)["inertia"][0])
	if ix == 0.0:
		return pose
	var cut := 1.0 - float(M.get("drag", {}).get("keep", 0.25))
	var C := control(fig)
	var out := pose.duplicate()
	for arm: String in ["al", "ar"]:
		if not out.has(arm):
			continue
		var v: Variant = out[arm]
		var cu := cut * float(C[arm][0])
		var cf := cut * float(C[arm][1])
		out[arm] = _limb(v, _ang(v, 0) - ix * float(W["arms"]) * 6.0 * cu, _ang(v, 1) - ix * float(W["arms"]) * 10.0 * cf)
	return out


# ---- limp (last) ----
# Each arm segment blended from its keys toward the hang by its control (1: as keyed).
static func limp(fig: Dictionary, pose: Dictionary, A: Dictionary, n: String, k: int) -> Dictionary:
	var B := ability()
	if B.is_empty():
		return pose
	var C := control(fig)
	var out := pose
	for arm: String in ["al", "ar"]:
		var c: Array = C[arm]
		if (float(c[0]) >= 1.0 and float(c[1]) >= 1.0) or not pose.has(arm):
			continue
		if out == pose:
			out = pose.duplicate()
		var h := hang(fig, A, n, k, arm)
		var v: Variant = pose[arm]
		var u := _turn(h[0], _ang(v, 0), float(c[0]))
		var f := _turn(h[1], _ang(v, 1), float(c[1]))
		out[arm] = _limb(v, u, f)
		if float(c[1]) < float(B.get("palm_below", 0.5)):
			var hs := "l" if arm == "al" else "r"
			out.erase("palm_" + hs)
			out.erase("palm_lift_" + hs)
		out = _weaker(fig, out, arm, minf(float(c[0]), float(c[1])), B)
	return out


# The energy a weak arm holds (at its hand, or at the tip of the item it holds) drawn smaller: a size less for each `shrink` threshold its
# control is under, never under 1 (a drained caster's spell is a spark, not a sun before its face).
static func _weaker(fig: Dictionary, pose: Dictionary, arm: String, c: float, B: Dictionary) -> Dictionary:
	var e: Variant = pose.get("energy")
	if e == null:
		return pose
	var cut := 0
	for th: Variant in B.get("shrink", []):
		if c < float(th):
			cut += 1
	if cut == 0:
		return pose
	var hand := "hand_l" if arm == "al" else "hand_r"
	var mine := [hand]
	if FolkItems.main_hand(fig) == hand:
		mine.append_array(["tip", "between_tip"])
	var list: Array = []
	var changed := false
	for x: Variant in _energies(e):
		var d: Dictionary = x
		if mine.has(String(d.get("at", ""))):
			d = d.duplicate()
			d["size"] = maxi(1, int(d.get("size", 1)) - cut)
			changed = true
		list.append(d)
	if not changed:
		return pose
	var out := pose.duplicate()
	out["energy"] = list if e is Array else list[0]
	return out


# Where an arm with no will of its own hangs on key k: straight down (hang), swung after the body: the motion's push (inertia), the trunk's
# turn since the last key (lean_lag: the shoulder moved, the hand stays behind), in the loops its own keyed swing one key late (passive),
# the forearm trailing the upper arm's swing (trail).
static func hang(fig: Dictionary, A: Dictionary, n: String, k: int, arm: String) -> Array:
	var B := ability()
	var style := UvFolk.style_of(fig)
	var a: Dictionary = A.get(n, {})
	var fr: Array = a.get("frames", [{}])
	var cnt := fr.size()
	var kk := clampi(k, 0, cnt - 1)
	var kp := posmod(kk - 1, cnt) if bool(a.get("loop", false)) else maxi(kk - 1, 0)
	var kq := posmod(kk - 2, cnt) if bool(a.get("loop", false)) else maxi(kk - 2, 0)
	var p := UvFolk.full(style, fr[kk])
	var q := UvFolk.full(style, fr[kp])
	var r := UvFolk.full(style, fr[kq])
	var H: Array = B.get("hang", [0, 3])
	var side := -1.0 if arm == "al" else 1.0
	var u := float(H[0]) * side
	var f := float(H[1])
	var W := FolkBuild.weights_of(fig)
	var wa := float(W.get("arms", 1.0)) if not W.is_empty() else 1.0
	var I: Array = B.get("inertia", [9, 15])
	var ix := float(FolkIdiom.motion_of(p, n, kk)["inertia"][0])
	u += ix * wa * float(I[0])
	f += ix * wa * float(I[1])
	var LL: Array = B.get("lean_lag", [1.2, 2.0])
	var dl := float(p.get("lean", 0)) - float(q.get("lean", 0))
	u -= dl * float(LL[0])
	f -= dl * float(LL[1])
	if (B.get("passive_anims", []) as Array).has(n):
		var pa := float(B.get("passive", 0.4))
		var st := UvFolk.stand(style)
		var sv: Variant = st.get(arm, [0, 0])
		var qv: Variant = q.get(arm, sv)
		var rv: Variant = r.get(arm, sv)
		var du := wrapf(_ang(qv, 0) - _ang(sv, 0), -180.0, 180.0) * pa
		u += du
		var trail := (wrapf(_ang(qv, 0) - _ang(rv, 0), -180.0, 180.0)) * pa * float(B.get("trail", 0.5))
		f += du + trail
	return [u, f]
