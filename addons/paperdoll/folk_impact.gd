@tool
class_name FolkImpact
extends RefCounted

# The guard impact: one animation, tuned by numbers, made of reusable layers (docs/folk/impact.md; AI-authored ??). Jackson, 2026-12-30:
# "for guards want to see varying level of impact reaction / transitions: from standing, from movement / no impact, little impact,
# medium impact, large impact / small stagger, medium stagger, large stagger / ideally not unique animations but parametrized singular
# animation / animation component".
#
# Played as guard_hit (medium, no stagger, standing) or guard_hit@<impact>,<stagger>,<stand|move>[,<walk key>] (FolkTreePose.table_keys):
# impact 0 to 3 (none, little, medium, large), stagger 0 to 3 (none, small, medium, large). Every key is the unit's own guard hold (the
# guard it plays for what its hands hold: shield, weapon, arms, a staff's or two-hander's own) with pose layers over it (FolkLayers:
# jolt, give, tense, brace, flail, drop, step_back, step_fore, plant), timed by combat.impact.stages:
#   from a walk: the walk's drawing, the guard caught with the feet planted (catch);  standing: the hold (lead);
#   contact: the jolt at the impact's strength (none: a tense, the guard taking it clean);  recoil: the jolt easing off;
#   the stagger's steps back (lift, plant: the front foot back past the other, the stance turned over), the arms flung out for balance
#   and the guard dropping as it grows;  regain: the guard back up where it stopped;  the steps back into place (return_lift,
#   return_plant);  the settle (hair, curls and hem on past the hold and back) and, from a walk, the walk taken up again (release).

const NAME := "guard_hit"


static func C() -> Dictionary:
	return FolkCombat.C().get("impact", {})


static func is_name(n: String) -> bool:
	return n == NAME or n.begins_with(NAME + "@") or FolkBreak.is_name(n)


# guard_hit@i,s,from[,k] -> {impact, stagger, from, k} (defaults: medium, none, stand, 0).
static func parse(n: String) -> Dictionary:
	var out := {"impact": 2, "stagger": 0, "from": "stand", "k": 0}
	if not n.contains("@"):
		return out
	var w := n.get_slice("@", 1).replace("/", ",").split(",")
	if w.size() > 0 and w[0].is_valid_int():
		out["impact"] = clampi(int(w[0]), 0, 3)
	if w.size() > 1 and w[1].is_valid_int():
		out["stagger"] = clampi(int(w[1]), 0, 3)
	if w.size() > 2 and w[2] in ["stand", "move"]:
		out["from"] = w[2]
	if w.size() > 3 and w[3].is_valid_int():
		out["k"] = maxi(0, int(w[3]))
	return out


static func name_of(impact: int, stagger: int, from := "stand", k := 0) -> String:
	return "%s@%d,%d,%s%s" % [NAME, impact, stagger, from, (",%d" % k) if from == "move" else ""]


# The guard's hold as a sub-frame (the first key of the unit's guard staged hold; else its middle key).
static func hold_of(T: Dictionary) -> Dictionary:
	var g: Dictionary = T.get("guard", {})
	var subs: Array = g.get("frames", [])
	if subs.is_empty():
		return {"a": "idle", "k": 0}
	var A: Dictionary = UvFolk.R().get("moves", {})
	for sub: Dictionary in subs:
		var a := String(sub.get("a", ""))
		var fr: Array = (A.get(a, {}) as Dictionary).get("frames", [])
		var k := int(sub.get("k", 0))
		if k < fr.size() and String((fr[k] as Dictionary).get("stage", "")) == "hold" and not sub.has("settle"):
			return _keep_lay({"a": a, "k": k}, sub)
	var mid: Dictionary = subs[subs.size() / 2]
	return _keep_lay({"a": String(mid.get("a", "idle")), "k": int(mid.get("k", 0))}, mid)


static func _keep_lay(h: Dictionary, sub: Dictionary) -> Dictionary:  # the hold's own layers (a ward's barrier) go with it
	if sub.get("lay") is Array:
		h["lay"] = (sub["lay"] as Array).duplicate(true)
	return h


# How heavy the figure's guard is (combat.impact.weight): the guarding item (a shield in the off hand, else the off item, else the main
# one) by its tags, "heavy", "light" or "" (as it is). Its numbers: {jolt, give, stagger, length} (an empty dict for "").
static func weight_of(fig: Dictionary) -> String:
	if fig.is_empty():
		return ""
	var o := FolkItems.off_of(fig)
	var m := FolkItems.main_of(fig)
	var it := o if o != "" else m
	if it == "":
		return ""
	var WT: Dictionary = C().get("weight", {})
	for w: String in ["heavy", "light"]:
		for t: Variant in (WT.get(w, {}) as Dictionary).get("tags", []):
			if FolkItems.has(it, String(t)):
				return w
	return ""


static func weight(fig: Dictionary) -> Dictionary:
	var w := weight_of(fig)
	return (C().get("weight", {}) as Dictionary).get(w, {}) if w != "" else {}


# A ward (the figure's guard "ward": an open hand behind a magic barrier, FolkMoves.tables) has its barrier flare at the contact.
static func warded(fig: Dictionary) -> bool:
	return String(fig.get("guard", "")) == "ward"


static func _num(v: Variant, i: int) -> float:
	var a: Array = v if v is Array else [v]
	return float(a[clampi(i, 0, a.size() - 1)]) if not a.is_empty() else 0.0


# The table: {fps, loop false, frames: [sub]} for these numbers, over the tables T the figure plays.
static func table(fig: Dictionary, T: Dictionary, n: String) -> Dictionary:
	if FolkBreak.is_name(n):  # the guard break, parried, the kneel and the get-up (folk_break.gd)
		return FolkBreak.table(fig, T, n)
	var P := parse(n)
	var I := int(P["impact"])
	var S := int(P["stagger"])
	var mv: bool = P["from"] == "move"
	var IC := C()
	var ST: Dictionary = IC.get("stages", {})
	var SG: Dictionary = IC.get("stagger", {})
	var hold := hold_of(T)
	var walk: Dictionary = T.get("walk", {})
	var wsubs: Array = walk.get("frames", [])
	var keys: Array = []  # [stage, sub-or-null (the hold), x, lay]
	var WT := weight(fig)  # a heavy guard (a tower shield) jolts less, staggers less, moves slower; a light one (a buckler) quicker
	var J := _num(IC.get("jolt"), I) * float(WT.get("jolt", 1.0))
	var GV := float(WT.get("give", 1.0))
	S = clampi(S + int(WT.get("stagger", 0)), 0, 3)
	var tense := _num(IC.get("tense"), I)
	var MV: Dictionary = IC.get("move", {})
	if mv and not wsubs.is_empty():
		keys.append(["lead", (wsubs[int(P["k"]) % wsubs.size()] as Dictionary).duplicate(), 0.0, []])
		keys.append(["catch", null, float(MV.get("carry", 0)), [["brace", float(MV.get("brace", 0.5))]]])
	else:
		keys.append(["lead", null, 0.0, []])
	var x0: float = keys[-1][2]
	var contact: Array = [["jolt", J], ["give", J * GV]]
	if warded(fig) and I > 0:
		contact.append(["ward_flare", 1.0])
	if tense > 0.0:
		contact.append(["tense", tense])
	if mv:
		contact.append(["brace", float(MV.get("brace", 0.5))])
	keys.append(["contact", null, x0, contact])
	var r := float(IC.get("recoil", 0.5))
	keys.append(["recoil", null, x0, [["jolt", J * r], ["give", J * r * GV]]])
	var steps := int(_num(SG.get("steps"), S))
	var stride := _num(SG.get("stride"), S)
	var fl := _num(SG.get("flail"), S)
	var dr := _num(SG.get("drop"), S)
	var sj := _num(SG.get("jolt"), S)
	var x := x0
	var swaps := 0
	for i in steps:
		var fade := 1.0 - float(i) / float(maxi(steps, 1)) * 0.6  # each step a little calmer than the last
		var base: Array = [["jolt", sj * fade], ["flail", fl * fade], ["drop", dr * fade]]
		var sw: Array = [["plant", 1.0]] if swaps % 2 == 1 else []
		keys.append(["lift", null, x - stride * 0.5, sw + base + [["step_back", 1.0]]])
		x -= stride
		swaps += 1
		var sw2: Array = [["plant", 1.0]] if swaps % 2 == 1 else []
		keys.append(["plant", null, x, sw2 + base + [["brace", 0.4 * fade]]])
	if steps > 0:
		var sw3: Array = [["plant", 1.0]] if swaps % 2 == 1 else []
		keys.append(["regain", null, x, sw3 + [["brace", 0.3]]])
		var back := x0 - x
		var rs := maxi(1, int(_num(SG.get("return_steps", steps), S)))  # fewer, longer steps back into place
		var per := back / float(rs)
		for i in rs:
			var swa: Array = [["plant", 1.0]] if swaps % 2 == 1 else []
			keys.append(["return_lift", null, x + per * 0.5, swa + [["step_fore", 1.0]]])
			x += per
			swaps += 1
			var swb: Array = [["plant", 1.0]] if swaps % 2 == 1 else []
			keys.append(["return_plant", null, x, swb + [["brace", 0.2]]])
	keys.append(["settle", null, x0, []])
	if mv and not wsubs.is_empty():
		keys.append(["release", (wsubs[0] as Dictionary).duplicate(), 0.0, []])
	var free := not fig.is_empty() and FolkHold.staff_hand(fig) != "" and not UvFolk.pose_of(fig, hold).has("staff_ground")  # a staff the hold doesn't rest on the ground stays up in every key
	var frames: Array = []
	var SE: Dictionary = IC.get("settle", {})
	for kk: Array in keys:
		var g: Dictionary = (kk[1] as Dictionary) if kk[1] != null else hold.duplicate(true)
		var stg := String(kk[0])
		var Q: Dictionary = ST.get(stg, {})
		g["dur"] = float(Q.get("dur", 1.0)) * float(IC.get("length", 1.0)) * float(WT.get("length", 1.0))
		for k: String in ["ease", "draw", "phase"]:
			if Q.has(k):
				g[k] = Q[k]
		g["istage"] = stg
		if String(g.get("phase", "")) == "fast" and stg == "contact":  # the knockback smeared (combat.impact.contact_smear)
			var CS: Dictionary = (IC.get("contact_smear", {}) as Dictionary).duplicate()
			CS.erase("_note")
			g["smears"] = CS
		var lay: Array = (g.get("lay", []) as Array) + (kk[3] as Array).duplicate(true)
		if not is_zero_approx(float(kk[2])):
			lay.append(["_x", float(kk[2])])
		if free and kk[1] == null:
			lay.append(["_staff_free", 1.0])
		if not lay.is_empty():
			g["lay"] = lay
		if stg == "settle" and J > 0.0:
			g["settle"] = {"hair": SE.get("hair", ["right", 1]), "sway": int(SE.get("sway", 0)), "hem": int(SE.get("hem", 0))}
		if stg == "lead":
			g["lead"] = true
		frames.append(g)
	return {"fps": float((T.get("guard", {}) as Dictionary).get("fps", 12)), "loop": false, "frames": frames, "impact": P}


# The impact and stagger (0 to 3 each) a guarded blow brings: share = the blow before the guard as a share of max HP (combat.impact.levels);
# impact by its steps (none when the guard took all of it and it was light); stagger by its steps, a size apart moving it a step.
static func levels(share: float, taken: int, size_diff := 0) -> Vector2i:
	var LV: Dictionary = C().get("levels", {})
	var i := 0
	for s: Variant in LV.get("impact", [0.04, 0.12, 0.25]):
		if share >= float(s):
			i += 1
	if taken <= 0 and i <= 1:
		i = 0
	var st := 0
	for s: Variant in LV.get("stagger", [0.15, 0.25, 0.4]):
		if share >= float(s):
			st += 1
	if st > 0 or i >= 2:
		st += signi(size_diff) * int(LV.get("size_step", 1))
	return Vector2i(clampi(i, 0, 3), clampi(st, 0, 3))


# Puts the guard impact named n into a timing track (FolkRuntime.clock's SpriteFrames) and the tables the tree follows, once: the numbers
# are many, so a unit's track gains each one the first time it plays it.
static func ensure(frames: SpriteFrames, tables: Dictionary, fig: Dictionary, n: String) -> void:
	if not is_name(n) or frames == null or frames.has_animation(n):
		return
	var a := table(fig, tables, n)
	tables[n] = a
	var T := FolkRate.timed(fig, n, a)
	frames.add_animation(n)
	frames.set_animation_speed(n, float(T["fps"]))
	frames.set_animation_loop(n, bool(a.get("loop", false)))
	var tex: Texture2D = frames.get_frame_texture(&"idle", 0) if frames.has_animation(&"idle") and frames.get_frame_count(&"idle") > 0 else null  # the track's shared blank
	var D: Array = T["durs"]
	for i in (a["frames"] as Array).size():
		frames.add_frame(n, tex, float(D[i]))
