@tool
class_name FolkCombat
extends RefCounted

# Combat motion on the live tree, all composition and tags (docs/folk/combat.md; Jackson, 2026-12-27: "for consecutive light / heavy
# attacks animation should combo e.g. down swing, then independent upswing > either transitions back to idle"; "inserted flourish on
# animations for crits or uncommon skill activation (smear dagger spin, point sword forward, some cast weapons already specified) relevant
# items should glint (sword, orb etc) or gleam (tome, symbol etc.) briefly as well"; "alert / paranoid units should hold their weapons
# higher, relaxed/drowsy units should hold their weapons more relaxed / use modifiers if a unit is drowsy and paranoid, they'd hold their
# weapons somewhere in between"; "float animation style, legs hanging in air knees slightly bent ^ starmen use this"; "use composition /
# tags heavily"). Data: Assets/rigs/folk.d/74-combat.json (combat, items.more_tags, the hold and float modifiers).
#
# - Combos: played() gains <act>_combo for each attack action (with_combos: the action's wind-up to follow-through swung the other way,
#   led in from where the attack settles and out to it); tables() gains <name>.combo (and .combo!) for every attack a unit plays; Unit.animate
#   asks combo() which to play (each second attack within the window).
# - Flourishes: tables()' <name>! inserts a segment chosen by the main item's tags (flourish.rules: spin, point, heft, raise), its frames
#   sub-frame keys (grip, smear, shine, set: a named pose laid on by before_grip), and shine() draws the glint or gleam on each item
#   tagged so (items.more_tags, shine_rules: tagged_entry).
# - Holds: stance() raises or lowers what each hand holds in the loops by the figure's modifiers' levels, added (combat.hold).
# - Float: floated() hovers the figure (modifier float), legs hanging, a slow bob; its moves drift.

const MIRROR_W_LOW := -112.5  # the lowest a mirrored weapon points (degrees from forward)
const MIRROR_KEYS := ["ar"]  # the arm that swings the weapon is mirrored in a follow-up; the near arm keeps its balance


static func C() -> Dictionary:
	return UvFolk.R().get("combat", {})


# ---- item tags (FolkItems.entry's hook) ----
# An item's entry with the tags the overlay adds: its id's more_tags, then one shine tag by shine_rules if it has neither glint nor gleam.
static func tagged_entry(e: Dictionary) -> Dictionary:
	var IR := FolkItems.rules()
	var more: Array = (IR.get("more_tags", {}) as Dictionary).get(String(e.get("id", "")), [])
	var rules: Array = IR.get("shine_rules", [])
	if more.is_empty() and rules.is_empty():
		return e
	var t: Array = (e.get("tags", []) as Array).duplicate()
	for w: Variant in more:
		if not t.has(String(w)):
			t.append(String(w))
	if not t.has("glint") and not t.has("gleam"):
		for r: Array in rules:
			if (r[0] as Array).all(func(x: Variant) -> bool: return t.has(String(x))):
				t.append(String(r[1]))
				break
	var out := e.duplicate()
	out["tags"] = t
	return out


# ---- combos ----
# Animations with each attack action's follow-up added (<act>_combo), for played().
static func with_combos(A: Dictionary) -> Dictionary:
	var acts: Array = (C().get("combo", {}) as Dictionary).get("acts", [])
	if acts.is_empty():
		return A
	var out := A.duplicate()
	for act: Variant in acts:
		var n := String(act)
		if out.has(n) and not out.has(n + "_combo"):
			out[n + "_combo"] = follow(out[n])
	return out


# ---- the jump attack (combat.jump, Assets/rigs/folk.d/84-jump.json; docs/folk/combat.md "Jump attack") ----
# Animations with jump_attack added for the weapon set in use: its two-handed keys (both hands on the weapon: two, hold) for a set held
# in two hands (grips.sets: a hand-and-a-half weapon taken in both hands, a two-hander), else its one-handed keys (the weapon arm, the other
# arm posing itself for balance with whatever it holds: own_hand). Any style; the keys are whole poses (legs, lean, air, head, face).
static func with_jump(A: Dictionary, wset: String) -> Dictionary:
	var J: Dictionary = C().get("jump", {})
	if J.is_empty() or A.has("jump_attack"):
		return A
	var src: Array = J.get("two" if jump_two(wset) else "one", [])
	if src.is_empty():
		return A
	var out := A.duplicate()
	out["jump_attack"] = {"title": String(J.get("title", "jump attack ??")), "fps": float(J.get("fps", 12)), "loop": false,
			"frames": src.duplicate(true)}
	return out


# Whether a weapon set plays the two-handed jump attack: its grip is two hands (grips.sets) and it isn't one the jump keeps one-handed
# (combat.jump.one_sets: a bow is drawn in the near hand).
static func jump_two(wset: String) -> bool:
	var plain := FolkCompose.plain_set(wset)
	if ((C().get("jump", {}) as Dictionary).get("one_sets", []) as Array).has(plain):
		return false
	var G: Dictionary = (UvFolk.R().get("grips", {}) as Dictionary).get("sets", {})
	return String(G.get(plain, "one")) == "two"


static func _wrap(a: float) -> float:
	var x := fmod(a + 180.0, 360.0)
	if x <= 0.0:
		x += 360.0
	return x - 180.0


# A limb's angles swung the other way: up for down about the forward line (an angle from straight down a becomes 180 - a).
static func mirrored_limb(v: Array) -> Array:
	var out := v.duplicate()
	for i in mini(2, v.size()):
		out[i] = _wrap(180.0 - float(v[i]))
	return out


# A frame swung the other way: the weapon arm's angles, the weapon's angle and a two-handed hold's rows, everything else as it was.
static func mirrored(f: Dictionary) -> Dictionary:
	var g := f.duplicate(true)
	for k: String in MIRROR_KEYS:
		if g.has(k):
			g[k] = mirrored_limb(g[k])
	if g.get("w") != null:
		g["w"] = maxf(-float(g["w"]), MIRROR_W_LOW)  # a blade swung low trails back, not down through the ground
	if g.get("hold") is Array:
		g["hold"] = [g["hold"][0], -int(g["hold"][1])]
	return g


# Halfway between two frames (limbs, lean, the weapon's angle), a's other keys.
static func between(a: Dictionary, b: Dictionary) -> Dictionary:
	var g := a.duplicate(true)
	for k: String in UvFolk.LIMBS:
		if a.has(k) and b.has(k):
			var v: Array = (a[k] as Array).duplicate()
			for i in mini(2, mini(v.size(), (b[k] as Array).size())):
				v[i] = (float(a[k][i]) + float(b[k][i])) / 2.0
			g[k] = v
	for k: String in ["lean", "w"]:
		if a.get(k) != null and b.get(k) != null:
			g[k] = (float(a[k]) + float(b[k])) / 2.0
	return g


static func _stage(F: Array, names: Array, dflt: int) -> int:
	for i in F.size():
		if String((F[i] as Dictionary).get("stage", "")) in names:
			return i
	return clampi(dflt, 0, F.size() - 1)


# An attack's follow-up: led in from where the attack settles (halfway to the swing's start), its wind-up to follow-through swung the
# other way (a down swing's follow-up an up swing; a thrust's from high), then its own lead-out: halfway back, and the attack's last
# frame (as it settles toward idle). As many frames as the attack has when it has the usual eight.
static func follow(a: Dictionary) -> Dictionary:
	var F: Array = a.get("frames", [])
	var n := F.size()
	if n < 4:
		return a.duplicate(true)
	var wu := _stage(F, ["wind-up"], 1)
	var ft := _stage(F, ["follow-through"], n - 3)
	if ft <= wu:
		ft = mini(n - 2, wu + 3)
	var last: Dictionary = F[n - 1]
	var core: Array = []
	for i in range(wu, ft + 1):
		core.append(mirrored(F[i]))
	var lead := between(last, core[0])
	for k: String in ["ll", "lr", "lean"]:
		if (F[0] as Dictionary).has(k):
			lead[k] = F[0][k]
	lead["stage"] = "anticipation"
	var settle := between(core[-1], last)
	settle["stage"] = "recoil"
	settle.erase("gleam")
	var out := a.duplicate()
	out["frames"] = [lead] + core + [settle, last.duplicate(true)]
	out["loop"] = false
	out["title"] = String(a.get("title", "attack")).trim_suffix(" ??") + ": the follow-up ??"
	return out


# Which animation an attack plays (Unit.animate): each second attack within the window of the one before plays its follow-up
# (<name>.combo; DollLook.resolve falls back to the name itself where there is none). state: the unit's own {at, n}; now: msec.
static func combo(state: Dictionary, named: StringName, now: int, tempo := 1.0) -> StringName:
	var CB: Dictionary = C().get("combo", {})
	if not (CB.get("plays", []) as Array).has(String(named)):
		return named
	var within := state.has("at") and now - int(state["at"]) <= roundi(float(CB.get("window_ms", 2500)) / maxf(tempo, 0.01))  # the window as long as the attacks are (the tempo: FolkRate)
	state["n"] = int(state.get("n", 0)) + 1 if within else 0
	state["at"] = now
	return StringName(String(named) + ".combo") if int(state["n"]) % 2 == 1 else named


# ---- tables (UvFolk.tables' hook) ----
# The attacks a unit plays with their follow-ups (<name>.combo, .combo!) and every flourished one (<name>!) made anew by the tags' kind;
# cast! for a figure that casts.
static func tables(out: Dictionary, fig: Dictionary, held: StringName) -> void:
	if C().is_empty():
		return
	var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig, held))
	var uv: Dictionary = PartData.table("anims").get("uv", {})
	var attacks: Dictionary = uv.get("attacks", {})
	var fam: Array = PartData.weapon_class(held).get("attacks", [])
	var plays := {"attacking": 0, "heavy": 1, "agile": 0}
	var base := {}  # play -> its unflourished table
	var flour := {}  # plays whose family's attack is a flourished one (cleave, chop)
	for n: String in plays:
		var at: Dictionary = attacks.get(fam[plays[n]] if fam.size() > plays[n] else "", {})
		var name := String(UvFolk.ACT.get(at.get("action", ""), ""))
		if n == "agile" and out.has("thrust"):
			name = "thrust"
		if not out.has(n):
			continue
		if not out.has(name):  # no weapon family (a preview, a bare figure): the play as it is
			base[n] = out[n]
			continue
		var b: Dictionary = (out[name] as Dictionary).duplicate()
		b["fps"] = float(b["fps"]) * float(at.get("fps", 1.0))
		b["loop"] = false
		base[n] = b
		if at.get("flourish", false):
			flour[n] = true
	for n: String in ["attack", "thrust", "slam"]:
		if out.has(n):
			base[n] = out[n]
	for n: String in out.keys():
		if n.ends_with("!") and not base.has(n.trim_suffix("!")) and out.has(n.trim_suffix("!")):
			out[n] = flourished(out[n.trim_suffix("!")], fig, A, false)
	for n: String in base:
		var b: Dictionary = base[n]
		var fl := flourished(b, fig, A, false)
		out[n] = fl if flour.has(n) else b
		out[n + "!"] = fl
		var subs: Array = b["frames"]
		var act := String((subs[0] as Dictionary).get("a", "")) if not subs.is_empty() else ""
		if A.has(act + "_combo"):
			var csubs: Array = []
			for k in (A[act + "_combo"]["frames"] as Array).size():
				csubs.append({"a": act + "_combo", "k": k})
			var c := {"fps": float(b["fps"]), "loop": false, "frames": csubs}
			var cf := flourished(c, fig, A, false)
			out[n + ".combo"] = cf if flour.has(n) else c
			out[n + ".combo!"] = cf
	if out.has("cast"):
		out["cast!"] = flourished(out["cast"], fig, A, true)
	_phase_all(out, base.keys(), A, fig)


# Every attack table phased (phased(): its keys timed and eased low > strike > low, the settle after), each led in from and back to the
# end pose: the idle's first key (as the unit stands between blows, by state and all), so an attack and its follow-up both start and stop
# there and attack > .combo > attack ... joins with no snap, and either goes back to idle (docs/folk/combat.md "Attack phases").
static func _phase_all(out: Dictionary, plays: Array, A: Dictionary, fig: Dictionary) -> void:
	if (C().get("phase", {}) as Dictionary).is_empty():
		return
	var rest: Dictionary = out.get("idle", out.get("waiting", {}))
	var end: Dictionary = ((rest.get("frames", []) as Array)[0] as Dictionary).duplicate() if not (rest.get("frames", []) as Array).is_empty() else {"a": "idle", "k": 0}
	var names: Array = []
	for n: String in plays:
		for k: String in ["", "!", ".combo", ".combo!"]:
			names.append(n + k)
	for act: Variant in (C().get("combo", {}) as Dictionary).get("acts", []):
		names.append(String(act) + "_combo")
	names.append("jump_attack")  # the jump attack: its own stages (combat.phase.stages: tense ... launch ... kneel, rise)
	for n: String in names:
		if out.has(n) and not (out[n]["frames"] as Array).is_empty():
			out[n] = phased(out[n], A, end, fig)


# An attack table as three phases (combat.phase): led in from the end pose (stage lead), then each key's stage gives its length (dur), its
# ease toward the next key, the fewest drawings it gets (draw) and its phase (in, strike, out; the strike's drawings smear: fast()); after
# its last key the settle keys: the weapon arm, the weapon and the lean carried on past it the way the last move went and back (over), the
# hair, curls and a robe's hem thrown the strike's way and back, eased out into the end pose, held still. The whole lasts length x the
# keys' own time.
static func phased(a: Dictionary, A: Dictionary, end: Dictionary, fig := {}, stages := {}) -> Dictionary:
	var PH: Dictionary = C().get("phase", {})
	var ST: Dictionary = PH.get("stages", {})
	if not stages.is_empty():  # a move's own stages over the attacks' (FolkMoves: combat.moves.stages)
		ST = ST.duplicate()
		ST.merge(stages, true)
	var subs: Array = (a.get("frames", []) as Array).duplicate()
	if subs.is_empty() or PH.is_empty():
		return a
	var n0 := subs.size()
	var tail: Dictionary = subs[-1]
	var l := end.duplicate()
	l["lead"] = true
	subs.push_front(l)
	var out: Array = []
	var hair_dir := "right"
	for sub: Dictionary in subs:
		var g := sub.duplicate()
		var stg := "lead" if g.get("lead", false) else ("flourish" if g.has("shine") or g.has("set") or g.has("grip") else _sub_stage(A, g))
		var P: Dictionary = ST.get(stg, {})
		g["dur"] = float(P.get("dur", 1.0))
		for k: String in ["ease", "draw", "phase"]:
			if P.has(k):
				g[k] = P[k]
		var hp: Variant = _sub_frame(A, g).get("hair")
		if hp is Array and int(hp[1]) > 0 and not g.get("lead", false):
			hair_dir = String(hp[0])  # the way the hair was last thrown: the settle throws it on that way
		out.append(g)
	var F: Array = (A.get(String(tail.get("a", "")), {}) as Dictionary).get("frames", [])
	var ke := int(tail.get("k", 0))
	var fa: Dictionary = F[ke - 1] if ke > 0 and ke < F.size() else {}
	var fb: Dictionary = F[ke] if ke < F.size() else {}
	var OV: Dictionary = PH.get("over", {})
	var sides := {"left": "right", "right": "left", "up": "down", "down": "up"}
	var settle: Array = PH.get("settle", [])
	for i in settle.size():
		var S: Dictionary = settle[i]
		var g := (end if i == settle.size() - 1 else tail).duplicate()  # the carry-on over the last key; the last settle key the end pose
		g["dur"] = float(S.get("dur", 1.0))
		g["phase"] = "settle"
		for k: String in ["ease", "draw"]:
			if S.has(k):
				g[k] = S[k]
		var d := {}
		var ov := float(S.get("over", 0.0))
		if ov != 0.0 and not fa.is_empty():
			for key: String in ["ar", "lean", "w"]:
				if fa.get(key) == null or fb.get(key) == null:
					continue
				var amt := float(OV.get("arm" if key == "ar" else key, 0)) * ov
				if key == "ar":
					var v: Array = []
					for j in 2:
						var dd := _wrap(float(fb[key][j]) - float(fa[key][j]))
						v.append(signf(dd) * amt if absf(dd) >= 1.0 else 0.0)
					d[key] = v
				else:
					var dd := _wrap(float(fb[key]) - float(fa[key])) if key == "w" else float(fb[key]) - float(fa[key])
					if absf(dd) >= 0.5:
						d[key] = signf(dd) * amt
		var hv := int(S.get("hair", 0))
		if hv != 0:
			d["hair"] = [hair_dir if hv > 0 else String(sides.get(hair_dir, hair_dir)), absi(hv)]
		var fw := 1 if hair_dir in ["right", "down"] else -1  # forward: the strike's way
		if int(S.get("sway", 0)) != 0:
			d["sway"] = int(S["sway"]) * fw
		if int(S.get("hem", 0)) != 0:
			d["hem"] = int(S["hem"]) * fw
		if not d.is_empty():
			g["settle"] = d
		out.append(g)
	if not fig.is_empty():  # the way back to the end pose drawn a drawing for every two pixels the busiest joint walks (2 to 4)
		_spread(fig, out, out.size() - 2, out.size() - 1)
	var total := 0.0
	for g: Dictionary in out:
		total += float(g["dur"])
	var want := float(n0) * float(PH.get("length", 1.0))
	for g: Dictionary in out:
		g["dur"] = snappedf(float(g["dur"]) * want / maxf(total, 0.01), 0.001)
	var b := a.duplicate()
	b["frames"] = out
	b["loop"] = false
	return b


static func _spread(fig: Dictionary, out: Array, i: int, j: int) -> void:
	if i < 0 or j >= out.size():
		return
	var steps := FolkRate.pixel_steps(fig, UvFolk.pose_of(fig, out[i]), UvFolk.pose_of(fig, out[j]))
	out[i]["draw"] = clampi(ceili(steps / 2.0), int(out[i].get("draw", 1)), 4)


static func _sub_frame(A: Dictionary, sub: Dictionary) -> Dictionary:
	var fr: Array = (A.get(String(sub.get("a", "")), {}) as Dictionary).get("frames", [])
	var k := int(sub.get("k", 0))
	return fr[k] if k >= 0 and k < fr.size() else {}


# A settle key's carry-on over the end pose (phased(): sub settle): the weapon arm's angles, the weapon's, the lean added; the hair's
# push, the curls' sway and a robe's hem set.
static func settled(p: Dictionary, d: Dictionary) -> Dictionary:
	var out := p.duplicate()
	for key: String in d:
		match key:
			"ar":
				if out.has("ar"):
					out["ar"] = _limb_plus(out["ar"], d["ar"], 1)
			"lean", "w":
				if out.get(key) != null or key == "lean":
					out[key] = float(out.get(key, 0)) + float(d[key])
			_:
				out[key] = d[key]
	return out


# The flourish kind for a figure: the first rule whose tags its main item has all (an empty hand: the bare tags); a cast's by any focus.
static func kind_of(fig: Dictionary, cast := false) -> String:
	var FL: Dictionary = C().get("flourish", {})
	if cast and FolkItems.focus(fig):
		return String(FL.get("cast", "raise"))
	var t := FolkItems.tags(FolkItems.main_of(fig))
	if FolkItems.main_of(fig) == "" and FolkItems.has(FolkItems.off_of(fig), "focus"):
		t = FolkItems.tags(FolkItems.off_of(fig))
	for r: Array in FL.get("rules", []):
		if (r[0] as Array).all(func(x: Variant) -> bool: return t.has(String(x))):
			return String(r[1])
	return "heft"


# An animation table with the tags' flourish inserted: after the first frame whose stage is one of the kind's at (else the second), its
# frames over that frame's sub-frame (grip adds; anything else replaces), or a composed cast's frames at the kind's stages (from).
static func flourished(a: Dictionary, fig: Dictionary, A: Dictionary, cast: bool) -> Dictionary:
	var subs: Array = a.get("frames", [])
	if subs.is_empty():
		return a
	var FL: Dictionary = C().get("flourish", {})
	var K: Dictionary = (FL.get("kinds", {}) as Dictionary).get(kind_of(fig, cast), {})
	if K.is_empty():
		return a
	var at := mini(1, subs.size() - 1)
	for i in subs.size():
		if _sub_stage(A, subs[i]) in (K.get("at", []) as Array):
			at = i
			break
	var seg: Array = []
	var kf: Array = K.get("frames", [])
	if K.has("from"):
		var src := ""
		for c: Variant in K["from"]:
			if A.has(String(c)):
				src = String(c)
				break
		if src != "":
			var fr: Array = A[src]["frames"]
			for k in fr.size():
				if String((fr[k] as Dictionary).get("stage", "")) in (K.get("stages", []) as Array):
					seg.append({"a": src, "k": k})
			for i in seg.size():  # the shine runs over the cast's frames
				var f: Dictionary = kf[mini(i, kf.size() - 1)] if not kf.is_empty() else {}
				(seg[i] as Dictionary).merge(f, true)
			for i in range(seg.size(), kf.size()):  # and holds on its last for the rest
				var s: Dictionary = (seg[-1] as Dictionary).duplicate() if not seg.is_empty() else {}
				s.merge(kf[i], true)
				if not s.is_empty():
					seg.append(s)
		if seg.is_empty():
			kf = K.get("else", kf)
	if seg.is_empty():
		var s0: Dictionary = subs[at]
		for f: Dictionary in kf:
			var s := s0.duplicate()
			for key: String in f:
				if key == "grip":
					s["grip"] = int(s.get("grip", 0)) + int(f["grip"])
				else:
					s[key] = f[key]
			seg.append(s)
	var b := a.duplicate()
	b["frames"] = subs.slice(0, at + 1) + seg + subs.slice(at + 1)
	b["loop"] = false
	return b


static func _sub_stage(A: Dictionary, sub: Dictionary) -> String:
	var fr: Array = (A.get(String(sub.get("a", "")), {}) as Dictionary).get("frames", [])
	var k := int(sub.get("k", 0))
	return String((fr[k] as Dictionary).get("stage", "")) if k >= 0 and k < fr.size() else ""


# ---- poses (UvFolk.pose_of's hooks) ----
# Before the grip solve: a flourish's named pose (sub "set"), then the main hand's hold by state.
static func before_grip(fig: Dictionary, p: Dictionary, sub: Dictionary, anim: String) -> Dictionary:
	if sub.get("set"):
		p = set_pose(fig, p, String(sub["set"]))
	if sub.get("settle") is Dictionary:  # an attack's settle key (phased())
		p = settled(p, sub["settle"])
	if sub.get("lay") is Array:  # pose layers over the key (FolkLayers: a guard's impact, a stagger's steps ...)
		p = FolkLayers.applied(p, sub["lay"])
	return stance(fig, p, anim, "main")


# After everything else: the off hand's hold by state, then the float, then the energetic idle's bounce; a reel's head tipped (reeled).
static func after(fig: Dictionary, p: Dictionary, anim: String, k: int) -> Dictionary:
	var out := energized(fig, floated(fig, stance(fig, p, anim, "off"), anim, k), anim, k)
	if ((C().get("reel", {}) as Dictionary).get("anims", []) as Array).has(anim):
		out = reeled(out)
	return out


# Whether effect name is a reel (combat.reel.effects): FolkFx tips the head of its steps (reeled).
static func reel_effect(name: String) -> bool:
	return ((C().get("reel", {}) as Dictionary).get("effects", []) as Array).has(name)


# A reel's pose (or an effect's step) with the head tipped against the lean instead of pushed back and up (combat.reel): roll from the
# lean (per_lean to the nearest step, + back when it leans back), the head's own move on the neck (head + look + the old tilt nudge) held
# to the reel's head bounds (a pixel back or forward, none up), the tilt nudge dropped.
static func reeled(p: Dictionary) -> Dictionary:
	var RL: Dictionary = C().get("reel", {})
	if RL.is_empty():
		return p
	var out := p.duplicate()
	var ln := float(p.get("lean", 0.0)) if p.get("lean") != null else 0.0  # the roll from the lean as written; the body then sways back less
	if p.get("lean") != null:
		out["lean"] = ln * float(RL.get("lean", 1.0))
	if p.get("roll") == null:
		var want := absf(ln) * float(RL.get("per_lean", 1.6))
		var best := 0
		for st: Variant in RL.get("steps", [0]):
			if absf(float(st) - want) < absf(float(best) - want) - 1e-6:
				best = int(st)
		if best != 0:
			out["roll"] = best * (1 if ln < 0.0 else -1)
	var lk := String(p.get("look", "")) if p.get("look") else ""
	var lo := UvFigure.look(lk) if lk != "" else Vector2i.ZERO
	var d := lo
	if p.get("tilt") != null:
		d += UvFolk._tilt_offset(int(p["tilt"]))
	var h: Array = p.get("head", [0, 0]) if p.get("head") is Array else [0, 0]
	d += Vector2i(roundi(float(h[0])), roundi(float(h[1])))
	var B: Array = RL.get("head", [[-1, 1], [0, 1]])
	var c := Vector2i(clampi(d.x, int(B[0][0]), int(B[0][1])), clampi(d.y, int(B[1][0]), int(B[1][1])))
	out["head"] = [c.x - lo.x, c.y - lo.y]
	out.erase("tilt")
	return out


# A flourish's named pose (flourish.poses) over a pose: its keys replace (null takes one away; "hand": the arm holding the focus).
static func set_pose(fig: Dictionary, p: Dictionary, nm: String) -> Dictionary:
	var P: Dictionary = (C().get("flourish", {}) as Dictionary).get("poses", {}).get(nm, {})
	if P.is_empty():
		return p
	var out := p.duplicate(true)
	for k: String in P:
		if P[k] == null:
			out.erase(k)
		elif k == "hand":
			var arm := "al" if not FolkItems.has(FolkItems.main_of(fig), "focus") and FolkItems.has(FolkItems.off_of(fig), "focus") else "ar"
			var v: Array = (P[k] as Array).duplicate()
			v.append_array((out.get(arm, [0, 0]) as Array).slice(2))
			out[arm] = v
			if arm == "al":
				out["own_hand"] = true  # the near arm posed by the flourish: the off hand's hold stays off it
		else:
			out[k] = P[k]
	return out


# The figure's hold level: its modifiers' levels added (combat.hold.levels), -3 to 3.
static func level(fig: Dictionary) -> int:
	var L: Dictionary = (C().get("hold", {}) as Dictionary).get("levels", {})
	var s := 0
	for m: Variant in fig.get("modifiers", []):
		s += int(L.get(String(m), 0))
	return clampi(s, -3, 3)


# What a hand holds carried higher (alert, paranoid) or lower and slack (relaxed, drowsy) in the loops, by the level: the arm's angles
# and the weapon's angle step per level; a two-handed hold moves its rows (the grip solve puts both hands there). which: main or off.
static func stance(fig: Dictionary, p: Dictionary, anim: String, which: String) -> Dictionary:
	var H: Dictionary = C().get("hold", {})
	var lv := level(fig)
	if lv == 0 or not (H.get("anims", []) as Array).has(anim) or p.get("planted", false) or p.get("plant"):
		return p
	var D: Dictionary = H.get("up" if lv > 0 else "down", {})
	var m := absi(lv)
	var da: Array = D.get("arm", [0, 0])
	var slack := clampf(1.0 - float(D.get("slack", 0.0)) * m, 0.0, 1.0)  # lowered: each arm angle that much nearer hanging straight
	var out := p.duplicate()
	if which == "main":
		if p.get("two", false) and p.get("hold") is Array:
			out["hold"] = [p["hold"][0], int(p["hold"][1]) + int(D.get("rows", 0)) * m]
		elif p.has("ar"):
			out["ar"] = _limb_plus(p["ar"], da, m) if lv > 0 else _limb_times(p["ar"], slack)
		if p.get("w") != null:
			out["w"] = float(p["w"]) + float(D.get("w", 0)) * m
		if lv < 0:
			out["lean"] = float(p.get("lean", 0)) + float(D.get("lean", 0)) * m
	elif not p.get("two", false) and p.has("al") and not p.get("own_hand", false):
		out["al"] = _limb_plus(p["al"], da, m) if lv > 0 else _limb_times(p["al"], slack)
	return out


static func _limb_times(v: Array, f: float) -> Array:
	var out := v.duplicate()
	for i in mini(2, v.size()):
		out[i] = float(v[i]) * f
	return out


static func _limb_plus(v: Array, d: Array, m: int) -> Array:
	var out := v.duplicate()
	for i in mini(2, v.size()):
		out[i] = float(v[i]) + float(d[i]) * m
	return out


static func floats(fig: Dictionary) -> bool:
	return (fig.get("modifiers", []) as Array).has("float") or bool(fig.get("float", false))


# The float style: air px off the ground with a slow bob (8 phases over the animation's frames), the legs hanging, knees a little bent,
# swaying; in the moves they trail and the body leans in. Nothing while it falls or lies.
static func floated(fig: Dictionary, p: Dictionary, anim: String, k: int) -> Dictionary:
	if not floats(fig):
		return p
	var F: Dictionary = C().get("float", {})
	for s: Variant in F.get("skip", []):
		if anim.begins_with(String(s)):
			return p
	var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig, StringName(String(fig.get("held", "")))))
	var n := maxi(1, ((A.get(anim, {}) as Dictionary).get("frames", [{}]) as Array).size())
	var ph := (k * 8) / n % 8
	var bob: Array = F.get("bob", [0])
	var sway: Array = F.get("sway", [0])
	var D: Dictionary = F.get("drift", {})
	var drift := (D.get("anims", []) as Array).has(anim)
	var legs: Dictionary = D.get("legs", {}) if drift else F.get("legs", {})
	var out := p.duplicate()
	for leg: String in ["ll", "lr"]:
		if legs.has(leg):
			var v: Array = (legs[leg] as Array).duplicate()
			var sw := float(sway[ph % sway.size()]) * (1.0 if leg == "ll" else -1.0)
			out[leg] = [float(v[0]) + sw, float(v[1]) + sw]
	out["air"] = float(p.get("air", 0)) + float(F.get("air", 3)) + float(bob[ph % bob.size()])
	if drift:
		out["lean"] = float(p.get("lean", 0)) + float(D.get("lean", 0))
	return out


static func energetic(fig: Dictionary) -> bool:
	return (fig.get("modifiers", []) as Array).has("energetic") or bool(fig.get("energetic", false))


# The energetic idle (modifier energetic, combat.energetic in 78-demo.json; docs/folk/demo.md): in the idle loops, 8 phases over the
# animation: a 1 px bounce on the up beats (air), the weight shifting foot to foot (x, lean), both knees dipping on the low beats
# (FolkBuild.kneed: the lower foot stays on the ground, so the body sinks), the arms swinging a beat behind (not on a two-handed grip:
# the grip solve has placed both hands), the head bobbing, and the hair's loose strands swaying the other way (pose sway) and bouncing.
static func energized(fig: Dictionary, p: Dictionary, anim: String, k: int) -> Dictionary:
	if not energetic(fig):
		return p
	var E: Dictionary = C().get("energetic", {})
	if not (E.get("anims", []) as Array).has(anim) or floats(fig):
		return p
	var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig, StringName(String(fig.get("held", "")))))
	var n := maxi(1, ((A.get(anim, {}) as Dictionary).get("frames", [{}]) as Array).size())
	var ph := (k * 8) / n % 8
	var out := FolkBuild.kneed(p, int((E.get("knee", [0]) as Array)[ph % (E.get("knee", [0]) as Array).size()]))
	var at := func(key: String) -> Variant:
		var l: Array = E.get(key, [])
		return l[ph % l.size()] if not l.is_empty() else null
	out["air"] = float(p.get("air", 0)) + float(at.call("air") if at.call("air") != null else 0)
	out["x"] = float(p.get("x", 0)) + float(at.call("x") if at.call("x") != null else 0)
	out["lean"] = float(p.get("lean", 0)) + float(at.call("lean") if at.call("lean") != null else 0)
	var sw: Variant = at.call("arms")
	if sw != null and not p.get("two", false):
		for arm: String in ["al", "ar"]:
			if out.has(arm):
				var v: Array = (out[arm] as Array).duplicate()
				var d := float(sw) * (1.0 if arm == "al" else -1.0)
				v[0] = float(v[0]) + d
				v[1] = float(v[1]) + d / 2.0
				out[arm] = v
	var hd: Variant = at.call("head")
	if hd is Array:
		var h: Array = p.get("head", [0, 0])
		out["head"] = [int(h[0]) + int(hd[0]), int(h[1]) + int(hd[1])]
	var sy: Variant = at.call("sway")
	if sy != null and p.get("sway") == null:
		out["sway"] = int(sy)
	var hj: Variant = at.call("hair")
	if hj is Array and p.get("hair") == null:
		out["hair"] = hj
	return out


# ---- the glint and the gleam (FolkTreePose.cut's hook) ----
# A flourish frame's shine (sub "shine": its phase) on every hand item tagged glint or gleam, as overlay layers on the item's wrist.
static func shine(fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, sub: Dictionary, placed: Array) -> Array:
	if sub.get("shine") == null:
		return []
	var ph := int(sub["shine"])
	var S: Dictionary = C().get("shine", {})
	var drawn := {}
	for L: Dictionary in placed:
		for q: Vector2i in L["px"]:
			drawn[q] = true
	var out: Array = []
	for L: Dictionary in placed:
		if not L.has("item"):
			continue
		var item := String(L["item"])
		var path := FolkItems.main_of(fig) if item == "main" else FolkItems.off_of(fig)
		var kind := "glint" if FolkItems.has(path, "glint") else ("gleam" if FolkItems.has(path, "gleam") else "")
		var px: Dictionary = L["px"]
		if kind == "" or px.is_empty():
			continue
		var hk := String(ctx["weapon"].get("hand", FolkItems.main_hand(fig))) if item == "main" and ctx.has("weapon") else "hand_l"
		var hand := o + Vector2i(int(fr[hk][0]), int(fr[hk][1]))
		var tipv: Variant = FolkItems.tip_of_hand(fig, hk) if FolkItems.upright(path) else null  # a tip offset holds only while the item stands as drawn
		var got := glint(px, hand, tipv, ph, S) if kind == "glint" else gleam(px, drawn, ph, S)
		if not got.is_empty():
			out.append(FolkTreePose._layer("shine@" + item, String(L["node"]), got))
	return out


static func _sorted(px: Dictionary) -> Array:
	var ks: Array = px.keys()
	ks.sort()
	return ks


# A glint: a highlight run up the item from the hand to its tip in phases 0 and 1, then a star at the tip (2); an item with a tip offset
# (an orb's glass) catches it on the glass: a highlight beside the middle, then at it, then the star.
static func glint(px: Dictionary, hand: Vector2i, tipv: Variant, ph: int, S: Dictionary) -> Dictionary:
	var cols: Array = S.get("glint", ["#ffffff", "#cfe0ff"])
	var c0 := Color(String(cols[0]))
	var c1 := Color(String(cols[1]))
	var ks := _sorted(px)
	var tip := hand
	var best := -1
	if tipv is Vector2i:
		tip = hand + (tipv as Vector2i)
	else:
		for q: Vector2i in ks:
			var d := (q - hand).length_squared()
			if d > best:
				best = d
				tip = q
	if ph >= 2:
		return {tip: c0, tip + Vector2i.LEFT: c1, tip + Vector2i.RIGHT: c1, tip + Vector2i.UP: c1, tip + Vector2i.DOWN: c1}
	var want: Vector2 = (Vector2(tip) + Vector2(-1, -1)) if tipv is Vector2i and ph == 0 else (Vector2(hand).lerp(Vector2(tip), (ph + 1) / 3.0))
	if tipv is Vector2i and ph == 1:
		want = Vector2(tip)
	var at := tip
	var bd := INF
	for q: Vector2i in ks:
		var d := Vector2(q).distance_squared_to(want)
		if d < bd - 1e-6:
			bd = d
			at = q
	return {at: c0}


# A gleam: a soft halo round the item where nothing else is drawn (three steps of opacity over the phases) and, at its height, a catch of
# light on the item's top pixel.
static func gleam(px: Dictionary, drawn: Dictionary, ph: int, S: Dictionary) -> Dictionary:
	var cols: Array = S.get("gleam", ["#fffbe0", "#ffe9a0"])
	var halo: Array = S.get("halo", [0.35, 0.7, 0.35])
	var a := float(halo[clampi(ph, 0, halo.size() - 1)])
	var c1 := Color(String(cols[1]))
	c1.a = a
	var out := {}
	var ks := _sorted(px)
	for q: Vector2i in ks:
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var r := q + d
			if not px.has(r) and not drawn.has(r):
				out[r] = c1
	if ph == 1 and not ks.is_empty():
		var top: Vector2i = ks[0]
		for q: Vector2i in ks:
			if q.y < top.y or (q.y == top.y and q.x < top.x):
				top = q
		out[top] = Color(String(cols[0]))
	return out


# ---- the tree's smear (FolkTree.pose's hook) ----
# The fast parts for a drawing: the figure's own, plus the main item at the sub-frame's smear degree (a flourish's spin).
# An attack's phases (phased(): sub phase): its strike's drawings smear the weapon and the weapon arm's forearm (phase.smear degrees),
# tagged or not; its slow phases and settle smear nothing (a figure's own fast_motion tags included), only the strike.
static func fast(parts: Dictionary, sub: Dictionary) -> Dictionary:
	var ph := String(sub.get("phase", ""))
	var out := parts
	if ph == "strike" or ph == "launch" or ph == "fast":
		var PH: Dictionary = C().get("phase", {})
		var sm: Array = PH.get("smear", [2, 3])
		var which := {"main": int(sm[0]) if sm.size() > 0 else 0, "elbow_r": int(sm[1]) if sm.size() > 1 else 0}
		if ph == "launch":  # a jump's take-off: the body smeared as it springs up, the weapon with it (phase.launch_smear: {part: degree})
			which = PH.get("launch_smear", {"main": 2})
		elif ph == "fast":  # a move's fast key (a flip, a twirl's whirl): the parts its frame names (pose "smear", FolkMoves), none else
			which = sub.get("smears", {}) if sub.get("smears") is Dictionary else {}
		out = parts.duplicate()
		for part: String in which:
			if String(parts.get(part, "")) != "0" and int(which[part]) > 0:  # a part tagged fast_motion=0 never smears
				out[part] = maxi(int(out.get(part, 0)), int(which[part]))
	elif ph != "":
		out = {}
	if int(sub.get("smear", 0)) <= 0:
		return out
	out = out.duplicate()
	out["main"] = maxi(int(out.get("main", 0)), int(sub["smear"]))
	return out


# ---- a unit's live effects as hold modifiers (DollLook.dressed's hook) ----
# The modifiers a unit's effects put on its doll (combat.hold.effects: wary alert, unnerved paranoid ...), added to the doll's own.
static func dressed(u: Object, d: Object) -> Object:
	if not d is UvDoll or not "timed" in u:
		return d
	var E: Dictionary = (C().get("hold", {}) as Dictionary).get("effects", {})
	if E.is_empty():
		return d
	var add: Array[StringName] = []
	for e: Variant in (u.get("timed") as Dictionary).keys():
		if e is Resource:
			var id := (e as Resource).resource_path.get_file().get_basename()
			var m := StringName(String(E.get(id, "")))
			if m != &"" and not (d as UvDoll).modifiers.has(m) and not add.has(m):
				add.append(m)
	if add.is_empty():
		return d
	var c := (d as UvDoll).copy()
	for m: StringName in add:
		c.modifiers.append(m)
	return c
