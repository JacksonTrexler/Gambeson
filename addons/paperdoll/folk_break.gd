@tool
class_name FolkBreak
extends RefCounted

# The guard break, the parried attack, the forced kneel and the get-up (docs/folk/impact.md "Guard break and parried"; AI-authored ??).
# Jackson, 2026-12-31: "guard break / parried / > forced kneel ala downed / > get up animation to idle".
#
# Made as the guard impact is (FolkImpact): the unit's own keys with pose layers over them (FolkLayers, combat.layers), timed by
# combat.break.stages. No drawings of their own, so every style and weapon set plays them.
#   guard_break@<stand|move>[,<walk key>]: the guard's hold (or the walk's drawing, the guard caught) knocked open (jolt, knock), reeling
#     with the arms flung (flail), the knees buckling (buckle, drop) into the downed kneel (the downed animation's last two keys);
#   parried: the attack's strike (its attacking animation's strike key) turned aside, the weapon arm thrown back (thrown), stumbling past
#     (step_fore), then the same buckle into the kneel;
#   knelt: the kneel held, breathing (breathe), a loop;
#   get_up: from the kneel, a hand pushing off the knee (push_up, brace), up through a crouch to the idle's first key, settling.

const NAMES := ["guard_break", "parried", "knelt", "get_up"]


static func C() -> Dictionary:
	return FolkCombat.C().get("break", {})


static func is_name(n: String) -> bool:
	return n.get_slice("@", 0) in NAMES


static func _sub(T: Dictionary, an: String, from_end: int) -> Dictionary:
	var subs: Array = (T.get(an, {}) as Dictionary).get("frames", [])
	if subs.is_empty():
		return {"a": "idle", "k": 0}
	var s: Dictionary = subs[clampi(subs.size() - 1 - from_end, 0, subs.size() - 1)]
	return {"a": String(s.get("a", "idle")), "k": int(s.get("k", 0))}


# The kneel: the downed animation's last key (a figure without one: its idle with the knees buckled).
static func kneel_of(T: Dictionary) -> Dictionary:
	return _sub(T, "downed", 0) if T.has("downed") else {"a": "idle", "k": 0, "lay": [["buckle", 1.0]]}


# The attack's strike: the attacking table's first key staged strike (or swing), else its middle key.
static func strike_of(T: Dictionary, fig: Dictionary) -> Dictionary:
	var subs: Array = (T.get("attacking", {}) as Dictionary).get("frames", [])
	if subs.is_empty():
		return FolkImpact.hold_of(T)
	var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig, StringName(String(fig.get("held", ""))))) if not fig.is_empty() else {}
	for s: Dictionary in subs:
		if String(s.get("phase", "")) == "strike" and not s.has("settle"):
			return {"a": String(s.get("a", "")), "k": int(s.get("k", 0))}
	var m: Dictionary = subs[subs.size() / 2]
	return {"a": String(m.get("a", "")), "k": int(m.get("k", 0))}


# How the unit holds its guard while it recovers (the kneel, the get-up): the figure's own recover_hold, else combat.break.recover.hold
# ("relaxed" by default, or "guarded").
static func recover_hold(fig: Dictionary) -> String:
	if fig.get("recover_hold"):
		return String(fig["recover_hold"])
	return String((C().get("recover", {}) as Dictionary).get("hold", "relaxed"))


static func table(fig: Dictionary, T: Dictionary, n: String) -> Dictionary:
	var kind := n.get_slice("@", 0)
	var w := n.get_slice("@", 1).replace("/", ",").split(",") if n.contains("@") else PackedStringArray()
	var mv := w.size() > 0 and w[0] == "move"
	var wk := int(w[1]) if w.size() > 1 and w[1].is_valid_int() else 0
	var hold := FolkImpact.hold_of(T)
	var kneel := kneel_of(T)
	var fall := _sub(T, "downed", 2) if T.has("downed") else kneel
	var idle := {"a": "idle", "k": 0}
	var wsubs: Array = (T.get("walk", {}) as Dictionary).get("frames", [])
	var K: Array = []  # [stage, base sub, lay]
	var relax: Array = [["relaxed", 1.0]] if recover_hold(fig) == "relaxed" else []  # recovering: the guard let go (combat.break.recover)
	match kind:
		"guard_break":
			if mv and not wsubs.is_empty():
				var ws: Dictionary = wsubs[wk % wsubs.size()]
				K.append(["lead", {"a": ws["a"], "k": ws["k"]}, []])
				K.append(["catch", hold, [["brace", 0.7]]])
			else:
				K.append(["lead", hold, []])
			var shatter: Array = [["ward_shatter", 1.0]] if FolkImpact.warded(fig) else []  # a ward's barrier shatters
			K.append(["contact", hold, [["jolt", 1.0], ["knock", 0.7], ["shield_tilt", 1.0]] + shatter])  # the shield knocked askew
			K.append(["reel", hold, [["jolt", 0.8], ["knock", 1.15], ["flail", 0.5], ["_no_energy", 1.0], ["shield_back", 1.0]]])  # the guard flung up and back, out of control, the shield's back showing
			K.append(["buckle", hold, [["jolt", 0.4], ["knock", 0.45], ["buckle", 0.8], ["drop", 0.8], ["_no_energy", 1.0], ["shield_side", 1.0]]])  # coming down edge-on
			K.append(["fall", fall, relax])
			K.append(["kneel", kneel, relax])
		"parried":
			var st := strike_of(T, fig)
			K.append(["lead", st, []])
			K.append(["contact", st, [["thrown", 1.0], ["jolt", 0.4]]])
			K.append(["reel", st, [["thrown", 0.8], ["flail", 0.6], ["_x", 1.0]]])
			K.append(["stumble", st, [["thrown", 0.4], ["step_fore", 1.0], ["flail", 0.5], ["_x", 2.0]]])
			K.append(["buckle", st, [["plant", 1.0], ["buckle", 0.8], ["drop", 0.7], ["_x", 1.0]]])
			K.append(["fall", fall, []])
			K.append(["kneel", kneel, []])
		"knelt":
			K.append(["breathe", kneel, [["breathe", 0.0]] + relax])
			K.append(["breathe", kneel, [["breathe", 1.0]] + relax])
		"get_up":
			K.append(["lead", kneel, relax])
			K.append(["push", kneel, [["push_up", 1.0]] + relax])
			K.append(["rise", idle, [["buckle", 0.6], ["push_up", 0.6]] + relax])
			K.append(["stand", idle, [["brace", 0.3], ["push_up", 0.15]] + relax])
			K.append(["settle", idle, []])
	var ST: Dictionary = C().get("stages", {})
	var frames: Array = []
	for kk: Array in K:
		var g := (kk[1] as Dictionary).duplicate(true)
		if String(kk[0]) in ["fall", "kneel"]:
			g.erase("lay")  # (the downed keys: the hold's own layers, a ward's barrier, left behind; the recovery's own come next)
		var Q: Dictionary = ST.get(String(kk[0]), {})
		g["dur"] = float(Q.get("dur", 1.0)) * float(C().get("length", 1.0))
		for k: String in ["ease", "draw", "phase"]:
			if Q.has(k):
				g[k] = Q[k]
		g["istage"] = String(kk[0])
		var lay: Array = (g.get("lay", []) as Array) + (kk[2] as Array)
		if not lay.is_empty():
			g["lay"] = lay
		if String(kk[0]) == "lead":
			g["lead"] = true
		if String(kk[0]) in ["kneel", "settle"]:
			g["settle"] = {"hair": ["right", 1], "sway": 1, "hem": 1}
		frames.append(g)
	return {"fps": float((T.get("guard", {}) as Dictionary).get("fps", 12)), "loop": kind == "knelt", "frames": frames}
