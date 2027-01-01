extends Test

# The guard impact (docs/folk/impact.md; Jackson, 2026-12-30: "for guards want to see varying level of impact reaction / transitions:
# from standing, from movement / no impact, little impact, medium impact, large impact / small stagger, medium stagger, large stagger /
# ideally not unique animations but parametrized singular animation / animation component" and "use composition of what is being made,
# what parts can be reused later as components for other animations?"): one animation tuned by numbers (FolkImpact), made of pose layers
# any animation can use (FolkLayers).

const RT := "res://Assets/uv/folk/runtime/%s.json"
const FF := "res://Assets/uv/folk/figures/%s.json"


static func _figs() -> Array:
	return [["sword and shield", UvFigure.json(RT % "u-fighter-curly-ai")], ["bare hands", UvFigure.json(RT % "u-villager-tired-ai")],
		["claymore", UvFigure.json(FF % "l-twohand-claymore-ai")], ["sword and orb", UvFigure.json(RT % "u-orc-tiara-ai")],
		["staff", UvFigure.json(RT % "u-halfling-staff-ai")]]


static func _held(fig: Dictionary) -> Dictionary:
	fig["held"] = String(FolkSmooth.held_of(fig))
	return fig


static func _T(fig: Dictionary) -> Dictionary:
	return UvFolk.tables(fig, StringName(String(fig["held"])))


static func _lowest(fig: Dictionary, sub: Dictionary) -> int:
	var t := FolkTree.new()
	t.build(fig)
	t.pose(UvFolk.pose_of(fig, sub))
	var lo := FolkTreePose._lowest(t.current["layers"])
	t.free()
	return lo


func test_names_round_trip() -> void:
	var bad: Array = []
	for i in 4:
		for s in 4:
			for fr: String in ["stand", "move"]:
				var n := FolkImpact.name_of(i, s, fr, 3)
				var P := FolkImpact.parse(n)
				if int(P["impact"]) != i or int(P["stagger"]) != s or String(P["from"]) != fr or (fr == "move" and int(P["k"]) != 3):
					bad.append(n)
	var d := FolkImpact.parse("guard_hit")
	ok(bad.is_empty() and int(d["impact"]) == 2 and int(d["stagger"]) == 0 and d["from"] == "stand", "every name says its numbers back; guard_hit alone is a medium impact, no stagger, standing %s" % [bad])
	ok(FolkImpact.parse("guard_hit@3/2/move/5")["k"] == 5, "a slash works as the comma (a list of names split on commas)")


# One animation for any numbers: every figure, every impact and stagger, standing and moving, starts and ends where it should.
func test_every_number_every_figure() -> void:
	var bad: Array = []
	var n := 0
	for F: Array in _figs():
		var fig := _held(F[1])
		var T := _T(fig)
		var hold := FolkImpact.hold_of(T)
		for i in 4:
			for s in 4:
				for fr: String in ["stand", "move"]:
					var a := FolkImpact.table(fig, T, FolkImpact.name_of(i, s, fr, 2))
					var subs: Array = a["frames"]
					n += 1
					var first: Dictionary = subs[0]
					var last: Dictionary = subs[-1]
					var good: bool = not a["loop"] and subs.size() >= 4
					if fr == "stand":
						good = good and String(first["a"]) == String(hold["a"]) and int(first["k"]) == int(hold["k"]) and (first.get("lay", []) as Array).all(func(e: Array) -> bool: return String(e[0]) == "_staff_free")
						good = good and String(last["a"]) == String(hold["a"])
					else:
						good = good and String(first["a"]).begins_with("walk") and int(first["k"]) == 2 and String(last["a"]).begins_with("walk") and int(last["k"]) == 0
					if not good:
						bad.append("%s %d/%d/%s" % [F[0], i, s, fr])
	ok(bad.is_empty(), "%d tables: one-shots, standing from and back to the guard's hold, moving from the walk's drawing back into the walk %s" % [n, bad.slice(0, 4)])


# Harder impacts push harder: the contact key leans further back and tips the head further, the body never going out of the guard.
func test_impact_grows() -> void:
	var bad: Array = []
	for F: Array in _figs():
		var fig := _held(F[1])
		var T := _T(fig)
		var leans: Array = []
		var rolls: Array = []
		for i in 4:
			var subs: Array = FolkImpact.table(fig, T, FolkImpact.name_of(i, 0))["frames"]
			var c: Dictionary = subs.filter(func(x: Dictionary) -> bool: return String(x.get("istage", "")) == "contact")[0]
			var p := UvFolk.pose_of(fig, c)
			leans.append(float(p.get("lean", 0.0)))
			rolls.append(float(p.get("roll", 0.0)))
		for i in 3:
			if not (leans[i + 1] < leans[i] - 0.5):
				bad.append("%s lean %s" % [F[0], leans])
				break
		var none := UvFolk.pose_of(fig, (FolkImpact.table(fig, T, FolkImpact.name_of(0, 0))["frames"] as Array)[1])
		if int(none.get("squint", 0)) < 1:
			bad.append("%s: no squint on a clean block" % F[0])
	ok(bad.is_empty(), "the contact leans further back with each step of impact; a clean block (none) tenses, squinting %s" % [bad])


# Stagger: as many steps back as its size, the feet on the ground on every planted key, further back each size, then back into place.
func test_stagger_steps_and_returns() -> void:
	var bad: Array = []
	var SG: Dictionary = FolkImpact.C()["stagger"]
	for F: Array in _figs():
		var fig := _held(F[1])
		var T := _T(fig)
		var ground := FolkMoves.ground_row(fig)
		var reach: Array = []
		for s in 4:
			var subs: Array = FolkImpact.table(fig, T, FolkImpact.name_of(2, s))["frames"]
			var lifts := subs.filter(func(x: Dictionary) -> bool: return String(x.get("istage", "")) == "lift").size()
			if lifts != int(SG["steps"][s]):
				bad.append("%s stagger %d: %d steps" % [F[0], s, lifts])
			var far := 0.0
			for sub: Dictionary in subs:
				var p := UvFolk.pose_of(fig, sub)
				far = minf(far, float(p.get("x", 0.0)) - float(UvFolk.pose_of(fig, FolkImpact.hold_of(T)).get("x", 0.0)))
				if String(sub.get("istage", "")) in ["plant", "return_plant", "regain", "settle"] and _lowest(fig, sub) != ground:
					bad.append("%s stagger %d: a planted key off the ground (%s)" % [F[0], s, sub.get("istage")])
			reach.append(far)
			var endp := UvFolk.pose_of(fig, subs[-1])
			if absf(float(endp.get("x", 0.0)) - float(UvFolk.pose_of(fig, FolkImpact.hold_of(T)).get("x", 0.0))) > 0.01:
				bad.append("%s stagger %d: ends away from its place" % [F[0], s])
		for s in 3:
			if not (reach[s + 1] < reach[s] - 0.5):
				bad.append("%s reach %s" % [F[0], reach])
				break
	ok(bad.is_empty(), "each stagger takes its steps back (0, 1, 2, 3), further each size, feet on the ground when planted, ending back in place %s" % [bad.slice(0, 5)])


# A staff the guard holds up stays up in every key (not grounded key by key: no flicker), and every drawing stays whole and in its cell.
func test_drawn_whole_and_steady() -> void:
	var bad: Array = []
	for F: Array in _figs():
		var fig := _held(F[1])
		var t := FolkTree.new()
		t.build(fig)
		for nm: String in [FolkImpact.name_of(3, 3), FolkImpact.name_of(2, 2, "move", 4)]:
			t.play(nm)
			var grounded := {}
			for i in t.frame_count():
				t._i = i
				t._pose_frame(t._frames[i])
				var pz: Dictionary = t._frames[i][0]
				grounded[pz.has("staff_ground")] = true
				for L: Dictionary in t.current["layers"]:
					for k: Vector2i in L["px"]:
						if k.y < -24 or k.x < -24 or k.x > 56:
							bad.append("%s %s: a pixel far out of its cell" % [F[0], nm])
							break
			if F[0] == "staff" and grounded.size() > 1 and not nm.contains("move"):
				bad.append("staff %s: grounded on some keys and not others" % nm)
		t.free()
	ok(bad.is_empty(), "every drawing stays near its cell; the staff stays as the guard holds it through the reaction %s" % [bad.slice(0, 4)])


func test_layers_compose() -> void:
	var p := {"lean": 2.0, "al": [45, 85], "ar": [-10, 80], "ll": [-18, -10], "lr": [22, 4]}
	ok(FolkLayers.applied(p, [["jolt", 0.0]]) == p, "a layer at strength 0 changes nothing")
	var j := FolkLayers.applied(p, [["jolt", 1.0]])
	var J: Dictionary = FolkLayers.L()["jolt"]["add"]
	ok(is_equal_approx(float(j["lean"]), 2.0 + float(J["lean"])) and is_equal_approx(float(j["al"][1]), 85.0 + float(J["al"][1])), "jolt adds its lean and arm turns at full strength")
	var h := FolkLayers.applied(p, [["jolt", 0.5]])
	ok(is_equal_approx(float(h["lean"]), 2.0 + float(J["lean"]) * 0.5), "at half strength, half")
	var sw := FolkLayers.applied(p, [["plant", 1.0]])
	ok(sw["ll"] == p["lr"] and sw["lr"] == p["ll"], "plant swaps the legs (the stance turned over)")
	var st := FolkLayers.applied(p, [["step_back", 1.0]])
	ok(float(st["lr"][0]) < float(p["lr"][0]) and st["ll"] == p["ll"], "step_back lifts the front leg back, leaving the other")
	ok(FolkLayers.applied(p, [["no_such_layer", 1.0]]) == p, "an unknown layer changes nothing")
	ok(p == {"lean": 2.0, "al": [45, 85], "ar": [-10, 80], "ll": [-18, -10], "lr": [22, 4]}, "the pose given is left as it was")
	ok(FolkLayers.names().size() >= 9, "the layers are data (combat.layers), listed: %s" % [FolkLayers.names()])


func test_levels_from_the_blow() -> void:
	ok(FolkImpact.levels(0.02, 0) == Vector2i(0, 0), "a light blow the guard takes all of: no impact, no stagger")
	ok(FolkImpact.levels(0.08, 1).x == 1, "a light blow that gets through: a little impact")
	ok(FolkImpact.levels(0.2, 3) == Vector2i(2, 1), "a fifth of its HP: medium impact, small stagger")
	ok(FolkImpact.levels(0.5, 6) == Vector2i(3, 3), "half its HP: large impact, large stagger")
	ok(FolkImpact.levels(0.2, 3, 2).y == 2 and FolkImpact.levels(0.2, 3, -2).y == 0, "a bigger attacker staggers it a step more, a smaller one a step less")


func test_a_track_gains_a_number_once() -> void:
	var fig := _held(UvFigure.json(RT % "u-fighter-curly-ai"))
	var f := SpriteFrames.new()
	f.add_animation(&"idle")
	f.add_frame(&"idle", ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)))
	var T := _T(fig).duplicate()
	var n := FolkImpact.name_of(3, 2, "move", 1)
	FolkImpact.ensure(f, T, fig, n)
	var c := f.get_frame_count(n)
	FolkImpact.ensure(f, T, fig, n)
	ok(f.has_animation(n) and c == (T[n]["frames"] as Array).size() and f.get_frame_count(n) == c and not f.get_animation_loop(n), "the timing track gains the animation once, a frame a key, and the tables it (the tree plays it)")
	ok(_T(fig).has("guard_hit"), "every figure that guards plays guard_hit at its everyday numbers")


# The guard break, parried, the forced kneel and the get-up (Jackson, 2026-12-31: "guard break / parried / > forced kneel ala downed /
# > get up animation to idle"): each one of the unit's own keys with layers, ending where the next one starts.
func test_break_parry_kneel_get_up() -> void:
	var bad: Array = []
	for F: Array in _figs():
		var fig := _held(F[1])
		var T := _T(fig)
		var kneel := FolkBreak.kneel_of(T)
		for n: String in ["guard_break", "guard_break@move,3", "parried"]:
			var subs: Array = FolkBreak.table(fig, T, n)["frames"]
			var last: Dictionary = subs[-1]
			if String(last["a"]) != String(kneel["a"]) or int(last["k"]) != int(kneel["k"]) or FolkBreak.table(fig, T, n)["loop"]:
				bad.append("%s %s: doesn't end on the kneel" % [F[0], n])
			if _lowest(fig, last) != _lowest(fig, kneel):
				bad.append("%s %s: the kneel not where the downed kneel is" % [F[0], n])
		var hold := FolkImpact.hold_of(T)
		var gb: Array = FolkBreak.table(fig, T, "guard_break")["frames"]
		if String(gb[0]["a"]) != String(hold["a"]) or int(gb[0]["k"]) != int(hold["k"]):
			bad.append("%s: the guard break doesn't start on the guard's hold" % F[0])
		var pa: Array = FolkBreak.table(fig, T, "parried")["frames"]
		var st := FolkBreak.strike_of(T, fig)
		if String(pa[0]["a"]) != String(st["a"]):
			bad.append("%s: parried doesn't start on the attack's strike" % F[0])
		var kn := FolkBreak.table(fig, T, "knelt")
		if not kn["loop"] or (kn["frames"] as Array).any(func(x: Dictionary) -> bool: return String(x["a"]) != String(kneel["a"])):
			bad.append("%s: the kneel isn't a held loop" % F[0])
		var gu: Array = FolkBreak.table(fig, T, "get_up")["frames"]
		if String(gu[0]["a"]) != String(kneel["a"]) or String(gu[-1]["a"]) != "idle" or int(gu[-1]["k"]) != 0:
			bad.append("%s: get_up doesn't go from the kneel to the idle" % F[0])
		var head_down := UvFolk.pose_of(fig, gu[1])
		if float(head_down.get("lean", 0.0)) <= float(UvFolk.pose_of(fig, gu[0]).get("lean", 0.0)):
			bad.append("%s: get_up doesn't lean in to push off" % F[0])
	ok(bad.is_empty(), "guard break (standing and from a walk) and parried end on the downed kneel; the kneel holds; get_up rises to the idle %s" % [bad.slice(0, 5)])


func test_break_layers_and_names() -> void:
	for nm: String in ["knock", "thrown", "buckle", "push_up", "breathe"]:
		ok(FolkLayers.L().has(nm), "the %s layer is data any animation can use" % nm)
	ok(FolkImpact.is_name("guard_break@move,2") and FolkImpact.is_name("get_up") and not FolkImpact.is_name("guard"), "the timing track and the tree know the break's names")
	var fig := _held(UvFigure.json(RT % "u-fighter-curly-ai"))
	var f := SpriteFrames.new()
	f.add_animation(&"idle")
	f.add_frame(&"idle", ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)))
	var T := _T(fig).duplicate()
	FolkImpact.ensure(f, T, fig, "knelt")
	ok(f.has_animation("knelt") and f.get_animation_loop("knelt"), "the kneel goes into a timing track as a loop")


# Round 19 (Jackson, 2026-12-31): "hair is sometimes resetting to far corner position from other extreme, animation / physics bug? / for
# guard break would like to see guarding hand / weapon fly up and back: as if unit lost control of it briefly / tower shield samples:
# should be heavier / unit should stagger less with it in general / buckler / parry dagger samples, should be lighter / active magic
# barrier samples (blocking with open hand with magic light blue barrier)".
func test_hair_never_jumps_side_to_side() -> void:
	var mk := func(h: Variant) -> Dictionary: return {"hair": h} if h != null else {}
	var ps: Array = [mk.call(["right", 2]), mk.call(["left", 2]), mk.call(["left", 2]), mk.call(null), mk.call(["up", 2])]
	FolkTreePose.hair_follow(ps, false)
	var v := func(p: Dictionary) -> Vector2:
		var h: Variant = p.get("hair")
		return Vector2(UvFolk.JOSTLE[String(h[0])]) * float(h[1]) if h is Array else Vector2.ZERO
	var worst := 0.0
	for i in ps.size() - 1:
		worst = maxf(worst, (v.call(ps[i]) as Vector2).distance_to(v.call(ps[i + 1])))
	ok(worst <= 1.5, "key to key the hair moves a pixel's push at most (right 2 then left 2 swings through hanging still), worst %.1f" % worst)
	ok(FolkTreePose.hair_between(["right", 2], ["left", 2], 0.5).is_empty(), "half way from right to left the hair hangs still")
	var jumps := 0
	for nm: String in ["u-fighter-curly-ai", "u-orc-tiara-ai", "u-villager-tired-ai"]:
		var fig := _held(UvFigure.json(RT % nm))
		var T := _T(fig)
		for an: String in T:
			var K := FolkTreePose.table_keys(fig, an, T)
			var P: Array = K["keys"]
			for i in P.size():
				var j := (i + 1) % P.size()
				if j == 0 and not K["loop"]:
					continue
				var pa: Dictionary = P[i][0]
				var pb: Dictionary = P[j][0]
				if int(pa.get("spin", 0)) != 0 or int(pb.get("spin", 0)) != 0 or bool(pa.get("mirror", false)) != bool(pb.get("mirror", false)):
					continue  # (a whole-drawing turn, a roll's or a flip's: the hair turns with the drawing)
				if (v.call(pa) as Vector2).distance_to(v.call(pb)) > 1.5:
					jumps += 1
	ok(jumps == 0, "no animation of three figures throws the hair from one side to the other between two keys, but across a roll's or flip's turn (%d)" % jumps)


func test_heavy_and_light_guards() -> void:
	var base := _held(UvFigure.json(RT % "u-fighter-curly-ai"))
	var tower := base.duplicate(true)
	tower["offhand"] = "res://Assets/parts/weapon/tower-shield-nne-ai.tres"
	var buck := base.duplicate(true)
	buck["offhand"] = "res://Assets/parts/weapon/buckler-nne-ai.tres"
	var pd := base.duplicate(true)
	pd["offhand"] = "res://Assets/parts/weapon/parry-dagger-nne-ai.tres"
	ok(FolkImpact.weight_of(tower) == "heavy" and FolkImpact.weight_of(buck) == "light" and FolkImpact.weight_of(pd) == "light" and FolkImpact.weight_of(base) == "", "a tower shield guards heavy, a buckler and a parry dagger light, a round shield as it was")
	var len_of := func(f: Dictionary, n: String) -> float:
		var s := 0.0
		for sub: Dictionary in FolkImpact.table(f, _T(f), n)["frames"]:
			s += float(sub["dur"])
		return s
	var steps := func(f: Dictionary, n: String) -> int:
		return (FolkImpact.table(f, _T(f), n)["frames"] as Array).filter(func(x: Dictionary) -> bool: return String(x.get("istage", "")) == "lift").size()
	ok(steps.call(tower, "guard_hit@2,2,stand") < steps.call(base, "guard_hit@2,2,stand"), "a tower shield staggers a step less")
	ok(steps.call(buck, "guard_hit@2,2,stand") == steps.call(base, "guard_hit@2,2,stand"), "a buckler staggers as far")
	ok(float(len_of.call(buck, "guard_hit@2,0,stand")) < float(len_of.call(base, "guard_hit@2,0,stand")) and float(len_of.call(tower, "guard_hit@2,0,stand")) > float(len_of.call(base, "guard_hit@2,0,stand")), "a buckler reacts quicker, a tower shield slower")
	var lean_at := func(f: Dictionary) -> float:
		var subs: Array = FolkImpact.table(f, _T(f), "guard_hit@3,0,stand")["frames"]
		return float(UvFolk.pose_of(f, subs.filter(func(x: Dictionary) -> bool: return String(x.get("istage", "")) == "contact")[0]).get("lean", 0.0)) - float(UvFolk.pose_of(f, subs[0]).get("lean", 0.0))
	ok(float(lean_at.call(tower)) > float(lean_at.call(base)), "a tower shield is pushed back less by the same blow")


func test_magic_barrier_and_the_wild_guard_break() -> void:
	var fig := _held(UvFigure.json(RT % "u-villager-tired-ai"))
	fig["guard"] = "ward"
	var T := _T(fig)
	var en := func(sub: Dictionary) -> Array:
		var e: Variant = UvFolk.pose_of(fig, sub).get("energy")
		return e if e is Array else ([] if e == null else [e])
	var held := 0
	for sub: Dictionary in T["guard"]["frames"]:
		for e: Dictionary in en.call(sub):
			if String(e.get("kind")) == "barrier" and String(e.get("tint")) == "ward":
				held += 1
	ok(held >= 3, "a warded guard holds a light blue barrier before its open hand through the guard (%d keys)" % held)
	var hit: Array = FolkImpact.table(fig, T, "guard_hit@2,0,stand")["frames"]
	var c: Dictionary = hit.filter(func(x: Dictionary) -> bool: return String(x.get("istage", "")) == "contact")[0]
	ok((en.call(c) as Array).any(func(e: Dictionary) -> bool: return int(e.get("size", 1)) == 2), "the barrier flares as the blow lands")
	var br: Array = FolkBreak.table(fig, T, "guard_break")["frames"]
	ok((en.call(br[1]) as Array).any(func(e: Dictionary) -> bool: return int(e.get("size", 1)) == 3) and (en.call(br[2]) as Array).is_empty() and (en.call(br[-1]) as Array).is_empty(), "a guard break shatters the barrier, gone after")
	var f2 := _held(UvFigure.json(RT % "u-fighter-curly-ai"))
	var T2 := _T(f2)
	var gb: Array = FolkBreak.table(f2, T2, "guard_break")["frames"]
	var h0 := UvFolk.pose_of(f2, gb[0])
	var reel := UvFolk.pose_of(f2, gb.filter(func(x: Dictionary) -> bool: return String(x.get("istage", "")) == "reel")[0])
	ok(float(reel["al"][0]) > float(h0["al"][0]) + 60.0, "the guard break flings the guarding arm up and back (upper arm %d to %d)" % [int(h0["al"][0]), int(reel["al"][0])])


# Round 20 (Jackson, 2026-12-31): "shields should tilt / even show side profile or back for guard breaks, and be held in an unguarded or
# relaxed position (parametrize / optional) while recovering by default".
func test_shield_views_and_relaxed_recovery() -> void:
	var face := {Vector2i(-2, -1): Color(0.4, 0.4, 0.45), Vector2i(-1, -1): Color(0.5, 0.35, 0.2), Vector2i(0, -1): Color(0.5, 0.35, 0.2), Vector2i(1, -1): Color(0.4, 0.4, 0.45),
		Vector2i(-2, 0): Color(0.4, 0.4, 0.45), Vector2i(-1, 0): Color(0.45, 0.3, 0.18), Vector2i(0, 0): Color(0.7, 0.7, 0.75), Vector2i(1, 0): Color(0.4, 0.4, 0.45),
		Vector2i(-2, 1): Color(0.4, 0.4, 0.45), Vector2i(-1, 1): Color(0.5, 0.35, 0.2), Vector2i(0, 1): Color(0.5, 0.35, 0.2), Vector2i(1, 1): Color(0.4, 0.4, 0.45)}
	var side := FolkTreePose.shield_view(face, "side")
	var xs := {}
	for k: Vector2i in side:
		xs[k.x] = true
	ok(xs.size() == 2 and side.size() == 6, "edge-on: two pixels wide, every row kept (%d px)" % side.size())
	var back := FolkTreePose.shield_view(face, "back")
	ok(back.size() == face.size() and back.has(Vector2i(2, 0)) and not back.has(Vector2i(-2, 0)) and back[Vector2i(0, 0)] != face[Vector2i(0, 0)], "its back: mirrored, the boss gone under a strap, as many pixels")
	ok(FolkTreePose.shield_view(face, "") == face, "any other view as it is")
	var fig := _held(UvFigure.json(RT % "u-fighter-curly-ai"))
	var T := _T(fig)
	var gb: Array = FolkBreak.table(fig, T, "guard_break")["frames"]
	var views: Array = []
	for sub: Dictionary in gb:
		var p := UvFolk.pose_of(fig, sub)
		views.append([int(p.get("off_turn", 0)), String(p.get("off_view", ""))])
	ok(views[1][0] != 0 and views[2][1] == "back" and views[3][1] == "side", "the guard break knocks the shield askew, flings it round to its back, brings it down edge-on (%s)" % [views.slice(0, 4)])
	ok(FolkBreak.recover_hold(fig) == "relaxed", "a guard break recovers relaxed by default")
	var gu: Array = FolkBreak.table(fig, T, "get_up")["frames"]
	var p1 := UvFolk.pose_of(fig, gu[1])
	ok(String(p1.get("off_view", "")) == "side" and float(p1["al"][0]) < 20.0, "relaxed: the shield hangs at the side edge-on while it gets up")
	ok(String(UvFolk.pose_of(fig, gu[-1]).get("off_view", "")) == "", "back on its idle, the shield faces front again")
	var g2 := fig.duplicate(true)
	g2["recover_hold"] = "guarded"
	var gu2: Array = FolkBreak.table(g2, _T(g2), "get_up")["frames"]
	ok(String(UvFolk.pose_of(g2, gu2[1]).get("off_view", "")) == "", "a unit set to recover guarded keeps its guard as the downed pose holds it")
	var t := FolkTree.new()
	t.build(fig)
	t.play("guard_break")
	var whole := true
	for i in t.frame_count():
		t._i = i
		t._pose_frame(t._frames[i])
		for L: Dictionary in t.current["layers"]:
			if String(L["name"]) == "offhand" and (L["px"] as Dictionary).is_empty():
				whole = false
	t.free()
	ok(whole, "the shield is drawn in every drawing of the guard break, whichever way it shows")


# Round 21 (Jackson, 2026-12-31): "hair still looks a little stiff, lets add intermediary between core and child components that has
# limited movement / smudge roll / nit: recovery speed on block hit is OK but unit should be knocked back *slightly*-faster / drop a
# frame / smudge".
static func row_x_of(d: Dictionary, y: int) -> Array:
	var xs: Array = []
	for k: Vector2i in d:
		if k.y == y:
			xs.append(k.x)
	return xs


func test_hair_middle_lags() -> void:
	var px := {}
	for y in range(0, 12):
		px[Vector2i(0, y)] = Color(0.8, 0.4, 0.1)
	var now := UvFolk.jostle_lag(px, null, ["right", 2], ["left", 1], 0)
	var same := UvFolk.jostle_lag(px, null, ["right", 2], ["right", 1], 0)
	ok((row_x_of(same, 5) as Array).all(func(x: int) -> bool: return x >= 0), "a push that keeps its way: the middle goes that way too, nothing trails")
	var row_x := func(d: Dictionary, y: int) -> Array:
		var xs: Array = []
		for k: Vector2i in d:
			if k.y == y:
				xs.append(k.x)
		return xs
	ok(row_x.call(now, 0).has(0), "the core holds")
	ok([3, 4, 5].any(func(y: int) -> bool: return (row_x.call(now, y) as Array).has(-1)), "the middle trails a pixel the old way")
	ok((row_x.call(now, 11) as Array).any(func(x: int) -> bool: return x >= 0), "the tips swing on this key's way from the middle")
	ok((row_x_of(UvFolk.jostle_lag(px, null, ["right", 2], null, 0), 5) as Array).all(func(x: int) -> bool: return x >= 0), "no lag: nothing trails")
	var ps: Array = [{"hair": ["right", 2]}, {"hair": ["left", 2]}, {"hair": ["left", 2]}]
	FolkTreePose.hair_follow(ps, false)
	ok(ps[1].has("hair_lag") and String(ps[1]["hair_lag"][0]) == "right", "each key carries the push a key ago for the middle (%s)" % [ps[1].get("hair_lag")])


func test_smeared_roll_and_quicker_knockback() -> void:
	var fig := _held(UvFigure.json(RT % "u-fighter-curly-ai"))
	var t := FolkTree.new()
	t.build(fig)
	t.play("duck_roll")
	var smeared := 0
	for i in t.frame_count():
		t._i = i
		t._pose_frame(t._frames[i])
		if not t.smear_px.is_empty() and String((t._frames[i][1] as Dictionary).get("phase", "")) == "fast":
			smeared += 1
	t.free()
	ok(smeared >= 2, "the roll's tumbles are smeared (%d drawings)" % smeared)
	var T := _T(fig)
	var subs: Array = FolkImpact.table(fig, T, "guard_hit@2,0,stand")["frames"]
	var c: Dictionary = subs.filter(func(x: Dictionary) -> bool: return String(x.get("istage", "")) == "contact")[0]
	ok(String(c["phase"]) == "fast" and (c.get("smears", {}) as Dictionary).size() >= 2, "the knockback's contact is a fast key that smears")
	var ST: Dictionary = FolkImpact.C()["stages"]
	ok(float(ST["lead"]["dur"]) < 0.8 and float(ST["recoil"]["dur"]) == 0.9, "the knock in is quicker, the recovery as it was")



# Round 22 (Jackson, 2027-01-01): "hair parts need more redundancy / less movement at outer extremes for high movement".
func test_hair_tips_held_and_paths_filled() -> void:
	var px := {}
	for y in range(0, 12):
		px[Vector2i(0, y)] = Color(0.8, 0.4, 0.1)
	var hard := UvFolk.jostle_lag(px, null, ["right", 2], null, 0)
	var old := UvFolk.jostle(px, null, ["right", 2], 0)
	var reach := func(d: Dictionary) -> int:
		var m := 0
		for k: Vector2i in d:
			if k.y >= 8:
				m = maxi(m, k.x)
		return m
	var sum_tips := func(d: Dictionary) -> int:
		var s := 0
		for y in range(8, 12):
			var xs := row_x_of(d, y)
			var far := 0
			for x: int in xs:
				far = maxi(far, x)
			s += far
		return s
	ok(int(sum_tips.call(hard)) < int(sum_tips.call(old)), "thrown hard, the outer ends move less than the baked throw (%d < %d px over the last rows)" % [int(sum_tips.call(hard)), int(sum_tips.call(old))])
	var gaps := 0
	for y in range(0, 12):
		var xs := row_x_of(hard, y)
		xs.sort()
		for i in xs.size() - 1:
			if int(xs[i + 1]) - int(xs[i]) > 1:
				gaps += 1
		if xs.is_empty():
			gaps += 1
	ok(gaps == 0, "every row of the thrown strand is filled from where it hung to where it swung (no gap)")
	ok(FolkHair.pieces(hard) == 1, "the thrown strand stays one piece")
