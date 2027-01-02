extends Test

# The moves every folk unit plays (docs/folk/moves.md; Jackson, 2026-12-29: "using bioforge animation system, bootstrap animation data for
# unsmeared jump / - martial / Athletic flex skill Jump: upgrade move / guard /w shield, weapon, arms / smeared backflip / pirouette / duck
# and roll / duck / duck and cover (block with shield, weapon, or arms while crouched) / sneak (crouch walk) / sneak attack (backstab with
# 1h out of crouch) / smeared twirl"): authored through Bioforge's verbs (docs/recipes/folk-moves/*.json into the rig's moves), timed by
# composition (FolkMoves, Assets/rigs/folk.d/90-moves.json).

const RT := "res://Assets/uv/folk/runtime/%s.json"
const FF := "res://Assets/uv/folk/figures/%s.json"
const RECIPES := "res://docs/recipes/folk-moves/"
const PLAYED := ["jump", "guard", "duck", "duck_roll", "duck_cover", "sneak", "sneak_attack", "backflip", "pirouette", "twirl"]
const SMEARED := ["backflip", "twirl", "duck_roll"]  # smeared on their fast keys only (and the backstab's strike, as every attack)
const UNSMEARED := ["jump", "duck", "pirouette", "guard", "duck_cover"]


static func _figs() -> Array:
	return [["sword and shield", UvFigure.json(RT % "u-fighter-curly-ai")], ["bare hands", UvFigure.json(RT % "u-villager-tired-ai")],
		["claymore", UvFigure.json(FF % "l-twohand-claymore-ai")], ["sword and orb", UvFigure.json(RT % "u-orc-tiara-ai")],
		["staff", UvFigure.json(RT % "u-halfling-staff-ai")]]


static func _tree(fig: Dictionary) -> FolkTree:
	fig["held"] = String(FolkSmooth.held_of(fig))
	var t := FolkTree.new()
	t.build(fig)
	return t


# Every drawing as the tree plays it: [{phase, stage, key, smear, pose, cut, sub}].
static func _drawings(t: FolkTree, an: String) -> Array:
	t.play(an)
	var sched := FolkTreePose.table_schedule(t.fig, t.table, t.fps)
	var out: Array = []
	for i in t.frame_count():
		t._i = i
		t._pose_frame(t._frames[i])
		var sub: Dictionary = t._frames[i][1]
		var pz: Dictionary = t._frames[i][0]
		out.append({"phase": String(sub.get("phase", "")), "stage": String(pz.get("stage", "")), "key": int(sched[i].get("step", 0)) == 0,
			"smear": not t.smear_px.is_empty(), "pose": pz, "cut": t.current, "sub": sub, "a": String(sub.get("a", ""))})
	return out


static func _rows(cut: Dictionary, nodes := []) -> Vector2i:
	var lo := Vector2i(999, -999)
	for L: Dictionary in cut["layers"]:
		var nm := String(L["name"])
		if nm.begins_with("energy@") or nm.begins_with("shine@") or nm.begins_with("aura@") or nm == "gleam":
			continue
		if not nodes.is_empty() and not nodes.has(String(L["node"])):
			continue
		for k: Vector2i in L["px"]:
			lo = Vector2i(mini(lo.x, k.y), maxi(lo.y, k.y))
	return lo  # (top row, bottom row)


static func _head_top(cut: Dictionary) -> int:
	return _rows(cut, ["head"]).x


# Every move is in the rig for every style and weapon set (played), each base the unit plays once (guard and duck_cover by variant).
func test_every_style_plays_every_move() -> void:
	var missing: Array = []
	for st: String in UvFolk.styles():
		for ws: String in ["", "twohand", "staff", "bow"]:
			var A := UvFolk.played(st, ws)
			for n: String in FolkMoves.names():
				if not A.has(n):
					missing.append("%s|%s|%s" % [st, ws, n])
	ok(FolkMoves.names().size() >= 14 and missing.is_empty(), "%d moves for every style and set (missing %s)" % [FolkMoves.names().size(), missing.slice(0, 6)])
	ok(FolkMoves.played_names() == ["backflip", "chant", "duck", "duck_cover", "duck_roll", "guard", "jump", "pirouette", "pole_swing", "sneak", "sneak_attack", "sneak_in", "sneak_out", "stab", "throw", "twirl"],
		"the names a unit plays (%s)" % [FolkMoves.played_names()])
	for e: Array in _figs():
		var T := UvFolk.tables(e[1], FolkSmooth.held_of(e[1]))
		var lack := PLAYED.filter(func(n: String) -> bool: return not T.has(n))
		ok(lack.is_empty(), "%s: every move in its tables (lacks %s)" % [e[0], lack])


# Nothing comes apart: every drawing of every move for each sample figure is one 8-connected piece (the audit's measure).
func test_nothing_detaches() -> void:
	for e: Array in _figs():
		var t := _tree(e[1])
		var bad: Array = []
		var out := 0  # (a raised blade or a staff past the frame in the air is the audit's outside, on its baseline: test_audit_no_new_flags)
		var n := 0
		for an: String in PLAYED:
			for d: Dictionary in _drawings(t, an):
				n += 1
				var c: Dictionary = (d["cut"] as Dictionary).duplicate()
				c["fig"] = t.fig
				if FolkAudit.pieces(c) > 1:
					bad.append("%s/%s" % [an, d["stage"]])
				var m := FolkAudit.measure(c)
				out += int(m.get("outside", 0))
		ok(n > 100 and bad.is_empty(), "%s: %d drawings, none in pieces (%s; %d px past the frame)" % [e[0], n, bad.slice(0, 5), out])
		t.free()
	FolkTree.forget()


# The jump: crouch, a quick unsmeared spring, up to its peak 6 to 8 px off the ground, down, land, settle back to the idle's first key.
func test_jump_air_peak() -> void:
	for e: Array in _figs().slice(0, 3):
		var t := _tree(e[1])
		var D := _drawings(t, "jump")
		var ground := _rows(D[0]["cut"]).y
		var top_air := 0
		var stages: Array = []
		for d: Dictionary in D:
			if d["key"] and not stages.has(d["stage"]) and d["stage"] != "" and d["phase"] != "" and d["a"] == "jump":
				stages.append(d["stage"])
			top_air = maxi(top_air, ground - _rows(d["cut"], ["pelvis", "hip_l", "hip_r", "knee_l", "knee_r", "ankle_l", "ankle_r"]).y)
		ok(stages.slice(0, 8) == ["crouch", "spring", "rise", "peak", "fall", "touch", "land", "recover"], "%s: the jump's stages in order (%s)" % [e[0], stages])
		ok(top_air >= 5 and top_air <= 9, "%s: the feet leave the ground by %d px at the peak" % [e[0], top_air])
		ok(D.all(func(d: Dictionary) -> bool: return not d["smear"]), "%s: the jump smears nothing" % e[0])
		ok(D[-1]["cut"]["layers"].size() > 0 and String(D[-1]["phase"]) == "settle", "%s: it settles back into the idle" % e[0])
		t.free()
	FolkTree.forget()


# The roll stays on the ground row: every drawing of the roll's keys (the whole drawing turned a quarter at a time) has its lowest pixel on
# the row the figure stands on.
func test_roll_stays_on_the_ground() -> void:
	for e: Array in _figs().slice(0, 3):
		var t := _tree(e[1])
		var D := _drawings(t, "duck_roll")
		var ground := _rows(D[0]["cut"]).y
		var rolled := 0
		var off: Array = []
		for d: Dictionary in D:
			if int((d["pose"] as Dictionary).get("spin", 0)) != 0:
				rolled += 1
				if _rows(d["cut"]).y != ground:
					off.append(_rows(d["cut"]).y - ground)
		ok(rolled >= 3 and off.is_empty(), "%s: %d rolled drawings, all on the ground row (off by %s)" % [e[0], rolled, off])
		var xs: Array = D.map(func(d: Dictionary) -> int: return int(round(float((d["pose"] as Dictionary).get("x", 0)))))
		ok(xs.max() >= 5, "%s: it rolls forward across the ground (%s)" % [e[0], xs.max()])
		t.free()
	FolkTree.forget()


# The backflip turns the whole drawing round (spin 1, 2, 3: counterclockwise, the head going back) off the ground, smeared only on its fast
# keys; the pirouette and twirl step the facing through the profile and back (a mirrored drawing for the far half), only whole facings.
func test_flips_and_spins() -> void:
	var fig: Dictionary = _figs()[1][1]
	var t := _tree(fig)
	var D := _drawings(t, "backflip")
	var spins: Array = []
	for d: Dictionary in D:
		var s := int((d["pose"] as Dictionary).get("spin", 0))
		if s != 0 and (spins.is_empty() or spins[-1] != s):
			spins.append(s)
	ok(spins == [1, 2, 3], "the backflip turns 1, 2, 3 quarters (%s)" % [spins])
	for an: String in ["pirouette", "twirl"]:
		var F := _drawings(t, an)
		var facings: Array = []
		var mirrored := false
		for d: Dictionary in F:
			var p: Dictionary = d["pose"]
			mirrored = mirrored or bool(p.get("mirror", false))
			var f: Variant = p.get("facing")
			if f != null and (facings.is_empty() or facings[-1] != [int(f), bool(p.get("mirror", false))]):
				facings.append([int(f), bool(p.get("mirror", false))])
			ok(f == null or float(f) == float(int(f)), "%s: whole facings only (%s)" % [an, f])
		ok(mirrored and facings.has([4, false]) and facings.has([4, true]) and facings.has([0, false]), "%s: through the profile, its far half mirrored, and the front (%s)" % [an, facings])
	t.free()
	FolkTree.forget()


# Smears only where they belong: the smeared moves (backflip, twirl) smear on their fast keys and nowhere else; the backstab only on its
# strike; the others (jump, duck, roll, pirouette, guard, cover) never.
func test_smear_only_in_fast_phases() -> void:
	var fig: Dictionary = _figs()[0][1]
	var t := _tree(fig)
	for an: String in SMEARED:
		var D := _drawings(t, an)
		var on := D.filter(func(d: Dictionary) -> bool: return d["smear"])
		ok(not on.is_empty() and on.all(func(d: Dictionary) -> bool: return d["phase"] == "fast"), "%s: smeared on %d drawings, all fast (%s)" % [an, on.size(), on.map(func(d: Dictionary) -> String: return d["phase"])])
	var B := _drawings(t, "sneak_attack")
	var sb := B.filter(func(d: Dictionary) -> bool: return d["smear"])
	ok(not sb.is_empty() and sb.all(func(d: Dictionary) -> bool: return d["phase"] == "strike"), "the backstab smears on its strike only (%s)" % [sb.map(func(d: Dictionary) -> String: return d["phase"])])
	for an: String in UNSMEARED:
		var D := _drawings(t, an)
		ok(D.all(func(d: Dictionary) -> bool: return not d["smear"]), "%s smears nothing" % an)
	t.free()
	FolkTree.forget()


# Guard and duck-and-cover choose by what the hands hold: a shield raised (the shield in front of the body), else the weapon across, else
# the forearms up; the same for the crouched cover.
func test_guards_choose_by_item_tag() -> void:
	var shield: Dictionary = UvFigure.json(RT % "u-fighter-curly-ai")
	var sword := shield.duplicate(true)
	sword.erase("offhand")
	var bare := sword.duplicate(true)
	bare.erase("weapon")
	var orb: Dictionary = UvFigure.json(RT % "u-orc-tiara-ai")
	var want := {"shield": [shield, "shield"], "sword": [sword, "weapon"], "bare": [bare, "arms"]}
	var clay := UvFigure.json(FF % "l-twohand-claymore-ai")
	ok(FolkMoves.choose(clay, "guard") == "" and FolkMoves.choose(clay, "duck_cover") == "duck_cover.weapon", "a two-hander guards its set's own way, covers with the blade over its head")
	for k: String in want:
		var fig: Dictionary = want[k][0]
		ok(FolkMoves.choose(fig, "guard") == "guard." + want[k][1] and FolkMoves.choose(fig, "duck_cover") == "duck_cover." + want[k][1],
			"%s: guard.%s and duck_cover.%s (%s, %s)" % [k, want[k][1], want[k][1], FolkMoves.choose(fig, "guard"), FolkMoves.choose(fig, "duck_cover")])
		var T := UvFolk.tables(fig, FolkSmooth.held_of(fig))
		ok(String(T["guard"]["frames"][1].get("a", "")) == "guard." + want[k][1], "%s: its tables play that guard" % k)
	ok(FolkMoves.choose(orb, "guard") != "guard.shield", "an orb is no shield (%s)" % FolkMoves.choose(orb, "guard"))
	# the shield is raised in front of the body: its pixels higher in the hold than at rest
	var t := _tree(shield.duplicate(true))
	var D := _drawings(t, "guard")
	var rest := _rows(D[0]["cut"], ["wrist_l"]).x
	var held: Array = D.filter(func(d: Dictionary) -> bool: return d["stage"] == "hold")
	ok(not held.is_empty() and held.all(func(d: Dictionary) -> bool: return _rows(d["cut"], ["wrist_l"]).x <= rest - 2), "the shield comes up 2 px or more in the hold (rest top row %d)" % rest)
	var C := _drawings(t, "duck_cover")
	var g0 := _head_top(D[0]["cut"])
	var low: Array = C.filter(func(d: Dictionary) -> bool: return d["stage"] == "hold")
	ok(not low.is_empty() and low.all(func(d: Dictionary) -> bool: return _head_top(d["cut"]) >= g0 + 4), "the cover is crouched: the head 4 px or more lower while held")
	t.free()
	FolkTree.forget()


# The sneak stays low (the head 3 px or more under where it stands, every drawing of the loop) and leads in and out of standing; the
# backstab starts and ends in its crouch and its blow lands on its strike, a one-handed stab.
func test_sneak_low_and_the_backstab_from_the_crouch() -> void:
	for e: Array in _figs().slice(0, 2):
		var t := _tree(e[1])
		t.play("idle")
		t._i = 0
		t._pose_frame(t._frames[0])
		var stand := _head_top(t.current)
		var S := _drawings(t, "sneak")
		ok(S.all(func(d: Dictionary) -> bool: return _head_top(d["cut"]) >= stand + 3), "%s: the sneak keeps the head 3 px or more low (%s, standing %d)" % [e[0], S.map(func(d: Dictionary) -> int: return _head_top(d["cut"])), stand])
		ok(t.table.get("loop", false) or bool(UvFolk.played(UvFolk.style_of(t.fig), "")["sneak"]["loop"]), "%s: the sneak loops" % e[0])
		var B := _drawings(t, "sneak_attack")
		ok(String(B[0]["a"]) == "sneak" and String(B[-1]["a"]) == "sneak", "%s: the backstab is led in from the sneak's crouch and settles back into it (%s .. %s)" % [e[0], B[0]["a"], B[-1]["a"]])
		ok(B.slice(0, 3).all(func(d: Dictionary) -> bool: return _head_top(d["cut"]) >= stand + 3), "%s: it draws from the crouch" % e[0])
		var subs: Array = UvFolk.tables(t.fig, FolkSmooth.held_of(t.fig))["sneak_attack"]["frames"]
		var hk := FolkRate.hit_key(subs)
		ok(hk >= 0 and String(subs[hk].get("phase", "")) == "strike", "%s: its blow lands on the strike (key %d)" % [e[0], hk])
		t.free()
	FolkTree.forget()
	ok(UvFolk.MOVES.has("sneak") and FolkMoves.is_move("sneak_in") and FolkMoves.is_move("sneak_out"), "the sneak leads in from standing and out to it (sneak_in, sneak_out)")


# Each recipe replays through Bioforge's verbs to exactly the frames the rig holds (idempotent: the overlay already holds them, so a replay
# changes nothing), and every line is one the verbs take.
func test_recipes_replay_to_the_overlay() -> void:
	var n := 0
	for f: String in DirAccess.get_files_at(RECIPES):
		if not f.ends_with(".json"):
			continue
		var doc := BioDoc.new()
		var ops := BioOps.new(doc, ForgeLog.new())
		var okd := ForgeLog.apply_recipe(doc, FileAccess.get_file_as_string(RECIPES + f), ops)
		ok(okd and ops.refused.is_empty(), "%s: every line taken (%s)" % [f, ops.refused.slice(0, 3)])
		ok(doc.edits().is_empty() and doc.shared, "%s: replays to the frames the overlay holds (nothing to write: %s)" % [f, JSON.stringify(doc.edits()).left(160)])
		n += 1
	ok(n == FolkMoves.names().size(), "a recipe for every move (%d of %d)" % [n, FolkMoves.names().size()])


# The new verbs say what they change and undo it: a move made anew of n stand frames, a stage, a smear, a grip, a mirror, a spin; the
# edit is the whole move under the rig's moves.
func test_verbs_make_a_move() -> void:
	var doc := BioDoc.new()
	var ops := BioOps.new(doc, ForgeLog.new())
	for l: String in ["style steady", "move test_hop 3 10 once", "frame 2", "stage spring", "pose air:3 lean:-5 knee_l:-30 spin:1 roll:8",
			"smear main 2", "grip two on", "grip hold 1,-2", "grip back none", "mirror on", "frame 3", "copy 2"]:
		var r := ops.say(l)
		ok(r.ok, "%s: taken (%s)" % [l, r.why])
	var e := doc.edits()
	var m: Dictionary = e.get("moves", {}).get("test_hop", {})
	ok(m.get("frames", []).size() == 3 and is_equal_approx(float(m.get("fps", 0)), 10.0) and not m.get("loop", true), "the whole move, its fps and loop (%s)" % JSON.stringify(m).left(120))
	var f2: Dictionary = m["frames"][1] if m.get("frames", []).size() > 1 else {}
	ok(f2.get("stage") == "spring" and int(f2.get("spin", 0)) == 1 and f2.get("smear") == {"main": 2} and f2.get("two") == true and f2.get("hold") == [1, -2]
			and f2.get("back") == [] and f2.get("mirror") == true and int(f2.get("roll", 0)) == 8, "the frame's keys (%s)" % JSON.stringify(f2))
	ok(ForgeLog.same(m["frames"][2], m["frames"][1]), "copy: frame 2 onto 3")
	ok(not ops.say("smear nose 2").ok and not ops.say("grip hold x").ok and not ops.say("move bad 99").ok, "refusals: a part, a hold, too many frames")
	ops.log.undo(doc)
	ok(not ForgeLog.same(doc.poses[2], doc.poses[1]), "undo takes the copy back")


# The audit's measures over the moves (docs/folk/audit.md): nothing detached, no energy on the face, and no figure's move flagging more of
# a kind than the baseline (Util/folk_audit_baseline.json: the moves' flags as round 16 left them, a blade or staff past the frame in the air,
# a face behind a raised shield).
func test_audit_no_new_flags() -> void:
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Util/folk_audit_baseline.json"))
	var by_base: Dictionary = base.get("by", base)
	var R := FolkAudit.run([RT % "u-fighter-curly-ai", RT % "u-villager-tired-ai", FF % "l-twohand-claymore-ai", RT % "u-orc-tiara-ai",
		RT % "u-wizard-classic-ai"], PLAYED, 0)
	var hard := 0
	for k: String in R["by"]:
		if k.ends_with("|detached") or k.ends_with("|energy_face"):
			hard += int(R["by"][k])
	ok(int(R["drawings"]) > 300 and hard == 0, "the moves: %d drawings, none detached or with energy on the face (%s)" % [R["drawings"], R["counts"]])
	var over := FolkAudit.over_baseline(R["by"], by_base)
	ok(over.is_empty(), "no move flags more of a kind than the baseline (%s)" % [over.slice(0, 6)])


# The in-betweens are smooth (FolkSmooth: no leap, reversal, drift ... flags) for the moves on two figures.
func test_smooth() -> void:
	for nm: String in ["u-fighter-curly-ai", "u-villager-tired-ai"]:
		var s := FolkSmooth.survey(UvFigure.json(RT % nm), PLAYED, 3)
		var n := 0
		for k: String in s["counts"]:
			n += int(s["counts"][k])
		ok(n == 0, "%s: the moves' in-betweens smooth (%d drawings; %s)" % [nm, s["drawings"], s["some"]])


# The skills and states that play the moves: a jump skill plays jump (Hop) and upgrades a step over a ledge, a hidden unit sneaks, an
# ambush backstabs, a guard skill guards; a figure without a move falls back (anims.json fallbacks).
func test_wiring() -> void:
	var T: Dictionary = PartData.table("anims")
	var rules: Array = T["actions"]["rules"]
	var acts := {}
	for r: Dictionary in rules:
		acts[JSON.stringify(r["when"])] = r["action"]
	ok(acts.get('["jump"]') == "jump" and acts.get('["ambush","offensive"]') == "sneak_attack" and acts.get('["guard"]') == "guard", "actions: jump, sneak_attack, guard (%s)" % acts)
	ok((T["moves"]["walk"]["rules"][0]["move"]) == "sneak" and (T["moves"]["over"]["rules"][0]["when"]) == ["knows:jump"], "a hidden unit sneaks; a jump skill takes ledges as a jump")
	for n: String in PLAYED:
		ok((T["fallbacks"] as Dictionary).has(n), "%s falls back for a figure without it" % n)
	ok(Tavern.ANIMS.any(func(a: Array) -> bool: return a[0] == "backflip") and Tavern.ANIMS.any(func(a: Array) -> bool: return a[0] == "sneak_attack"), "the Tavern plays the moves")
