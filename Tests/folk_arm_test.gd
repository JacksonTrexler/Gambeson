extends Test

# Arms by purpose and by ability (docs/folk/magic.md "Arms", "Ability", "Action and reaction"; FolkArms, Assets/rigs/folk.d/86-ability.json):
# an able caster's support arm moves on keys of its own in every cast, drag on able arms is a small settle, an injured or paralyzed arm or a
# very weak unit hangs, the table blends, and what one unit's action brings on another starts on the action's release drawing.

const FF := "res://Assets/uv/folk/figures/%s.json"
const RT := "res://Assets/uv/folk/runtime/%s.json"
const CASTS := ["invoke_raise", "invoke_blast", "invoke_coalesce", "staff_raise", "staff_imbue_self", "staff_imbue_other", "staff_attack", "staff_barrier"]


static func _fig(path: String, over := {}) -> Dictionary:
	var f := UvFigure.json(path).duplicate(true)
	for k: String in over:
		if over[k] == null:
			f.erase(k)
		else:
			f[k] = over[k]
	return f


# Every key pose of an animation, with the arms rules (on) or as before FolkArms (off).
static func _poses(fig: Dictionary, anim: String, on := true) -> Array:
	var R := UvFolk.R()
	var keep := {}
	if not on:
		for k: String in ["arms", "ability"]:
			keep[k] = R.get(k)
			R.erase(k)
	var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig, StringName(String(fig.get("held", "")))))
	var out: Array = []
	for k in (A.get(anim, {}).get("frames", []) as Array).size():
		out.append(UvFolk.pose_of(fig, {"a": anim, "k": k}))
	for k: String in keep:
		if keep[k] != null:
			R[k] = keep[k]
	FolkArms._cache.clear()
	return out


static func _d(a: Variant, b: Variant) -> float:
	return absf(wrapf(float(a[0]) - float(b[0]), -180.0, 180.0)) + absf(wrapf(float(a[1]) - float(b[1]), -180.0, 180.0))


static func _travel(P: Array, arm: String) -> float:
	var s := 0.0
	for i in range(1, P.size()):
		s += _d(P[i][arm], P[i - 1][arm])
	return s


# An able caster: in every cast the arm that doesn't cast moves on keys of its own (not only drag): a staff caster's staff arm braces and
# drives its staff, a bare-handed or staff caster's free hand braces, counter-sweeps or throws up, none of it from the motion response.
func test_support_arm_keys() -> void:
	var staff := _fig(RT % "u-wizard-classic-ai")
	var bare := _fig(RT % "u-wizard-classic-ai", {"weapon": null})
	var said: Array = []
	var all := true
	for fig: Dictionary in [staff, bare]:
		var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig))
		for n: String in CASTS:
			if not A.has(n):
				continue
			var Ro := FolkArms.roles(fig, A, n)
			if String(Ro.get("support", "")) == "":
				continue
			var sup := String(Ro["support"])
			var on := _poses(fig, n)
			var off := _poses(fig, n, false)
			var own := 0.0
			for i in on.size():
				own += _d(on[i][sup], off[i][sup])
			var moves := _travel(on, sup)
			said.append("%s %s %s: own %d, travel %d (was %d)" % ["staff" if fig.get("weapon") else "bare", n, sup, own, moves, _travel(off, sup)])
			all = all and own >= 20.0 and moves >= 40.0
	ok(all and said.size() >= 8, "the support arm keys its own moves in every cast (%s)" % "; ".join(PackedStringArray(said)))


# The casting arm drives: its peak drawn back further and its release straighter than as written; the body rears back and drives in.
func test_cast_accent() -> void:
	var fig := _fig(RT % "u-wizard-classic-ai", {"weapon": null})
	var on := _poses(fig, "invoke_blast")
	var off := _poses(fig, "invoke_blast", false)
	var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig))
	var c := String(FolkArms.roles(fig, A, "invoke_blast")["cast"][0])
	var rel := 4
	var bend_on := absf(wrapf(float(on[rel][c][1]) - float(on[rel][c][0]), -180, 180))
	var bend_off := absf(wrapf(float(off[rel][c][1]) - float(off[rel][c][0]), -180, 180))
	ok(bend_on < bend_off or bend_off < 2.0, "the release arm straighter (bend %d, was %d)" % [bend_on, bend_off])
	ok(float(on[3]["lean"]) < float(off[3]["lean"]) and float(on[rel]["lean"]) > float(off[rel]["lean"]), "reared back on the peak, driving into the release")


# Walking arms driven (the elbow bent with the swing), a fixed run's arms pumping with the legs, a caster's idle hand held still.
func test_stride_and_idle() -> void:
	var fig := _fig(RT % "u-wizard-classic-ai")
	var on := _poses(fig, "run")
	var off := _poses(fig, "run", false)
	ok(_travel(off, "al") < 1.0 and _travel(on, "al") >= 80.0, "a run's held free arm pumps (%d, was %d)" % [_travel(on, "al"), _travel(off, "al")])
	var w := _poses(fig, "walk")
	var bent := 0
	for p: Dictionary in w:
		if float(p["al"][1]) - float(p["al"][0]) >= 8.0:
			bent += 1
	ok(bent >= 6, "walking, the free arm's elbow bent with the swing (%d of %d keys)" % [bent, w.size()])
	var i_on := _poses(fig, "idle")
	var i_off := _poses(fig, "idle", false)
	ok(_travel(i_on, "al") <= _travel(i_off, "al") * 0.4 + 1.0 and _d(i_on[0]["al"], i_off[0]["al"]) < 0.5,
			"a caster's idle hand held still (%d, was %d), its first key as before (where every animation meets the idle)" % [_travel(i_on, "al"), _travel(i_off, "al")])


# The motion response's drag on an able arm is a small settle (drag.keep of FolkBuild.responded's swing); a limp arm keeps it all.
func test_drag_limited() -> void:
	var fig := _fig(RT % "u-orc-tiara-ai")
	var W := FolkBuild.weights_of(fig)
	ok(not W.is_empty(), "a figure with weights (its species)")
	var found := false
	for n: String in ["walk_in", "walk_out", "run_in", "run_out", "dodge"]:
		var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig))
		if not A.has(n):
			continue
		for k in (A[n]["frames"] as Array).size():
			var raw := UvFolk.full(UvFolk.style_of(fig), A[n]["frames"][k])
			var ix := float(FolkIdiom.motion_of(raw, n, k)["inertia"][0])
			if ix == 0.0:
				continue
			var p := FolkBuild.posed(fig, raw, UvFolk.stand(UvFolk.style_of(fig)), n, k)
			var q := FolkArms._undrag(fig, p, n, k, FolkArms.arms())
			var full_swing := absf(ix * float(W["arms"]) * 10.0)
			var left := absf(float(q["al"][1]) - float(raw["al"][1]))
			ok(left <= full_swing * 0.25 + 1.0, "%s %d: drag on the able arm %d of %d degrees" % [n, k, left, full_swing])
			found = true
			break
		if found:
			break
	ok(found, "an animation with a push to answer")


# The ability table: part tags on an arm (inherited down it) and the unit's states give each arm segment its control, as a product.
func test_ability_table() -> void:
	var base := _fig(RT % "u-wizard-classic-ai")
	var C := FolkArms.control(base)
	ok(C["al"] == [1.0, 1.0] and C["ar"] == [1.0, 1.0], "able: full control")
	var inj := _fig(RT % "u-wizard-classic-ai", {"part_tags": {"arm_l": ["injured"]}})
	C = FolkArms.control(inj)
	ok(absf(float(C["al"][0]) - 0.4) < 1e-6 and absf(float(C["al"][1]) - 0.4) < 1e-6 and C["ar"] == [1.0, 1.0], "an injured off arm: 0.4, the forearm by inheritance (%s)" % [C])
	var par := _fig(RT % "u-wizard-classic-ai", {"part_tags": {"arm_l": ["paralyzed"]}})
	ok(FolkArms.control(par)["al"] == [0.0, 0.0], "paralyzed: none")
	var brk := _fig(RT % "u-wizard-classic-ai", {"part_tags": {"elbow_l": ["broken"]}})
	C = FolkArms.control(brk)
	ok(float(C["al"][0]) == 1.0 and absf(float(C["al"][1]) - 0.1) < 1e-6, "a broken forearm: the upper arm still its own (%s)" % [C])
	var weak := _fig(RT % "u-wizard-classic-ai", {"modifiers": ["very_weak"]})
	C = FolkArms.control(weak)
	ok(absf(float(C["al"][0]) - 0.2) < 1e-6 and absf(float(C["ar"][1]) - 0.2) < 1e-6, "very weak: both arms 0.2")
	var both := _fig(RT % "u-wizard-classic-ai", {"modifiers": ["weak"], "part_tags": {"arm_l": ["injured"]}})
	C = FolkArms.control(both)
	ok(absf(float(C["al"][0]) - 0.22) < 1e-6 and absf(float(C["ar"][0]) - 0.55) < 1e-6, "weak and injured: the product (%s)" % [C])
	var asleep := _fig(RT % "u-wizard-classic-ai", {"modifiers": ["asleep"]})
	ok(FolkArms.control(asleep)["ar"] == [0.0, 0.0], "asleep: none")


# A limp arm hangs (control near 0: within a few degrees of the hang, which swings after the body); an injured one blends between; a very
# weak unit's arms both sag; the hand and what it holds follow the arm (inherited tags; the cut draws them at the hand), nothing detached.
func test_limp_arms() -> void:
	var able := _fig(RT % "u-wizard-classic-ai")
	var par := _fig(RT % "u-wizard-classic-ai", {"part_tags": {"arm_l": ["paralyzed"]}})
	var inj := _fig(RT % "u-wizard-classic-ai", {"part_tags": {"arm_l": ["injured"]}})
	var weak := _fig(RT % "u-wizard-classic-ai", {"modifiers": ["very_weak"]})
	for n: String in ["staff_attack", "invoke_blast", "walk"]:
		var A := UvFolk.played(UvFolk.style_of(able), UvFolk.weapon_set(able))
		var pa := _poses(able, n)
		var pp := _poses(par, n)
		var pi := _poses(inj, n)
		var pw := _poses(weak, n)
		var hang_ok := true
		var between := true
		var weaker := 0.0
		var stronger := 0.0
		for k in pa.size():
			var h := FolkArms.hang(par, A, n, k, "al")
			hang_ok = hang_ok and _d(pp[k]["al"], h) <= 2.0
			var da := _d(pa[k]["al"], h)
			between = between and _d(pi[k]["al"], h) <= da + 2.0
			var hr := FolkArms.hang(weak, A, n, k, "ar")
			weaker += _d(pw[k]["ar"], hr)
			stronger += _d(pa[k]["ar"], hr)
		ok(hang_ok, "%s: a paralyzed arm hangs (control 0)" % n)
		ok(between, "%s: an injured arm between its keys and the hang" % n)
		ok(weaker <= stronger * 0.2 + 8.0, "%s: a very weak caster's staff arm keeps %d of the %d degrees its keys hold it from the hang" % [n, weaker, stronger])
	for fig: Dictionary in [par, weak]:
		var ctx := UvFolk.prepare(fig)
		var worst := 0
		for n: String in ["staff_attack", "invoke_blast"]:
			for k in 8:
				var c := FolkTreePose.cut(fig, ctx, UvFolk.pose_of(fig, {"a": n, "k": k}), {"a": n, "k": k})
				worst = maxi(worst, _pieces(c))
		ok(worst == 1, "nothing detached on a limp arm (%s)" % [fig.get("modifiers", fig.get("part_tags"))])
	var palm := _fig(RT % "u-wizard-classic-ai", {"weapon": null, "part_tags": {"arm_r": ["paralyzed"]}})
	var held := _poses(palm, "invoke_blast")
	ok(not held.any(func(p: Dictionary) -> bool: return p.has("palm_r")), "a limp hand drops its palm-up hold")


static func _pieces(c: Dictionary) -> int:
	var on := {}
	for L: Dictionary in c["layers"]:
		var nm := String(L["name"])
		if nm.begins_with("energy@") or nm == "gleam" or nm.begins_with("materials@") or nm.begins_with("ptags@") or nm.begins_with("palm"):
			continue
		for k: Vector2i in L["px"]:
			on[k] = true
	var seen := {}
	var n := 0
	var ks: Array = on.keys()
	ks.sort()
	for k: Vector2i in ks:
		if seen.has(k):
			continue
		n += 1
		var stack: Array = [k]
		seen[k] = true
		while not stack.is_empty():
			var q: Vector2i = stack.pop_back()
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var r := q + Vector2i(dx, dy)
					if on.has(r) and not seen.has(r):
						seen[r] = true
						stack.append(r)
	return n


# A unit's states from its health, energy and effects (DollLook.ability_states), worn as modifiers (DollLook.dressed).
func test_unit_states() -> void:
	var u := Battle.from_role(lancin, load("res://Roles/wizard.tres") if ResourceLoader.exists("res://Roles/wizard.tres") else load("res://Roles/fighter.tres"), "Weakling")
	var d := UvDoll.new()
	d.figure = RT % "u-wizard-classic-ai"
	u.doll = d
	tree.root.add_child(u)
	u.max_hp = 20
	u.hp = 20
	u.energy = u.max_energy
	ok(DollLook.ability_states(u).is_empty(), "hale: no states (%s; hp %d of %d, energy %d of %d)" % [DollLook.ability_states(u), u.hp, u.max_hp, u.energy, u.max_energy])
	u.hp = 2
	var st := DollLook.ability_states(u)
	ok(st.has(&"very_weak"), "at a tenth of its health: very weak (%s; hp %d of %d)" % [st, u.hp, u.max_hp])
	ok((DollLook.dressed(u) as UvDoll).modifiers.has(&"very_weak"), "worn as a modifier")
	ok(FolkArms.control((DollLook.dressed(u) as UvDoll).spec())["al"][0] < 0.5, "its arms' control drops")
	u.hp = u.max_hp
	u.afflict(load("res://Effects/stunned.tres"), 2)
	ok(DollLook.ability_states(u).has(&"stunned"), "stunned (%s)" % [DollLook.ability_states(u)])
	u.queue_free()


# What one unit's action brings on another starts on the action's release drawing (a cast's release, an attack's strike), within a
# drawing: a blow's wince and hit, a buff's cheer, a heal's relief; asked before the action plays or after it began.
func test_reactions_on_the_release() -> void:
	var a := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Caster")
	var da := UvDoll.new()
	da.figure = RT % "u-wizard-classic-ai"
	a.doll = da
	tree.root.add_child(a)
	var v := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Target")
	var dv := UvDoll.new()
	dv.figure = FF % "a-wanderer-ai"
	v.doll = dv
	tree.root.add_child(v)
	ok(a.strikes_live() and v.strikes_live(), "two folk units on the live tree")
	var fired := []
	v.cause = a
	v.afflict(load("res://Effects/empower.tres"), 2)  # a buff: it cheers, on the caster's release
	v.cause = null
	ok(a._on_strike.size() == 1, "a buff's cheer waits for the caster's release (%d waiting)" % a._on_strike.size())
	var anim := a.animate(&"invoke_blast", {"crit": false})
	var subs: Array = (a.folk_tree.host_tables.get(String(anim), {}) as Dictionary).get("frames", [])
	var A := UvFolk.played(UvFolk.style_of(a.folk_tree.fig), UvFolk.weapon_set(a.folk_tree.fig))
	var k := FolkRate.hit_key(subs, A)
	var stage := ""
	if k >= 0:
		var sub: Dictionary = subs[k]
		stage = String((A[String(sub["a"])]["frames"][int(sub["k"])] as Dictionary).get("stage", ""))
	ok(k > 0 and stage == "release", "the cast's reactions land on its release key (key %d: %s, %s)" % [k, stage, anim])
	var K := FolkTreePose.table_keys(a.folk_tree.fig, String(anim), a.folk_tree.host_tables)
	var at := 0.0
	for d: float in FolkTreePose.key_durs(K).slice(0, k):
		at += d
	var drawing := 1.0 / maxf(a.folk_tree.draw_rate(String(anim)), 8.0)
	ok(absf(a.hit_time(anim) - at / maxf(a.sprite.speed_scale, 0.01)) <= drawing, "the release drawing's time: %.3f s, the tree's release key at %.3f s (one drawing %.3f s)" % [a.hit_time(anim), at, drawing])
	v.react_to(a, func() -> void: fired.append("late"))  # asked after the cast began (a heal worked out later)
	ok(fired.is_empty() and a._strike_due > Time.get_ticks_msec(), "asked after the cast began: still waits for the release")
	ok(absf(float(a._strike_due - Time.get_ticks_msec()) / 1000.0 - a.hit_time(anim)) <= drawing + 0.05, "due on the release drawing")
	v.healed_by = a
	v.recovered.emit(v, &"hp", 3)
	ok(a._on_strike.size() == 3, "a heal's relief waits too (%d waiting)" % a._on_strike.size())
	a._struck(a._strike_gen)
	ok(fired == ["late"] and a._on_strike.is_empty(), "on the release: every reaction at once")
	ok(v.sprite.get_node_or_null(^"FolkFx") != null, "the target's emote plays (FolkFx)")
	fired.clear()
	v.react_to(null, func() -> void: fired.append("now"))
	ok(fired == ["now"], "no cause: at once")
	a.queue_free()
	v.queue_free()
